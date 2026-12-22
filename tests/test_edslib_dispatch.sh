#!/usr/bin/env bash
# Check runner selection without requiring a local Psi4 installation.
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
runner=${EDSLIB_RUNNER:-$root/libexec/edslib-run}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/bin" "$tmp/scratch"
cat > "$tmp/bin/python" <<'PYTHON'
#!/usr/bin/env bash
[ "${1:-}" = -c ] && exit 0
printf 'python %s\n' "$*" >> "$EDSLIB_TRACE"
cat >/dev/null
PYTHON
cat > "$tmp/bin/psi4" <<'PSI4'
#!/usr/bin/env bash
if [ "${1:-}" = --version ]; then echo 1.11; exit 0; fi
printf 'psi4 %s\n' "$*" >> "$EDSLIB_TRACE"
PSI4
chmod +x "$tmp/bin/python" "$tmp/bin/psi4"
printf '# test environment\n' > "$tmp/env.sh"
export PATH="$tmp/bin:$PATH" EDSLIB_ENV="$tmp/env.sh"
export TMPDIR="$tmp/scratch" EDSLIB_TRACE="$tmp/trace"
unset EDSLIB_HONOR_INPUT

check_mode() {
    local input=$1 mode=$2
    : > "$EDSLIB_TRACE"
    bash "$runner" "$input" 2 2147483648 > "$tmp/run.log" 2>&1
    case $mode in
        python) grep -Fxq "python - $input" "$EDSLIB_TRACE" ;;
        cli) grep -Fxq "python - $input 2 2147483648" "$EDSLIB_TRACE" ;;
        psithon) grep -q '^psi4 -n 2 ' "$EDSLIB_TRACE" ;;
    esac
}

# These are Python variable assignments, not Psithon declarations.
cat > "$tmp/input.py" <<'INPUT'
import psi4
import edslib
molecule = edslib.read_geometry("ho2_water.psi4mol")
basis = "aug-cc-pvdz"
memory = "4 GB"
set = {"basis": basis}
INPUT
check_mode "$tmp/input.py" python
printf '0 1\nHe 0 0 0\n--\n0 1\nHe 0 0 3\n' > "$tmp/input.psi4mol"
check_mode "$tmp/input.psi4mol" cli

# Legacy Psithon with a .py suffix still uses the Psi4 driver.
for declaration in 'molecule {' 'molecule dimer {' 'set {' 'set scf {' 'basis {' 'memory 4 GB' 'set basis aug-cc-pvdz'; do
    printf '%s\n' "$declaration" > "$tmp/legacy.py"
    check_mode "$tmp/legacy.py" psithon
done
printf 'molecule {\n' > "$tmp/input.in"
check_mode "$tmp/input.in" psithon
echo 'PASS edslib Python/geometry dispatch and legacy Psithon inputs'
