# Wdrożenie qjob na innym klastrze ze Slurmem

[English](new-cluster.md) | [Polski](new-cluster.pl.md)

Zwykle wystarczy skonfigurować partycje, moduły i scratch nowego miejsca,
a następnie sprawdzić używane aplikacje. Zmiany adapterów nie powinny być potrzebne.
Przykład poniżej dotyczy **ORCA dla jednego użytkownika**, bez praw administratora.
Przykładowe wartości zastąp danymi z dokumentacji swojego centrum.

## 1. Sprawdź środowisko docelowe

Ustal partycję, grant, limity CPU/pamięci, skrypt inicjalizacji modułów, dokładną
nazwę modułu programu i zgodny stos MPI. Sprawdź, czy Slurm zapewnia zapisywalny
`$TMPDIR` osobny dla zadania, ile ma miejsca i kiedy jest usuwany.
Programy i licencje muszą być już dostępne.

Użyj `sinfo` i `scontrol show partition`. Jeżeli moduły nie działają na serwerze
dostępowym, sprawdź `module avail` w przydziale obliczeniowym.
Moduł `ORCA` w jednym centrum może mieć inną nazwę i wersję w drugim.

## 2. Zainstaluj polecenie i wybierz osobną konfigurację

```bash
git clone https://github.com/rgora/qjob.git "$HOME/.local/share/qjob"
bash "$HOME/.local/share/qjob/site/install-commands.sh" Orca
export PATH="$HOME/.local/bin:$PATH"
unset QJOB_PROFILE
export QJOB_USER_CONFIG_DIR="$HOME/.config/qjob/mycluster"
mkdir -p "$QJOB_USER_CONFIG_DIR"
```

Jeżeli qjob jest już zainstalowany, wykorzystaj istniejącą kopię repozytorium.
PATH i wybór konfiguracji dodaj do ustawień powłoki **na docelowym klastrze**.
Nie wybieraj `wcss` ani `local`: pierwszy wnosi ustawienia WCSS, a drugi omija
Slurma. Osobny katalog oddziela grant i ścieżki tego klastra od innych środowisk.

Utwórz `$QJOB_USER_CONFIG_DIR/qjob.conf` (istniejący plik edytuj):

```bash
QJOB_SITE=mycluster
run_local=0
partition=cpu                      # Wpisz rzeczywistą partycję
account=MY_PROJECT                 # Wpisz grant lub zostaw puste, jeśli zbędny
nodes=1
cores=4
memory=8                           # Łączne GiB na węzeł
time_limit=1
storage=''
clean_tmp=success
QJOB_STORAGE_GRES=false             # GRES storage WCSS nie jest przenośny
QJOB_MODULE_INIT=/etc/profile.d/lmod.sh  # Wpisz skrypt inicjalizacji centrum
QJOB_MODULEPATH=''                 # Tylko dla dodatkowego drzewa modułów
QJOB_SCRATCH_ROOT=''               # TMPDIR zadania; przy jego braku qjob użyje /tmp
QJOB_SLURM_HINT=''
QJOB_MAX_NODES=1
QJOB_MAX_CORES=0                    # 0: brak limitu qjob; limity Slurma nadal działają
QJOB_MAX_MEMORY=0
QJOB_DISPATCH_HOST=''
```

Przed dużymi obliczeniami centrum musi zapewnić odpowiedni scratch.
Przy `QJOB_SCRATCH_ROOT=/scratch/$USER` katalog nadrzędny musi wcześniej istnieć
i być zapisywalny na każdym dopuszczonym węźle; qjob tworzy prywatny podkatalog.
Gdy `QJOB_STORAGE_GRES=false`, `-s local:100g` **nie rezerwuje** przestrzeni.
Jeżeli centrum wymaga rezerwacji dysku, użyj jego właściwego mechanizmu.

## 3. Skonfiguruj aplikację

Utwórz `$QJOB_USER_CONFIG_DIR/orca.conf`:

```bash
ORCA_MODULE=ORCA                   # Wpisz rzeczywistą podstawową nazwę modułu
version=6.1.1                     # Przykład: ładuje ORCA/6.1.1
ORCA_MODULE_TEMPLATE=''
ORCA_BINARY=''
ORCA_PURGE_MODULES=true
ORCA_BIND_ALLOCATION=false        # Włącz dopiero po sprawdzeniu cgroup danego centrum
```

Dla nazwy `ORCA/6.1.1-gompi-2023b` ustaw
`ORCA_MODULE_TEMPLATE='ORCA/%v-gompi-2023b'`. Alternatywnie
`ORCA_BINARY=/pelna/sciezka/do/orca` pomija moduły; zgodne MPI i biblioteki
muszą wtedy być dostępne w środowisku zadania.
Inne aplikacje mają własne ustawienia. Korzystaj z ich instrukcji
oraz `site/*.conf.example`, dostosowując ścieżki, moduły i scratch do nowego miejsca.

## 4. Sprawdź przed właściwymi obliczeniami

Przygotuj małe poprawne wejście i sprawdź wygenerowany skrypt:

```bash
Orca --help
Orca --debug -c 2 -m 4 -t 00:10:00 small.inp > check-job.sh
bash -n check-job.sh
sbatch --test-only check-job.sh
Orca -c 2 -m 4 -t 00:10:00 small.inp
```

Sprawdź kod zakończenia rzeczywistego zadania, wersję programu, liczbę procesów
MPI, lokalizację scratcha i zwrócone wyniki. Potwierdź też zwrot diagnostyki
po błędzie. `sbatch --test-only` sprawdza akceptację przez kolejkę, a nie dostępność
programu ani poprawność obliczenia. `bash tests/run.sh` sprawdza qjob z atrapami.

Przy instalacji współdzielonej administrator umieszcza analogiczne ustawienia
w `/etc/qjob/qjob.conf` i `/etc/qjob/orca.conf`, kod w `/opt/qjob`, a polecenia
udostępnia przez `site/install-commands.sh --bin-dir /usr/local/bin`.
Osobiste granty pozostają w konfiguracji użytkowników. Wielokrotnie używany
profil można też zapisać w `profiles/mycluster/` i wybrać przez
`export QJOB_PROFILE=mycluster`, gdy istnieje już w repozytorium. Polecenia
instaluj wtedy bez opcji instalatora `--profile`.
Kolejność konfiguracji opisuje [główna instrukcja](../README.pl.md).
