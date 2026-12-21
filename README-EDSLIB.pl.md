# edslib / Psi4

[English](README-EDSLIB.md)

Zlecanie skryptów Python, plików Psithon i geometrii Psi4 (`.psi4mol`):

```bash
Edslib -v 1.1.0 -c 4 -m 8 -t 1 water_eds.py
Edslib -c 4 -m 8 -t 1 --args "--basis aug-cc-pvdz --camm --json water.json" water.psi4mol
Edslib -c 4 -m 8 -t 1 water.in
```

Na Solvay każda maszyna korzysta z lokalnego `/opt/edslib/v1.1.0/env.sh`.
W WCSS profil `wcss` wybiera `$HOME/PD/opt/edslib/v1.1.0/env.sh`.
Opcja `--env PLIK` wskazuje inne środowisko. Kolejne wydania instaluj w osobnych
katalogach `vWERSJA`; wybór: `-v WERSJA`.

Runner importuje edslib, rejestrując metody `psi4.energy('eds-hf'/'eds-mp2'/'eds-scs-mp2')`.
Liczba wątków wynika z `-c`, a pamięć Psi4 wynosi domyślnie 90% wartości `-m`
(opcja `--mem-frac 1..100`). Runner ustawia te zasoby także dla wejść z własnymi
wywołaniami `set_num_threads` i `set_memory`. Scratch wskazuje qjob TMPDIR.

Obliczenia biegną w katalogu wejściowym. Standardowe wyjście trafia do
`<wejście>-<jobid>.log`; Psithon i geometrie zapisują także `<wejście>.out`.
Argumenty `--args` są dzielone przez Python shlex, bez wykonywania kodu powłoki.
W WCSS Slurm dobiera partycję na podstawie walltime. Nie zlecaj równocześnie
tego samego pliku wejściowego w jednym katalogu.
