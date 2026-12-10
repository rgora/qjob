# Delaware SAPT2020

[English](README-SAPT.md) | [Polski](README-SAPT.pl.md)

`Sapt` zgłasza jednowęzłowe obliczenie Delaware SAPT, domyślnie przez interfejs
SAPT-fastdf do ORCA 6. Natywny interfejs wybiera `--backend native`.
SAPT i ORCA instaluje się osobno, na warunkach ich licencji; qjob nie zawiera
tych programów. Domyślna instalacja backendu ORCA to
`/opt/sapt/SAPT2020.3-ORCA6-mq256`, a w WCSS
`$HOME/PD/opt/SAPT/SAPT2020.3-ORCA6-mq256`.

```bash
Sapt -c 2 -m 8 -t 2 water.sapt
Sapt --backend orca -c 2 -m 8 -t 2 water.sapt
Sapt --backend native -c 1 -m 8 -t 2 HF2P.data
Sapt --sapt-root /path/to/SAPT2020.3-ORCA6-mq256 -c 2 -m 16 example.sapt
```

Wariant `-mq256` zwiększa limit kompilacji do `MAXQUAD=256` i zastępuje stałe
50-punktowe bufory w `df/auxdisp.F` i `cks/cksdispind.F` buforami zależnymi
od `MAXQUAD`. Sama zmiana parametru bloku wspólnego nie wystarcza: wszystkie
zależne biblioteki i programy wymagają wspólnej kompilacji w osobnym katalogu.
Liczbę punktów właściwego obliczenia ustala `cks_quadrature_points`, np.
`cks_quadrature_points 256`. Wyższy limit nie zmienia ustawień wejścia ani
nie potwierdza zbieżności kwadratury.

## Wejścia i backendy

Nazwa pliku nie wybiera backendu: `nameP.data` wymaga `--backend native`.
Zgłaszaj ten plik z katalogu zawierającego odpowiadające mu wejścia SCF i całek.
Pliki o prefiksie `name` i końcówkach `.intinp`, `.scfinp`, `.inp`, `.dal`, `.mol`
są kopiowane automatycznie; dodatkowe pliki baz i danych wskaż przez `-C`.
`--sapt-mode` przyjmuje `scfcp` (domyślnie), `nocp` lub `noscfcp` i dotyczy
wyłącznie backendu natywnego. Dostarczana instalacja obejmuje ATMOL1024;
pozostałe interfejsy wymagają osobnej konfiguracji i sprawdzenia.

Backend ORCA przyjmuje wejście SAPT-fastdf `name.sapt`, a nie zwykłe wejście
ORCA. Metodę, bazę orbitalną i pomocniczą, pamięć oraz równoległość określa
plik `.sapt`. `nprocs` i `orca_nprocs` muszą mieścić się w rezerwacji `-c`;
`orca_nprocs -1` przejmuje `nprocs`. Adapter sprawdza jawne deklaracje wątków.
Slurm rezerwuje jedno zadanie wielowątkowe. Open MPI rozmieszcza procesy ORCA
wewnątrz tego przydziału przy wyłączonym przypinaniu, bez zwiększania liczby
zarezerwowanych CPU i bez ograniczania MPI do jednego slotu zadania Slurma.

`SAPT_ORCA_ROOT` i opcjonalne `SAPT_ORCA_MODULES` określają instalację ORCA
niezależnie od backendu natywnego. `--sapt-root` zmienia katalog wybranego
backendu dla jednego wywołania. Integracja ORCA 6 eksportuje orbitale przez
`orca_2json`; nie odczytuje zależnych od wersji przesunięć w pliku GBW.

## Zakres i zbieżność odpowiedzi

Obecna kompilacja korzysta z oryginalnego silnika całek, ograniczonego do
momentu pędu l <= 4 zarówno w bazie orbitalnej, jak i pomocniczej.
Sprawdź bazę pomocniczą osobno: sama orbitalna baza triple-zeta nie potwierdza
obsługi. Wyższe momenty pędu wymagają kompilacji z Libint.

Dla lokalnie dostosowanej ścieżki odpowiedzi HF ustaw `functional HF`,
`exchange_fraction 1`, `grac false` i zażądaj `e2disp e2dispr` w metodzie `custom`.
`cks_quadrature_points` jest przekazywane do zewnętrznego propagatora hybrydowego.
`cks_hybrid_iterations` wybiera końcową iterację (0–10); lokalne domyślne `-1`
oznacza 10 dla pełnej wymiany HF i 0 w pozostałych przypadkach.
Przed traktowaniem wyniku jako referencji CHF sprawdź zbieżność iteracji
oraz kwadratury częstości urojonych.

Oryginalna ścieżka fastdf wybierała `auxprop.0` także po dalszej iteracji.
Takiego przybliżenia nie należy nazywać zbieżnym CHF. Lokalna adaptacja używa
wybranej końcowej iteracji dla dyspersji bezpośredniej i wymienno-dyspersyjnej.
`cks_disp_tol` nie steruje tą zewnętrzną pętlą. Do obliczeń referencyjnych
z orbitalami HF bez dopasowania wymiany użyj `orca_ex_ri_method NORI`;
późniejsze przybliżenie dopasowania w SAPT nadal zależy od bazy pomocniczej.

Zachowane checkpointy fastdf są odrzucane, ponieważ oryginalny restart nie
odtwarza wszystkich składowych energii. Zgłaszaj świeże wejście `.sapt`;
prywatny scratch qjob zapewnia takie wykonanie. Integracja ORCA 6 jest
sprawdzana przede wszystkim dla tej ścieżki HF. Funkcjonały DFT wymagają
odrębnego sprawdzenia siatek ORCA i ustawień jądra odpowiedzi.

## Zasoby i wyniki

`-c` rezerwuje wątki OpenMP na jednym węźle. BLAS używa jednego wątku,
a części szeregowe nie przyspieszą od zwiększenia `-c`. `-m` rezerwuje łączną
pamięć i nie zmienia natywnych deklaracji SAPT. Odpowiednio dobierz
`MEMSAPT`, `MEMTRAN`, `MEMCC` oraz pamięć SCF.

Wszystkie skopiowane i utworzone pliki, w tym wejścia/wyjścia ORCA, zachowane
funkcje falowe, `stdout.log` i `stderr.log`, wracają do
`<nazwa>-qjob-<host>-<id>/`. Scratch pozostaje po błędzie programu lub kopiowania.
Adapter wymaga podsumowania i znaczników ukończenia SAPT oraz wykrywa typowe
błędy podprogramów, również przy ich zerowym kodzie wyjścia. Nie potwierdza
zbieżności każdej składowej: sprawdź komunikaty i odpowiednie wyniki referencyjne.

## Natywna odpowiedź CHF

Adapter nie zmienia zwykłego SAPT w obliczenie dyspersji CHF. Odpowiednie
sterowanie odpowiedzią musi znaleźć się w wejściu. W SAPT2020.3 mechanizm
CKS/SAPT(DFT) może używać monomerów HF do odpowiedzi CHF; samo włączenie
sprzężonej indukcji tego nie zapewnia. Dozwolone ścieżki określają przykłady
i instrukcja zgodnej wersji SAPT.

Wejście ATMOL/HF CKS używa `SAPTKS=T` w `INPUTCOR` oraz `CKSDISP=T`
w namelist `SAPTDFT`. Nie przenoś przełączników korelacji wyższych rzędów
ze zwykłego przykładu SAPT do obliczenia samej odpowiedzi. Natywny `Clean`
usuwa `ksi.data`; selektor HF (`1.0`) trzeba odtworzyć po sprzątaniu, przed CKS.
Sprawdzone lokalne instalacje zawierają tę poprawkę. Osobną, niezmodyfikowaną
dystrybucję należy pod tym względem sprawdzić; qjob jej nie poprawia.

Sprawdź zbieżność kwadratury (`NQUAD`) dla układu i wymaganej precyzji.
Prawidłowe zakończenie z ustawieniem domyślnym nie jest takim testem.
Zachowuj osobno dyspersję bezpośrednią i wymienno-dyspersyjną.

## Konfiguracja

`SAPT_ROOT` i rozdzielone spacjami `SAPT_MODULES` ustaw w `/etc/qjob/sapt.conf`
lub `~/.config/qjob/sapt.conf`. `--sapt-root` zastępuje wybraną instalację.
Grant WCSS pozostaje w `qjob.conf` lub opcji `-A`.
Kompilacja WCSS używa LP64 OpenBLAS; nie zastępuj jej biblioteką ILP64 dla GAMESS.

Polecenie instaluje `bash site/install-commands.sh --bin-dir "$HOME/.local/bin" Sapt`.
W WCSS dodaj do instalatora `--profile wcss`.
