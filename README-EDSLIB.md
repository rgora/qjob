# edslib / Psi4

[Polski](README-EDSLIB.pl.md)

Submit Python, Psithon or a Psi4 molecule block (extension `.psi4mol`):

```bash
Edslib -v 1.1.0 -c 4 -m 8 -t 1 water_eds.py
Edslib -c 4 -m 8 -t 1 --args "--basis aug-cc-pvdz --camm --json water.json" water.psi4mol
Edslib -c 4 -m 8 -t 1 water.in
```

The extension selects the execution mode: `.py` runs as a Python script, while
`.psi4mol` is passed to the edslib command-line interface. Other extensions use
the Psi4/Psithon driver. A `.py` file containing Psithon blocks is also handled
by the Psi4 driver for compatibility.

For the [HO₂–water tutorial](https://rgora.github.io/edslib/md_tutorial.html),
choose either the Python script or the geometry input:

```bash
Edslib -v 1.1.0 -c 4 -m 8 -t 1 ho2_water.py
# Alternatively, run the geometry through the CLI:
Edslib -v 1.1.0 -c 4 -m 8 -t 1 \
  --args '--basis aug-cc-pvdz --level mp2 --json ho2_water.json' ho2_water.psi4mol
```

Keep `ho2_water.psi4mol` alongside `ho2_water.py`: the script reads it from the
submission directory. For `.py`, `--args` contains arguments understood by your
script; for `.psi4mol`, it contains edslib CLI options. Python scripts control
their output filenames. Run these alternatives in separate directories if
submitting both concurrently.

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
