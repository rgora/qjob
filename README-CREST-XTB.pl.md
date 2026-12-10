# CREST i xTB

[English](README-CREST-XTB.md) | [Polski](README-CREST-XTB.pl.md)

`Crest` i `Xtb` zgłaszają obliczenia do Slurma. Programy `crest` i `xtb`
małymi literami pochodzą z modułów.

```bash
Crest -c 4 -m 8 -t 24 molecule.xyz --gfn2 --quick
Xtb -c 4 -m 8 -t 2 molecule.xyz --gfn 2 --opt
Xtb -c 4 molecule.xyz --chrg -1 --uhf 1 --alpb water --opt
Crest -c 4 -C constraints.inp molecule.xyz --cinp constraints.inp
```

Uruchamiaj z katalogu geometrii. Opcje qjob poprzedzają geometrię, a opcje
programu występują po niej. Wątki wybiera `-c`; natywne `-T`, `-P`
i `--parallel` są odrzucane. Jedno obliczenie używa jednego węzła.
Dispatcher global nie obsługuje tych adapterów przyjmujących argumenty.

Domyślnie: cztery wątki, 8 GiB i 24 godziny. Geometria i pliki `-C` trafiają
do nowego scratcha. Wszystkie pliki obliczenia, także ukryte pliki restartu,
wracają do `<geometria>-qjob-<host>-<id>/`. Zapis programu jest w `stdout.log`
i `stderr.log`, a postęp qjob w logu Slurma. Po sukcesie scratch jest czyszczony
według konfiguracji, po błędzie pozostaje. Wcześniejsze katalogi wyników są
zachowywane. Restart wymaga skopiowania plików przez `-C` i natywnych opcji programu.

Pamięć Slurma jest limitem zasobów, a nie parametrem przestrzeni roboczej xTB.
OpenMP korzysta z zadanych rdzeni; BLAS ma jeden wątek, aby uniknąć mnożenia
wątków. `OMP_STACKSIZE=1G` jest limitem stosu na wątek, nie rezerwacją pamięci.

## Moduły i instalacja

Kompilacje współdzielone EasyBuild używają `CREST/3.0.2-gfbf-2025b`
i `xtb/6.7.1-gfbf-2025b`. Wersje wybierają `/etc/qjob/crest.conf`
i `/etc/qjob/xtb.conf`. Adaptery czyszczą moduły przed ładowaniem.
W WCSS sprawdź ustawienia profilu i moduły na docelowej partycji.

```bash
sudo /opt/qjob/site/install-crest-xtb.sh
```

Instalator zachowuje konfigurację i poprawne dowiązania. Źródła, sumy kontrolne,
łatki i logi kompilacji EasyBuild znajdują się w `easybuild/` danej instalacji.
