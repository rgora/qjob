# Programy chemiczne WCSS

[English](README-WCSS-SUITE.md) | [Polski](README-WCSS-SUITE.pl.md)

Zainstaluj polecenia ze wspólnej kopii qjob z `--profile wcss`.
Profile wybierają `lem-cpu-short` i inicjalizują moduły na węźle obliczeniowym.
Własny grant ustaw w konfiguracji lub przez `-A TWOJ_PROJEKT`.

| Polecenie | Domyślny moduł | Wejście | Równoległość |
|---|---|---|---|
| Crest | CREST/3.0.2-GCCcore-14.2.0 | geometria.xyz, potem opcje programu | OpenMP |
| Cfour | cfour/2.1-intel2023a | ZMAT lub inna nazwa wejścia | Jeden sterownik, wątki BLAS/OpenMP |
| Molpro | molpro/2026.1.0 | input.inp | Launcher MPI Molpro |
| QuantumEspresso | QuantumESPRESSO/7.5-lfoss-2025b | input.in | MPI; domyślnie pw.x |
| Nwchem | NWChem/7.2.2-intel-2023a | input.nw | MPI |
| Dalton | Dalton/2020.1-foss-2023b | nazwa.dal i nazwa.mol | Launcher MPI Dalton |
| Cp2k | CP2K/2025.2 | input.inp | MPI, cp2k.psmp z jednym wątkiem na proces |

Domyślnie: jeden węzeł, cztery rdzenie, 8 GiB, 24 godziny i 40 GB lokalnego
scratcha. Zasoby wybierają `-c`, `-m`, `-t` i `-p`. Adaptery odrzucają wiele
węzłów, bo korzystają z prywatnego scratcha lokalnego. Natywne ustawienia
pamięci pozostają w wejściu; `-m` jest rezerwacją Slurma.

```bash
Crest -c 8 -m 16 molecule.xyz --gfn2 --quick
Cfour -c 8 -m 16 ZMAT
Molpro -c 8 -m 16 calculation.inp
QuantumEspresso -c 8 -m 16 -C 'H.UPF' calculation.in
Nwchem -c 8 -m 16 calculation.nw
Dalton -c 8 -m 16 hf.dal
Dalton -c 8 --molecule water hf.dal
Cp2k -c 8 -m 16 calculation.inp
QuantumEspresso -v 7.5-foss-2025a -c 8 calculation.in
QuantumEspresso --program ph.x -c 8 phonons.in
```

Dalton oczekuje domyślnie `.mol` o nazwie jak `.dal`; pierwszy przykład wymaga
`hf.mol`. Pliki pomocnicze i katalogi restartu kopiuj przez `-C`.
Ścieżki w wejściu muszą odpowiadać kopiom. W QE `outdir='./qe-tmp'`
i `pseudo_dir='.'` utrzymują pliki w katalogu wyników. Ścieżki bezwzględne
zachowują swoje znaczenie.

Wyniki trafiają do `<nazwa>-qjob-<id>/` (CREST dodaje też hosta).
Katalog zawiera `stdout.log`, `stderr.log`, wyniki natywne i restarty,
także ukryte pliki. Scratch znika po sukcesie, a po błędzie pozostaje,
z zastrzeżeniem sprzątania przez WCSS. `-B` zmienia listę kopiowania.
Każdy program czyści moduły i ładuje własny zgodny stos MPI.
CFOUR kopiuje modułowe GENBAS/ECPDATA, chyba że podano własne przez `-C`;
`CFOUR_NUM_CORES=1` zapobiega dodatkowym procesom MPI, a `-c` steruje wątkami.

Profil QE używa `lfoss/2025b` (LLVM/Open MPI). Alternatywna wersja
`7.5-foss-2025a` korzysta z GCC/Open MPI. Nie mieszaj bibliotek tych modułów;
porównaj wydajność na własnym obliczeniu.
Dobór węzła i scratcha opisuje [przewodnik WCSS](README-WCSS.pl.md).
