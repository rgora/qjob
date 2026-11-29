# GAMESS US / EDS przez qjob

Polecenia `Gamess` i `GamessEds` uruchamiają ten sam adapter GAMESS US / EDS.
Domyślna kompilacja to `gamess.eds.x` (EDS 2.9.0 / GAMESS 15 JUL 2024 R2P1).
qjob nie dostarcza programu GAMESS ani jego licencji. Instalacja musi zawierać
`gamess.eds.x`, `ddikick.x`, `gms-files.bash`, katalog `auxdata/` oraz narzędzia
`tools/eds/eds_checkpoint.py` i `tools/eds/eds_results.py` z dystrybucji EDS.
Zwykła instalacja GAMESS bez tych narzędzi nie wystarcza do użycia adaptera.

Na bohr, fermi, bose i ligol używana jest ścieżka
`/opt/gamess/Jul152024R2P1`. W WCSS profil `wcss` wskazuje domyślnie
`$HOME/PD/opt/GAMESS/2024R2P1-EDS-2.9.0`; można ją zmienić w konfiguracji
użytkownika. Dostęp do qjob nie nadaje dostępu do instalacji programu.

```bash
Gamess -c 4 -m 8 -t 0-02:00:00 obliczenie.inp
Gamess --debug -c 4 -m 8 obliczenie.inp > zadanie.sh
Gamess --local -c 2 -m 4 obliczenie.inp
```

`-c` określa liczbę procesów obliczeniowych DDI, `-m` całkowitą pamięć w GiB
rezerwowaną na węźle. Adapter obsługuje jeden węzeł i uruchamia jeden program
`ddikick.x`, który tworzy procesy GAMESS i serwery danych. BLAS pracuje na jednym
wątku na proces. Slurm może wykazywać więcej przydzielonych procesorów logicznych
na hoście z SMT; liczba procesów obliczeniowych DDI odpowiada `-c`.

Skrypt nie zmienia wejścia, w tym `MWORDS`, `MEMORY`, `MEMDDI` i zbieżności.
W GAMESS 64-bitowe słowo zajmuje 8 bajtów. Pamięć `MWORDS`/`MEMORY` przypada na
każdy proces obliczeniowy, a `MEMDDI` jest łączną pulą DDI. Jeżeli jawnie zadana
pamięć przekracza 80% rezerwacji, adapter odrzuca zgłoszenie. Ten wstępny test
pozostawia zapas na pozostałą pamięć programu i nie zastępuje limitu Slurm.

Pliki pomocnicze i baza zewnętrzna:

```bash
Gamess -c 2 -m 4 -C 'obliczenie.F10 geometria.xyz' obliczenie.inp
Gamess -c 2 -m 4 --extbas moja-baza.lib obliczenie.inp
```

Pliki restartu z konwencjonalnymi nazwami `<nazwa>.Fxx` są przenoszone do prywatnego
katalogu roboczego. Plik `.inp` ma mieć prostą nazwę bez spacji; polecenie należy
wywołać w katalogu z wejściem. Samo skopiowanie pliku restartu nie ustawia opcji
restartu w wejściu GAMESS.

Wyniki trafiają do `<nazwa>-qjob-<host>-<id>/` w katalogu zgłoszenia. Zawierają
wejście, `<nazwa>.log`, `stderr.log`, punch `.dat` i inne pliki tekstowe GAMESS.
Każde zadanie ma osobny scratch (na lokalnych klastrach pod `/scratch/qjob`,
a WCSS zgodnie z wybranym typem storage); binarne pliki robocze nie są
kopiowane po powodzeniu. Przy błędzie wyniki tekstowe są kopiowane, zadanie kończy
się błędem, a scratch pozostaje do diagnostyki. Jego ścieżka jest w `slurm-<id>.out`.
Można także użyć wspólnej opcji qjob `--clean-tmp never`.

Inną kompilację wybiera `-v NAZWA` (`gamess.NAZWA.x`). Lokalizację instalacji można
ustawić przez `GAMESS_ROOT` w środowisku lub pliku konfiguracyjnym `gamess.conf`
używanym przez qjob. Instalacja na innym hoście wymaga tam zgodnej kompilacji
GAMESS/DDI oraz konfiguracji qjob dla kolejki. Adapter nie korzysta z MPI ani
starych skryptów PBS.

Instalacja poleceń na lokalnym klastrze (po zainstalowaniu GAMESS i qjob):

```bash
sudo bash /opt/qjob/site/install-commands.sh --bin-dir /usr/local/bin Gamess GamessEds
# Przykład ustawień: site/gamess.conf.example -> /etc/qjob/gamess.conf
```

Checkpointy EDS zapisuje `--checkpoint DIR`; `--resume DIR` wznawia zgodny
stan z `DIR/<nazwa>`. Katalog powinien być trwały, np. na PD w WCSS.
Scratch WCSS może zostać usunięty po zakończeniu przydziału.
Wejście, kompilacja i liczba procesów muszą pozostać zgodne.
Wyniki zawierają również `run.json` i `results.json`.

WCSS: profil ładuje GCC 13.3.0, OpenBLAS ILP64 seq-iface64 i Python 3.12.3;
domyślna partycja to `bem2-cpu-short`. Grant należy ustawić samodzielnie:

```bash
bash site/install-commands.sh --bin-dir "$HOME/.local/bin" --profile wcss Gamess GamessEds
mkdir -p "$HOME/.config/qjob"
# W ~/.config/qjob/qjob.conf:
# account='TWÓJ_GRANT'
# W ~/.config/qjob/gamess.conf, jeśli instalacja znajduje się gdzie indziej:
# GAMESS_ROOT='/pełna/ścieżka/do/GAMESS'
Gamess -A TWÓJ_GRANT -c 4 -m 8 obliczenie.inp
```

Instalacja współdzielona musi być dostępna także na węźle obliczeniowym.
Nie należy kopiować do konfiguracji cudzego grantu. Lokalne klastry korzystają
z własnych ustawień `/etc/qjob/qjob.conf`; nie ustawiaj tam profilu `wcss` ani
`local`, jeśli zadanie ma trafić do Slurma.

Testy qjob są samodzielne i używają atrap programu oraz narzędzi EDS:

```bash
bash tests/run.sh
```

Dodatkowy test adaptera z rzeczywistymi narzędziami Python EDS, nadal z atrapą
programu GAMESS:

```bash
GAMESS_TEST_TOOLS=/ścieżka/GAMESS/tools/eds bash tests/test_gamess.sh
```

Sprawdza on zasoby Slurma, limit pamięci, pliki pomocnicze, zachowanie wejścia,
wyniki i metadane, błędy DDI oraz zachowanie scratch po błędzie. Nie zastępuje
obliczenia kontrolnego rzeczywistym programem GAMESS na docelowym hoście.
Pełne wyniki numeryczne i zakres restartu opisują TEST_RESULTS_2.9.md
oraz README_EDS_2.9.md dostarczone z GAMESS.
