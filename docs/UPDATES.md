# Aktualizacje KitquenOS

Ustawienia sprawdzają dostępne wersje przez `checkupdates`, które korzysta z osobnej bazy pacmana. Instalacja wykonuje pełną aktualizację systemu przez `sudo pacman -Syu`. Pakiet `kitos-release` dostarcza pliki pulpitu i Ustawień w katalogach systemowych. Skróty i preferencje pozostają w katalogu domowym użytkownika.

## Przygotowanie repozytorium

Zbuduj obraz i użyj pakietu `kitos-release-*.pkg.tar.zst` z `build/local-repo`. Podnieś wersję lub rewizję pakietu przed wydaniem aktualizacji. Przygotuj katalog publikacji poleceniem:

```sh
bash scripts/stage-update-repo.sh ODCISK_KLUCZA PAKIET NOWY_KATALOG
```

Umieść podpisany pakiet, podpisy, bazę `kitquenos.db` i klucz publiczny na serwerze HTTPS. Najpierw udostępnij pakiet z podpisem, potem nową bazę i jej podpis. Klucz wydawniczy trzymaj poza serwerem.

Na systemie testowym zweryfikuj pełny odcisk klucza z niezależnie zaufanego źródła. Dodaj klucz poleceniami `pacman-key --add` i `pacman-key --lsign-key`. W `/etc/pacman.conf` dodaj repozytorium, zastępując przykładowy adres właściwym:

```ini
[kitquenos]
SigLevel = Required TrustedOnly
Server = https://updates.example.org/kitquenos
```

Pierwszym wspieranym punktem aktualizacji jest wydanie, w którym pliki pulpitu należą już do pakietu `kitos-release`. Przejście z wcześniejszych obrazów z plikami kopiowanymi bezpośrednio wymaga osobnej migracji. Przed publikacją sprawdź aktualizację z poprzedniej obsługiwanej wersji i ponowne zalogowanie po restarcie.
