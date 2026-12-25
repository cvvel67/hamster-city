# Wersja do przeglądarki

## Jak wydać nową wersję
1. `python tools/python/make_web.py <ścieżka do godot.exe>` (ok. 5 s). Na końcu wypisuje `send:` (pliki do wgrania) i `remove:` (pliki do usunięcia) względem tego, co jest w artefakcie.
2. Przejść grę na serwerze `hamster-web` z `.claude/launch.json`.
3. Wgrać pliki z `send` narzędziem `publish_files` (`slug` i `base_version` z `web/published.json`, zbędne w `remove`).
4. Skopiować `build/web_now.json` jako `files` do `web/published.json` i wpisać nową wersję.

Zapis gracza zostaje: adres ramki artefaktu nie zależy od wersji (sprawdzone).

## Jak to działa
- `web/index.html` — strona startowa: plakat, „Graj”, sprężyna jako pasek postępu, błędy, polski i angielski. Pobrane części leżą w IndexedDB, więc drugi start niczego nie pobiera.
- Paczka gry jest krojona według treści: zmiana jednego pliku zmienia 1–2 części z 11, a gracz dociąga tylko je (zmiana tekstu = ok. 7 MB zamiast 31).
- `src/main/warmup.gd` przygotowuje wszystkie materiały za plakatem i podaje stronie postęp (`townWakes`). Strona podstawia pustkę pod ogólne wersje shaderów, których gra nigdy nie rysuje. Razem z limitem świateł i wyłączoną mgłą skróciło to zupełnie pierwszy start z ok. 25 s do 7 s (RTX 4060).
- Gdy silnik stanie na błędzie albo telefon zabierze mu obraz, strona pokazuje kartę „Chomiki się potknęły” z przyciskiem powrotu do zapisanego miasta (`stopped`).
- Wersja wydaniowa silnika nie sprawdza odwołań do usuniętych obiektów: błąd skryptu, który na komputerze jest linijką w konsoli, tutaj zatrzymuje grę. Dlatego testy nie dopuszczają żadnego błędu silnika.
- `townEdges` mówi grze, ile dołu i góry zasłania telefon albo przycisk aplikacji Claude w rogu artefaktu.
- Obraz: `Models.compat` i makra `READ`, `SHOW`, `FINISH`, `SUN` w `assets/shaders/common.gdshaderinc` wyrównują różnice renderera Compatibility.
- Zapis: `Game` zapisuje miasto przy ukryciu karty i wymusza zapis do IndexedDB. Miasto żyje w jednej przeglądarce.
- Licencje: ekran w ustawieniach i `licenses.txt` w paczce.

## Silnik
`build/web_engine/` (poza repozytorium) zawiera `web_nothreads_release.zip` z oficjalnego wydania Godota 4.8, pobrany za zgodą użytkownika 24.12.2026 (suma kontrolna zgodna).

Podgląd obrazu bez przeglądarki: `godot --path . --rendering-method gl_compatibility`.
