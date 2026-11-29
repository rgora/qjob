# GAMESS US / EDS: one DDI launcher on one allocated node.
APP_SYNOPSIS='input.inp [input2.inp ...]'
APP_TASKS=threads
cores=4 memory=8 time_limit=24
version=eds
copy_back='%b-qjob-*'
GAMESS_ROOT=${GAMESS_ROOT:-/opt/gamess/Jul152024R2P1}
GAMESS_EXTBAS=''
GAMESS_CHECKPOINT=''
GAMESS_RESUME=0
GAMESS_MODULES=${GAMESS_MODULES:-}
APP_LONG='extbas:,checkpoint:,resume:'
APP_VARS='GAMESS_ROOT GAMESS_EXTBAS GAMESS_CHECKPOINT GAMESS_RESUME GAMESS_MODULES'
app_usage() {
    echo '  GAMESS US / EDS, one node. -c: DDI compute processes; -m: total node RAM in GB.' >&2
    echo '  -v eds (default): gamess.eds.x in GAMESS_ROOT; -v NAME: gamess.NAME.x.' >&2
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
        --extbas) GAMESS_EXTBAS=$2; APP_SHIFT=2 ;;
        --checkpoint) GAMESS_CHECKPOINT=$2; APP_SHIFT=2 ;;
        --resume) GAMESS_CHECKPOINT=$2; GAMESS_RESUME=1; APP_SHIFT=2 ;;
        *) return 1 ;;
    esac
}
app_setup() {
    (( nodes == 1 )) || die 'this GAMESS sockets adapter supports one node'
    [[ $version =~ ^[[:alnum:]][[:alnum:]_.-]*$ ]] || die 'invalid GAMESS executable version'
    [[ -d $GAMESS_ROOT ]] || die "GAMESS_ROOT does not exist: $GAMESS_ROOT"
    GAMESS_ROOT=$(realpath -- "$GAMESS_ROOT") || die "invalid GAMESS_ROOT"
    [[ -x $GAMESS_ROOT/gamess.$version.x && -x $GAMESS_ROOT/ddikick.x && -r $GAMESS_ROOT/gms-files.bash ]] \
        || die "GAMESS executable, DDI launcher or gms-files.bash is missing in $GAMESS_ROOT"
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
    [[ $input =~ ^[[:alnum:]_][[:alnum:]_.-]*\.inp$ ]] || die 'use an .inp filename without spaces or shell metacharacters'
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
    local -a statuses=() launch=() aux=() modules=()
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
    launch=(python3 "$GMSPATH/tools/eds/eds_checkpoint.py"
        --input "$result_dir/$input" --executable "$GMSPATH/gamess.$version.x"
        --processes "$cores" --metadata "$result_dir/run.json")
    if [[ -n $GAMESS_CHECKPOINT ]]; then
        launch+=(--directory "$GAMESS_CHECKPOINT/$base")
        (( GAMESS_RESUME == 0 )) || launch+=(--resume)
    fi
    while IFS= read -r -d '' f; do
        [[ $f == "$result_dir/$input" ]] || aux+=(--auxiliary "$f")
    done < <(find "$result_dir" -type f -print0)
    "${launch[@]}" --aux-root "$result_dir" "${aux[@]}" -- \
        "$GMSPATH/ddikick.x" "$GMSPATH/gamess.$version.x" "$JOB" \
        -ddi 1 "$cores" "$(hostname):cpus=$cores" -scr "$SCR" \
        < /dev/null 2> "$result_dir/stderr.log" | tee "$result_dir/$base.log"
    statuses=("${PIPESTATUS[@]}")
    python3 "$GMSPATH/tools/eds/eds_results.py" "$result_dir/$base.log" \
        -o "$result_dir/results.json" || return 1
    (( statuses[0] == 0 )) || return "${statuses[0]}"
    (( statuses[1] == 0 )) || return "${statuses[1]}"
    if ! grep -qE '^[[:space:]]*EXECUTION OF GAMESS TERMINATED NORMALLY' "$result_dir/$base.log" \
       || ! grep -q 'ddikick.x: exited gracefully' "$result_dir/$base.log" \
       || grep -qE '^[[:space:]]*EXECUTION OF GAMESS TERMINATED -ABNORMALLY-|ddikick.x: Execution terminated due to error' "$result_dir/$base.log"; then
        qjob_msg 'GAMESS/DDI did not report successful completion; retaining scratch'
        return 1
    fi
    return 0
}
