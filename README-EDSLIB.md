# edslib / Psi4

[Polski](README-EDSLIB.pl.md)

Submit Python, Psithon or a Psi4 molecule block (extension `.psi4mol`):

```bash
Edslib -v 1.1.0 -c 4 -m 8 -t 1 water_eds.py
Edslib -c 4 -m 8 -t 1 --args "--basis aug-cc-pvdz --camm --json water.json" water.psi4mol
Edslib -c 4 -m 8 -t 1 water.in
```

Solvay: `/opt/edslib/v1.1.0/env.sh` on each compute host.
WCSS: `$HOME/PD/opt/edslib/v1.1.0/env.sh` (profile `wcss`).
Use `--env FILE` to select another installation. Later releases use separate `vVERSION` directories;
`-v VERSION` selects the matching environment. Psi4 p4 and the old shared edslib environment are retained.

The runner imports edslib to register `psi4.energy('eds-hf'/'eds-mp2'/'eds-scs-mp2')`.
Threads follow `-c`, and Psi4 uses 90% of `-m` by default (`--mem-frac 1..100`).
Scratch follows qjob TMPDIR. Inputs run in the submission directory; stdout is written to
`<input>-<jobid>.log`, Psithon and molecule inputs also produce `<input>.out`.
Python and molecule arguments are split with Python shlex, without shell evaluation.
On WCSS no partition is set: Slurm selects it from the requested walltime.
Avoid simultaneous submissions with the same input basename in one directory.
