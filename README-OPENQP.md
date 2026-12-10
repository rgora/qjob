# OpenQP

[English](README-OPENQP.md) | [Polski](README-OPENQP.pl.md)

`Openqp` submits one `.inp` or canonical `.oqp` input per job.
Defaults are one node, four cores, 8 GiB and 24 hours.

```bash
Openqp -c 4 -m 8 -t 24 water.inp       # One process, four OpenMP threads
Openqp --mpi -c 4 -m 8 water.inp       # Four MPI processes, one thread each
Openqp -C 'geometry.xyz restart.json' calculation.inp
Openqp --debug -c 2 water.inp
```

The input is copied unchanged to private scratch. Matching `.xyz` and `.json`
files are staged automatically; use `-C` for other auxiliary files.
Threads are limited by `-c` and `OMP_THREAD_LIMIT`; BLAS threading is disabled
to avoid nested oversubscription. MPI mode needs an MPI-enabled installation.

Results return in `<base>-qjob-<jobid>/`, including the input, native log,
`stdout.log`, `stderr.log`, JSON files and other outputs. The same directory
is returned after failure and scratch is retained for diagnosis. `-B` overrides
copy-back selection. `--local` runs within an existing interactive allocation;
`--background` starts local execution in the background.

The shared profile uses `OpenQP/1.3.1-foss-2025b`. The WCSS profile selects a
private standalone installation at `$HOME/PD/opt/openqp/1.3.1/openqp` and disables
MPI mode. Set `OPENQP_BINARY` in user configuration for your own installation.
An available qjob command does not grant access to another user's software.

Install using `site/install-openqp.sh` on a configured cluster, or expose the
command using the common installer. Application settings are in
`/etc/qjob/openqp.conf` and `~/.config/qjob/openqp.conf`.
Tests without OpenQP/Slurm: `bash tests/test_openqp.sh`.
