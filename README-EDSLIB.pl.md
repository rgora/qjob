# edslib / Psi4

[English](README-EDSLIB.md)

Zlecanie skryptów Python, plików Psithon i geometrii Psi4 (`.psi4mol`):

```bash
Edslib -v 1.1.0 -c 4 -m 8 -t 1 water_eds.py
Edslib -c 4 -m 8 -t 1 --args "--basis aug-cc-pvdz --camm --json water.json" water.psi4mol
Edslib -c 4 -m 8 -t 1 water.in
```

Tryb jest wybierany po rozszerzeniu: `.py` uruchamia skrypt Pythona, a `.psi4mol`
trafia do interfejsu CLI edslib. Pozostałe rozszerzenia obsługuje sterownik
Psi4/Psithon. Dla zgodności plik `.py` zawierający bloki Psithon również jest
uruchamiany przez sterownik Psi4.

W [tutorialu HO₂–woda](https://rgora.github.io/edslib/md_tutorial.html) można wybrać
skrypt Pythona albo wejście z samą geometrią:

```bash
Edslib -v 1.1.0 -c 4 -m 8 -t 1 ho2_water.py
# Alternatywnie: geometria przekazana do CLI:
Edslib -v 1.1.0 -c 4 -m 8 -t 1 \
  --args '--basis aug-cc-pvdz --level mp2 --json ho2_water.json' ho2_water.psi4mol
```

Plik `ho2_water.psi4mol` pozostaw obok `ho2_water.py`: skrypt wczytuje go z katalogu
zlecenia. Dla `.py` opcja `--args` przekazuje argumenty własnego skryptu; dla
`.psi4mol` są to opcje CLI edslib. Skrypt Pythona sam wybiera nazwy plików wynikowych.
Jeżeli zlecasz oba warianty jednocześnie, użyj osobnych katalogów.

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
