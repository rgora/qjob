# ORCA

[English](README-ORCA.md) | [Polski](README-ORCA.pl.md)

```bash
Orca -c 8 -m 32 -t 24 calculation.inp
Orca -p lem-cpu-short -c 16 -m 64 -s local:100g calculation.inp
Orca -v 6.0.1 --debug calculation.inp
```

`-c` sets MPI processes per node; `-m` reserves total node memory in GiB.
By default `--pal sync` sets `%pal nprocs` to `nodes × cores` in the scratch copy
and removes `PALn` keywords. `--pal keep` retains the input setting and warns
about a mismatch. The original input remains unchanged.

`%maxcore` stays as supplied in the input, in MB per process. qjob warns when
`%maxcore × processes` exceeds 90% of the reservation. Leave additional space
for allocations outside `%maxcore`; see the [WCSS resource guide](README-WCSS.md).
Input names may contain letters, digits, `_`, `.`, `+` and `-`, but no spaces.

## Modules and files

The WCSS profile pins `ORCA/6.1.1-gompi-2023b-avx2` and purges inherited modules
before loading it. `-v 6.0.1` maps to `ORCA/6.0.1-gompi-2023b-avx2`.
Managed Solvay installations select modules in `/etc/qjob/orca.conf`;
user overrides belong in `~/.config/qjob/orca.conf`.

ORCA starts once using the full executable path and launches its own MPI
subprograms. `ORCA_MPI_BIND=none` disables Open MPI process binding, allowing
concurrent NEB images to use the allocation. A site may configure another
binding policy. The Solvay configuration also restores the job's cgroup v2
CPU allocation before starting ORCA.

Input-side `.gbw`, `.xyz`, `.hess`, `.oin`, `.mp2nat` and `.loc` files are staged
automatically; use `-C` for others. Results include `<base>-<jobid>.log`,
`.err` and selected wavefunction, geometry, Hessian and spectrum files.
`-B '*'` requests all scratch files and can require substantial disk space.
Success requires exit status zero and `ORCA TERMINATED NORMALLY` without an
error-termination marker. Scratch cleanup follows the site/user policy;
`--clean-tmp false` requests retention, subject to WCSS allocation cleanup.

## macOS and local execution

Install commands from `main` using `site/install-commands.sh --profile local`.
The ORCA adapter supports the system Bash 3.2 and macOS utilities.
Set a native executable in `~/.config/qjob/orca.conf`:

```bash
ORCA_BINARY=/absolute/path/to/orca
```

This bypasses module loading. Compatible MPI and libraries must already be
available. Alternatively, configure `ORCA_MODULE`, `version`,
`QJOB_MODULE_INIT` and `QJOB_MODULEPATH` for an installed module system.

```bash
QJOB_PROFILE=local Orca --background -c 2 -m 4 water.inp
```

Background execution prints a PID and job-log path. A neighbouring `.exit-code`
file is written when calculation and copy-back finish; zero indicates success.
Without `--background`, local execution runs in the foreground. Locally `-m`
checks the input memory request, but neither `-m` nor `-t` imposes an OS limit.
