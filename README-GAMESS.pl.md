# GAMESS US / EDS

[English](README-GAMESS.md) | [Polski](README-GAMESS.pl.md)

`Gamess` uruchamia GAMESS US z narzędziami EDS na jednym węźle,
w wariancie sockets/DDI lub MPI/DDI. Domyślny program to `gamess.eds.x`.
Instalacja musi też zawierać
`gms-files.bash`, `auxdata/`, `tools/eds/eds_checkpoint.py`
i `tools/eds/eds_results.py`. Zwykła instalacja GAMESS bez tych narzędzi nie
wystarczy. Wariant sockets wymaga ponadto `ddikick.x`. MPI wymaga przydziału
Slurma i zgodnego launchera (`srun` z PMIx albo natywnego `mpirun`) oraz narzędzi
EDS obsługujących `--launcher-kind mpi` i `--require-complete`.
GAMESS, narzędzia EDS i dostęp do instalacji zapewnia się osobno.

```bash
Gamess -c 4 -m 8 -t 2 calculation.inp
Gamess -c 2 -m 4 -C 'calculation.F10 geometry.xyz' calculation.inp
Gamess -c 2 -m 4 --extbas custom-basis.lib calculation.inp
Gamess --debug calculation.inp
```

`-c` określa procesy obliczeniowe DDI. Wariant sockets używa `ddikick.x`,
a MPI rezerwuje **2N zadań Slurma** dla N procesów obliczeniowych i N serwerów
danych, domyślnie uruchamianych przez `srun --mpi=pmix`. Dla `-c 16` są to 32 zadania.
Limity CPU miejsca dotyczą całej rezerwacji 2N. BLAS używa jednego wątku na proces.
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

## Solvay: EDS sockets i MPI

Na **bohr, fermi, bose i ligol** obie kompilacje EDS 2.9 są zainstalowane
we wspólnym katalogu `/opt/gamess/Jul152024R2P1/`:

| Program | Backend | Wybór |
|---|---|---|
| `gamess.eds.x` | EDS sockets/DDI | Domyślnie: `Gamess …` |
| `gamess.eds-mpi.x` | EDS MPI/DDI | Jawnie: `Gamess --ddi mpi -v eds-mpi …` |

```bash
# Domyślny EDS sockets
Gamess -c 4 -m 8 -t 24 input.inp

# Jawny wybór EDS MPI z tego samego katalogu instalacji
Gamess --ddi mpi -v eds-mpi -c 4 -m 8 -t 24 input.inp
```

**Sockets pozostaje domyślny.** MPI wybierz jawnie, gdy jest potrzebne;
samo `-v eds-mpi` nie zastępuje wymaganej opcji `--ddi mpi`.
Przy `-c 4` MPI rezerwuje osiem zadań (cztery procesy obliczeniowe i cztery
serwery danych), a `-m 8` nadal oznacza 8 GiB na cały węzeł.

Konfiguracja miejsca w `/etc/qjob/gamess.conf` zapewnia zgodne moduły
i natywny launcher `mpirun`: Intel MPI na bohr/fermi/bose oraz Open MPI
na ligol. Dla tych poleceń użytkownik nie musi zmieniać katalogu instalacji
ani ręcznie ładować innego środowiska MPI.

Na Bose pozostaje także `gamess.stock-mpi.x`, osobna kompilacja zwykłego
GAMESS MPI bez EDS. Wybiera ją `--ddi mpi -v stock-mpi`; do EDS używaj `eds-mpi`.

Oba warianty EDS sprawdzono na czterech hostach 11 grudnia 2026 r. na małych
obliczeniach kontrolnych EDS RHF/MP2 i UHF/UMP2. Testy obejmują te wejścia,
a nie wydajność i skalowanie dla dużych układów.

## Backend i instalacja

**Domyślny jest sockets** (`GAMESS_DDI=sockets`, program `gamess.eds.x`).
MPI pozostaje wariantem wybieranym jawnie dla dużych układów przez `--ddi mpi`
i wybór programu opcją `-v`. Działa na jednym węźle i wymaga przydziału Slurma,
również przy `--local`.

Dwa katalogi instalacji nie są wymagane. Zgodne kompilacje sockets i MPI mogą
współdzielić `GAMESS_ROOT`, `gms-files.bash`, `auxdata/` i narzędzia EDS,
a różnić się nazwami plików wykonywalnych, np.:

```bash
# Wspólny katalog: gamess.eds.x + ddikick.x oraz gamess.eds-mpi.x
Gamess -c 4 -m 8 input.inp
Gamess --ddi mpi -v eds-mpi -c 16 -m 128 input.inp
```

Kompilator, biblioteki uruchomieniowe, dane pomocnicze i narzędzia EDS muszą
być zgodne z obiema kompilacjami. Biblioteki MPI muszą odpowiadać programowi MPI.
Zmiana nazwy programu nie zmienia jego backendu DDI. `--gamess-root DIR` nadal
pozwala używać osobnych katalogów, gdy wymagają tego instalacje.

`GAMESS_MPI_LAUNCHER=srun` wybiera domyślne Slurm/PMIx.
`GAMESS_MPI_LAUNCHER=mpirun` pozwala użyć zgodnego natywnego launchera
obsługującego Slurma, np. Intel MPI. Właściwe moduły wybiera `GAMESS_MODULES`;
uwzględnij też wymagane przez centrum zmienne środowiska MPI. Oba tryby zachowują
rezerwację 2N w Slurmie. Zwykła kompilacja GAMESS MPI powinna mieć odrębną nazwę,
np. `gamess.stock-mpi.x`; narzędzia EDS nie dodają metod EDS do tego programu.

Opcjonalne `--ddi auto` czyta `GMS_DDI_COMM` z `install.info`; brak metadanych
oznacza sockets, a nieobsługiwana wartość jest odrzucana. Jeden `install.info`
nie opisuje wiarygodnie dwóch różnych kompilacji, dlatego we wspólnym katalogu
używaj jawnego `--ddi mpi -v eds-mpi`.

`-v NAZWA` wybiera `gamess.NAZWA.x`, a nie backend ani biblioteki MPI.
Instalację wskazuje `GAMESS_ROOT`
w `~/.config/qjob/gamess.conf`. Publiczny profil WCSS oczekuje
`$HOME/PD/opt/GAMESS/2024R2P1-EDS-2.9.0`, ładuje skonfigurowane GCC,
ILP64 OpenBLAS i Python, a domyślnie wybiera `lem-cpu-short`.
Dostosuj ścieżkę i grant do własnej instalacji. Sprawdź moduły i biblioteki
na docelowej partycji. Dla MPI ustaw `GAMESS_MODULES` zgodnie z kompilatorem,
MPI i bibliotekami danej kompilacji. Zmiana katalogu instalacji nie zmienia
modułów. Pamięć musi wystarczyć procesom obliczeniowym i serwerom danych;
`-m` pozostaje łączną rezerwacją węzła. Publiczny adapter nie wymaga prywatnych
ścieżek MPI ani osobistych grantów w kodzie.

`--checkpoint DIR` zapisuje ukończone konfiguracje EDS, a `--resume DIR`
wznawia obliczenie. Checkpointy w `DIR/<nazwa>` wymagają trwałego miejsca,
np. PD w WCSS. Wejście, kompilacja i liczba procesów muszą być zgodne.
Zakres walidacji numerycznej i restartu opisują `TEST_RESULTS_2.9.md`
i `README_EDS_2.9.md` z instalacji EDS.

Polecenie instaluje `bash site/install-commands.sh --profile wcss Gamess`.
`bash tests/test_gamess.sh` i `bash tests/test_gamess_mpi.sh` sprawdzają sockets
i MPI z atrapami. `GAMESS_TEST_TOOLS=/path/to/GAMESS/tools/eds` pozwala sprawdzić
zainstalowane narzędzia Python z atrapą launchera. Testy te nie zastępują
rzeczywistego obliczenia na docelowym klastrze.
