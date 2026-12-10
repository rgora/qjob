# Delaware SAPT2020

[English](README-SAPT.md) | [Polski](README-SAPT.pl.md)

`Sapt` submits Delaware SAPT on one node through the SAPT-fastdf interface
to ORCA 6 by default. Select the native front end with `--backend native`.
The SAPT package is installed separately under its own licence; qjob does not
distribute it. The default ORCA backend installation is
`/opt/sapt/SAPT2020.3-ORCA6-mq256`; WCSS uses the configured installation under
`$HOME/PD/opt/SAPT/SAPT2020.3-ORCA6-mq256`.

```sh
Sapt -c 2 -m 8 -t 2 water.sapt
Sapt --backend orca -c 2 -m 8 -t 2 water.sapt
Sapt --backend native -c 1 -m 8 -t 2 HF2P.data
Sapt --sapt-root /path/to/SAPT2020.3-ORCA6-mq256 -c 2 -m 16 example.sapt
```

The `-mq256` installation raises the compiled quadrature limit to
`MAXQUAD=256`. It also replaces the fixed 50-point frequency buffers in
`df/auxdisp.F` and `cks/cksdispind.F` with buffers sized by `MAXQUAD`; changing
the common-block parameter alone is insufficient. All affected libraries and
programs must be rebuilt together in a separate directory. 
Select the actual frequency grid with `cks_quadrature_points` in the `.sapt`
input, for example `cks_quadrature_points 256`. Raising the compiled limit does
not change the input/default quadrature count. Converge the requested grid for
the target calculation; a larger limit does not establish accuracy by itself.

Input filenames do not select a backend automatically: `nameP.data` requires
`--backend native`.

## Inputs and backends

For `--backend native`, submit the perturbation input `nameP.data` from the
directory containing its matching SCF/integral inputs. Files starting with `name` and ending in
`.intinp`, `.scfinp`, `.inp`, `.dal` or `.mol` are staged automatically.
Use `-C` for extra basis/data files. `--sapt-mode` accepts `scfcp` (default),
`nocp` or `noscfcp`. The input must describe a supported native front end.
The supplied installation includes ATMOL1024; external interfaces require
separate configuration and qualification.

For `--backend orca`, supply a SAPT-fastdf `name.sapt` input, not an ordinary
ORCA input. Set the method, orbital and auxiliary bases, memory and thread counts
in this file. `nprocs` and `orca_nprocs` must fit the reservation made with `-c`;
`orca_nprocs -1` inherits `nprocs`. The wrapper checks explicit thread settings
before submission. The job reserves one threaded Slurm task; for ORCA, the
wrapper lets Open MPI map the requested ranks within that CPU reservation
and disables MPI process binding. This avoids treating the single Slurm task
as a single available MPI slot. It does not increase the reserved CPU count.
`--sapt-mode` applies only to the native backend.

The ORCA backend uses `SAPT_ORCA_ROOT` (default
`/opt/sapt/SAPT2020.3-ORCA6-mq256`) and optional `SAPT_ORCA_MODULES`, independently
of the native installation and modules. `--sapt-root` overrides the selected
backend root for one invocation. ORCA and Delaware SAPT require separate
licensed installations; qjob includes neither program. Our ORCA 6 integration
uses `orca_2json` to export molecular orbitals through the supported JSON
interface. It does not read version-dependent GBW offsets.

## Scope and response convergence

The current isolated build uses the original integral engine, limited to
angular momentum l <= 4 in **both** orbital and auxiliary bases. Check auxiliary
bases explicitly; a triple-zeta orbital basis alone does not establish support.
A build with Libint is needed for higher angular momenta.

For the locally adapted HF-response route, use `functional HF`,
`exchange_fraction 1`, `grac false`, and request `e2disp e2dispr` in a `custom`
method. `cks_quadrature_points` is passed to the external hybrid propagator.
`cks_hybrid_iterations` selects its final iterate (0–10); the local default
`-1` selects 10 for full HF exchange and 0 otherwise. Converge both iteration
count and frequency quadrature before using results as a CHF reference.
The original fastdf path selected `auxprop.0` even after running a further
iteration; that approximation must not be labelled converged CHF. The local
adaptation uses the selected final iterate for both direct and exchange–dispersion.
`cks_disp_tol` does not control this legacy external iteration loop.
Use `orca_ex_ri_method NORI` for reference calculations with exact HF orbitals;
the subsequent SAPT fitting approximation still depends on the auxiliary basis.
Retained fastdf checkpoints are rejected because the original restart path
does not restore all term energies. Submit a fresh `.sapt` input through qjob;
its isolated scratch provides this by default.
The ORCA 6 adaptation is qualified first for this HF route; general DFT
functionals require separate validation of their ORCA grid and kernel settings.

## Resources and results

`-c` reserves OpenMP threads on one node. BLAS runs with one thread to avoid
nested threading; serial sections do not become parallel by increasing `-c`.
`-m` reserves total node memory and does not rewrite native SAPT memory inputs.
Choose `MEMSAPT`, `MEMTRAN`, `MEMCC` and SCF memory accordingly.

Each calculation uses isolated scratch. All staged and generated files, including ORCA inputs, outputs and retained
wavefunctions, and `stdout.log` /
`stderr.log` are copied to `<name>-qjob-<host>-<jobid>/`. Scratch is retained
when the program or copy-back fails. The wrapper requires the SAPT summary and
completion markers and rejects common subprocess failures even when a subprocess
exits zero despite an incomplete calculation. It does not validate scientific completeness or
convergence of every requested component: inspect all convergence messages and
compare appropriate numerical reference values.

## Native CHF response

This wrapper does not convert an ordinary SAPT calculation to CHF dispersion.
Specify the required response controls in the native inputs. In SAPT2020.3 the
CKS/SAPT(DFT) machinery can use HF monomers for CHF response; this is distinct
from enabling coupled induction alone. Existing examples and the matching
SAPT manual define the permitted routes. The ATMOL/HF CKS input uses
`SAPTKS=T` in `INPUTCOR` and a `SAPTDFT` namelist with `CKSDISP=T`.
Do not carry higher-order correlation switches from an ordinary SAPT example
into this response-only calculation. The native `Clean` script deletes
`ksi.data`; the ATMOL route needs the HF selector (`1.0`) recreated after that
cleanup and before CKS. Our qualified installations include this local script
fix. A separately installed unmodified distribution must be checked for it.
The wrapper does not patch the licensed SAPT installation.

Converge imaginary-frequency quadrature (`NQUAD`) for the target system and
precision. A successful run with the default quadrature is not a convergence
test. Retain the separate direct and exchange–dispersion results.

## Configuration

Configure `SAPT_ROOT` and optional whitespace-separated `SAPT_MODULES` in
`/etc/qjob/sapt.conf` or `~/.config/qjob/sapt.conf`. Use `--sapt-root` to override
the installation. WCSS accounting remains in `qjob.conf` or `-A`; the public
profile contains no personal project. The WCSS build uses LP64 OpenBLAS,
which must not be replaced by the ILP64 library selected for GAMESS.

Expose the command from a checkout with:

```sh
bash site/install-commands.sh --bin-dir "$HOME/.local/bin" Sapt
```

On WCSS use `--profile wcss` when creating the command wrapper.
