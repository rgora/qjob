# Q-Chem i Psi4+OEPDev

[English](README-QCHEM-PSI4.md) | [Polski](README-QCHEM-PSI4.pl.md)

## Q-Chem

```bash
QChem -c 8 -m 32 -t 24 molecule.in
QChem --arch mpi -c 8 -m 32 molecule.in
QChem --save -c 8 -m 32 restart.in
```

`-c` oznacza domyślnie wątki pamięci współdzielonej (`-nt`), a przy
`--arch mpi` procesy MPI (`-np`). `-m` to łączna pamięć węzła w GiB.
Kopia wejścia otrzymuje `MEM_TOTAL` równy 90% `-m` w MB w każdej sekcji `$rem`;
`--mem-frac P` zmienia udział. Oryginał pozostaje bez zmian.
`QCSCRATCH=$TMPDIR`. Wynik to `<wejście>.log`; wcześniejszy log trafia do `.old`.

`--save` zachowuje scratch w `<wejście>.chk/` i używa istniejącego katalogu
do restartu z `SCF_GUESS READ`. Domyślnie: 16 rdzeni, 32 GiB, 72 godziny
i `shm:100g`; dla dużych zadań wybierz scratch jawnie.
Instalację wybiera `QC_HOME_PATTERN` lub moduł `qchem`.

## Psi4 + OEPDev

```bash
Psi4oep -c 8 -m 32 -t 24 calculation.py
Psi4oep --env /path/to/psi4-environment.sh -c 8 calculation.in
Psi4oep --args '--methods cis,tda-hf' scan.py
```

Wejściem może być skrypt PsiAPI `.py` lub plik Psithon `.in`.
Obliczenie działa w katalogu wejścia z `PSI_SCRATCH=$TMPDIR`.
Standardowy zapis to `<wejście>-<id>.log`; Psithon zapisuje też `<wejście>.out`.
Domyślnie: osiem wątków, 32 GiB i 24 godziny.

Launcher narzuca wątki z `-c` i pamięć równą 90% `-m`, zastępując
`set_num_threads()`/`set_memory()` w skrypcie. `PSI4OEP_HONOR_INPUT=1`
wyłącza to zachowanie; ustawienia natywne muszą mieścić się w przydziale.
`--mem-frac P` zmienia udział pamięci. `--args` obsługuje `%c` dla rdzeni
oraz `%M` dla całkowitej wartości pamięci Psi4 w GiB.

`-v 1.11` wybiera `$HOME/PD/opt/psi4/psi4-oepdev-1.11.sh`, a `1.11-dev`
odpowiednie środowisko rozwojowe. Inną instalację wskazuje `--env PLIK`.
Środowiska te zapewnia się niezależnie od qjob.

Oba adaptery korzystają ze wspólnej kolejności konfiguracji qjob.
W WCSS zob. [przewodnik zasobów](README-WCSS.pl.md), zwłaszcza koszt RAM dla `shm`.
