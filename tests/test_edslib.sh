#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export QJOB_CONFIG_DIR=$tmp/config QJOB_USER_CONFIG_DIR=$tmp/user
unset QJOB_PROFILE
mkdir -p "$tmp/config" "$tmp/user"
printf "storage=''\nQJOB_STORAGE_GRES=false\npartition=test\n" > "$tmp/config/qjob.conf"
printf '# environment\n' > "$tmp/env.sh"
printf 'import psi4, edslib\n' > "$tmp/water.py"
cd "$tmp"
"$root/bin/Edslib" --env "$tmp/env.sh" --debug -c 3 -m 8 water.py > job.sh
bash -n job.sh
grep -q '^#SBATCH --cpus-per-task=3$' job.sh
grep -q 'edslib-run' job.sh
grep -q 'version="1.1.0"' job.sh
if "$root/bin/Edslib" --env "$tmp/env.sh" --mem-frac 0 --debug water.py > /dev/null 2>&1; then exit 1; fi
mkdir "$tmp/no-config"
QJOB_PROFILE=wcss QJOB_CONFIG_DIR=$tmp/no-config "$root/bin/Edslib" --env "$tmp/env.sh" --debug water.py > wcss.sh
if grep -q '^#SBATCH -p ' wcss.sh; then
    echo 'FAIL: WCSS must leave partition selection to Slurm' >&2
    exit 1
fi
echo 'PASS edslib resources, version, environment, memory validation, WCSS partition selection'
