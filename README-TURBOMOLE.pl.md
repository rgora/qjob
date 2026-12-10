# TURBOMOLE

[English](README-TURBOMOLE.md) | [Polski](README-TURBOMOLE.pl.md)

Uruchamiaj w katalogu z `control`, `coord`, bazą i plikami orbitali:

```bash
Turbomole -c 4 -m 8 -t 24 ridft
Turbomole -c 4 -m 8 -t 24 jobex -ri -c 200
Turbomole --arch mpi -c 4 -m 8 ridft
```

Opcje qjob poprzedzają nazwę programu; dalsze opcje otrzymuje program.
`-c` wybiera domyślnie wątki SMP, a przy `--arch mpi` procesy MPI.
Jeden rdzeń oznacza wykonanie szeregowe. `-m` to łączna pamięć Slurma w GiB;
nie zmienia ustawień pamięci w `control`. SMP działa na jednym węźle.
Wielowęzłowe MPI wymaga zgodnej instalacji i wspólnego katalogu roboczego.

Wyniki pozostają w katalogu roboczym. `TURBOTMPDIR` wskazuje prywatny scratch.
Standardowy zapis trafia do `<katalog>_<program>.log`; poprzedni log do `.old`.
Scratch jest czyszczony zgodnie z `clean_tmp`.

```bash
Turbomole --local -c 1 x2t water.xyz > coord
Turbomole --local -c 1 define
Turbomole --env -c 4 ridft
```

`--env` wypisuje ustawienia środowiska. `--init` najpierw uruchamia `dscf`
lub `ridft`, gdy `control` zawiera `$rij`. Obliczenia wymagają gotowego `control`.
W WCSS pracę obliczeniową wykonuj w przydzielonych zasobach.

Wdrożenie Solvaya używa `TURBOMOLE/8.1` i osobnego modułu GUI `TmoleX/2027.0`.
Wersję ustawia `/etc/qjob/turbomole.conf`; dla tej instalacji ustaw
`TM_MODULE=TURBOMOLE`, `version=8.1`, `TM_PURGE_MODULES=true`.
WCSS używa modułu `turbomole` małymi literami; przed użyciem `-v` sprawdź wersje
na węźle obliczeniowym. GUI wymaga sesji X11.

`site/install-turbomole.sh` zachowuje istniejącą konfigurację.
Ustawienia osobiste umieszcza się w `~/.config/qjob/turbomole.conf`.
Dispatcher global nie obsługuje katalogowych zadań TURBOMOLE.
