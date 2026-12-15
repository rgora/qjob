#!/usr/bin/env bash
set -euo pipefail
unset BASH_ENV QJOB_PROFILE
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT
export QJOB_TEST_DIR=$test_dir QJOB_CONFIG_DIR=$test_dir/config QJOB_USER_CONFIG_DIR=$test_dir/user
mkdir -p "$test_dir"/{config,user,scratch,fastdf/bin,work}
cat > "$test_dir/config/qjob.conf" <<CONF
partition=normal
storage=''
QJOB_STORAGE_GRES=false
QJOB_SCRATCH_ROOT='$test_dir/scratch'
clean_tmp=success
CONF
cat > "$test_dir/config/sapt.conf" <<CONF
SAPT_ROOT='$test_dir/no-native-installation'
SAPT_ORCA_ROOT='$test_dir/fastdf'
SAPT_ORCA_MODULES='ORCA/test'
CONF
module() { printf '%s\n' "$*" > "$QJOB_TEST_DIR/module.loaded"; }; export -f module
cat > "$test_dir/fastdf/bin/sapt-fastdf" <<'MOCK'
#!/bin/bash
[[ $# == 1 && -f $1.sapt && -f aux.gbs ]] || exit 12
[[ $TMPDIR == "$PWD" && $OMP_THREAD_LIMIT == 2 && $OPENBLAS_NUM_THREADS == 1 ]] || exit 13
printf '%s\n' "$PWD" > "$QJOB_TEST_DIR/result-path"
printf binary > intermediates.data
printf orca > "${1}_hf_MA.out"
[[ $1 != failed ]] || exit 7
[[ $1 != incomplete ]] || exit 0
printf '\nSAPT-fastdf program.\nTOTAL TIME: 1 second\n'
[[ $1 != subprocess ]] || echo 'ERROR!!! external program failed'
MOCK
chmod +x "$test_dir/fastdf/bin/sapt-fastdf"
cd "$test_dir/work"
for name in good failed incomplete subprocess; do printf 'options {\n nprocs 2\n orca_nprocs 1\n}\n' > "$name.sapt"; done
printf basis > aux.gbs
"$root/bin/Sapt" --debug --backend orca -c 2 good.sapt > job.sh
bash -n job.sh
grep -q '^#SBATCH --cpus-per-task=2$' job.sh
"$root/bin/Sapt" --local -c 2 -C aux.gbs good.sapt > out.log 2>err.log
result=$(find . -maxdepth 1 -type d -name 'good-qjob-*' | head -1)
[[ -f $result/good.sapt && -f $result/good_hf_MA.out && -f $result/stdout.log && ! -e $result/intermediates.data ]]
[[ $(cat "$test_dir/result-path") == */good-work-* ]]
grep -q 'load ORCA/test' "$test_dir/module.loaded"
[[ ! -d $(cat "$test_dir/result-path") ]]
grep -q "SAPT backend: orca" err.log
for name in failed incomplete subprocess; do
 if "$root/bin/Sapt" --local --backend orca -c 2 -C aux.gbs "$name.sapt" > out.log 2>err.log; then exit 1; fi
 [[ -f $(cat "$test_dir/result-path")/intermediates.data ]]
 result=$(find . -maxdepth 1 -type d -name "$name-qjob-*" | head -1)
 [[ -f $result/stdout.log && ! -e $result/intermediates.data ]]
done
for args in 'goodP.data' '--backend bad good.sapt' '--backend orca --sapt-mode scfcp good.sapt' '--backend orca goodP.data' '--backend native good.sapt'; do
 if "$root/bin/Sapt" --debug $args > /dev/null 2>&1; then exit 1; fi
done
printf 'options {\n nprocs 4\n}\n' > many.sapt
if "$root/bin/Sapt" --debug --backend orca -c 2 many.sapt >/dev/null 2>&1; then exit 1; fi
printf 'options {\n nprocs 2\n orca_nprocs 4\n}\n' > many.sapt
if "$root/bin/Sapt" --debug --backend orca -c 2 many.sapt >/dev/null 2>&1; then exit 1; fi
"$root/bin/Sapt" --debug --backend orca --sapt-root "$test_dir/fastdf" -c 2 good.sapt > override.sh
grep -q "$test_dir/fastdf" override.sh
echo 'PASS: default/explicit ORCA backend, input, modules, resource validation, failure and copy-back'
