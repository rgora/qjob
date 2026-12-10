# Newton-X qjob integration

[English](README-NEWTONX.md) | [Polski](README-NEWTONX.pl.md)

`Newtonx` runs one prepared directory per job. The installed package is the
upstream Newton-X 26a release, containing NX-CS and NX-NS executables and source.
The trajectory driver is serial; requested CPUs are available to its quantum
chemistry backend. Match the backend input parallelism and memory to the request.

From a prepared NX-NS trajectory directory:

```bash
Newtonx -c 4 -m 8 -t 24 --backend orca nx_moldyn
```

For an NX-CS trajectory:

```bash
Newtonx -c 4 -m 8 -t 24 --backend orca moldyn.pl
```

For input preparation and initial conditions:

```bash
Newtonx --local nx_geninp
Newtonx --local icinp
Newtonx -c 1 -m 4 initcond.pl
```

`--local` runs in the current directory and allows interactive input. Normal
batch submission stages the directory, including resolved symbolic links, into
local scratch and returns its files to `<directory>-qjob-<jobid>/`. Standard output
and errors are in `stdout.log` and `stderr.log` inside this result directory.
Previous result directories, Slurm logs and generated batch scripts are excluded
from staging. A failed run retains scratch as well as returning its results.
To restart, prepare the returned directory using the appropriate Newton-X restart
utility and submit from that directory.

Backends: `none` (default, e.g. analytical models), `orca`, `turbomole`,
`openmolcas`, `bagel`. Backend selection loads the configured module and sets
common interface environment variables; it does not modify input parameters.
`--modules 'Module/version ...'` loads additional modules. Paths and module names
belong in `/etc/qjob/newtonx.conf`, a profile, or `~/.config/qjob/newtonx.conf`.
The integration is limited to one node per trajectory. Submit separate jobs for
an ensemble; directory-based jobs do not support the `global` dispatcher.

The shared installation uses module `Newton-X/26a`. The WCSS profile expects
`$HOME/PD/opt/Newton-X/26a`; set `NX_ROOT` if your installation differs.
Set the allocation through user configuration or `-A`; the default WCSS queue
is `lem-cpu-short`. Backend interfaces require their own electronic-structure
inputs and compatible installations. Selecting a backend does not validate
all method/interface combinations.
