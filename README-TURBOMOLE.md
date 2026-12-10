# TURBOMOLE

[English](README-TURBOMOLE.md) | [Polski](README-TURBOMOLE.pl.md)

Run from a directory containing `control`, `coord`, basis and orbital files:

```bash
Turbomole -c 4 -m 8 -t 24 ridft
Turbomole -c 4 -m 8 -t 24 jobex -ri -c 200
Turbomole --arch mpi -c 4 -m 8 ridft
```

qjob options precede the program name; later options go to that program.
`-c` selects SMP threads by default, or MPI processes with `--arch mpi`.
A single core selects serial execution. `-m` is total Slurm memory in GiB;
it does not rewrite memory controls in `control`. SMP is single-node.
Only use a multi-node MPI request with a compatible installation and shared
working directory.

Results stay in the working directory. `TURBOTMPDIR` points to private scratch.
Standard output is `<directory>_<program>.log`; an existing log becomes `.old`.
Scratch cleanup follows `clean_tmp`.

```bash
Turbomole --local -c 1 x2t water.xyz > coord
Turbomole --local -c 1 define
Turbomole --env -c 4 ridft
```

`--env` prints environment setup. `--init` first runs `dscf`, or `ridft` when
`control` contains `$rij`. A prepared `control` is required for calculations.
Use allocated resources for computational work on WCSS.

The Solvay deployment uses `TURBOMOLE/8.1` and the separate GUI module
`TmoleX/2027.0`. Version selection belongs in `/etc/qjob/turbomole.conf`;
set `TM_MODULE=TURBOMOLE`, `version=8.1` and `TM_PURGE_MODULES=true` for that
installation. WCSS uses the site's lower-case `turbomole` module; check available
versions on a compute node before using `-v`. A GUI requires an X11 session.

`site/install-turbomole.sh` preserves existing site configuration.
User overrides belong in `~/.config/qjob/turbomole.conf`.
Directory-based TURBOMOLE jobs are not supported by the global dispatcher.
