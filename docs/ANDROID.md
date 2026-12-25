# Android: co jest gotowe, czego brakuje

**Gotowe i sprawdzone:** ustawienia eksportu ([export_presets.cfg](../export_presets.cfg)), ikony adaptacyjne, orientacja pionowa, wibracje, zapis przy wyjściu do tła. Spakowana gra (`.pck`, 35,6 MB) uruchamia się bez błędów z pustego katalogu, czyli nic nie zależy od plików źródłowych.

**Niesprawdzone:** zbudowanie `.apk` i działanie na telefonie. Na tym komputerze nie ma narzędzi Google i nie instaluję ich bez zgody, bo wymagają zaakceptowania licencji i dużego pobierania.

## Co trzeba zainstalować (jednorazowo)
1. **JDK 17**
2. **Android SDK** (Platform-Tools, Build-Tools i Platform w wersji wymaganej przez Godota 4.8) — licencję Google musisz zaakceptować osobiście.
3. **Szablony eksportu Godota 4.8**: w edytorze `Edytor → Zarządzaj szablonami eksportu → Pobierz`.
4. W edytorze: `Edytor → Ustawienia edytora → Eksport → Android` wskaż katalogi SDK i JDK.

## Budowanie
```powershell
godot --headless --path . --export-debug "Android" build/hamster_city.apk
```
```powershell
adb install -r build/hamster_city.apk
```

## Przed publikacją (nie robię tego bez polecenia)
Własny klucz podpisu, `--export-release`, format AAB, polityka prywatności (gra nie wysyła danych i nie prosi o internet), zrzuty i opis do sklepu, test na co najmniej trzech telefonach.
