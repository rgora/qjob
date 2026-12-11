# Zasoby WCSS i dobór parametrów zadania

[English](README-WCSS.md) | [Polski](README-WCSS.pl.md)

Stan sprawdzony **10 grudnia 2026 r.** przez `sinfo`, `scontrol` oraz odczyt
modułów w zadaniach obliczeniowych na Lem i Bem2. Zasoby i limity mogą się
zmieniać; poniżej podano polecenia do ich ponownego sprawdzenia.
To instrukcja korzystania z qjob, a nie gwarancja zasobów konkretnego grantu.

## Lem czy Bem2?

Oba systemy są dostępne przez `ui.wcss.pl`, a wybiera je opcja `-p`.
Profile aplikacji qjob dla WCSS, także GAMESS, wskazują **Lem**.
Konfiguracja miejsca lub użytkownika może to zmienić. GAMESS domyślnie używa
sockets/DDI; MPI wybiera się jawnie dla dużych układów, rezerwując 2N zadań dla N procesów obliczeniowych. Nazwa klastra rozliczeniowego Slurma `bem2` może pojawiać się także
przy zadaniach Lema; sprzęt identyfikuj po partycji i węźle.

Lem jest zwykłym wyborem dla zadań wymagających dużo pamięci i lokalnego NVMe.
Bem2 nadaje się także do mniejszych zadań, jeśli dostępne są wymagane moduły
i biblioteki. Zmiana `-p` nie dostosowuje pozostałych ustawień: Bem2 ma mniej
RAM i nie udostępnia GRES `storage:local` w sprawdzonych partycjach CPU.

| Typ węzła obliczeniowego | CPU udostępnione Slurmowi | Skonfigurowany RAM | Scratch zgłaszany przez Slurma |
|---|---:|---:|---|
| Lem CPU | 128 (2 × AMD EPYC 9554, po 64 rdzenie) | 1 543 413 MiB, około 1,5 TiB | NVMe `1700G` **lub** `3400G`; SHM `1430G`; wspólny Lustre |
| Lem GPU | 64 | 1 030 000 MiB, około 1 TiB | Lokalny `7000G`; SHM `955G`; Lustre; cztery GPU Hopper |
| Bem2 CPU, mniejszy RAM | 48 (2 × Xeon Platinum 8268, po 24 rdzenie) | 190 464 MiB (186 GiB) | SHM `177G`; wspólny Lustre |
| Bem2 CPU, większy RAM | 48 | 384 000 MiB (375 GiB) | SHM `357G`; wspólny Lustre |

Są to pojemności skonfigurowane, a nie wolne zasoby ani przydział zadania.
Slurm rezerwuje też pamięć dla systemu: sprawdzone węzły CPU Lema mają
`MemSpecLimit=77171` MiB, co zostawia około **1432 GiB** przed innymi przydziałami.
Fizyczne 1,5 TB RAM nie oznacza zatem, że można zgłosić `-m 1500`.
Zwykłe partycje CPU udostępniają jeden CPU na rdzeń fizyczny; interaktywne
węzły Bem2 mogą udostępniać 96 CPU logicznych zamiast 48 rdzeni.

WCSS opisuje węzły GPU Lema jako wyposażone w cztery NVIDIA H100 z 96 GB
na akcelerator. GPU rezerwuje się osobno od `-c`; wybór partycji GPU nie
przekształca programu CPU w program GPU.
[Infrastruktura WCSS](https://wcss.pl/kdm/)

## Partycje

| Partycja | Sprawdzony maksymalny czas | Zastosowanie |
|---|---:|---|
| `lem-cpu-short` | 3 dni | Obliczenia CPU do 72 godzin |
| `lem-cpu-normal` | 21 dni | Dłuższe obliczenia CPU |
| `bem2-cpu-short` | 3 dni | Mniejsze zadania CPU ze zgodnym oprogramowaniem |
| `bem2-cpu-normal` | 21 dni | Dłuższe obliczenia CPU na Bem2 |
| `lem-cpu-interactive`, `bem2-cpu-interactive` | 6 godzin | Przygotowanie i testy interaktywne |
| `lem-gpu-short` | 3 dni | Programy GPU z jawną rezerwacją GPU |
| `lem-gpu-normal` | 7 dni | Dłuższe obliczenia GPU |
| `lem-gpu-interactive` | 6 godzin | Interaktywna praca z GPU |

Grant i QoS mogą nakładać niższe limity. Partycje short i normal współdzielą
węzły, więc ich liczebności nie należy sumować. W sprawdzonym stanie Lem CPU
short/normal obejmował 185/139 węzłów, a Bem2 CPU 96/48.
To datowany stan konfiguracji kolejki, nie stała liczba wszystkich maszyn.

Przy zmianie środowiska wybieraj jawnie partycję i własny grant:

```bash
Orca -p lem-cpu-short -A TWOJ_PROJEKT -c 8 -m 32 -s local:40g -t 24 water.inp
Orca -p bem2-cpu-short -A TWOJ_PROJEKT -c 8 -m 32 -s lustre:40g -t 24 water.inp
```

Moduł ORCA 6.1.1 został poprawnie załadowany na obu systemach.
`OpenMolcas/25.06-openmpi-kdm` był natomiast dostępny na Lem, ale nie występował
na sprawdzonej liście modułów Bem2. Bem2 oferował inne kompilacje OpenMolcas;
ich wybór wymaga sprawdzenia zależności i zgodności, nie tylko zmiany `-p`.
Profil ORCA dla WCSS wskazuje teraz jawnie `lem-cpu-short`.

## Dobór `-c` i `-m`

`-c` oznacza rdzenie na węzeł, zwykle procesy MPI lub wątki OpenMP.
`-m` to **łączna pamięć węzła w GiB**, nie pamięć na proces.
Są to niezależne żądania. Skalowanie i pamięć często ograniczają użyteczną
równoległość wcześniej niż liczba rdzeni maszyny.

Poniższe wartości są punktem wyjścia do pomiarów, a nie ustawieniami domyślnymi
ani gwarancją, że dowolny układ zmieści się w pamięci:

| Zadanie | Początkowe `-c` | Wstępny budżet pamięci `-m` |
|---|---:|---:|
| Krótki test instalacji / mała cząsteczka | 2–4 | 4–16 |
| Niewielkie HF/DFT lub optymalizacja | 8 | 32–64 |
| Większe obliczenie równoległe | 16–32 | 64–256 |
| Zadanie o potwierdzonym dużym zapotrzebowaniu na RAM Lema | 32–64 | 512–1300, według oszacowania |

Przed rezerwacją 64 lub 128 rdzeni porównaj 8, 16 i 32 na reprezentatywnym
wejściu, uwzględniając czas CPU i operacje dyskowe. Wiele niezależnych zadań
może dać większą przepustowość niż jedno duże. Natywne deklaracje pamięci muszą
mieścić się w rezerwacji Slurma. W ORCA `%maxcore` przypada na proces:
przy `-c 16 -m 64` ustawienie `%maxcore 3000` oznacza nominalnie 48 000 MB
i zostawia zapas na inne alokacje. Ostrzeżenie qjob powyżej 90% nie gwarantuje,
że mniejsza deklaracja na pewno wystarczy.

Gaussian dostaje 80% `-m`, a OpenMolcas 80% podzielone między procesy MPI.
Inne adaptery mogą pozostawiać pamięć w wejściu bez zmian.
Stosuj instrukcję danego programu zamiast przenosić wzór pamięci z innego.

## Scratch: NVMe, SHM czy Lustre?

| Opcja qjob | Nośnik | Zalecenie |
|---|---|---|
| `-s local:100g` | Dysk lokalny, NVMe na CPU Lema | Zwykły wybór dla intensywnego I/O i dużego RAM |
| `-s shm:20g` | System plików w RAM | Niewielkie dane tymczasowe przy dostatecznym zapasie RAM |
| `-s lustre:100g` | Wspólny równoległy system plików | Scratch dyskowy Bem2 lub dane nieodpowiednie dla lokalnego dysku |

SHM korzysta z fizycznego RAM. WCSS uwzględnia rezerwowany SHM dodatkowo do
pamięci programu. Domyślne `-m 200` i `shm:400g` profilu ORCA oznaczają więc
znacznie większy koszt RAM niż 200 GiB. Nie łącz pamięci bliskiej pojemności
węzła z setkami GB SHM. Wybierz wtedy lokalny NVMe i odpowiednio dużo miejsca
na całki oraz restarty.

Węzły CPU Lema zgłaszają `local:1700G` albo `local:3400G`, czyli warianty
scratcha około 1,7/3,4 TB. Żądanie powyżej 1700G wybiera większy wariant bez
wskazywania nazwy hosta. Dla obliczenia, którego zmierzone potrzeby uzasadniają
taką rezerwację:

```bash
Orca -p lem-cpu-normal -A TWOJ_PROJEKT -c 64 -m 1300 -s local:3000g -t 240 large.inp
```

Zadanie wymaga węzła z co najmniej 3000G lokalnego scratcha; nie rezerwuje całych
3400G. Może czekać dłużej, bo pasuje mniej węzłów. Pojemność dysku jest dzielona
między przydziały, dlatego zadeklaruj potrzebną ilość.
Partycje CPU Bem2 nie zgłaszały dysku lokalnego: przed zgłoszeniem zmień
profilowe `local:...` na `lustre:...` lub odpowiednio małe `shm:...`.

Wejścia i zwrócone wyniki przechowuj w trwałym katalogu projektu (PD).
`$TMPDIR` jest tymczasowy; `--clean-tmp false` nie wyłącza sprzątania WCSS
po zakończeniu przydziału. Potrzebne restarty i diagnostykę kopiuj na PD,
dopóki są dostępne. Unikaj obliczeń na `ui` i intensywnego scratcha w home.

## Ponowne sprawdzenie zasobów i zgłoszenia

Na `ui`:

```bash
sinfo -o '%P %l %D %c %m %G'
scontrol show partition lem-cpu-short
scontrol show node NAZWA_WEZLA
sacctmgr show assoc user="$USER" format=Cluster,Account,Partition,QOS
Orca --debug -p lem-cpu-short -c 8 -m 32 -s local:40g water.inp > check-job.sh
sbatch --test-only check-job.sh
```

`--debug` i `sbatch --test-only` nie uruchamiają obliczenia. Drugie polecenie
sprawdza akceptację i szacowany start w kolejce, a nie dostępność modułów,
wydajność scratcha lub zbieżność numeryczną. Moduły sprawdzaj **w przydzielonej
sesji obliczeniowej**:

```bash
source /usr/local/sbin/modules.sh
module avail ORCA OpenMolcas turbomole
module show ORCA/6.1.1-gompi-2023b-avx2
```

Po zakończeniu użyj `sacct -j JOBID --format=JobID,State,Elapsed,AllocCPUS,ReqMem,MaxRSS`,
a dla uruchomionych kroków `sstat`. `MaxRSS` dotyczy zadania/kroku/procesu,
a nie sumy wszystkich procesów MPI ani pełnego maksimum całego obliczenia.
Przed zmniejszeniem rezerwacji uwzględnij też raport pamięci programu.

[Instrukcja Slurma WCSS](https://man.e-science.pl/pl/kdm/slurm)
i [opis sbatch](https://slurm.schedmd.com/sbatch.html) wyjaśniają opcje
kolejki i zasady miejsca. Sprawdź je ponownie po zmianach klastra.
