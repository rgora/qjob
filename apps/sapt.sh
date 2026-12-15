# Delaware SAPT2020: native or ORCA/fastdf, one node, isolated scratch.
APP_SYNOPSIS='name.sapt [...] or --backend native nameP.data [...]'
APP_TASKS=threads
cores=1 memory=8 time_limit=24
copy_back='%b-qjob-*'
# As in orca.sh: only result files reach the submit directory. The backend runs in
# <name>-work-<id>/ in TMPDIR; files matching SAPT_KEEP are copied to <name>-qjob-<host>-<id>/,
# while integrals, auxprop.* and other work files stay in node scratch.
SAPT_KEEP=${SAPT_KEEP:-'*.out *.log *.err *.json *.sapt *.timer *.inp *.gbw *.densities *.densitiesinfo *.sapt-orbitals* *.txt *.bibtex set_opts'}
SAPT_ROOT=${SAPT_ROOT:-/opt/sapt/SAPT2020.3}
SAPT_MODULES=${SAPT_MODULES:-}
SAPT_ORCA_ROOT=${SAPT_ORCA_ROOT:-/opt/sapt/SAPT2020.3-ORCA6-mq256}
SAPT_ORCA_MODULES=${SAPT_ORCA_MODULES:-}
SAPT_BACKEND=orca
SAPT_MODE=scfcp
SAPT_MODE_EXPLICIT=0
APP_LONG='backend:,sapt-root:,sapt-mode:'
APP_VARS='SAPT_ROOT SAPT_MODULES SAPT_ORCA_ROOT SAPT_ORCA_MODULES SAPT_BACKEND SAPT_MODE SAPT_MODE_EXPLICIT SAPT_KEEP'
app_option() {
    case $1 in
        --backend) SAPT_BACKEND=$2; APP_SHIFT=2 ;;
        --sapt-root) SAPT_ROOT=$2; SAPT_ORCA_ROOT=$2; APP_SHIFT=2 ;;
        --sapt-mode) SAPT_MODE=$2; SAPT_MODE_EXPLICIT=1; APP_SHIFT=2 ;;
        *) return 1 ;;
    esac
}
app_usage() {
    echo '  Delaware SAPT2020. -c sets OpenMP threads; BLAS uses one thread.' >&2
    echo '  --backend NAME      orca (default, SAPT-fastdf) or native.' >&2
    echo '  --sapt-root DIR     override the selected backend installation.' >&2
    echo '  --sapt-mode MODE    scfcp (default), nocp, or noscfcp.' >&2
    echo '  Submit nameP.data; matching .intinp/.scfinp/.inp/.dal/.mol files are staged.' >&2
    echo '  ORCA backend: submit name.sapt; choose method, memory and threads in that file.' >&2
    echo '  Input nprocs/orca_nprocs must fit -c. Use -C for extra basis/data files.' >&2
    echo '  Use -C for extra basis/data files. Native memory settings are unchanged.' >&2
    echo '  Results: <name>-qjob-<host>-<id>/ with stdout/stderr logs and files matching SAPT_KEEP;' >&2
    echo '  work files stay in <name>-work-<id>/ in TMPDIR; failures retain complete scratch.' >&2
    echo '  Choose CHF/DFT controls in the selected backend input; inspect numerical convergence.' >&2
}
app_setup() {
    (( nodes == 1 )) || die 'SAPT supports one node per calculation through this wrapper'
    case $SAPT_MODE in scfcp|nocp|noscfcp) : ;; *) die 'invalid --sapt-mode' ;; esac
    case $SAPT_BACKEND in
        native) : ;;
        orca) (( ! SAPT_MODE_EXPLICIT )) || die '--sapt-mode applies only to --backend native' ;;
        *) die '--backend must be native or orca' ;;
    esac
    [[ -z $version ]] || die 'select the installation with --sapt-root, not -v'
}
app_prepare() {
    if [[ $SAPT_BACKEND == orca ]]; then
        [[ $input =~ ^[[:alnum:]_][[:alnum:]_.+-]*\.sapt$ ]] || die 'ORCA backend requires a name.sapt input'
        base=${input%.sapt}
        python3 - "$input" "$cores" <<'PY'
import re,sys
from pathlib import Path
text=Path(sys.argv[1]).read_text()
for line in text.splitlines():
    line=re.split(r'[#!]',line,maxsplit=1)[0]
    match=re.match(r'^\s*(nprocs|orca_nprocs)\s+(-?\d+)\s*$',line,re.I)
    if match:
        key,n=match[1].lower(),int(match[2])
        if n>int(sys.argv[2]):sys.exit(f'SAPT input {key}={n} exceeds reserved -c {sys.argv[2]}')
        if n<1 and not (key=='orca_nprocs' and n==-1):sys.exit(f'invalid SAPT input {key}={n}')
PY
        return $?
    fi
    [[ $input =~ ^[[:alnum:]_][[:alnum:]_.+-]*P\.data$ ]] || die 'use a native nameP.data input filename'
    base=${input%P.data}
    [[ -n $base ]] || die 'missing SAPT job name before P.data'
    local f
    for f in "$base"*.intinp "$base"*.scfinp "$base"*.inp "$base"*.dal "$base"*.mol; do
        [[ ! -f $f ]] || copy_t+=" $f"
    done
}
app_run() {
    local result_name=$base-qjob-$(hostname -s)-$QJOB_ID
    local result_dir=$TMPDIR/$result_name work_dir=$TMPDIR/$base-work-$QJOB_ID f
    local backend_root=$SAPT_ROOT backend_modules=$SAPT_MODULES
    local -a modules=() statuses=()
    if [[ $SAPT_BACKEND == orca ]]; then
        backend_root=$SAPT_ORCA_ROOT; backend_modules=$SAPT_ORCA_MODULES
    fi
    if [[ -n $backend_modules ]]; then
        read -r -a modules <<< "$backend_modules"
        module load "${modules[@]}" || return 1
    fi
    if [[ $SAPT_BACKEND == orca ]]; then
        [[ -x $backend_root/bin/sapt-fastdf ]] || { qjob_msg 'SAPT-fastdf executable missing'; return 1; }
    else
        [[ -x $backend_root/bin/SAPT && -r $backend_root/bin/vars.cfg ]] || { qjob_msg 'SAPT installation or vars.cfg missing'; return 1; }
    fi
    mkdir -m 700 -- "$result_dir" "$work_dir" || return 1
    ( shopt -s dotglob nullglob
      for f in "$TMPDIR"/*; do
          [[ $f == "$result_dir" || $f == "$work_dir" ]] || cp -r -- "$f" "$work_dir/" || exit 1
      done ) || return 1
    cp -- "$SLURM_SUBMIT_DIR/$input" "$work_dir/$input" || return 1
    cp -- "$SLURM_SUBMIT_DIR/$input" "$result_dir/$input" || return 1
    cd "$work_dir" || return 1
    export OMP_NUM_THREADS=$cores OMP_THREAD_LIMIT=$cores OMP_MAX_ACTIVE_LEVELS=1
    export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 BLIS_NUM_THREADS=1
    if [[ $SAPT_BACKEND == orca ]]; then
        # Slurm reserves one threaded task. ORCA starts its own MPI ranks within
        # that CPU reservation; explicit input rank counts are bounded by -c.
        export OMPI_MCA_rmaps_base_oversubscribe=1
        export OMPI_MCA_hwloc_base_binding_policy=none
    fi
    export OMP_STACKSIZE=256M
    ulimit -s unlimited 2>/dev/null
    # The backends also use TMPDIR; keep their transient files in the work directory.
    # stdout.log and stderr.log go straight to result_dir, so a USR1 copy-back saves them.
    qjob_msg "-- SAPT backend: $SAPT_BACKEND; root: $backend_root; threads reserved: $cores"
    if [[ $SAPT_BACKEND == orca ]]; then
        TMPDIR=$work_dir "$backend_root/bin/sapt-fastdf" "$base" < /dev/null 2>"$result_dir/stderr.log" | tee "$result_dir/stdout.log"
        statuses=("${PIPESTATUS[@]}")
    else
        TMPDIR=$work_dir "$backend_root/bin/SAPT" "$base" "$SAPT_MODE" "$work_dir" < /dev/null 2>"$result_dir/stderr.log" | tee "$result_dir/stdout.log"
        statuses=("${PIPESTATUS[@]}")
    fi
    # Copy result files (SAPT_KEEP) from the work directory, also after a failure.
    ( cd "$work_dir" && shopt -s nullglob
      for f in $SAPT_KEEP; do [[ -f $f ]] && { cp -p -- "$f" "$result_dir/" || exit 1; }; done; exit 0 ) \
        || qjob_msg 'WARNING: could not copy all result files to the results directory'
    cd "$result_dir" || return 1
    (( statuses[0] == 0 )) || return "${statuses[0]}"
    (( statuses[1] == 0 )) || return "${statuses[1]}"
    # The historical pipeline can exit zero after a failed Fortran subprocess.
    if [[ $SAPT_BACKEND == orca ]]; then
        grep -q 'SAPT-fastdf program' stdout.log && grep -q 'TOTAL TIME:' stdout.log \
            || { qjob_msg 'SAPT-fastdf completion marker missing'; return 1; }
    else
        grep -q 'Summary Table' stdout.log && grep -q 'Ending of SAPT script at:' stdout.log \
            || { qjob_msg 'SAPT summary/completion marker missing; inspect stdout.log and stderr.log'; return 1; }
    fi
    if grep -Eq 'ERROR!!!|Fortran runtime error|Program received signal|Segmentation fault|error while loading shared libraries' stdout.log stderr.log; then
        qjob_msg 'SAPT subprocess error detected; inspect stderr.log'; return 1
    fi
}
