# Hamster City: Miasto na sprężynę

Spokojny budowniczy miasta: chomiki urządzają zapomniany ogród ze zgubionych rzeczy, a całość napędza sprężyna starego budzika.

![Podgląd miasta](docs/img/podglad_miasta.png)

## Jak zagrać na komputerze
Kliknij dwa razy `GRAJ.bat` (wymaga Godota 4.8). Lewy przycisk myszy działa jak palec, kółko przybliża, prawy przycisk obraca widok.

## Jak edytować
1. Zainstaluj [Godota 4.8](https://godotengine.org/download) (zwykła wersja, bez .NET).
2. W Godocie: *Importuj* → wskaż plik `project.godot` → *Edytuj*. Pierwsze otwarcie trwa chwilę, bo Godot przygotowuje modele.
3. F5 uruchamia grę.

Najłatwiej zacząć od liczb i tekstów: `data/*.json` (budynki, towary, ceny) i `data/text/*.json` (napisy po polsku i angielsku). Kod jest w `src/`, a modele powstają ze skryptów w `tools/blender`.

## Gdzie co jest
| Plik | Treść |
|---|---|
| [PROGRESS.md](PROGRESS.md) | co jest zrobione, w toku i do poprawy |
| [docs/PROJECT_VISION.md](docs/PROJECT_VISION.md) | wizja i wybór koncepcji |
| [docs/GDD.md](docs/GDD.md) | zasady gry |
| [docs/ART_BIBLE.md](docs/ART_BIBLE.md) | kierunek artystyczny |
| [docs/ECONOMY_DESIGN.md](docs/ECONOMY_DESIGN.md) | ekonomia i wyniki symulacji |
| [docs/TECHNICAL_ARCHITECTURE.md](docs/TECHNICAL_ARCHITECTURE.md) | budowa programu |
| [docs/ASSET_PIPELINE.md](docs/ASSET_PIPELINE.md) | skąd biorą się modele, dźwięki, ikony |
| [docs/TESTING.md](docs/TESTING.md) | testy i ich wyniki |
| [docs/DECISIONS.md](docs/DECISIONS.md) | dziennik decyzji |
| [docs/ANDROID.md](docs/ANDROID.md) | wersja na telefon |
