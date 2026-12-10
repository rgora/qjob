# OpenMolcas przez qjob

[English](README-OPENMOLCAS.md) | [Polski](README-OPENMOLCAS.pl.md)

```bash
OpenMolcas -c 4 -m 8 -t 24 calculation.inp
OpenMolcas --openmp -c 4 -m 8 calculation.input
OpenMolcas -C 'geometry.xyz restart.JobIph' calculation.inp
OpenMolcas --debug calculation.inp
```

`-c` jest domyślnie liczbą procesów MPI, a przy `--openmp` liczbą wątków.
`-m` rezerwuje łączną pamięć węzła w GiB. Molcas otrzymuje 80% tej pamięci
podzielone przez liczbę procesów MPI. Adapter uruchamia raz `pymolcas`,
a sterownik uruchamia programy MPI.

Pliki `.inp`/`.input` i pliki `-C` trafiają do scratcha. Względne ścieżki
w wejściu muszą wskazywać skopiowane pliki. Eksporty OpenMolcas, `JobIph`,
`JobMix`, `RunFile`, `ChVec`, HDF5 i logi wracają do
`<nazwa>-qjob-<host>-<id>/`. Duże pliki całek pozostają w scratchu.
Po sukcesie scratch jest usuwany, po błędzie zachowywany. Dodatkowe potrzebne
wyniki wyeksportuj w wejściu lub mapowaniu plików, np. EMIL `COPY` z `$WorkDir`
do `$CurrDir` dla pliku spoza standardowej listy wyników i restartu.

`pymolcas -ign` pomija pliki `molcasrc` użytkownika i instalacji.
EMIL nadal może zmienić zasoby; trzymaj jego deklaracje w granicach przydziału.

Konfiguracja współdzielona w `/etc/qjob/openmolcas.conf` wybiera
`OpenMolcas/25.06-gompi-2025b` z MPI, OpenMP, HDF5, Libxc 7, ILP64 OpenBLAS
i Global Arrays 5.8.2 (MPI two-sided). Opcjonalne DMRG, NECI i zewnętrzne
interfejsy analizy funkcji falowej nie są włączone.

Profil WCSS wybiera `OpenMolcas/25.06-openmpi-kdm` na `lem-cpu-short`.
Własny grant ustaw w konfiguracji lub przez `-A`. Przed zmianą na Bem2 sprawdź
moduły; zob. [przewodnik WCSS](README-WCSS.pl.md).
Profil ładuje także `Python-bundle-PyPI/2024.06-GCCcore-13.3.0` dla pyparsing
oraz `OpenBLAS/0.3.27-GCC-13.3.0-seq-iface64` dla ILP64. Skrypt pymolcas,
który nie ma prawa wykonania, jest uruchamiany przez Python.
Zachowanie scratcha przez qjob nie wyłącza sprzątania przydziału przez WCSS.

Na skonfigurowanym klastrze polecenie instaluje
`sudo /opt/qjob/site/install-openmolcas.sh`, zachowując istniejącą konfigurację.
