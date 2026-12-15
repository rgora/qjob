# GAMESS US / EDS: sockets or MPI DDI on one allocated node.
APP_SYNOPSIS='input.inp [input2.inp ...]'
APP_TASKS=threads
cores=4 memory=8 time_limit=24
version=eds
copy_back='%b-qjob-*'
GAMESS_ROOT=${GAMESS_ROOT:-/opt/gamess/Jul152024R2P1}
GAMESS_DDI=${GAMESS_DDI:-sockets}
GAMESS_MPI_LAUNCHER=${GAMESS_MPI_LAUNCHER:-srun}
GAMESS_EXTBAS=''
GAMESS_CHECKPOINT=''
GAMESS_RESUME=0
GAMESS_MODULES=${GAMESS_MODULES:-}
APP_LONG='extbas:,checkpoint:,resume:,ddi:,gamess-root:'
APP_VARS='GAMESS_ROOT GAMESS_DDI GAMESS_MPI_LAUNCHER GAMESS_EXTBAS GAMESS_CHECKPOINT GAMESS_RESUME GAMESS_MODULES'
app_usage() {
    echo '  GAMESS US / EDS, one node. -c: DDI compute processes; -m: total node RAM in GB.' >&2
    echo '  -v eds (default): gamess.eds.x in GAMESS_ROOT; -v NAME: gamess.NAME.x.' >&2
    echo '  --gamess-root DIR: select an installation; --ddi sockets|mpi|auto (default: sockets).' >&2
    echo '  MPI reserves 2N tasks for N compute processes and N DDI data servers.'
    echo '  GAMESS_MPI_LAUNCHER=srun (default, PMIx) or mpirun (native MPI launcher).' >&2
    echo '  Input $SYSTEM MWORDS/MEMORY and MEMDDI remain unchanged.' >&2
    echo '  Explicit input memory must fit in 80% of the RAM reserved by -m.' >&2
    echo '  --extbas FILE: stage and use an external basis file; -C stages other files.' >&2
    echo '  Results: <base>-qjob-<host>-<id>/ (input, log, punch and other ASCII outputs).' >&2
    echo '  --checkpoint DIR: save completed EDS configurations under DIR/<base>.' >&2
    echo '  --resume DIR: continue matching checkpoints; input/build/process count must match.' >&2
    echo '  Binary work files use private scratch; failures retain it.' >&2
}
app_option() {
    case $1 in
        --ddi) GAMESS_DDI=$2; APP_SHIFT=2 ;;
        --gamess-root) GAMESS_ROOT=$2; APP_SHIFT=2 ;;
        --extbas) GAMESS_EXTBAS=$2; APP_SHIFT=2 ;;
        --checkpoint) GAMESS_CHECKPOINT=$2; APP_SHIFT=2 ;;
        --resume) GAMESS_CHECKPOINT=$2; GAMESS_RESUME=1; APP_SHIFT=2 ;;
        *) return 1 ;;
    esac
}
app_setup() {
    local detected
    (( nodes == 1 )) || die 'this GAMESS adapter supports one node'
    [[ $version =~ ^[[:alnum:]][[:alnum:]_.-]*$ ]] || die 'invalid GAMESS executable version'
    [[ -d $GAMESS_ROOT ]] || die "GAMESS_ROOT does not exist: $GAMESS_ROOT"
    GAMESS_ROOT=$(realpath -- "$GAMESS_ROOT") || die "invalid GAMESS_ROOT"
    if [[ $GAMESS_DDI == auto ]]; then
        GAMESS_DDI=sockets
        if [[ -r $GAMESS_ROOT/install.info ]]; then
            detected=$(awk '$1 == "setenv" && $2 == "GMS_DDI_COMM" {print $3; exit}' "$GAMESS_ROOT/install.info")
            case $detected in
                mpi|sockets) GAMESS_DDI=$detected ;;
                '') : ;;
                *) die "unsupported DDI backend $detected; select a sockets or MPI installation" ;;
            esac
        fi
    fi
    case $GAMESS_DDI in
        sockets) [[ -x $GAMESS_ROOT/ddikick.x ]] || die 'GAMESS ddikick.x is missing' ;;
        mpi)
            [[ $GAMESS_MPI_LAUNCHER == srun || $GAMESS_MPI_LAUNCHER == mpirun ]] || die 'GAMESS_MPI_LAUNCHER must be srun or mpirun'
            APP_TASKS=mpi; APP_TASKS_PER_NODE=$((2*cores)) ;;
        *) die '--ddi must be auto, sockets or mpi' ;;
    esac
    [[ -x $GAMESS_ROOT/gamess.$version.x && -r $GAMESS_ROOT/gms-files.bash ]] \
        || die "GAMESS executable or gms-files.bash is missing in $GAMESS_ROOT"
    [[ -s $GAMESS_ROOT/auxdata/ericfmt.dat ]] || die "GAMESS ERIC integral data are missing"
    [[ -r $GAMESS_ROOT/tools/eds/eds_checkpoint.py && -r $GAMESS_ROOT/tools/eds/eds_results.py ]] || die 'GAMESS EDS runtime tools are missing'
    if [[ -n $GAMESS_CHECKPOINT ]]; then
        GAMESS_CHECKPOINT=$(realpath -m -- "$GAMESS_CHECKPOINT") || die 'invalid checkpoint directory'
    fi
    if [[ -n $GAMESS_EXTBAS ]]; then
        GAMESS_EXTBAS=$(realpath -- "$GAMESS_EXTBAS") || die 'external basis file not found'
        [[ -f $GAMESS_EXTBAS && -r $GAMESS_EXTBAS ]] || die 'external basis file is not readable'
    fi
}
app_prepare() {
    [[ $input =~ ^[[:alnum:]_][[:alnum:]_.+-]*\.inp$ ]] || die 'use an .inp filename without spaces or shell metacharacters'
    python3 - "$input" "$cores" "$memory" <<'PY'
from pathlib import Path
import re, sys
text='\n'.join(line.split('!',1)[0] for line in Path(sys.argv[1]).read_text().splitlines())
m=re.search(r'\$SYSTEM\b(.*?)\$END',text,re.S|re.I)
if not m: sys.exit(0)
values={k.upper():float(v.replace('d','e').replace('D','E')) for k,v in re.findall(r'\b(MWORDS|MEMORY|MEMDDI)\s*=\s*([0-9.]+(?:[DEde][+-]?[0-9]+)?)',m[1],re.I)}
rank_words=values.get('MWORDS',0)*1e6 if 'MWORDS' in values else values.get('MEMORY',0)
bytes_needed=8*(rank_words*int(sys.argv[2])+values.get('MEMDDI',0)*1e6)
limit=int(sys.argv[3])*1024**3*0.8
if bytes_needed>limit:
    sys.exit(f'GAMESS declared memory ({bytes_needed/1024**3:.2f} GiB) exceeds 80% of -m {sys.argv[3]} GiB; increase -m or adjust $SYSTEM')
PY
}
app_run() {
    local result_name result_dir work_dir f rc
    local -a statuses=() launch=() aux=() modules=() command=()
    if [[ -n $GAMESS_MODULES ]]; then
        read -r -a modules <<< "$GAMESS_MODULES"
        module load "${modules[@]}" || return 1
    fi
    result_name=$base-qjob-$(hostname -s)-$QJOB_ID
    result_dir=$TMPDIR/$result_name
    work_dir=$TMPDIR/gamess-work
    mkdir -m 700 -- "$result_dir" "$work_dir" || return 1
    ( shopt -s dotglob nullglob
      for f in "$TMPDIR"/*; do
          [[ $f == "$result_dir" || $f == "$work_dir" ]] || cp -r -- "$f" "$result_dir/" || exit 1
      done ) || return 1
    cp -- "$SLURM_SUBMIT_DIR/$input" "$result_dir/$input" || return 1
    export GMSPATH=$GAMESS_ROOT SCR=$work_dir USERSCR=$result_dir JOB=$base
    cp -- "$result_dir/$input" "$SCR/$JOB.F05" || return 1
    # Staged native dictionary/restart files keep the conventional Fxx names.
    ( shopt -s nullglob
      for f in "$result_dir/$JOB".F[0-9][0-9] "$result_dir/$JOB".F[0-9][0-9][0-9]; do
          [[ $f == *'.F05' ]] || cp -- "$f" "$SCR/" || exit 1
      done ) || return 1
    source "$GMSPATH/gms-files.bash"
    export EDSDAF=$SCR/$JOB.F45
    if [[ -n $GAMESS_EXTBAS ]]; then
        cp -- "$GAMESS_EXTBAS" "$result_dir/external-basis.lib" || return 1
        export EXTBAS=$result_dir/external-basis.lib
    fi
    export OMP_NUM_THREADS=1 OMP_THREAD_LIMIT=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1
    export DDI_RSH=ssh DDI_RCP=scp
    cd "$SCR" || return 1
    qjob_msg "-- GAMESS $version: $cores DDI compute processes on one node"
    qjob_msg "   live log: $result_dir/$base.log"
    qjob_msg "   results: $SLURM_SUBMIT_DIR/$result_name/"
    if [[ $GAMESS_DDI == mpi ]]; then
        command -v "$GAMESS_MPI_LAUNCHER" >/dev/null || { qjob_msg "MPI launcher not found: $GAMESS_MPI_LAUNCHER"; return 1; }
        [[ -n ${SLURM_JOB_ID:-} ]] || { qjob_msg 'MPI GAMESS requires a Slurm allocation'; return 1; }
        qjob_msg "   MPI tasks: $((2*cores)) ($cores compute + $cores data servers)"
        if [[ $GAMESS_MPI_LAUNCHER == srun ]]; then
            command=("$(command -v srun)" --exclusive --exact --mpi=pmix --ntasks="$((2*cores))" --cpus-per-task=1
                --gres=none --cpu-bind=cores "$GMSPATH/gamess.$version.x" "$JOB" -scr "$SCR")
        else
            # The selected MPI installation supplies its own Slurm-aware launcher.
            command=("$(command -v mpirun)" -np "$((2*cores))" "$GMSPATH/gamess.$version.x" "$JOB" -scr "$SCR")
        fi
    else
        command=("$GMSPATH/ddikick.x" "$GMSPATH/gamess.$version.x" "$JOB"
            -ddi 1 "$cores" "$(hostname):cpus=$cores" -scr "$SCR")
    fi
    launch=(python3 "$GMSPATH/tools/eds/eds_checkpoint.py"
        --input "$result_dir/$input" --executable "$GMSPATH/gamess.$version.x"
        --processes "$cores" --metadata "$result_dir/run.json")
    [[ $GAMESS_DDI != mpi ]] || launch+=(--launcher-kind mpi)
    if [[ -n $GAMESS_CHECKPOINT ]]; then
        launch+=(--directory "$GAMESS_CHECKPOINT/$base")
        (( GAMESS_RESUME == 0 )) || launch+=(--resume)
    fi
    while IFS= read -r -d '' f; do
        [[ $f == "$result_dir/$input" ]] || aux+=(--auxiliary "$f")
    done < <(find "$result_dir" -type f -print0)
    # As in orca.sh: the full log is written in TMPDIR (no quota) and echoed to
    # slurm-*.out; a write error there (e.g. /lustre quota exceeded) only warns.
    if tee --help 2>&1 | grep -q -- --output-error; then
        "${launch[@]}" --aux-root "$result_dir" "${aux[@]}" -- \
            "${command[@]}" \
            < /dev/null 2> "$result_dir/stderr.log" | tee --output-error=warn "$result_dir/$base.log"
        statuses=("${PIPESTATUS[@]}")
    else
        # BSD tee cannot guarantee the scratch copy after a destination error.
        "${launch[@]}" --aux-root "$result_dir" "${aux[@]}" -- \
            "${command[@]}" \
            < /dev/null 2> "$result_dir/stderr.log" > "$result_dir/$base.log"
        statuses=("${PIPESTATUS[0]}" 0)
    fi
    local -a complete=()
    [[ $GAMESS_DDI != mpi ]] || complete+=(--require-complete)
    python3 "$GMSPATH/tools/eds/eds_results.py" "$result_dir/$base.log" \
        "${complete[@]}" -o "$result_dir/results.json" || return 1
    (( statuses[0] == 0 )) || return "${statuses[0]}"
    (( statuses[1] == 0 )) || qjob_msg 'WARNING: could not echo the whole GAMESS log to the job output; the full log is in the results directory'
    if ! grep -qE '^[[:space:]]*EXECUTION OF GAMESS TERMINATED NORMALLY' "$result_dir/$base.log" \
       || { [[ $GAMESS_DDI == sockets ]] && ! grep -q 'ddikick.x: exited gracefully' "$result_dir/$base.log"; } \
       || grep -qE '^[[:space:]]*EXECUTION OF GAMESS TERMINATED -ABNORMALLY-|ddikick.x: Execution terminated due to error' "$result_dir/$base.log"; then
        qjob_msg 'GAMESS/DDI did not report successful completion; retaining scratch'
        return 1
    fi
    return 0
}
