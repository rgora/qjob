# WCSS resources and job sizing

[English](README-WCSS.md) | [Polski](README-WCSS.pl.md)

Snapshot checked on **10 December 2026** using WCSS Slurm (`sinfo`, `scontrol`)
and module queries inside Lem and Bem2 compute jobs. Capacities and limits may
change; use the commands below to refresh them. This is a qjob usage guide,
not a statement of entitlement for an individual allocation.

## Lem or Bem2?

Both are reachable through `ui.wcss.pl` and selected with `-p`.
The qjob WCSS application profiles, including GAMESS, select **Lem**.
Site/user configuration can override them. GAMESS defaults to sockets/DDI;
MPI is selected explicitly for large systems and reserves 2N tasks for N compute processes.
The Slurm accounting cluster name `bem2` can appear for Lem jobs too;
identify the hardware through the partition and node, not that label alone.

Lem is the usual choice for memory-intensive calculations and local NVMe
scratch. Bem2 remains useful for smaller jobs when the required module and
libraries are available. Changing `-p` does not adapt application settings:
Bem2 has less RAM and no `storage:local` GRES in the inspected CPU partitions.

| Compute node type | CPUs exposed to Slurm | Configured RAM | Scratch advertised by Slurm |
|---|---:|---:|---|
| Lem CPU | 128 (2 × AMD EPYC 9554, 64 cores) | 1,543,413 MiB, approximately 1.5 TiB | Local NVMe `1700G` **or** `3400G`; SHM `1430G`; shared Lustre |
| Lem GPU | 64 | 1,030,000 MiB, approximately 1 TiB | Local `7000G`; SHM `955G`; shared Lustre; four Hopper GPUs |
| Bem2 CPU, smaller RAM | 48 (2 × Xeon Platinum 8268, 24 cores) | 190,464 MiB (186 GiB) | SHM `177G`; shared Lustre |
| Bem2 CPU, larger RAM | 48 | 384,000 MiB (375 GiB) | SHM `357G`; shared Lustre |

These are configured capacities, not currently free resources or a job's
allocation. Slurm also reserves memory for the OS: the inspected Lem CPU nodes
set `MemSpecLimit=77171` MiB, leaving roughly **1432 GiB** from their configured
memory before other allocations. Do not equate 1.5 TB of physical RAM with a
valid `-m 1500` request. Ordinary CPU partitions expose one CPU per physical
core; interactive Bem2 nodes can expose 96 logical CPUs instead of 48 cores.

WCSS describes Lem GPU nodes as four NVIDIA H100 accelerators with 96 GB per
accelerator. GPU allocation is separate from `-c`: CPU programs do not become
GPU programs by selecting a GPU partition.
[WCSS infrastructure](https://wcss.pl/kdm/)

## Partitions

| Partition | Observed maximum wall time | Use |
|---|---:|---|
| `lem-cpu-short` | 3 days | CPU calculations up to 72 hours |
| `lem-cpu-normal` | 21 days | Longer CPU calculations |
| `bem2-cpu-short` | 3 days | Smaller CPU calculations with compatible software |
| `bem2-cpu-normal` | 21 days | Longer Bem2 CPU calculations |
| `lem-cpu-interactive`, `bem2-cpu-interactive` | 6 hours | Preparation, inspection, interactive testing |
| `lem-gpu-short` | 3 days | GPU-enabled programs with an explicit GPU request |
| `lem-gpu-normal` | 7 days | Longer GPU calculations |
| `lem-gpu-interactive` | 6 hours | Interactive GPU work |

Grant and QoS limits can be stricter than partition limits. The short and normal
partitions overlap in nodes: their counts must not be added. In this snapshot,
Lem CPU short/normal contained 185/139 nodes; Bem2 CPU short/normal contained
96/48. Treat these as dated scheduler inventories rather than permanent hardware totals.

Always choose the partition and grant explicitly when moving between sites:

```bash
Orca -p lem-cpu-short -A YOUR_PROJECT -c 8 -m 32 -s local:40g -t 24 water.inp
Orca -p bem2-cpu-short -A YOUR_PROJECT -c 8 -m 32 -s lustre:40g -t 24 water.inp
```

The ORCA 6.1.1 module was successfully loaded on both systems. In contrast,
`OpenMolcas/25.06-openmpi-kdm` was available on Lem but absent from Bem2's
inspected module list. Bem2 offered other OpenMolcas builds; selecting one
requires checking its dependencies and compatibility, not just changing `-p`.
The WCSS ORCA profile now selects `lem-cpu-short` explicitly.

## Choose `-c` and `-m`

`-c` selects cores per node (usually MPI processes or OpenMP threads).
`-m` selects **total memory per node in GiB**, not memory per process.
These are independent requests. Available memory and scaling often limit
useful parallelism before the node's CPU count does.

The following are starting points for measurement, not application defaults or
promises that an arbitrary molecule will fit:

| Workload | Start with `-c` | Initial memory budget `-m` |
|---|---:|---:|
| Short installation check / small molecule | 2–4 | 4–16 |
| Modest HF/DFT or geometry job | 8 | 32–64 |
| Larger parallel calculation | 16–32 | 64–256 |
| Proven memory-intensive Lem job | 32–64 | 512–1300, based on a memory estimate |

Compare 8, 16 and 32 cores on a representative input, including total CPU time
and I/O, before requesting 64 or 128. Many independent jobs may give better
throughput than one large job. Keep native memory controls inside the Slurm
reservation. For ORCA, `%maxcore` is per process: with `-c 16 -m 64`,
`%maxcore 3000` uses a nominal 48,000 MB and leaves room for other allocations.
The wrapper warns above 90%; this warning threshold is not a guarantee of fit.

Gaussian receives 80% of `-m`; OpenMolcas receives 80% divided among its MPI
processes. Other adapters may leave native memory settings unchanged.
Read the program guide rather than reusing another program's memory formula.

## Choose scratch: NVMe, SHM or Lustre

| qjob option | Storage | Recommendation |
|---|---|---|
| `-s local:100g` | Node-local disk, NVMe on Lem CPU nodes | Usual starting choice for I/O-heavy or large-RAM jobs |
| `-s shm:20g` | RAM-backed filesystem | Small temporary data when enough RAM remains |
| `-s lustre:100g` | Shared parallel filesystem | Bem2 disk scratch or working sets unsuitable for local storage |

SHM is backed by physical RAM. WCSS accounts the requested SHM space in addition
to the program memory request. For example, ORCA's profile defaults of `-m 200`
and `shm:400g` have a much larger RAM footprint than 200 GiB.
Do not combine a near-full-node memory request with hundreds of GB of SHM.
Select local NVMe instead and reserve enough disk for integral and restart files.

Lem CPU nodes advertise either `local:1700G` or `local:3400G` (roughly the
1.7/3.4 TB scratch variants). A request above 1700G selects the larger variant;
there is no need to pin a hostname. For a calculation whose measured needs
justify the following reservation:

```bash
Orca -p lem-cpu-normal -A YOUR_PROJECT -c 64 -m 1300 -s local:3000g -t 240 large.inp
```

This selects a node with at least 3000G of local scratch; it does not reserve
all 3400G. It can wait longer because fewer nodes fit. Scratch capacity is
shared between allocations, so request the required amount explicitly.
Bem2 CPU partitions did not advertise local disk: override a Lem profile's
`local:...` setting with `lustre:...` or suitably small `shm:...` before submitting there.

Use a persistent project directory (PD) for inputs and returned results.
`$TMPDIR` is temporary, and `--clean-tmp false` cannot override WCSS cleanup
when the allocation ends. Copy required diagnostics/restart files to PD while
they are still available. Avoid heavy calculations on `ui` or heavy scratch I/O in home.

## Refresh the snapshot and inspect a request

On `ui`:

```bash
sinfo -o '%P %l %D %c %m %G'
scontrol show partition lem-cpu-short
scontrol show node NODE_NAME
sacctmgr show assoc user="$USER" format=Cluster,Account,Partition,QOS
Orca --debug -p lem-cpu-short -c 8 -m 32 -s local:40g water.inp > check-job.sh
sbatch --test-only check-job.sh
```

`--debug` and `sbatch --test-only` do not start a calculation. The latter checks
scheduler acceptance/start estimates, not module availability, scratch performance
or numerical convergence. Inspect modules **inside an allocated compute session**:

```bash
source /usr/local/sbin/modules.sh
module avail ORCA OpenMolcas turbomole
module show ORCA/6.1.1-gompi-2023b-avx2
```

Use `sacct -j JOBID --format=JobID,State,Elapsed,AllocCPUS,ReqMem,MaxRSS` after
completion and `sstat` for running job steps. `MaxRSS` is a task/step statistic,
not the sum of all MPI ranks or a reliable full-job peak. Interpret it together
with application memory reports before reducing a reservation.

[WCSS Slurm documentation](https://man.e-science.pl/pl/kdm/slurm) and
[Slurm sbatch reference](https://slurm.schedmd.com/sbatch.html) describe scheduler
options and site policy. Recheck them when the cluster changes.
