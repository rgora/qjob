# ORCA - one job per input file, run in TMPDIR
#   Orca [options] input.inp [input2.inp ...]

APP_SYNOPSIS="input.inp [input2.inp ...]"
APP_TASKS=mpi
cores=32 memory=200 storage=shm:400g time_limit=72
copy_back="%b.gbw *.hess *hess.root* %b.cis %b.*.nto %b.densities %b.densitiesinfo *.txt *spectrum* *.xyz"

ORCA_MODULE=ORCA                  # module load ORCA[/<version>]
ORCA_BINARY=""                    # explicit native binary; bypasses module loading
ORCA_MODULE_TEMPLATE=""           # optional full name, e.g. ORCA/%v-gompi-2023b-avx2
ORCA_PURGE_MODULES=false
ORCA_BIND_ALLOCATION=false         # restore the cgroup v2 allocation mask before mpirun
ORCA_MPI_BIND=none                # Open MPI binding for ORCA's own mpirun calls
                                  # (none|core|socket|...; empty = Open MPI default)
ORCA_COPY_EXT="gbw xyz hess oin mp2nat loc"   # copied from the input dir to TMPDIR
orca_pal=sync

APP_LONG="pal:"
APP_VARS="ORCA_MODULE ORCA_BINARY ORCA_MODULE_TEMPLATE ORCA_PURGE_MODULES ORCA_BIND_ALLOCATION ORCA_MPI_BIND ORCA_COPY_EXT orca_pal"
APP_FUNCS="orca_set_pal"

app_usage() {
cat >&2 <<EOF
ORCA
      --pal sync|keep      sync: in the job copy of the input set %pal nprocs to
                           nodes*cores (added if missing, PALn keywords removed) [$orca_pal]
  Files *.{${ORCA_COPY_EXT// /,}} from the input directory are copied to TMPDIR.
  ORCA_MPI_BIND sets the Open MPI binding of ORCA's internal mpirun calls [${ORCA_MPI_BIND:-MPI default}].
  Output: <input>-<jobid>.log in the input directory (stderr: <input>-<jobid>.err).
EOF
}

app_option() {
    case $1 in
        --pal) orca_pal=$2; APP_SHIFT=2 ;;
        *) return 1 ;;
    esac
}

app_setup() {
    [[ $orca_pal =~ ^(sync|keep)$ ]] || die "--pal must be sync or keep"
}

app_prepare() {
    [[ $input =~ ^[[:alnum:]_][[:alnum:]_.+-]*$ ]] \
        || die "ORCA requires an input filename using only letters, digits, _, ., + and - (no spaces): $input"
    local np=$((nodes*cores)) mc n
    mc=$(grep -iE '^[[:space:]]*%maxcore[[:space:]]+[0-9]+' "$input" | grep -oE '[0-9]+' | tail -1)
    if [ -z "$mc" ]; then
        warn "$input: no %maxcore (ORCA default per process will be used)"
    elif (( mc * np > memory * 1024 * nodes * 9 / 10 )); then
        warn "$input: %maxcore $mc x $np procs = $((mc*np)) MB > 90% of allocated memory"
    fi
    if [ "$orca_pal" = keep ]; then
        n=$(grep -ioE '^[[:space:]]*(%pal[[:space:]]+)?nprocs[[:space:]]+[0-9]+' "$input" | grep -oE '[0-9]+$' | head -1)
        [ -n "$n" ] && [ "$n" != "$np" ] && warn "$input: nprocs $n in input, but $np cores requested"
    fi
    return 0
}

orca_set_pal() {       # orca_set_pal FILE NPROCS  (edits the TMPDIR copy only)
    local f=$1 np=$2
    local tmp
    tmp=$(mktemp "$f.qjob.XXXXXX") || return 1
    awk -v np="$np" '
        {
            line=$0; lower=tolower(line)
            if (lower ~ /^[[:space:]]*(%pal[[:space:]]+)?nprocs[[:space:]]+[0-9]+/) {
                sub(/[0-9]+/, np, line); has_np=1
            }
            if (lower ~ /^[[:space:]]*%pal([[:space:]]|$)/) pal=NR
            if (lower ~ /^[[:space:]]*!/) {
                while (match(line, /(^|[[:space:]])[Pp][Aa][Ll][0-9]+([[:space:]]|$)/))
                    line=substr(line, 1, RSTART-1) " " substr(line, RSTART+RLENGTH)
            }
            lines[NR]=line
        }
        END {
            if (!has_np) {
                if (pal) sub(/%[Pp][Aa][Ll]/, "& nprocs " np, lines[pal])
                else print "%pal nprocs " np " end"
            }
            for (i=1; i<=NR; i++) print lines[i]
        }
    ' "$f" > "$tmp" && mv -- "$tmp" "$f"

}

app_run() {
    local orca_bin cur=$SLURM_SUBMIT_DIR ext f rc
    if [ -n "$ORCA_BINARY" ]; then
        orca_bin=$(command -v -- "$ORCA_BINARY") || { qjob_msg "ORCA binary not found: $ORCA_BINARY"; return 1; }
    else
        [ -n "$ORCA_MODULE" ] || { qjob_msg "set ORCA_BINARY to the full path of the native ORCA executable"; return 1; }
        [ "$ORCA_PURGE_MODULES" != true ] || module purge || return 1
        local orca_module="$ORCA_MODULE${version:+/$version}"
        [ -z "$ORCA_MODULE_TEMPLATE" ] || orca_module=${ORCA_MODULE_TEMPLATE//%v/$version}
        module load "$orca_module" || return 1
        orca_bin=$(command -v orca) || { qjob_msg "orca not found after module load"; return 1; }
    fi
    local -a launcher=()
    if [ "$ORCA_BIND_ALLOCATION" = true ] && (( ! run_local )); then
        local cgroup cpus
        cgroup=$(awk -F: '$1 == "0" {print $3}' /proc/self/cgroup)
        [ -n "$cgroup" ] && [ -r "/sys/fs/cgroup$cgroup/cpuset.cpus.effective" ] \
            || { qjob_msg "cannot read the job's cgroup v2 CPU allocation"; return 1; }
        cpus=$(cat "/sys/fs/cgroup$cgroup/cpuset.cpus.effective")
        [[ $cpus =~ ^[0-9,-]+$ ]] || return 1
        launcher=(taskset -c "$cpus")
        qjob_msg "   ORCA allocation CPUs: $cpus"
    fi
    # ORCA calls mpirun itself, once per module run. Open MPI binds the ranks of
    # every call to cores 0,1,..., so concurrent calls (parallel NEB images, one
    # "mpirun -np 2" per image) all land on the same few cores.
    if [ -n "$ORCA_MPI_BIND" ]; then
        export OMPI_MCA_hwloc_base_binding_policy=$ORCA_MPI_BIND
        qjob_msg "   Open MPI binding: $ORCA_MPI_BIND"
    fi

    cp -- "$cur/$input" "$TMPDIR/" || return 1
    ( cd "$cur" && shopt -s nullglob
      for ext in $ORCA_COPY_EXT; do for f in *."$ext"; do cp -- "$f" "$TMPDIR/" || exit 1; done; done ) || return 1
    cd "$TMPDIR" || return 1
    [ "$orca_pal" = sync ] && orca_set_pal "$input" $((nodes*cores))

    # full log in TMPDIR (no quota) and the usual log in the submit dir;
    # if /home or /lustre hits its quota, tee keeps writing the TMPDIR copy.
    # stderr goes straight to a file (a pipe to sed hung NEB jobs).
    local log=$cur/$base-$QJOB_ID.log logtmp=$TMPDIR/$base-$QJOB_ID.log err=$TMPDIR/$base-$QJOB_ID.err
    qjob_msg "-- running $orca_bin $input"
    if tee --help 2>&1 | grep -q -- --output-error; then
        "${launcher[@]}" "$orca_bin" "$input" < /dev/null 2> "$err" | tee --output-error=warn "$logtmp" > "$log"
        rc=${PIPESTATUS[0]}
    else
        # BSD tee cannot guarantee the scratch copy after a destination error.
        # Keep the authoritative log in scratch, then copy it after the run.
        qjob_msg "   live ORCA log: $logtmp"
        "${launcher[@]}" "$orca_bin" "$input" < /dev/null > "$logtmp" 2> "$err"
        rc=$?
    fi
    if ! grep -q 'ORCA TERMINATED NORMALLY' "$logtmp" \
        || grep -qE '^[[:space:]]*ORCA finished by error termination' "$logtmp"; then
        qjob_msg "ERROR: ORCA did not terminate normally; retaining scratch"
        rc=1
    fi

    if ! cmp -s "$logtmp" "$log" && ! cp -- "$logtmp" "$log"; then
        qjob_msg "WARNING: could not copy the full log to $log; it stays in TMPDIR"
        rc=1
    fi
    if [ -s "$err" ]; then sed 's/^/    /' "$err" >&2; cp -- "$err" "$cur/" || rc=1; fi
    qjob_msg "-- orca exit status $rc"
    ls -ltrh >&2
    return "$rc"
}
