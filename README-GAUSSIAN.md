# Gaussian with qjob

[English](README-GAUSSIAN.md) | [Polski](README-GAUSSIAN.pl.md)

Default: Gaussian 16, one node, shared memory. Local installations on bose/bohr
use `/opt/gaussian/g16`; WCSS loads `gaussian/16.C.02`.
The ligol source-build profile uses EasyBuild module `Gaussian/16.C.01-NVHPC-21.3`.

```
Gaussian -c 8 -m 16 -t 24 molecule.com
Gaussian -c 8 -m 16 -C 'previous.chk geometry.xyz' restart.gjf
Gaussian --debug -c 2 -m 2 molecule.inp
Gaussian -v g09 -c 4 -m 8 molecule.com  # existing local legacy installation
```

`-m` is total Slurm memory in GiB. Gaussian receives 80% of this reservation,
leaving room for process overhead. `-c` sets shared-memory cores. Working copies
replace CPU/memory/Linda directives in every Link1 section and omit `%RWF` so
qjob controls scratch. The input file in the submission directory is unchanged.
Original and working inputs, checkpoint and log files are returned under
`<base>-qjob-<host>-<id>/`. A missing `%chk` gets a default `<base>.chk` in the
first section. Existing relative checkpoint names are preserved. Use `-C` for
restart and auxiliary files; use relative paths. Absolute checkpoint/integral
paths and parent-directory traversal are rejected. Native large scratch files
are not copied back; scratch is retained on failure. Gaussian must return zero
and its final nonblank output line must report normal termination.

Select modules in `/etc/qjob/gaussian.conf` or `~/.config/qjob/gaussian.conf`.
Install the command with `site/install-commands.sh`; Gaussian itself and access
to its licensed installation must already be available.
