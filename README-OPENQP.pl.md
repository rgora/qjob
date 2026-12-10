# OpenQP

[English](README-OPENQP.md) | [Polski](README-OPENQP.pl.md)

`Openqp` zgłasza osobne zadanie dla każdego `.inp` lub kanonicznego `.oqp`.
Domyślnie: jeden węzeł, cztery rdzenie, 8 GiB i 24 godziny.

```bash
Openqp -c 4 -m 8 -t 24 water.inp       # Jeden proces, cztery wątki OpenMP
Openqp --mpi -c 4 -m 8 water.inp       # Cztery procesy MPI, po jednym wątku
Openqp -C 'geometry.xyz restart.json' calculation.inp
Openqp --debug -c 2 water.inp
```

Wejście trafia bez zmian do prywatnego scratcha. Pliki `.xyz` i `.json` o tej
samej nazwie bazowej kopiowane są automatycznie; pozostałe wskaż przez `-C`.
Liczbę wątków ograniczają `-c` i `OMP_THREAD_LIMIT`; wielowątkowy BLAS jest
wyłączony, aby uniknąć zagnieżdżonej równoległości. MPI wymaga zgodnej kompilacji.

Wyniki wracają do `<nazwa>-qjob-<id>/`: wejście, log programu, `stdout.log`,
`stderr.log`, pliki JSON i inne wyniki. Ten sam katalog wraca po błędzie,
a scratch pozostaje do diagnostyki. `-B` zastępuje listę kopiowania.
`--local` wykonuje zadanie w przydzielonej sesji interaktywnej, a `--background`
uruchamia lokalne obliczenie w tle.

Profil współdzielony używa `OpenQP/1.3.1-foss-2025b`. Profil WCSS wybiera prywatną
instalację `$HOME/PD/opt/openqp/1.3.1/openqp` i wyłącza MPI.
Dla własnej instalacji ustaw `OPENQP_BINARY` w konfiguracji użytkownika.
Dostęp do polecenia qjob nie daje dostępu do oprogramowania innego użytkownika.

Instaluj przez `site/install-openqp.sh` na skonfigurowanym klastrze albo wspólny
instalator poleceń. Ustawienia aplikacji są w `/etc/qjob/openqp.conf`
i `~/.config/qjob/openqp.conf`. Testy bez OpenQP/Slurma: `bash tests/test_openqp.sh`.
