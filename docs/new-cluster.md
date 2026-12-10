# Deploy qjob on another Slurm cluster

[English](new-cluster.md) | [Polski](new-cluster.pl.md)

Usually no adapter changes are needed: configure the new site's partitions,
modules and scratch, then validate each application you intend to use.
The example below installs **ORCA for one user**, without administrator access.
Replace the sample values with information from your centre's documentation.

## 1. Check the target environment

Confirm the partition, allocation account, CPU/memory limits, module initialization
script, exact application module name and compatible MPI stack. Check whether
Slurm provides a writable, job-specific `$TMPDIR`, how much space it has and when
it is removed. Applications and licences must already be available.

Use `sinfo` and `scontrol show partition`; check `module avail` inside a compute
allocation if modules are unavailable on the login node. A module named `ORCA`
at one centre need not have the same name or version elsewhere.

## 2. Install and select separate settings

```bash
git clone https://github.com/rgora/qjob.git "$HOME/.local/share/qjob"
bash "$HOME/.local/share/qjob/site/install-commands.sh" Orca
export PATH="$HOME/.local/bin:$PATH"
unset QJOB_PROFILE
export QJOB_USER_CONFIG_DIR="$HOME/.config/qjob/mycluster"
mkdir -p "$QJOB_USER_CONFIG_DIR"
```

If qjob is already installed, reuse its checkout. Keep the PATH and configuration
selection in your shell setup **on the target cluster**. Do not select `wcss` or
`local`: the former brings WCSS settings, and the latter bypasses Slurm.
The separate configuration directory keeps this cluster's grant and paths apart
from your settings for other sites.

Create `$QJOB_USER_CONFIG_DIR/qjob.conf` (edit an existing file):

```bash
QJOB_SITE=mycluster
run_local=0
partition=cpu                      # Replace with a real partition
account=MY_PROJECT                 # Replace, or leave empty if not required
nodes=1
cores=4
memory=8                           # Total GiB per node
time_limit=1
storage=''
clean_tmp=success
QJOB_STORAGE_GRES=false             # WCSS storage GRES is not portable
QJOB_MODULE_INIT=/etc/profile.d/lmod.sh  # Replace with the site's initialization
QJOB_MODULEPATH=''                 # Set only for an additional module tree
QJOB_SCRATCH_ROOT=''               # Use job TMPDIR; otherwise qjob falls back to /tmp
QJOB_SLURM_HINT=''
QJOB_MAX_NODES=1
QJOB_MAX_CORES=0                    # 0: no qjob limit; Slurm limits still apply
QJOB_MAX_MEMORY=0
QJOB_DISPATCH_HOST=''
```

The site must provide suitable scratch before large jobs are submitted. If using
`QJOB_SCRATCH_ROOT=/scratch/$USER`, that parent directory must already exist and
be writable on every eligible compute node; qjob creates a private subdirectory.
With `QJOB_STORAGE_GRES=false`, `-s local:100g` does **not** reserve disk space.
Use the centre's actual storage-reservation mechanism where required.

## 3. Configure the application

Create `$QJOB_USER_CONFIG_DIR/orca.conf`:

```bash
ORCA_MODULE=ORCA                   # Replace with the actual base module name
version=6.1.1                     # Example: loads ORCA/6.1.1
ORCA_MODULE_TEMPLATE=''
ORCA_BINARY=''
ORCA_PURGE_MODULES=true
ORCA_BIND_ALLOCATION=false        # Enable only after validating the site's cgroup setup
```

For names such as `ORCA/6.1.1-gompi-2023b`, use
`ORCA_MODULE_TEMPLATE='ORCA/%v-gompi-2023b'`. Alternatively, set
`ORCA_BINARY=/absolute/path/to/orca` to bypass modules; compatible MPI and
libraries must then be available in the job environment.
Other applications have their own settings; use the relevant program guide and
`site/*.conf.example`, changing paths, module names and scratch for the new site.

## 4. Validate before production

Prepare a small valid input and inspect the generated script:

```bash
Orca --help
Orca --debug -c 2 -m 4 -t 00:10:00 small.inp > check-job.sh
bash -n check-job.sh
sbatch --test-only check-job.sh
Orca -c 2 -m 4 -t 00:10:00 small.inp
```

Check the real job's exit status, program version, MPI process count, scratch
location and returned results. Confirm that failed jobs return useful diagnostics.
`sbatch --test-only` checks scheduler acceptance, not executable availability or
calculation correctness. `bash tests/run.sh` checks qjob with mocks.

For a shared deployment, administrators can place the same settings in
`/etc/qjob/qjob.conf` and `/etc/qjob/orca.conf`, install code in `/opt/qjob`, and
expose commands using `site/install-commands.sh --bin-dir /usr/local/bin`.
Keep personal allocation accounts in user configuration. A reusable named profile
can instead live under `profiles/mycluster/` and be selected by setting
`export QJOB_PROFILE=mycluster` once it exists in the checkout. Install its
commands without the installer's `--profile` option.
The configuration order is described in the [main README](../README.md).
