# GAMESS US / EDS

[English](README-GAMESS.md) | [Polski](README-GAMESS.pl.md)

`Gamess` uruchamia jednowęzłowy adapter sockets/DDI dla GAMESS US z narzędziami
EDS. Domyślny program to `gamess.eds.x`. Instalacja musi też zawierać `ddikick.x`,
`gms-files.bash`, `auxdata/`, `tools/eds/eds_checkpoint.py`
i `tools/eds/eds_results.py`. Zwykła instalacja GAMESS bez tych narzędzi nie
wystarczy. GAMESS, narzędzia EDS i dostęp do instalacji zapewnia się osobno.

```bash
Gamess -c 4 -m 8 -t 2 calculation.inp
Gamess -c 2 -m 4 -C 'calculation.F10 geometry.xyz' calculation.inp
Gamess -c 2 -m 4 --extbas custom-basis.lib calculation.inp
Gamess --debug calculation.inp
```

`-c` określa procesy obliczeniowe DDI. Jeden `ddikick.x` uruchamia procesy
GAMESS i serwery danych; BLAS używa jednego wątku na proces.
`-m` jest łączną pamięcią węzła w GiB. Adapter nie zmienia `MWORDS`, `MEMORY`
ani `MEMDDI`. Słowo GAMESS zajmuje osiem bajtów; `MWORDS`/`MEMORY` przypada na
proces obliczeniowy, a `MEMDDI` jest łączną pulą DDI. Jawna deklaracja
przekraczająca 80% `-m` jest odrzucana, aby zostawić zapas na pozostałą pamięć.

Zgłaszaj z katalogu wejścia, używając prostej nazwy `.inp` bez spacji.
Konwencjonalne pliki restartu `<nazwa>.Fxx` trafiają do prywatnego scratcha.
Ich skopiowanie nie ustawia opcji restartu w wejściu GAMESS.
Wyniki wracają do `<nazwa>-qjob-<host>-<id>/`: wejście, log programu,
`stderr.log`, punch `.dat`, `run.json`, `results.json` i pozostałe pliki tekstowe.
Duże binarne pliki robocze pozostają w scratchu. Po błędzie wyniki tekstowe
wracają, a scratch pozostaje; `--clean-tmp false` zachowuje go też po sukcesie.
WCSS może usunąć scratch po zakończeniu przydziału.

`-v NAZWA` wybiera `gamess.NAZWA.x`. Instalację wskazuje `GAMESS_ROOT`
w `~/.config/qjob/gamess.conf`. Publiczny profil WCSS oczekuje
`$HOME/PD/opt/GAMESS/2024R2P1-EDS-2.9.0`, ładuje skonfigurowane GCC,
ILP64 OpenBLAS i Python, a domyślnie wybiera `bem2-cpu-short`.
Dostosuj ścieżkę i grant do własnej instalacji. Sprawdź moduły i biblioteki
na docelowej partycji. Opublikowany adapter używa sockets/DDI, a nie launchera MPI.

`--checkpoint DIR` zapisuje ukończone konfiguracje EDS, a `--resume DIR`
wznawia obliczenie. Checkpointy w `DIR/<nazwa>` wymagają trwałego miejsca,
np. PD w WCSS. Wejście, kompilacja i liczba procesów muszą być zgodne.
Zakres walidacji numerycznej i restartu opisują `TEST_RESULTS_2.9.md`
i `README_EDS_2.9.md` z instalacji EDS.

Polecenie instaluje `bash site/install-commands.sh --profile wcss Gamess`.
`bash tests/test_gamess.sh` używa atrap i nie zastępuje testu rzeczywistej instalacji.
