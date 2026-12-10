# GAMESS US / EDS

[English](README-GAMESS.md) | [Polski](README-GAMESS.pl.md)

`Gamess` runs the single-node sockets/DDI adapter for GAMESS US with the EDS
runtime tools. The default executable is `gamess.eds.x`. The installation must
also provide `ddikick.x`, `gms-files.bash`, `auxdata/`,
`tools/eds/eds_checkpoint.py` and `tools/eds/eds_results.py`.
A stock GAMESS installation without these tools is insufficient.
GAMESS, the EDS runtime and access to their installation are provided separately.

```bash
Gamess -c 4 -m 8 -t 2 calculation.inp
Gamess -c 2 -m 4 -C 'calculation.F10 geometry.xyz' calculation.inp
Gamess -c 2 -m 4 --extbas custom-basis.lib calculation.inp
Gamess --debug calculation.inp
```

`-c` is the number of DDI compute processes; the single `ddikick.x` launcher
starts GAMESS processes and data servers. BLAS uses one thread per process.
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

`-v NAME` selects `gamess.NAME.x`. Set `GAMESS_ROOT` in
`~/.config/qjob/gamess.conf` to select the installation. The public WCSS profile
expects `$HOME/PD/opt/GAMESS/2024R2P1-EDS-2.9.0`, loads its configured GCC,
ILP64 OpenBLAS and Python modules, and selects `bem2-cpu-short`.
Override the path and grant for your own installation; do not copy another
user's allocation. Confirm modules and libraries on your target partition.
This published adapter uses sockets/DDI, not an MPI GAMESS launcher.

Save completed EDS configurations with `--checkpoint DIR`; resume with
`--resume DIR`. Checkpoints reside in `DIR/<base>` and need persistent storage,
for example PD in WCSS. Input, executable build and process count must match.
For numerical validation and supported restart coverage consult the EDS
installation's `TEST_RESULTS_2.9.md` and `README_EDS_2.9.md`.

Install the command from one checkout with
`bash site/install-commands.sh --profile wcss Gamess`.
`bash tests/test_gamess.sh` uses mocks; it does not replace a real installation test.
