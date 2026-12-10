# GROMACS

[English](README-GROMACS.md) | [Polski](README-GROMACS.pl.md)

`Gromacs` submits one prepared `.tpr` per job. It runs `gmx mdrun` on one node
with one thread-MPI process and `-c` OpenMP threads. Model preparation and
`grompp` remain separate steps.

```bash
Gromacs -c 4 -m 8 -t 24 md.tpr
Gromacs --cpu -c 8 md.tpr
Gromacs --gpu -c 4 md.tpr
Gromacs --checkpoint md.cpt md.tpr
Gromacs --debug md.tpr
```

`-m` reserves total node memory in GiB; `-t` is hours or a Slurm duration.
Simulation parameters come from the TPR. `--nsteps N` explicitly overrides the
step count. Checkpoint restart uses `-noappend` to create a new output part.
Checkpoint paths may be absolute or relative to the TPR directory.

On Solvay CPU hosts, the configured module is `GROMACS/2026.2-foss-2025b`.
The ligol GPU installation uses `GROMACS/2026.2-foss-2025b-CUDA-12.9.1`.
Where GPU GRES is unavailable, the configured GPU mode reserves the whole node;
`--cpu` does not force that reservation. Defaults are four cores, 8 GiB and 24 hours.

Private scratch holds intermediate files. Outputs with the TPR prefix
(`.log`, `.edr`, `.gro`, `.trr`, `.xtc`, `.cpt`, `.xvg`, `.dat`, `.mtx`)
return to the input directory. Do not run two calculations with the same TPR
in the same directory concurrently: they would share output names.
Scratch is retained on failure and cleaned according to the site policy.

Install the command with `site/install-gromacs.sh` on a configured cluster.
Set the module, mode and any GPU GRES in `/etc/qjob/gromacs.conf` or
`~/.config/qjob/gromacs.conf`; see `site/gromacs*.conf.example`.
WCSS requires a suitable module and partition rather than the Solvay defaults.
`-v` selects the module version; `GROMACS_MODULE_TEMPLATE` may contain `%v`.

For an installed workstation executable, set `GROMACS_BINARY=/absolute/path/to/gmx`
and use `QJOB_PROFILE=local Gromacs --cpu --background -c 2 md.tpr`.
