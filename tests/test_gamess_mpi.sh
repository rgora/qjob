#!/usr/bin/env bash
set -euo pipefail
unset BASH_ENV QJOB_PROFILE GAMESS_DDI GAMESS_MPI_LAUNCHER
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT
export QJOB_TEST_DIR=$test_dir QJOB_CONFIG_DIR=$test_dir/config QJOB_USER_CONFIG_DIR=$test_dir/user GAMESS_ROOT=$test_dir/gamess
mkdir -p "$test_dir"/{config,user,scratch,work,gamess/tools/eds,gamess/auxdata,mock-bin}
cat > "$QJOB_CONFIG_DIR/qjob.conf" <<CONF
partition=normal
storage=''
QJOB_STORAGE_GRES=false
QJOB_MAX_NODES=1
QJOB_MAX_CORES=8
QJOB_SCRATCH_ROOT='$test_dir/scratch'
clean_tmp=success
CONF
printf 'setenv GMS_DDI_COMM mpi\n' > "$GAMESS_ROOT/install.info"
printf 'export INPUT=$SCR/$JOB.F05 PUNCH=$USERSCR/$JOB.dat\n' > "$GAMESS_ROOT/gms-files.bash"
printf integral-data > "$GAMESS_ROOT/auxdata/ericfmt.dat"
printf '#!/bin/bash\nexit 0\n' > "$GAMESS_ROOT/gamess.eds.x"
cp "$GAMESS_ROOT/gamess.eds.x" "$GAMESS_ROOT/gamess.eds-mpi.x"
printf '#!/bin/bash\nexit 0\n' > "$GAMESS_ROOT/ddikick.x"
chmod +x "$GAMESS_ROOT/gamess.eds.x" "$GAMESS_ROOT/gamess.eds-mpi.x" "$GAMESS_ROOT/ddikick.x"
cat > "$test_dir/mock-bin/srun" <<'MOCK'
#!/bin/bash
printf '%s\n' "$@" > "$QJOB_TEST_DIR/mpi-args"
printf '%s\n' "$SCR" > "$QJOB_TEST_DIR/scratch-path"
[[ $OMP_NUM_THREADS == 1 && $OPENBLAS_NUM_THREADS == 1 && $EDSDAF == "$SCR/$JOB.F45" ]] || exit 8
[[ -s $INPUT ]] || exit 9
printf punch > "$PUNCH"
if grep -q incomplete "$INPUT"; then exit 0; fi
echo ' EXECUTION OF GAMESS TERMINATED NORMALLY'
if grep -q failure "$INPUT"; then exit 7; fi
MOCK
cp "$test_dir/mock-bin/srun" "$test_dir/mock-bin/mpirun"
chmod +x "$test_dir/mock-bin/srun" "$test_dir/mock-bin/mpirun"
export PATH="$test_dir/mock-bin:$PATH"
if [[ -n ${GAMESS_TEST_TOOLS:-} ]]; then
 cp "$GAMESS_TEST_TOOLS/eds_checkpoint.py" "$GAMESS_TEST_TOOLS/eds_results.py" "$GAMESS_ROOT/tools/eds/"
else
 cat > "$GAMESS_ROOT/tools/eds/eds_checkpoint.py" <<'PYMOCK'
import json,subprocess,sys
from pathlib import Path
a=sys.argv; assert a[a.index('--launcher-kind')+1]=='mpi'
rc=subprocess.call(a[a.index('--')+1:])
Path(a[a.index('--metadata')+1]).write_text(json.dumps({'launcher_kind':'mpi','launcher_exit':rc,'status':'launcher_finished' if rc==0 else 'failed'}))
sys.exit(rc)
PYMOCK
 cat > "$GAMESS_ROOT/tools/eds/eds_results.py" <<'PYMOCK'
import json,sys
from pathlib import Path
a=sys.argv; log=Path(a[1]);meta=json.loads((log.parent/'run.json').read_text())
ok='EXECUTION OF GAMESS TERMINATED NORMALLY' in log.read_text() and meta['launcher_exit']==0
Path(a[a.index('-o')+1]).write_text(json.dumps({'status':'complete' if ok else 'incomplete'}))
sys.exit(0 if ok or '--require-complete' not in a else 1)
PYMOCK
fi
cd "$test_dir/work"
printf ' $SYSTEM MWORDS=10 MEMDDI=10 $END\n' > water.inp
original=$(cksum water.inp)
"$root/bin/Gamess" --debug --ddi auto -v eds-mpi -c 4 -m 2 water.inp > job.sh
bash -n job.sh
grep -q '^#SBATCH --ntasks-per-node=8$' job.sh
! grep -q '^#SBATCH --cpus-per-task=4$' job.sh
if "$root/bin/Gamess" --debug --ddi mpi -v eds-mpi -c 5 -m 2 water.inp > limit.out 2>limit.err; then echo 'Expected 2N CPU limit rejection'; exit 1; fi
grep -q 'site limit' limit.err
# One installation contains both executables. MPI metadata must not change the default.
"$root/bin/Gamess" --debug -c 2 -m 2 water.inp > default.sh
grep -q '^#SBATCH --cpus-per-task=2$' default.sh
grep -q 'declare -- GAMESS_DDI="sockets"' default.sh
grep -q 'declare -- version="eds"' default.sh
"$root/bin/Gamess" --debug --ddi mpi -v eds-mpi -c 2 -m 2 water.inp > named-mpi.sh
grep -q 'declare -- version="eds-mpi"' named-mpi.sh
grep -q '^#SBATCH --ntasks-per-node=4$' named-mpi.sh
# A synthetic allocation exercises the MPI branch without running real MPI.
export SLURM_JOB_ID=qjob-test
"$root/bin/Gamess" --local --ddi mpi -v eds-mpi -c 2 -m 2 water.inp >run.out 2>run.err
[[ $(cksum water.inp) == "$original" ]]
grep -qx -- '--ntasks=4' "$QJOB_TEST_DIR/mpi-args"
grep -qx -- '--mpi=pmix' "$QJOB_TEST_DIR/mpi-args"
printf ' $SYSTEM MWORDS=10 $END\n' > 'dna+Na.inp'
"$root/bin/Gamess" --local --ddi mpi -v eds-mpi -c 2 -m 2 'dna+Na.inp' >plus.out 2>plus.err
[[ -n $(find . -maxdepth 1 -type d -name 'dna+Na-qjob-*') ]]
result=$(find . -maxdepth 1 -type d -name 'water-qjob-*' | head -1)
[[ $(cat "$result/water.dat") == punch && -s $result/results.json ]]
[[ ! -d $(dirname "$(cat "$QJOB_TEST_DIR/scratch-path")") ]]
for kind in incomplete failure; do
 printf '%s\n' "$kind" > "$kind.inp"
 if "$root/bin/Gamess" --local --ddi mpi -v eds-mpi -c 2 -m 2 "$kind.inp" > "$kind.out" 2> "$kind.err"; then echo "Expected MPI failure: $kind"; exit 1; fi
 [[ -d $(cat "$QJOB_TEST_DIR/scratch-path") ]]
done
# Native MPI launchers use the same 2N allocation and completion checks.
GAMESS_MPI_LAUNCHER=mpirun "$root/bin/Gamess" --local --ddi mpi -v eds-mpi -c 2 -m 2 water.inp >native.out 2>native.err
grep -qx -- '-np' "$QJOB_TEST_DIR/mpi-args"
grep -qx -- '4' "$QJOB_TEST_DIR/mpi-args"
grep -qx -- "$GAMESS_ROOT/gamess.eds-mpi.x" "$QJOB_TEST_DIR/mpi-args"
if GAMESS_MPI_LAUNCHER=invalid "$root/bin/Gamess" --debug --ddi mpi -c 2 -m 2 water.inp >/dev/null 2>&1; then echo 'Expected invalid MPI launcher rejection'; exit 1; fi
unset SLURM_JOB_ID
if "$root/bin/Gamess" --local --ddi mpi -v eds-mpi -c 2 -m 2 water.inp >no-allocation.out 2>&1; then echo 'Expected missing-allocation rejection'; exit 1; fi
printf 'setenv GMS_DDI_COMM mixed\n' > "$GAMESS_ROOT/install.info"
if "$root/bin/Gamess" --debug --ddi auto -c 2 -m 2 water.inp >/dev/null 2>&1; then echo 'Expected unsupported-backend rejection'; exit 1; fi
"$root/bin/Gamess" --debug --ddi mpi --gamess-root "$GAMESS_ROOT" -c 2 -m 2 water.inp > explicit.sh
grep -q '^#SBATCH --ntasks-per-node=4$' explicit.sh
echo 'PASS: default sockets, coinstalled MPI executable, MPI detection, 2N allocation/limits, launcher arguments, results, errors and retained scratch'
