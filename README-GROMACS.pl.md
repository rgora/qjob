# GROMACS

[English](README-GROMACS.md) | [Polski](README-GROMACS.pl.md)

`Gromacs` zgłasza osobne zadanie dla każdego przygotowanego `.tpr`.
Uruchamia `gmx mdrun` na jednym węźle, z jednym procesem thread-MPI
i `-c` wątkami OpenMP. Przygotowanie modelu i `grompp` są osobnym etapem.

```bash
Gromacs -c 4 -m 8 -t 24 md.tpr
Gromacs --cpu -c 8 md.tpr
Gromacs --gpu -c 4 md.tpr
Gromacs --checkpoint md.cpt md.tpr
Gromacs --debug md.tpr
```

`-m` rezerwuje łączną pamięć węzła w GiB, `-t` podaje godziny lub czas Slurma.
Parametry symulacji pochodzą z TPR. `--nsteps N` jawnie zmienia liczbę kroków.
Restart z checkpointu używa `-noappend`, tworząc nową część wyników.
Ścieżka checkpointu może być bezwzględna lub względna wobec katalogu TPR.

Na hostach CPU Solvaya modułem jest `GROMACS/2026.2-foss-2025b`.
Instalacja GPU ligol używa `GROMACS/2026.2-foss-2025b-CUDA-12.9.1`.
Gdy brak GPU GRES, skonfigurowany tryb GPU rezerwuje cały węzeł; `--cpu`
nie wymusza takiej rezerwacji. Domyślne zasoby: cztery rdzenie, 8 GiB i 24 godziny.

Pliki robocze trafiają do prywatnego scratcha. Wyniki z prefiksem TPR
(`.log`, `.edr`, `.gro`, `.trr`, `.xtc`, `.cpt`, `.xvg`, `.dat`, `.mtx`)
wracają do katalogu wejścia. Nie uruchamiaj równolegle dwóch obliczeń z tym
samym TPR w jednym katalogu: miałyby wspólne nazwy wyników.
Scratch pozostaje po błędzie; czyszczenie po sukcesie wynika z konfiguracji.

Polecenie na skonfigurowanym klastrze instaluje `site/install-gromacs.sh`.
Moduł, tryb i GPU GRES ustaw w `/etc/qjob/gromacs.conf` lub
`~/.config/qjob/gromacs.conf`; zob. `site/gromacs*.conf.example`.
WCSS wymaga właściwego modułu i partycji zamiast ustawień Solvaya.
`-v` wybiera wersję modułu; `GROMACS_MODULE_TEMPLATE` może zawierać `%v`.

Dla programu na stacji roboczej ustaw `GROMACS_BINARY=/pelna/sciezka/do/gmx`
i użyj `QJOB_PROFILE=local Gromacs --cpu --background -c 2 md.tpr`.
