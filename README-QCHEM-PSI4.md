# Q-Chem and Psi4+OEPDev

[English](README-QCHEM-PSI4.md) | [Polski](README-QCHEM-PSI4.pl.md)

## Q-Chem

```bash
QChem -c 8 -m 32 -t 24 molecule.in
QChem --arch mpi -c 8 -m 32 molecule.in
QChem --save -c 8 -m 32 restart.in
```

`-c` is shared-memory threads (`-nt`) by default, or MPI processes (`-np`) with
`--arch mpi`. `-m` is total node memory in GiB. A working input copy receives
`MEM_TOTAL` equal to 90% of `-m` in MB in every `$rem`; `--mem-frac P` changes
that fraction. The original input stays unchanged. `QCSCRATCH=$TMPDIR`.
Output is `<input>.log`; an existing log becomes `.old`.

`--save` preserves scratch as `<input>.chk/` and uses an existing directory
for restart with `SCF_GUESS READ`. Default resources are 16 cores, 32 GiB,
72 hours and `shm:100g`; choose scratch explicitly for large jobs.
`QC_HOME_PATTERN` or the site's `qchem` module selects the installation.

## Psi4 + OEPDev

```bash
Psi4oep -c 8 -m 32 -t 24 calculation.py
Psi4oep --env /path/to/psi4-environment.sh -c 8 calculation.in
Psi4oep --args '--methods cis,tda-hf' scan.py
```

Inputs may be PsiAPI `.py` scripts or Psithon `.in` files.
The calculation runs in the input directory with `PSI_SCRATCH=$TMPDIR`;
stdout is `<input>-<jobid>.log`, and Psithon also writes `<input>.out`.
Defaults are eight threads, 32 GiB and 24 hours.

The launcher sets threads from `-c` and memory to 90% of `-m`, overriding
`set_num_threads()`/`set_memory()` in scripts. `PSI4OEP_HONOR_INPUT=1` disables
that override; keep native settings within the allocation.
`--mem-frac P` changes the fraction. `--args` supports `%c` for cores and `%M`
for the integer Psi4 memory value in GiB.

`-v 1.11` selects `$HOME/PD/opt/psi4/psi4-oepdev-1.11.sh`; `1.11-dev` selects
the corresponding development environment. Use `--env FILE` for a different
installation. These environments are provided separately from qjob.

Both adapters use the shared qjob configuration order. On WCSS see the
[resource guide](README-WCSS.md), especially the RAM cost of `shm` scratch.
