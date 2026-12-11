# GAMESS US / EDS

[English](README-GAMESS.md) | [Polski](README-GAMESS.pl.md)

`Gamess` runs GAMESS US with the EDS runtime tools on one node, using either
sockets/DDI or MPI/DDI. The default executable is `gamess.eds.x`.
The installation must also provide `gms-files.bash`, `auxdata/`,
`tools/eds/eds_checkpoint.py` and `tools/eds/eds_results.py`.
Sockets mode additionally requires `ddikick.x`. MPI mode requires a Slurm
allocation and a compatible launcher (`srun` with PMIx or native `mpirun`), plus
EDS tools supporting `--launcher-kind mpi` and `--require-complete`.
A stock GAMESS installation without these tools is insufficient.
GAMESS, the EDS runtime and access to their installation are provided separately.

```bash
Gamess -c 4 -m 8 -t 2 calculation.inp
Gamess -c 2 -m 4 -C 'calculation.F10 geometry.xyz' calculation.inp
Gamess -c 2 -m 4 --extbas custom-basis.lib calculation.inp
Gamess --debug calculation.inp
```

`-c` is the number of DDI compute processes. Sockets mode uses `ddikick.x`;
MPI mode reserves **2N Slurm tasks** for N compute processes and N data servers,
and launches them through `srun --mpi=pmix` by default. Thus `-c 16` requests 32 tasks.
Site CPU limits apply to the full 2N allocation. BLAS uses one thread per process.
`-m` is total node memory in GiB. Input `MWORDS`, `MEMORY` and `MEMDDI` are not
rewritten. A GAMESS word occupies eight bytes; `MWORDS`/`MEMORY` is per compute
process and `MEMDDI` is the total DDI pool. Explicit input memory exceeding
80% of `-m` is rejected, leaving room for other allocations.

Submit from the input directory using a simple `.inp` filename without spaces.
Conventional `<base>.Fxx` restart files are staged into private scratch. Copying
a restart file does not set the restart options in the GAMESS input.
Results return in `<base>-qjob-<host>-<id>/`, including input, native log,
`stderr.log`, punch `.dat`, `run.json`, `results.json` and other text outputs.
Large binary work files remain in scratch. Failures return text results and
retain scratch; `--clean-tmp false` requests retention after success as well.
WCSS may remove scratch when the allocation ends.

## Solvay: EDS sockets and MPI

On **bohr, fermi, bose and ligol**, both EDS 2.9 executables are installed in
the shared directory `/opt/gamess/Jul152024R2P1/`:

| Executable | Backend | Selection |
|---|---|---|
| `gamess.eds.x` | EDS sockets/DDI | Default: `Gamess …` |
| `gamess.eds-mpi.x` | EDS MPI/DDI | Explicit: `Gamess --ddi mpi -v eds-mpi …` |

```bash
# Default EDS sockets
Gamess -c 4 -m 8 -t 24 input.inp

# Explicit EDS MPI, using the same installation directory
Gamess --ddi mpi -v eds-mpi -c 4 -m 8 -t 24 input.inp
```

**Sockets remains the default.** Choose MPI explicitly when it is needed;
selecting `-v eds-mpi` does not replace the required `--ddi mpi` option.
With `-c 4`, MPI reserves eight tasks (four compute processes and four data
servers), while `-m 8` still means 8 GiB for the whole node.

The site configuration in `/etc/qjob/gamess.conf` supplies the matching modules
and native `mpirun` launcher: Intel MPI on bohr/fermi/bose, Open MPI on ligol.
Users do not need to change the installation root or load a different MPI
stack manually for these commands.

Bose also retains `gamess.stock-mpi.x`, a separate stock GAMESS MPI build
without EDS. It is selected with `--ddi mpi -v stock-mpi`; use `eds-mpi` for EDS.

Both EDS variants were checked on all four hosts on 11 December 2026 using
small RHF/MP2 and UHF/UMP2 EDS control calculations. These checks cover the
tested inputs, not large-system performance or scaling.

## Backend and installation

**Sockets is the default** (`GAMESS_DDI=sockets`, executable `gamess.eds.x`).
MPI is an explicit fallback for large systems: select it with `--ddi mpi` and
choose the MPI executable with `-v`. It is single-node and requires a Slurm
allocation, including when using `--local`.

Two installation directories are not required. Compatible sockets and MPI
builds can share `GAMESS_ROOT`, `gms-files.bash`, `auxdata/` and EDS tools,
with distinct executable names. For example:

```bash
# Same installation: gamess.eds.x + ddikick.x, and gamess.eds-mpi.x
Gamess -c 4 -m 8 input.inp
Gamess --ddi mpi -v eds-mpi -c 16 -m 128 input.inp
```

Keep the compiler/runtime, auxiliary data and EDS tools compatible with both
builds. MPI libraries must match the MPI executable. Renaming a binary does
not change its DDI backend. `--gamess-root DIR` is still available when builds
need different installation trees.

`GAMESS_MPI_LAUNCHER=srun` selects Slurm/PMIx (default).
Set `GAMESS_MPI_LAUNCHER=mpirun` for a compatible Slurm-aware native launcher,
for example Intel MPI. Load matching modules through `GAMESS_MODULES` and apply
any site-required MPI environment settings. Both modes retain the 2N Slurm
allocation. A stock GAMESS MPI build must use a distinct name (for example
`gamess.stock-mpi.x`); the EDS runtime tools do not add EDS methods to that binary.

Optional `--ddi auto` reads `GMS_DDI_COMM` from `install.info`, falling back to
sockets if metadata is absent and rejecting unsupported values. One shared
`install.info` cannot describe two differently built executables reliably;
use explicit `--ddi mpi -v eds-mpi` for the shared-directory layout.

`-v NAME` selects `gamess.NAME.x`, not the backend or MPI libraries.
Set `GAMESS_ROOT` in
`~/.config/qjob/gamess.conf` to select the installation. The public WCSS profile
expects `$HOME/PD/opt/GAMESS/2024R2P1-EDS-2.9.0`, loads its configured GCC,
ILP64 OpenBLAS and Python modules, and selects `lem-cpu-short`.
Override the path and grant for your own installation; do not copy another
user's allocation. Confirm modules and libraries on your target partition.
For MPI, set `GAMESS_MODULES` to the compiler, MPI and library modules matching
your GAMESS build. Selecting a different root does not select different modules.
Reserve memory for both compute processes and data servers; `-m` remains the
total node reservation. No site-specific MPI paths or personal grants are required
in the public adapter.

Save completed EDS configurations with `--checkpoint DIR`; resume with
`--resume DIR`. Checkpoints reside in `DIR/<base>` and need persistent storage,
for example PD in WCSS. Input, executable build and process count must match.
For numerical validation and supported restart coverage consult the EDS
installation's `TEST_RESULTS_2.9.md` and `README_EDS_2.9.md`.

Install the command from one checkout with
`bash site/install-commands.sh --profile wcss Gamess`.
`bash tests/test_gamess.sh` and `bash tests/test_gamess_mpi.sh` cover sockets and
MPI using mocks. Set `GAMESS_TEST_TOOLS=/path/to/GAMESS/tools/eds` to exercise
the installed Python tools with the mock launcher. These tests do not replace
a real calculation on the target cluster.
