#!/usr/bin/env bash
set -euo pipefail
unset BASH_ENV QJOB_PROFILE
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT
export QJOB_TEST_DIR=$test_dir QJOB_CONFIG_DIR=$test_dir/config QJOB_USER_CONFIG_DIR=$test_dir/user
mkdir -p "$test_dir"/{config,user,scratch,sapt/bin,work}
cat > "$test_dir/config/qjob.conf" <<CONF
partition=normal
storage=''
QJOB_STORAGE_GRES=false
QJOB_SCRATCH_ROOT='$test_dir/scratch'
clean_tmp=success
CONF
printf 'SAPT_ROOT=%q\n' "$test_dir/sapt" > "$test_dir/config/sapt.conf"
module() { :; }; export -f module
printf config > "$test_dir/sapt/bin/vars.cfg"
cat > "$test_dir/sapt/bin/SAPT" <<'MOCK'
#!/bin/bash
[[ -f ${1}P.data && -f ${1}A.intinp && -f ${1}A.scfinp && -f extra.basis ]] || exit 12
[[ $2 == scfcp && $3 == "$PWD" && $TMPDIR == "$PWD" && $OMP_NUM_THREADS == 2 && $OPENBLAS_NUM_THREADS == 1 ]] || exit 13
printf '%s\n' "$PWD" > "$QJOB_TEST_DIR/result-path"
printf result > amplitudes.data
printf out > "${1}.out"
printf hidden > .native-state
[[ $1 != failure ]] || exit 7
[[ $1 != incomplete ]] || exit 0
printf '\nSummary Table\nE_disp -0.001\nEnding of SAPT script at: now\n'
[[ $1 != subprocess ]] || echo 'Fortran runtime error: test failure' >&2
MOCK
chmod +x "$test_dir/sapt/bin/SAPT"
cd "$test_dir/work"
for name in good failure incomplete subprocess; do
    printf input > "${name}P.data"; printf integral > "${name}A.intinp"; printf scf > "${name}A.scfinp"
done
printf basis > extra.basis
"$root/bin/Sapt" --backend native --debug -c 2 goodP.data > job.sh
bash -n job.sh
grep -q '^#SBATCH --cpus-per-task=2$' job.sh
"$root/bin/Sapt" --backend native --local -c 2 -C extra.basis goodP.data > out.log 2> err.log
result=$(find . -maxdepth 1 -type d -name 'good-qjob-*' | head -1)
[[ -f $result/good.out && -f $result/goodP.data && ! -e $result/amplitudes.data && ! -e $result/.native-state ]]
[[ $(cat "$test_dir/result-path") == */good-work-* ]]
grep -q 'Summary Table' "$result/stdout.log"
[[ ! -d $(cat "$test_dir/result-path") ]]
for name in failure incomplete subprocess; do
    if "$root/bin/Sapt" --backend native --local -c 2 -C extra.basis "${name}P.data" > out.log 2> err.log; then exit 1; fi
    [[ -d $(cat "$test_dir/result-path") ]]
    result=$(find . -maxdepth 1 -type d -name "$name-qjob-*" | head -1)
    [[ -f $result/stdout.log && -f $result/stderr.log && ! -e $result/amplitudes.data ]]
    [[ -f $(cat "$test_dir/result-path")/amplitudes.data ]]
done
if "$root/bin/Sapt" --backend native --debug -n 2 goodP.data >/dev/null 2>&1; then exit 1; fi
if "$root/bin/Sapt" --backend native --debug --sapt-mode invalid goodP.data >/dev/null 2>&1; then exit 1; fi
if "$root/bin/Sapt" --backend native --debug extra.basis >/dev/null 2>&1; then exit 1; fi
echo 'PASS: SAPT staging, threads, copy-back, failed subprocesses and retained scratch'
