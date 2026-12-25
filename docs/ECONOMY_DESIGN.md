# Projekt ekonomii

## Waluty
| Waluta | Skąd | Na co |
|---|---|---|
| Pestki | targ, czynsze, zamówienia, łódź, karawana, cele | budowa, ulepszenia, krainy, bruk, ozdoby |
| Złote Żołędzie | cele, poziomy, osiągnięcia, znaleziska | bohaterowie, pomniki, wielkie budowle, przyspieszanie, wyjątkowe ozdoby |
| Pomysły | biblioteka | badania (także bez końca), Nakręcanki |
| Rozkwit (doświadczenie miasta) | budowy, ulepszenia, cele, zamówienia, życzenia | odblokowania |

## Produkcja
Surowce → półprodukty → wyroby. Wydajność budynku:

`tempo × (1 + 0,25·(poziom−1)) × załoga × droga × sąsiedztwo × nastrój × badania × Kołowrotek`

- **Załoga:** 1 + 0,06·(poziom chomika−1); +25 % za zgodny talent, +75 % bohater na swoim miejscu, do tego cecha. Miejsc pracy: 1 + poziom/3.
- **Droga:** 1 − (koszt trasy do magazynu/targu − 7)·1,8 %, najwyżej −40 %. Bruk kosztuje 0,55 pola, wydeptana ścieżka 0,72; kolejka linowa skraca duże odległości.
- **Sąsiedztwo:** do 4 pól, zwykle +10 % za pasujący budynek (najwyżej dwa z rodzaju), limit +40 %.
- **Nastrój:** punkty = 30 + jedzenie (28) + domy (12) + zabawa (40) + piękno (16) + przyjaźnie (8) + życzenia (10) + mieszkańcy (14 i więcej); nastrój = 1 − e^(−punkty/65). Krzywa zamiast sufitu: każdy punkt coś daje, ale coraz mniej, więc nastrój nie staje na 100 % już w pierwszym tygodniu. Produkcja × (1 + 0,5·nastrój).
- **Przyjaźnie:** +8 % do załogi za każdego przyjaciela w tym samym zakładzie (+12 % nierozłączny, najwyżej +20 % na chomika). Pierwsza przyjaźń po ok. 10 min wspólnego czasu, kolejne coraz wolniej: 10 + 5·n² minut, najwyżej 600.
- **Rzadkie sierści:** 16 stałych darów po 2–10 %; odstęp 14 h + 4 h za każdą obecną (najwyżej 42 h).
- **Targ** sprzedaje od najdroższych. Warsztatom zostawia zapas na 4 minuty pracy i 10 sztuk (`City.RESERVE`), nie więcej niż dawne 60–70 % magazynu. Gracz może wybrać „zostaw” albo „sprzedaj wszystko”.
- **Grafik** przydziela łapki tam, gdzie minuta pracy daje najwięcej pestek. Warsztat bez surowca jest liczony razem z dostawcą, a towar z półki przyciąga dodatkowe ręce tylko wtedy, gdy bez nich trzeba by czekać ponad 5 minut.

- **Specjalizacja** (od poziomu 5, mistrzostwo od 9): np. +30/50 % tempa, −30/42 % zużycia surowca, +22/36 % ceny wyrobu. Działa zamiast czegoś, nie obok: budynek ma tylko jedną.
- **Pogoda:** +25 % tempa lub ceny wybranych towarów przez 2–3,5 min; bezchmurnie jest ok. połowy czasu. Podczas nieobecności pogody nie ma, dzięki czemu wynik nieobecności jest przewidywalny.
- **Zdjęcia:** pierwsze danej chwili 1 żołądź + (3 + 0,8·Rozkwit) pomysłów; powtórki 0,5 min dochodu, najwyżej 12 razy dziennie. Motek od Kota: 10 + 2·Rozkwit + 6 % magazynu nici, nigdy ponad magazyn.

## Półka: miasto umie oszczędzać
Bot pokazał, że towary zużywane w całości przez warsztaty (nici, puch, ziarno, mąka) zawsze stały na zerze. Święta, listy, ulepszenia i cele, które ich potrzebowały, nie były nigdy do zapłacenia: łańcuch celów stał ponad 10 dni, a w 14–18 dni odbywały się 1–3 święta.
- `Shelf` zbiera, kto na co czeka: listy, łódź, życzenia, gość, święto, bieżący cel, kartki z tablicy. Dopóki brakuje, warsztaty dostają 60 % świeżego towaru, a targ nie sprzedaje tej ilości. Po uzbieraniu wszystko płynie jak dawniej.
- Materiały budowlane trzymają zawsze 10 % magazynu. Półka zajmuje najwyżej 92 % magazynu, chyba że jeden zakup potrzebuje więcej. Tryb „sprzedaj wszystko” wyłącza ją dla danego towaru.
- Towar, na który ktoś czeka, a nikt go nie robi, dostaje pierwszego pracownika razem ze swoimi składnikami.
- Zakupy z tablicy kosztują tyle samo co ręczne. Miasto kupuje pierwsze, na co je stać.
- Święto: cena kroku to część magazynu, ale najwyżej 20 minut pracy przy każdym towarze; kolejne lata +15 % (najwyżej ×2,4).

## Koszty
Budowa: wartości ręczne w `buildings.json`; kolejna sztuka drożej ×4, materiały ×1,4. Ulepszenia rosną geometrycznie, z podłogą zależną od poziomu, i wymagają desek, nici, cegiełek, potem szkiełka. Rozebranie gotowego budynku oddaje 50 %, odwołanie trwającej budowy 100 %.

## Sprawdzanie na modelu
Bot `tests/bot.tscn` gra regułami spokojnego gracza. Stan końcowy (25.12.2026, wszystkie systemy razem):

| Profil | Rozkwit w dniu 1/2/3/5/7/10/14 | Cel nr (z 75) w tych dniach | Ratusz na koniec | Krainy na koniec | Zostaje żołędzi i pomysłów |
|---|---|---|---|---|---|
| A: 4 × 5 min, 14 dni | 11/14/15/18/20/23/26 | 26/40/45/58/62/65/70 | 5 | 6 | 31 i 3 tys. |
| B: 2 × 6 min, 11 dni | 10/13/14/16/17/19 (dzień 11: 19) | 25/32/42/48/54/57 (dzień 11: 60) | 5 | 5 | 24 i 177 |
| C: 1 × 8 min, 14 dni | 10/12/13/15/15/17/18 | 25/28/33/43/45/48/56 | 5 | 5 | 15 i 31 |

- Pomysły i żołędzie mają wreszcie ujście: przed Nakręcankami, pomnikami i badaniami bez końca zostawało ich 81 tys. i 175–400.
- Pestki u aktywnego gracza (A) nadal rosną szybciej niż ceny: 14. dnia ma ich 2,5 mld przy dochodzie 1,6 mld dziennie. Pochłaniają je dopiero ostatnie badania.
- Szósta kraina u gracza A przychodzi w 9. dniu, razem z poziomem 21. Założenie mówiło o dniach 14–18; zostawiam to świadomie, bo w Kloszu zaczyna się najwięcej nowych rzeczy, a wielkie budowle i dzielnice trwają dłużej.

### Pierwsza godzina
Średnia z trzech przebiegów bota, zapis co minutę:

| | Przed zmianami z 24.12 | Po |
|---|---|---|
| Mieszkańcy w 9. minucie | 6 | 9 |
| Dochód między 10. a 25. minutą | 15–60 na minutę | 130–250 na minutę |
| Zarobione do 25. minuty | 1200–1670 | ok. 3000 |
| Ratusz 2 | 22.–25. minuta albo później | 20.–22. minuta |
| Rozkwit 7 | 18.–21. minuta | 14. minuta |
| Powrót po pierwszej nocy | ok. 20 tys. pestek | 50–57 tys. |

Winne były trzy rzeczy: targ zatrzymywał ziarno, grafik nie umiał uruchomić łańcucha z dwóch warsztatów, a łóżek było za mało.

### Wcześniejsze przebiegi
Po wprowadzeniu półki, tablicy i świąt (24.12.2026, wieczór):

| Profil | Rozkwit | Cel nr (z 51) | Krainy | Święta i kartki |
|---|---|---|---|---|
| A: 4 × 5 min, 9 dni | 10/13/15/17/19 w dniu 1/2/3/5/7 | 19/27/39/45/47 | 6 w dniu 7 | święto prawie codziennie |
| B: 2 × 6 min, 14 dni | 9/12/13/15/17/18/20 w dniu 1/2/3/5/7/10/14 | 47 | 5 | 61 wykonanych kartek |
| C: 1 × 8 min, 16 dni | 9/11/12/13/15/16/17/18 w dniu 1/2/3/5/7/10/14/16 | 45 | 5 | 35 wykonanych kartek |

Dochód w tym samym dniu jest o 30–70 % wyższy niż przed zmianą.

Przed półką:

| Profil | Rozkwit dzień 1 / 7 / 14 / 25 | Krainy (dzień) | Uwagi |
|---|---|---|---|
| A: 4 × 5 min dziennie | 9 / 17 / 21 / 25 | Grządka 0,2 · Staw 0,8 · Skalniak 1,6 · Sad 5,6 · Klosz 20 | komplet budynków |
| B: 2 × 6 min | 7 / 15 / 18 / 21 | 0,1 · 1,7 · 3,1 · 9,1 · — | zdrowe tempo |
| C: 1 × 8 min | 8 / 13 / 14 / 17 | 0,2 · 10,2 · 11,2 · 20,2 · — | Staw za późno: brak nici |

Wnioski z tego przebiegu (pomysły i żołędzie bez ujścia, brak nici u gracza C) są już poprawione.

## Nakręcanki
Każda kosztuje pomysły, pestki, zabawki i jeden towar z łańcucha, do którego pasuje. Kolejny poziom sprężyny: pomysły ×5, pestki ×8, towary ×2,2.

| | Rozkwit | Pomysły | Pestki | Czynności na jedną sprężynę (8 godzin) |
|---|---|---|---|---|
| Mysz Zguba | 12 | 120 | 150 tys. | 6 / 12 / 20 |
| Żaba Ciach | 13 | 160 | 250 tys. | 4 / 8 / 14 |
| Kaczka Kwita | 14 | 260 | 500 tys. | 4 / 8 / 14 |
| Krab Boczek | 15 | 400 | 900 tys. | 1 / 2 / 3 |
| Słoń Konewka | 17 | 600 | 2 mln | stała premia 6 / 12 / 18 % |
| Miś Bumcyk | 18 | 900 | 3,5 mln | 1 / 2 / 4 |

Limit czynności pilnuje, żeby zabawki pomagały, ale nie grały za gracza.

## Pomniki
Pierwszy cokół kosztuje 25 żołędzi, każdy następny o 15 więcej; srebro dopłaca 45, złoto 135. Duma modela to +10/20/35 % jego pracy, piękno 6/10/16. Schowanie oddaje połowę żołędzi, więc pomyłka boli, ale nie karze, a zwrot nie pozwala na nich zarobić (sprawdza `suite statues`).

## Badania i cele bez końca
Ostatnie badanie każdej gałęzi drożeje na poziom: pomysły ×1,5, pestki ×1,9. Po 75. celu miasto spełnia marzenia mieszkańców; wielkość każdego wylicza się z tego, co miasto wytwarza, więc zajmuje podobnie dużo czasu w 3. tygodniu i w 3. miesiącu.

## Wielkie budowle
Koszt etapu to 20–40 minut pracy miasta na etapie gry, na który przypada, plus towary; żołędzie i pomysły wchodzą dopiero przy drugim i trzecim etapie. Premie są małe i ogólne: karuzela +25/50/100 % tempa przyjaźni i 6 zabawy, obserwatorium +10/20/35 % pomysłów, kolejka działa jak magazyn w każdej połączonej krainie. Bot z budowlami i bez nich ma w tym samym dniu dochód w granicach 10 %.

## Dzielnice
Sześć bram: 60 tys., 240 tys., 900 tys., 3,6 mln, 14 mln, 50 mln pestek i towary (każda następna droższa, niezależnie od okolicy). Zmiana charakteru kosztuje połowę ostatniej ceny. Pełna dzielnica to +24 % (warsztaty, ogrody) albo +36 % (handel, zabawa, domy) w jednej okolicy.

W pierwszej wersji budynek dawał od razu 2 punkty i bot kończył każdą dzielnicę w chwili postawienia bramy. Teraz liczy się dopiero budynek od 5. poziomu, a przebieg wygląda tak (24.12.2026):

| Profil | 1. brama → 1. gotowa dzielnica | Dzielnice na koniec |
|---|---|---|
| A: 4 × 5 min | dzień 0,8 → 1,8 | 6 w dniu 9,9 |
| B: 2 × 6 min | 1,7 → 1,7 | 5 w dniu 13,1 |
| C: 1 × 8 min | 5,1 → 5,1 | 2 w dniu 16, 4 bramy |

## Goście
Stałe efekty z 24 rozmów są małe (2–15 %) i dodają się do premii z badań; suma każdej kategorii pozostaje poniżej 75 % (sprawdza `suite guests`). Ceny w towarach to 12–25 % pojemności magazynu z towarów, które miasto naprawdę wytwarza w chwili wizyty; ceny w pestkach to minuty dochodu. Pamiątka jest darmowa raz, po odłożeniu wraca jako darmowa, więc nie da się na niej zarobić.

| Gracz | Pierwszy kawałek | Cała pocztówka |
|---|---|---|
| 4 × 5 min dziennie | dzień 3 | dzień 11 |
| 2 × 6 min | dzień 3 | dzień 12 |
| 1 × 8 min | dzień 6 | dzień 24 |
