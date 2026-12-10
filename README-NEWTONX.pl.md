# Newton-X przez qjob

[English](README-NEWTONX.md) | [Polski](README-NEWTONX.pl.md)

`Newtonx` uruchamia jeden przygotowany katalog na zadanie. Pakiet Newton-X 26a
zawiera NX-CS i NX-NS. Sterownik trajektorii działa szeregowo; rezerwowane CPU
są dostępne dla programu chemii kwantowej. Dopasuj jego wejście, równoległość
i pamięć do rezerwacji.

```bash
Newtonx -c 4 -m 8 -t 24 --backend orca nx_moldyn    # NX-NS
Newtonx -c 4 -m 8 -t 24 --backend orca moldyn.pl    # NX-CS
Newtonx --local nx_geninp
Newtonx --local icinp
Newtonx -c 1 -m 4 initcond.pl
```

`--local` pracuje w bieżącym katalogu i dopuszcza wejście interaktywne.
Zadanie wsadowe kopiuje katalog, rozwiązując dowiązania symboliczne, do scratcha
i zwraca pliki do `<katalog>-qjob-<id>/`. Zapis programu to `stdout.log`
i `stderr.log`. Poprzednie wyniki, logi Slurma i wygenerowane skrypty są pomijane
przy kopiowaniu wejścia. Po błędzie wyniki wracają, a scratch pozostaje.
Restart przygotuj odpowiednim narzędziem Newton-X w zwróconym katalogu.

Backendy: `none` (domyślnie, np. modele analityczne), `orca`, `turbomole`,
`openmolcas`, `bagel`. Wybór ładuje moduł i ustawia zmienne interfejsu,
ale nie zmienia wejścia programu. `--modules 'Modul/wersja ...'` ładuje dodatkowe
moduły. Ścieżki i moduły ustaw w `/etc/qjob/newtonx.conf`, profilu lub
`~/.config/qjob/newtonx.conf`. Jedna trajektoria używa jednego węzła;
zespoły trajektorii zgłaszaj osobno. Dispatcher global nie obsługuje zadań katalogowych.

Instalacja współdzielona używa modułu `Newton-X/26a`. Profil WCSS oczekuje
`$HOME/PD/opt/Newton-X/26a`; inną ścieżkę ustawia `NX_ROOT`.
Własny grant wskaż w konfiguracji lub przez `-A`; domyślna kolejka to
`lem-cpu-short`. Backend wymaga własnego wejścia i zgodnej instalacji.
Jego wybór nie potwierdza wszystkich kombinacji metody i interfejsu.
