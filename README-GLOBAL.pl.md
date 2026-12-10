# Kolejka global między niezależnymi klastrami

[English](README-GLOBAL.md) | [Polski](README-GLOBAL.pl.md)

Opcjonalny dispatcher `global` przekazuje jednowęzłowe zadania plikowe do
wybranego kontrolera Slurma. Jest niezależny od WCSS. Wymaga wspólnego systemu
plików i osobnej usługi koordynatora dla użytkownika.

```bash
cd /shared/my-project
Orca -p global -c 8 -m 20 -t 72 calculation.inp
qglobal status
qglobal cancel global-IDENTYFIKATOR
```

`squeue` pokazuje zadania przekazane do lokalnego kontrolera;
`qglobal status` także te oczekujące u koordynatora. Numer zadania lokalnego
należy odczytywać razem z nazwą hosta.

Dispatcher sprawdza możliwy start przez `sbatch --test-only` i wybiera jednego
hosta, który według szacunku może zacząć teraz. Szacunek nie jest rezerwacją:
zadanie może jeszcze czekać lokalnie. Przekazane i uruchomione zadania nie są
przenoszone. Wejścia muszą pozostać dostępne pod wspólnym katalogiem;
dispatcher nie kopiuje lokalnego home i nie zamraża wejść przy zgłoszeniu.
Scratch wynika z konfiguracji hosta docelowego.

Żądania zasobów nie są zmniejszane. Limity hostów ustawia `/etc/qjob/global.json`.
Przykład Solvaya obejmuje bohr/bose (32 rdzenie, 488 GiB) i ligol (osiem rdzeni
fizycznych, 175 GiB); dostosuj go do własnej instalacji.
Global odrzuca wskazanie hosta, konto, QoS, rezerwacje, GRES, zależności,
wyłączność i wykonanie lokalne. Nie obsługuje zadań katalogowych/argumentowych,
np. TURBOMOLE.

## Konfiguracja administratora

Na każdym hoście skonfiguruj lokalny qjob i uruchom
`sudo bash site/install-global.sh`. Koordynatora, wspólny katalog i limity
ustaw w `/etc/qjob/global.json`, a `QJOB_DISPATCH_HOST` w konfiguracji miejsca.
Dostarczony instalator i szablon usługi używają bose jako koordynatora.

```bash
sudo systemctl enable --now qjob-global@UZYTKOWNIK
systemctl status qjob-global@UZYTKOWNIK
journalctl -u qjob-global@UZYTKOWNIK
```

Każdy użytkownik wymaga własnej usługi, sprawdzonych kluczy hostów i dostępu
SSH bez interakcji z koordynatora do wszystkich hostów, również do niego samego.
Usługa działa jako użytkownik. Jeśli istnieje `~/.ssh/qjob-global_ed25519`,
dispatcher używa tego klucza. Prywatny stan kolejki jest w
`~/.local/state/qjob-global` na koordynatorze.

## Przerwane zgłoszenia

Przed kontaktem ze Slurmem dispatcher trwale zapisuje `SUBMITTING` i unikalną
nazwę `global-<UUID>`. Po utracie odpowiedzi sprawdza `squeue` i `sacct`
zamiast zgłaszać ponownie. Niepewny rekord pozostaje `SUBMITTING` do wyjaśnienia.
Nie zmieniaj go na `PENDING` bez wykluczenia istniejącego zadania na wskazanym hoście.

`qglobal cancel` zatrzymuje zadanie globalnie oczekujące lub wysyła `scancel`
do hosta zadania już przekazanego. Przy nieznanym numerze lokalnym odmawia zgadywania.
Testy: `python3 tests/test_global.py`.
