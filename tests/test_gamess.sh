#!/usr/bin/env bash
set -euo pipefail
unset BASH_ENV QJOB_PROFILE
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT
runtime_tools=${GAMESS_TEST_TOOLS:-}
export QJOB_TEST_DIR=$test_dir QJOB_CONFIG_DIR=$test_dir/config QJOB_USER_CONFIG_DIR=$test_dir/user GAMESS_ROOT=$test_dir/gamess
mkdir -p "$test_dir"/{config,user,scratch,work,gamess}
cat > "$QJOB_CONFIG_DIR/qjob.conf" <<CONF
QJOB_SITE=test
partition=normal
storage=''
QJOB_STORAGE_GRES=false
QJOB_MAX_NODES=2
QJOB_SCRATCH_ROOT='$test_dir/scratch'
clean_tmp=success
CONF
cat > "$GAMESS_ROOT/gms-files.bash" <<'MOCK'
export INPUT=$SCR/$JOB.F05 PUNCH=$USERSCR/$JOB.dat
MOCK
cat > "$GAMESS_ROOT/ddikick.x" <<'MOCK'
#!/bin/bash
printf '%s\n' "$@" > "$QJOB_TEST_DIR/args"
printf '%s\n' "$SCR" > "$QJOB_TEST_DIR/scratch-path"
[[ $OMP_NUM_THREADS == 1 && $OPENBLAS_NUM_THREADS == 1 && $EDSDAF == "$SCR/$JOB.F45" ]] || exit 8
[[ -s $INPUT ]] || exit 9
printf punch > "$PUNCH"
if grep -q auxiliary "$INPUT"; then
 [[ -f "$USERSCR/geometry.xyz" && -f "$SCR/$JOB.F10" && -s $EXTBAS ]] || exit 10
fi
if grep -q failure "$INPUT"; then echo failed >&2; exit 7; fi
if grep -q false-success "$INPUT"; then echo 'ddikick.x: Execution terminated due to error'; exit 0; fi
echo ' EXECUTION OF GAMESS TERMINATED NORMALLY'
echo 'ddikick.x: exited gracefully.'
MOCK
printf '#!/bin/bash\nexit 0\n' > "$GAMESS_ROOT/gamess.eds.x"
chmod +x "$GAMESS_ROOT/"*.x
mkdir -p "$GAMESS_ROOT/tools/eds" "$GAMESS_ROOT/auxdata"
printf integral-data > "$GAMESS_ROOT/auxdata/ericfmt.dat"
if [[ -n $runtime_tools ]]; then
    cp "$runtime_tools/eds_checkpoint.py" "$runtime_tools/eds_results.py" "$GAMESS_ROOT/tools/eds/"
else
    # Exercise the adapter without requiring GAMESS or downloading its tools.
    # Set GAMESS_TEST_TOOLS for integration with the real EDS runtime helpers.
    cat > "$GAMESS_ROOT/tools/eds/eds_checkpoint.py" <<'PYMOCK'
import json, subprocess, sys
from pathlib import Path
args = sys.argv[1:]
command = args[args.index('--') + 1:]
Path(args[args.index('--metadata') + 1]).write_text(json.dumps({'mock': True}))
sys.exit(subprocess.call(command))
PYMOCK
    cat > "$GAMESS_ROOT/tools/eds/eds_results.py" <<'PYMOCK'
import json, sys
from pathlib import Path
Path(sys.argv[sys.argv.index('-o') + 1]).write_text(json.dumps({'mock': True}))
PYMOCK
fi
cd "$test_dir/work"
printf ' $SYSTEM MWORDS=10 MEMDDI=10 $END\n' > water.inp
original=$(cksum water.inp)
"$root/bin/Gamess" --debug -c 2 -m 2 water.inp > job.sh
bash -n job.sh
grep -q '^#SBATCH --cpus-per-task=2$' job.sh
grep -q '^#SBATCH --ntasks-per-node=1$' job.sh
"$root/bin/Gamess" --local -c 2 -m 2 water.inp >run.out 2>run.err
[[ $(cksum water.inp) == "$original" ]]
[[ ! -d $(dirname "$(cat "$QJOB_TEST_DIR/scratch-path")") ]]
result=$(find . -maxdepth 1 -type d -name 'water-qjob-*' | head -1)
[[ $(cat "$result/water.dat") == punch && -s $result/water.log && -s $result/run.json && -s $result/results.json ]]
grep -qx 2 "$QJOB_TEST_DIR/args"
# Job output on a full filesystem (e.g. quota on slurm-*.out): the log in scratch stays
# complete, a warning is printed and the GAMESS status decides the job status (as in orca.sh).
printf ' $SYSTEM MWORDS=10 MEMDDI=10 $END\n' > full.inp
"$root/bin/Gamess" --local -c 2 -m 2 full.inp >/dev/full 2>full.err
result=$(find . -maxdepth 1 -type d -name 'full-qjob-*' | head -1)
grep -q 'TERMINATED NORMALLY' "$result/full.log"
grep -q 'could not echo the whole GAMESS log' full.err
printf auxiliary > aux.inp
printf coords > geometry.xyz
printf restart > aux.F10
printf basis > basis.lib
"$root/bin/Gamess" --local -c 1 -m 2 --extbas basis.lib -C 'geometry.xyz aux.F10' aux.inp >aux.out 2>aux.err
for kind in failure false-success; do
 printf '%s\n' "$kind" > "$kind.inp"
 if "$root/bin/Gamess" --local -c 1 -m 2 "$kind.inp" > "$kind.out" 2> "$kind.err"; then echo "Expected failure: $kind"; exit 1; fi
 [[ -d $(cat "$QJOB_TEST_DIR/scratch-path") ]]
 result=$(find . -maxdepth 1 -type d -name "$kind-qjob-*" | head -1)
 [[ -s $result/$kind.dat && -s $result/$kind.log || -s $result/stderr.log ]]
done
if "$root/bin/Gamess" --debug -n 2 water.inp >/dev/null 2>&1; then echo 'Expected multi-node rejection'; exit 1; fi
printf ' $SYSTEM MWORDS=1000 MEMDDI=1000 $END\n' > large.inp
if "$root/bin/Gamess" --debug -c 4 -m 2 large.inp >large.out 2>large.err; then echo 'Expected memory rejection'; exit 1; fi
grep -q 'exceeds 80%' large.err
echo 'PASS: GAMESS allocation, memory, staging, unchanged inputs, results, DDI failures and retained scratch'
