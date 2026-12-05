# Delaware SAPT2020

`Sapt` submits the native Delaware SAPT pipeline on one node. The SAPT package
is installed separately under its own licence; qjob does not distribute it.
The default installation is `/opt/sapt/SAPT2020.3`; WCSS uses the configured
installation under `$HOME/PD/opt/SAPT/SAPT2020.3`.

```sh
Sapt -c 1 -m 8 -t 2 HF2P.data
Sapt --sapt-root /path/to/SAPT2020.3 -c 2 -m 16 exampleP.data
```

Submit the perturbation input `nameP.data` from the directory containing its
matching SCF/integral inputs. Files starting with `name` and ending in
`.intinp`, `.scfinp`, `.inp`, `.dal` or `.mol` are staged automatically.
Use `-C` for extra basis/data files. `--sapt-mode` accepts `scfcp` (default),
`nocp` or `noscfcp`. The input must describe a supported native front end.
The supplied installation includes ATMOL1024; external interfaces require
separate configuration and qualification.

`-c` reserves OpenMP threads on one node. BLAS runs with one thread to avoid
nested threading; serial sections do not become parallel by increasing `-c`.
`-m` reserves total node memory and does not rewrite native SAPT memory inputs.
Choose `MEMSAPT`, `MEMTRAN`, `MEMCC` and SCF memory accordingly.

Each calculation uses isolated scratch. Native files and `stdout.log` /
`stderr.log` are copied to `<name>-qjob-<host>-<jobid>/`. Scratch is retained
when the program or copy-back fails. The wrapper requires the SAPT summary and
completion markers and rejects common subprocess failures even when the native
shell pipeline exits zero. It does not validate scientific completeness or
convergence of every requested component: inspect all convergence messages and
compare appropriate numerical reference values.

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
