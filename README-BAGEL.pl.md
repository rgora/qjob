# BAGEL przez qjob

[English](README-BAGEL.md) | [Polski](README-BAGEL.pl.md)

`Bagel` uruchamia osobne jednowęzłowe zadanie dla każdego wejścia JSON.
Domyślnie używa `-c` procesów MPI z jednym wątkiem BAGEL/BLAS na proces.
`--openmp` wybiera jeden proces z `-c` wątkami BAGEL/BLAS.
Oba tryby startują przez `mpirun`; qjob ustawia `BAGEL_NUM_THREADS`.

```bash
Bagel -c 8 -m 16 -t 24 molecule.json
Bagel --openmp -c 8 -m 16 molecule.json
Bagel -C 'geometry.xyz previous.archive' molecule.json
```

Na klastrze współdzielonym moduł `BAGEL/1.2.2-foss-2025b` wybiera
`/etc/qjob/bagel.conf`. Kolejkę i scratch ustawia `/etc/qjob/qjob.conf`.
Po instalacji programu polecenie instaluje `sudo /opt/qjob/site/install-bagel.sh`.

Profil WCSS wybiera `BAGEL/1.2.2-foss-2021a` i `lem-cpu-short`, inicjalizując
moduły na węźle obliczeniowym. Dla jednego węzła używa transportu Open MPI 4
`ob1` z `self,vader`, aby ominąć starszy stos UCX/InfiniBand.
Polecenie zainstalowane z `--profile wcss` wybiera profil automatycznie.

```bash
Bagel -p lem-cpu-short -c 8 -m 16 -s local:40g molecule.json
Bagel -p lem-cpu-normal -c 8 -m 16 -t 96 -s local:40g molecule.json
```

Scratch `shm` powiększa rezerwację pamięci w WCSS. Dostosuj `-s`, grant `-A`
i QoS `-q` do potrzeb. `--debug` pokazuje skrypt bez zgłaszania.
Wyniki wracają do `<nazwa>-qjob-<host>-<id>/`, obejmując oryginalny JSON,
`stdout.log`, `stderr.log` i wszystkie pliki BAGEL. Nazwa hosta odróżnia takie
same numery zadań na niezależnych klastrach. Po błędzie wyniki wracają,
a scratch jest zachowywany według polityki klastra.

JSON pozostaje bez zmian. Restart i ścieżki archiwów ustaw w wejściu BAGEL;
pliki względne skopiuj przez `-C`. `-m` rezerwuje pamięć Slurma, ale nie zmienia
parametrów JSON. W przydziale interaktywnym dopasuj liczbę zadań MPI do
`--local` albo CPUs-per-task do `--local --openmp`; `--local` nie tworzy przydziału.

Opis upstream: [wykonanie i wątki BAGEL](https://nubakery.org/quickstart/how_to_run_bagel.html).
