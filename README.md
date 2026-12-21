# qjob — computational chemistry jobs with Slurm or locally

[English](README.md) | [Polski](README.pl.md)

qjob was developed to submit computational chemistry jobs to the author's
local cluster (Solvay) and the Wrocław Centre for Networking and Supercomputing
(WCSS). Site-specific settings are kept separate from the application adapters,
so it should be straightforward to adapt qjob to other Slurm-based environments.
Configuration selects partitions, resources, scratch space, modules and executable
paths. Local execution without Slurm is also supported. Applications and their
licences are installed separately.

For another cluster or centre, see [Deploy qjob on another Slurm cluster](docs/new-cluster.md).

## Install

```bash
git clone https://github.com/rgora/qjob.git "$HOME/.local/share/qjob"
bash "$HOME/.local/share/qjob/site/install-commands.sh" --profile wcss
export PATH="$HOME/.local/bin:$PATH"
```

This installs commands for WCSS from one checkout. Add the PATH setting to your
shell configuration. Set your own allocation in `~/.config/qjob/qjob.conf`:

```bash
mkdir -p "$HOME/.config/qjob"
printf "account='YOUR_PROJECT'\n" > "$HOME/.config/qjob/qjob.conf"
```

Edit an existing configuration instead of overwriting it. You can also supply
`-A YOUR_PROJECT` for an individual job. Read the [WCSS resource guide](README-WCSS.md)
for Lem/Bem2, node capacities, queues, memory and scratch recommendations.

| Environment | Configuration | Execution |
|---|---|---|
| WCSS | Installer option `--profile wcss` | Slurm |
| Managed cluster | Administrator's `/etc/qjob/*.conf` | Slurm |
| macOS / Linux workstation | Installer option `--profile local` | Local |

Profiles select settings; they do not install applications. For a managed
cluster, administrators can install the checkout in `/opt/qjob`, configure
`/etc/qjob/` using `site/*.conf.example`, and expose its commands with
`sudo bash /opt/qjob/site/install-commands.sh --bin-dir /usr/local/bin`.
`site/install-orca.sh` prepares the supported Solvay site configuration.
Users submit calculations without sudo.

## Submit a calculation

```bash
Orca -p lem-cpu-short -c 8 -m 32 -s local:40g -t 24 water.inp
Gaussian -c 8 -m 32 -t 24 molecule.com
Crest -c 4 -m 8 geometry.xyz --gfn2 --quick
OpenMolcas -c 4 -m 16 calculation.inp
Orca --debug water.inp                 # Generate the script without submitting
```

| Option | Meaning |
|---|---|
| `-c N` | Cores per node; MPI processes or threads according to the adapter |
| `-n N` | Number of nodes; many adapters support one node only |
| `-m N` | Total memory per node in GiB, passed to Slurm as `--mem=NG` |
| `-t H` | Hours, or Slurm duration such as `2-00:00:00` |
| `-p NAME` | Slurm partition |
| `-s local:40g` | WCSS local-disk scratch; other types: `shm`, `lustre` |
| `-C 'files directories'` | Stage auxiliary inputs into scratch |
| `-B 'patterns'` | Override the files copied back |
| `-v VERSION` | Application/module version, as defined by the adapter |

Run `COMMAND --help` for application defaults. Memory in the native input
is adjusted only where documented: Gaussian receives 80% of `-m`, while ORCA
keeps `%maxcore` and checks it against the reservation. Result locations also
depend on the adapter; consult its guide before starting a large job.

`--local` runs on the current machine. `--background` runs locally in the
background. On WCSS, use them only inside an allocated compute session.
For a workstation, configure an installed native executable or module and use
`QJOB_PROFILE=local Orca --background -c 4 -m 8 water.inp`.
ORCA and the command installer support macOS Bash 3.2; other adapters may require Linux.

## Program guides

Each guide has an English version at its usual filename and a Polish `.pl.md`
counterpart. Language links are provided at the top of every guide.

| Commands | Guide |
|---|---|
| `Orca` | [ORCA, including macOS](README-ORCA.md) |
| `Gaussian` | [Gaussian](README-GAUSSIAN.md) |
| `Gamess` | [GAMESS US / EDS: default sockets, optional MPI on Solvay](README-GAMESS.md) |
| `Sapt` | [Delaware SAPT2020](README-SAPT.md) |
| `Gromacs` | [GROMACS](README-GROMACS.md) |
| `Turbomole` | [TURBOMOLE](README-TURBOMOLE.md) |
| `Bagel` | [BAGEL](README-BAGEL.md) |
| `Crest`, `Xtb` | [CREST/xTB](README-CREST-XTB.md) |
| `Newtonx` | [Newton-X](README-NEWTONX.md) |
| `OpenMolcas` | [OpenMolcas](README-OPENMOLCAS.md) |
| `Openqp` | [OpenQP](README-OPENQP.md) |
| `Cfour`, `Molpro`, `QuantumEspresso`, `Nwchem`, `Dalton`, `Cp2k` | [WCSS applications](README-WCSS-SUITE.md) |
| `Edslib` | [edslib / Psi4](README-EDSLIB.md) |
| `QChem`, `Psi4oep` | [Q-Chem / Psi4+OEPDev](README-QCHEM-PSI4.md) |
| `qglobal` | [Cross-cluster dispatcher](README-GLOBAL.md) |

`sq` displays the local Slurm queue. The virtual partition `-p global` requires
a configured coordinator; it is separate from the WCSS partitions.

## Configuration and updates

Settings are applied from lowest to highest priority:

1. Application defaults in `apps/<app>.sh`.
2. `/etc/qjob/qjob.conf`, then `/etc/qjob/<app>.conf`.
3. Selected `profiles/<profile>/qjob.conf`, then `<app>.conf`.
4. `~/.config/qjob/qjob.conf`, then `<app>.conf`.
5. Command-line options.

Paths can be changed through `QJOB_CONFIG_DIR`, `QJOB_USER_CONFIG_DIR` or
`XDG_CONFIG_HOME`. Configuration files contain trusted Bash code. Keep personal
accounts and installation paths in your own configuration.

Use the `main` branch. Check `git status`, save any local changes, then update
with `git pull --ff-only`. Updates preserve `/etc/qjob/` and user configuration.
Run `bash tests/run.sh` to check adapters with mock applications and Slurm;
these tests do not establish numerical accuracy or software availability at a site.

`bin/` contains commands, `apps/` adapters, `lib/` submission/runtime support,
`profiles/` environment settings, and `site/` installation examples.

MIT; see [LICENSE](LICENSE).
