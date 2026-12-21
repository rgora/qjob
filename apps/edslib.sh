APP_SYNOPSIS="input.py|input.in|dimer.psi4mol [input2 ...]"
APP_TASKS=threads
cores=8 memory=32 time_limit=24 storage=shm:40g version=1.1.0

EDSLIB_ENV_PATTERN='/opt/edslib/v%v/env.sh'     # %v = edslib version
EDSLIB_ENV_SHARED=$HOME/PD/opt/edslib/v%v/env.sh  # fallback: shared installation
eds_env="" eds_args="" eds_memfrac=90

APP_LONG="env:,args:,mem-frac:"
APP_VARS="QJOB_ROOT eds_env eds_args eds_memfrac"

app_usage() {
cat >&2 <<EOF
edslib on Psi4            (runs in the input directory, PSI_SCRATCH=TMPDIR)
  -v, --version VER        environment ${EDSLIB_ENV_PATTERN//%v/<VER>}
                           e.g. 1.1.0   [$version]
      --env FILE           environment file to source instead of -v
      --args "ARGS"        arguments for a *.py script; %c = cores,
                           %M = Psi4 memory in GB, e.g. --args "--threads %c --memory %Mgb"
      --mem-frac P         Psi4 memory = P% of --memory                    [$eds_memfrac]
  Threads = cores (OpenMP + threaded BLAS), memory locked to the allocation.
  Output: <input>-<jobid>.log (stdout of the run); Psithon also writes <input>.out
EOF
}

app_option() {
    case $1 in
        --env)      eds_env=$2;     APP_SHIFT=2 ;;
        --args)     eds_args=$2;    APP_SHIFT=2 ;;
        --mem-frac) eds_memfrac=$2; APP_SHIFT=2 ;;
        *) return 1 ;;
    esac
}

app_setup() {
    [[ $eds_memfrac =~ ^[0-9]+$ ]] && (( eds_memfrac >= 1 && eds_memfrac <= 100 )) || die "--mem-frac must be 1-100"
    if [ -z "$eds_env" ]; then
        eds_env=${EDSLIB_ENV_PATTERN//%v/$version}
        eds_env=${eds_env/'$HOME'/$HOME}
        [ -f "$eds_env" ] || eds_env=${EDSLIB_ENV_SHARED//%v/$version}
    fi
    [ -f "$eds_env" ] || [ -n "${QJOB_NO_ENV_CHECK:-}" ] || die "environment file not found: $eds_env"
    eds_args=${eds_args//%c/$cores}
    eds_args=${eds_args//%M/$((memory * eds_memfrac / 100))}
}

app_prepare() {
    [ -f ~/.psi4rc ] && warn "found ~/.psi4rc - it may affect the calculations"
    if [ -n "$eds_args" ] && [[ $input != *.py && $input != *.psi4mol ]]; then
        warn "$input: --args is used for *.py scripts and *.psi4mol geometry files"
    fi
    return 0
}

app_run() {
    export EDSLIB_ENV=$eds_env
    local mem=$((memory * 1024 * 1024 * 1024 / 100 * eds_memfrac))
    local log=$SLURM_SUBMIT_DIR/$base-$QJOB_ID.log rc
    cd "$SLURM_SUBMIT_DIR" || return 1
    qjob_msg "-- environment $eds_env"
    qjob_msg "-- running $input $eds_args   (threads $cores, memory $((mem / 1048576)) MiB)"
    EDSLIB_SCRIPT_ARGS=$eds_args "$QJOB_ROOT/libexec/edslib-run" "$input" "$cores" "$mem" > "$log"
    rc=$?
    qjob_msg "-- exit status $rc (stdout in $(basename "$log"))"
    return $rc
}
