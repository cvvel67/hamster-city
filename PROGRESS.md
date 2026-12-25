# PROGRESS.md — stan projektu „Hamster City: Miasto na sprężynę”

Aktualizacja: 2026-12-25, zakończenie cyklu rozwojowego (początek 2026-12-24 o 13:20).

## Gotowe (istnieje w kodzie i zostało uruchomione)
- **Świat:** 96×96 pól, sześć krain, pory dnia i roku, siedem zjawisk pogodowych, chmury nad zamkniętymi krainami.
- **Budowanie:** 41 typów budynków w trzech wyglądach, 16 specjalizacji z szyldami, 10 par farb, 43 ozdoby, bruk; stawianie, przenoszenie, obracanie, ulepszanie, rozbieranie; jedynego przejścia nie da się zabudować.
- **Gospodarka:** 21 towarów, łańcuchy, magazyn, targ z zapasem dla warsztatów, listy, łódź, karawana, życzenia, półka i tablica planów, grafik pracy, który uruchamia całe łańcuchy.
- **Mieszkańcy:** imiona, cechy, talenty, praca, doświadczenie, ośmioro bohaterów, przyjaźnie i nierozłączne pary, maluchy, 30 sierści (16 rzadkich z zagadkami), garderoba z 44 elementów, **pomniki** w sześciu pozach i trzech metalach.
- **Życie na ulicach:** 24 scenki, fotograf i album z prawdziwymi zdjęciami, ośmioro gości z opowieściami i podartą pocztówką.
- **Wydarzenia:** święta czterech pór roku, Festyn.
- **Wielkie cele:** karuzela, obserwatorium z dwunastoma gwiazdozbiorami, kolejka dookoła ogrodu, balon; dzielnice o pięciu charakterach z bramami.
- **Nakręcanki:** sześciu blaszanych pomocników, także pod nieobecność gracza.
- **Długa gra:** 75 celów oddawanych też z wyprzedzeniem, potem marzenia mieszkańców; 24 badania, cztery bez końca; 24 odznaki; 30 skarbów.
- **Nieobecność:** do 8 godzin, z kartą powrotu, która zaczyna od planów gracza.
- **Interfejs:** po polsku i angielsku, telefon, tablet i komputer; przewodnik pierwszych minut; zapis z kopią bezpieczeństwa.
- **Zasoby:** modele, czcionka, ikony, muzyka i dźwięki wytworzone narzędziami z repozytorium.
- **Wydania:** prywatny artefakt Claude ([docs/WEB.md](docs/WEB.md)) i `GRAJ.bat` na komputerze.

## W toku
Nic. Lista jest zamknięta.

## Znane błędy i braki
- **Aplikacja na Androida nie była uruchomiona.** Wersja przeglądarkowa działa na iPhonie, płynności tam nie zmierzono. Nie zbudowano `.apk`: potrzebne są SDK Androida, JDK i szablony eksportu ([docs/ANDROID.md](docs/ANDROID.md)).
- W przeglądarce sprawdzono Chromium; Safari tylko na zrzucie ekranu, Firefoksa wcale.
- Późne miasto rysuje się w ok. 240–300 wywołaniach plus cienie, czyli powyżej założonego budżetu 150.
- Zboże zimą zostaje złote, a parasole targu są całkiem białe.
- Z bliska widać ziarno na krawędziach cieni.
- Dźwięku nie oceniało ludzkie ucho, tylko pomiary.

## Do poprawy
- Obserwatorium nocą jest trochę za ciemne.
- Dzieci mogłyby maszerować za Misiem Bumcykiem, a przechodnie machać do Nakręcanek.
- W oknie 1280×720 arkusz pomnika wymaga przewijania, żeby dojść do metalu.

## Następne priorytety
1. Próba na prawdziwym telefonie z Androidem: płynność, wielkość przycisków, temperatura.
2. Mniej wywołań rysowania w późnym mieście: budynki tego samego wyglądu w jednej `MultiMesh`.
3. Próba z prawdziwym graczem przez kilka dni; boty nie powiedzą, co jest zabawne.
