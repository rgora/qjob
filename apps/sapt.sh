# Delaware SAPT2020: one node, isolated native-file calculation.
APP_SYNOPSIS='nameP.data [name2P.data ...]'
APP_TASKS=threads
cores=1 memory=8 time_limit=24
copy_back='%b-qjob-*'
SAPT_ROOT=${SAPT_ROOT:-/opt/sapt/SAPT2020.3}
SAPT_MODULES=${SAPT_MODULES:-}
SAPT_MODE=scfcp
APP_LONG='sapt-root:,sapt-mode:'
APP_VARS='SAPT_ROOT SAPT_MODULES SAPT_MODE'
app_option() {
    case $1 in
        --sapt-root) SAPT_ROOT=$2; APP_SHIFT=2 ;;
        --sapt-mode) SAPT_MODE=$2; APP_SHIFT=2 ;;
        *) return 1 ;;
    esac
}
app_usage() {
    echo '  Delaware SAPT2020. -c sets OpenMP threads; BLAS uses one thread.' >&2
    echo '  --sapt-root DIR     installation containing bin/SAPT and bin/vars.cfg.' >&2
    echo '  --sapt-mode MODE    scfcp (default), nocp, or noscfcp.' >&2
    echo '  Submit nameP.data; matching .intinp/.scfinp/.inp/.dal/.mol files are staged.' >&2
    echo '  Use -C for extra basis/data files. Native memory settings are unchanged.' >&2
    echo '  Results: <name>-qjob-<host>-<id>/; failures retain complete scratch.' >&2
    echo '  This wrapper runs the native SAPT pipeline; choose CHF/DFT controls in its inputs.' >&2
}
app_setup() {
    (( nodes == 1 )) || die 'SAPT supports one node per calculation through this wrapper'
    case $SAPT_MODE in scfcp|nocp|noscfcp) : ;; *) die 'invalid --sapt-mode' ;; esac
    [[ -z $version ]] || die 'select the installation with --sapt-root, not -v'
}
app_prepare() {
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
    local result_dir=$TMPDIR/$result_name f
    local -a modules=() statuses=()
    if [[ -n $SAPT_MODULES ]]; then
        read -r -a modules <<< "$SAPT_MODULES"
        module load "${modules[@]}" || return 1
    fi
    [[ -x $SAPT_ROOT/bin/SAPT && -r $SAPT_ROOT/bin/vars.cfg ]] || { qjob_msg 'SAPT installation or vars.cfg missing'; return 1; }
    mkdir -m 700 -- "$result_dir" || return 1
    ( shopt -s dotglob nullglob
      for f in "$TMPDIR"/*; do
          [[ $f == "$result_dir" ]] || cp -r -- "$f" "$result_dir/" || exit 1
      done ) || return 1
    cp -- "$SLURM_SUBMIT_DIR/$input" "$result_dir/$input" || return 1
    cd "$result_dir" || return 1
    export OMP_NUM_THREADS=$cores OMP_THREAD_LIMIT=$cores OMP_MAX_ACTIVE_LEVELS=1
    export OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 BLIS_NUM_THREADS=1
    export OMP_STACKSIZE=256M
    ulimit -s unlimited 2>/dev/null
    # The native scripts also use TMPDIR; keep their transient files inside results.
    qjob_msg "-- SAPT root: $SAPT_ROOT; mode: $SAPT_MODE; threads: $cores"
    TMPDIR=$result_dir "$SAPT_ROOT/bin/SAPT" "$base" "$SAPT_MODE" "$result_dir" < /dev/null 2>stderr.log | tee stdout.log
    statuses=("${PIPESTATUS[@]}")
    (( statuses[0] == 0 )) || return "${statuses[0]}"
    (( statuses[1] == 0 )) || return "${statuses[1]}"
    # The historical pipeline can exit zero after a failed Fortran subprocess.
    grep -q 'Summary Table' stdout.log && grep -q 'Ending of SAPT script at:' stdout.log \
        || { qjob_msg 'SAPT summary/completion marker missing; inspect stdout.log and stderr.log'; return 1; }
    if grep -Eq 'Fortran runtime error|Program received signal|Segmentation fault|error while loading shared libraries' stderr.log; then
        qjob_msg 'SAPT subprocess error detected; inspect stderr.log'; return 1
    fi
}
