# Gaussian przez qjob

[English](README-GAUSSIAN.md) | [Polski](README-GAUSSIAN.pl.md)

Domyślnie Gaussian 16 działa na jednym węźle z pamięcią współdzieloną.
Instalacje bose/bohr używają `/opt/gaussian/g16`; WCSS ładuje `gaussian/16.C.02`.
Profil ligol wskazuje `Gaussian/16.C.01-NVHPC-21.3`.

```bash
Gaussian -c 8 -m 16 -t 24 molecule.com
Gaussian -c 8 -m 16 -C 'previous.chk geometry.xyz' restart.gjf
Gaussian --debug -c 2 -m 2 molecule.inp
Gaussian -v g09 -c 4 -m 8 molecule.com  # Jeśli taka instalacja jest dostępna
```

`-m` jest łączną pamięcią Slurma w GiB. Gaussian otrzymuje 80% rezerwacji,
co zostawia zapas na narzut procesu. `-c` ustala rdzenie pamięci współdzielonej.
Kopia robocza zastępuje dyrektywy CPU/pamięci/Linda w każdej sekcji Link1 i usuwa
`%RWF`, aby scratch kontrolował qjob. Oryginalne wejście pozostaje bez zmian.

Oryginał i kopia robocza wejścia, checkpointy i logi wracają do
`<nazwa>-qjob-<host>-<id>/`. Brakujący `%chk` otrzymuje w pierwszej sekcji
nazwę `<nazwa>.chk`. Istniejące względne nazwy checkpointów są zachowane.
Pliki restartu i pomocnicze wskaż przez `-C`, używając ścieżek względnych.
Bezwzględne ścieżki checkpointów/całek i wyjście do katalogu nadrzędnego są odrzucane.
Duże pliki robocze nie wracają; scratch pozostaje po błędzie. Sukces wymaga kodu
zero i normalnego zakończenia w ostatnim niepustym wierszu wyjścia programu.

Moduły wybiera `/etc/qjob/gaussian.conf` lub `~/.config/qjob/gaussian.conf`.
Polecenie udostępnia `site/install-commands.sh`; Gaussian i dostęp do jego
licencjonowanej instalacji muszą być zapewnione osobno.
