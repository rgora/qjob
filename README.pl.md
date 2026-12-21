# qjob — obliczenia chemiczne w Slurmie i lokalnie

[English](README.md) | [Polski](README.pl.md)

qjob powstał do zgłaszania zadań chemii obliczeniowej na lokalnym klastrze
autora (Solvay) oraz we Wrocławskim Centrum Sieciowo-Superkomputerowym (WCSS).
Ustawienia środowiska są oddzielone od adapterów aplikacji, co powinno ułatwiać
dostosowanie qjob do innych środowisk korzystających ze Slurma. Konfiguracja
wybiera partycje, zasoby, scratch, moduły i ścieżki programów. Obsługiwane jest
także wykonanie lokalne bez Slurma. Programy i ich licencje trzeba
zainstalować osobno.

Wdrożenie w innym centrum opisuje [instrukcja konfiguracji nowego klastra](docs/new-cluster.pl.md).

## Instalacja

```bash
git clone https://github.com/rgora/qjob.git "$HOME/.local/share/qjob"
bash "$HOME/.local/share/qjob/site/install-commands.sh" --profile wcss
export PATH="$HOME/.local/bin:$PATH"
```

Polecenia dla WCSS korzystają z jednej kopii repozytorium. Ustawienie PATH dodaj
do konfiguracji powłoki. Własny grant wpisz w `~/.config/qjob/qjob.conf`:

```bash
mkdir -p "$HOME/.config/qjob"
printf "account='TWOJ_PROJEKT'\n" > "$HOME/.config/qjob/qjob.conf"
```

Jeżeli plik już istnieje, edytuj go zamiast nadpisywać. Grant można też podać
opcją `-A TWOJ_PROJEKT`. [Przewodnik po WCSS](README-WCSS.pl.md) opisuje Lem/Bem2,
węzły, kolejki oraz dobór pamięci i scratcha.

| Środowisko | Konfiguracja | Wykonanie |
|---|---|---|
| WCSS | Opcja instalatora `--profile wcss` | Slurm |
| Klaster zarządzany przez administratora | `/etc/qjob/*.conf` | Slurm |
| Stacja robocza macOS / Linux | Opcja instalatora `--profile local` | Lokalnie |

Profil wybiera ustawienia, ale nie instaluje aplikacji. Na klastrze administrator
może umieścić kod w `/opt/qjob`, przygotować `/etc/qjob/` według
`site/*.conf.example` i udostępnić polecenia przez
`sudo bash /opt/qjob/site/install-commands.sh --bin-dir /usr/local/bin`.
`site/install-orca.sh` przygotowuje konfigurację obsługiwanych hostów Solvaya.
Użytkownicy zgłaszają obliczenia bez sudo.

## Zgłoszenie obliczenia

```bash
Orca -p lem-cpu-short -c 8 -m 32 -s local:40g -t 24 water.inp
Gaussian -c 8 -m 32 -t 24 molecule.com
Crest -c 4 -m 8 geometry.xyz --gfn2 --quick
OpenMolcas -c 4 -m 16 calculation.inp
Orca --debug water.inp                 # Wygeneruj skrypt bez zgłaszania
```

| Opcja | Znaczenie |
|---|---|
| `-c N` | Rdzenie na węzeł; procesy MPI lub wątki zależnie od adaptera |
| `-n N` | Liczba węzłów; wiele adapterów obsługuje tylko jeden |
| `-m N` | Łączna pamięć na węzeł w GiB; Slurm otrzymuje `--mem=NG` |
| `-t H` | Godziny lub czas w formacie Slurma, np. `2-00:00:00` |
| `-p NAZWA` | Partycja Slurma |
| `-s local:40g` | Lokalny scratch dyskowy WCSS; inne typy: `shm`, `lustre` |
| `-C 'pliki katalogi'` | Pliki pomocnicze kopiowane do scratcha |
| `-B 'wzorce'` | Zastąpienie domyślnej listy kopiowanych wyników |
| `-v WERSJA` | Wersja aplikacji/modułu według danego adaptera |

Wartości domyślne pokazuje `POLECENIE --help`. Pamięć w wejściu programu zmienia
się tylko tam, gdzie opisuje to instrukcja: Gaussian dostaje 80% `-m`, a ORCA
zachowuje `%maxcore` i porównuje je z rezerwacją. Lokalizacja wyników zależy od
adaptera; sprawdź jego instrukcję przed dużym obliczeniem.

`--local` uruchamia program na bieżącej maszynie, a `--background` lokalnie
w tle. W WCSS używaj ich wyłącznie w przydzielonej sesji obliczeniowej.
Na stacji roboczej wskaż zainstalowany program lub moduł i użyj np.
`QJOB_PROFILE=local Orca --background -c 4 -m 8 water.inp`.
ORCA i instalator poleceń obsługują Bash 3.2 macOS; inne adaptery mogą wymagać Linuksa.

## Instrukcje programów

Każda instrukcja ma wersję angielską pod podstawową nazwą i polską z końcówką
`.pl.md`. Na początku każdej strony znajdują się odnośniki do obu języków.

| Polecenia | Instrukcja |
|---|---|
| `Orca` | [ORCA, także macOS](README-ORCA.pl.md) |
| `Gaussian` | [Gaussian](README-GAUSSIAN.pl.md) |
| `Gamess` | [GAMESS US / EDS: domyślne sockets, opcjonalne MPI na Solvayu](README-GAMESS.pl.md) |
| `Sapt` | [Delaware SAPT2020](README-SAPT.pl.md) |
| `Gromacs` | [GROMACS](README-GROMACS.pl.md) |
| `Turbomole` | [TURBOMOLE](README-TURBOMOLE.pl.md) |
| `Bagel` | [BAGEL](README-BAGEL.pl.md) |
| `Crest`, `Xtb` | [CREST/xTB](README-CREST-XTB.pl.md) |
| `Newtonx` | [Newton-X](README-NEWTONX.pl.md) |
| `OpenMolcas` | [OpenMolcas](README-OPENMOLCAS.pl.md) |
| `Openqp` | [OpenQP](README-OPENQP.pl.md) |
| `Cfour`, `Molpro`, `QuantumEspresso`, `Nwchem`, `Dalton`, `Cp2k` | [Programy WCSS](README-WCSS-SUITE.pl.md) |
| `Edslib` | [edslib / Psi4](README-EDSLIB.pl.md) |
| `QChem`, `Psi4oep` | [Q-Chem / Psi4+OEPDev](README-QCHEM-PSI4.pl.md) |
| `qglobal` | [Dispatcher między klastrami](README-GLOBAL.pl.md) |

`sq` pokazuje lokalną kolejkę Slurma. Wirtualna partycja `-p global` wymaga
skonfigurowanego koordynatora i jest niezależna od partycji WCSS.

## Konfiguracja i aktualizacja

Ustawienia stosowane są od najniższego do najwyższego priorytetu:

1. Wartości domyślne aplikacji w `apps/<app>.sh`.
2. `/etc/qjob/qjob.conf`, następnie `/etc/qjob/<app>.conf`.
3. Wybrany `profiles/<profil>/qjob.conf`, następnie `<app>.conf`.
4. `~/.config/qjob/qjob.conf`, następnie `<app>.conf`.
5. Opcje polecenia.

Katalogi zmieniają `QJOB_CONFIG_DIR`, `QJOB_USER_CONFIG_DIR` i `XDG_CONFIG_HOME`.
Pliki konfiguracyjne zawierają zaufany kod Bash. Własne granty i ścieżki
instalacji przechowuj we własnej konfiguracji.

Używaj gałęzi `main`. Sprawdź `git status`, zachowaj lokalne zmiany i wykonaj
`git pull --ff-only`. Aktualizacja zachowuje `/etc/qjob/` i ustawienia użytkownika.
`bash tests/run.sh` sprawdza adaptery z atrapami aplikacji i Slurma; nie potwierdza
poprawności wyników numerycznych ani dostępności programów na danym klastrze.

`bin/` zawiera polecenia, `apps/` adaptery, `lib/` obsługę zgłoszeń i wykonania,
`profiles/` ustawienia środowisk, a `site/` przykłady instalacji.

MIT; zob. [LICENSE](LICENSE).
