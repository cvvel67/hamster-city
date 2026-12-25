# GDD — Hamster City: Miasto na sprężynę

Dokument opisuje **to, co jest w grze**. Plany są tylko w sekcji „Monetyzacja” i w [PROGRESS.md](../PROGRESS.md). Liczby pochodzą z `data/*.json` i `src/sim`; uzasadnienie balansu: [ECONOMY_DESIGN.md](ECONOMY_DESIGN.md).

## 1. O czym to jest
Zapomniany ogród zarósł, a chomiki urządzają się w nim ze zgubionych rzeczy: młynek do kawy zostaje młynem, toster piekarnią, but kamienicą. Ratuszem jest stary budzik — jego sprężyna napędza miasto, gdy gracza nie ma.

**Obietnica dla gracza:** przez kilka minut podejmujesz ciekawe decyzje i patrzysz, jak miasto na nie reaguje; potem odkładasz telefon, a ono żyje dalej.

## 2. Pętle
| Skala | Co robi gracz |
|---|---|
| minuta | zbiera znaleziska, przecina wstęgi, spełnia życzenia, wysyła zamówienia, rozpędza Kołowrotek |
| wizyta (ok. 5 min) | odbiera efekt nieobecności, usuwa wąskie gardło łańcucha, zleca 2–4 budowy, ustawia zapasy |
| dzień | nowy budynek lub badanie, łódź, karawana, trzy dobrowolne zadania |
| tydzień | nowa kraina z własnymi towarami, wyższy poziom Ratusza, bohater |
| miesiąc | wszystkie krainy, kolekcje, balon, kolejne Festyny |

## 3. Waluty
- **Pestki** — pieniądze miasta: targ, zamówienia, łódź, karawana, prezenty.
- **Złote Żołędzie** — rzadkie, zdobywane wyłącznie grą: cele, osiągnięcia, łódź, zestawy; płacą za bohaterów, pomniki i przyspieszenie budowy.
- **Pomysły** — powstają w Bibliotece; płacą za badania i Nakręcanki.
- **Towary** — 21 sztuk w trzech stopniach: 9 surowców, 4 półprodukty, 8 wyrobów. Materiały budowlane to patyki, kamyki, deski, cegiełki, nici i szkiełka, więc każdy towar konkuruje między sprzedażą, przetworzeniem a budową.

## 4. Łańcuchy
```
ziarno → mąka → bułeczki                              puch → nici → szaliki
patyki → deski ┐                                      truskawki → dżem
               ├→ zabawki                             glina → garnuszki
nici ──────────┘                                      glina + patyki → cegiełki
szkiełka + nici → lampiony    miód + mąka + truskawki → torciki    kakao + miód → praliny
```
Tempo budynku = baza × poziom × obsada × nastrój × droga do magazynu × sąsiedztwo × badania. Każdy z tych czynników gracz widzi w panelu budynku.

## 5. Decyzje, które coś znaczą
1. **Gdzie postawić.** Droga do najbliższego celu (Ratusz, Targ, Magazyn) zabiera do 40 % wydajności; chomiki wydeptują ścieżki same, bruk skraca drogę, kolejka linowa łączy krainy. Powiązane zakłady obok siebie dają premię do 40 %. Nie da się zabudować jedynego przejścia: gra prosi wtedy „Zostaw przejście: tędy chodzą chomiki”.
2. **Co ulepszyć.** Ratusz ogranicza resztę do dwukrotności swojego poziomu.
3. **Kogo gdzie zatrudnić.** Talent, doświadczenie i cecha mieszkańca zmieniają wydajność; można przypiąć ręcznie albo zostawić miastu.
4. **Sprzedać czy zatrzymać.** Każdy towar ma tryb: sprzedawaj / zostaw zapas / trzymaj.
5. **Dla kogo pracować.** Zamówienia, łódź, karawana i życzenia chcą tych samych towarów.
6. **Jak kochać miasto.** Nastrój (0–100 %) podnosi produkcję do 1,5×: jedzenie, wolne miejsca, rozrywka, piękno, życzenia.

7. **W czym się wyspecjalizować.** Od 5. poziomu budynek wybiera jedną z dróg (razem 16): więcej towaru, mniej surowca, lepsza cena, związek z sąsiadami, ładniejsza okolica, więcej łóżek, nauka na poddaszu itd. Na 9. poziomie przychodzi mistrzostwo. Wybór widać na szyldzie przed domem. Pierwszy jest darmowy, zmiana kosztuje 10 % wartości budynku.
8. **Co odpowiedzieć gościowi.** Efekty stałe wykluczają się w obrębie jednej rozmowy, więc każde miasto wychodzi z tych historii trochę inne.
9. **Na co zbierać.** Tablica planów mieści od jednej do trzech kartek (Ratusz 1, 3 i 5). Kartka to zakup, na który miasta jeszcze nie stać: ulepszenie, wytyczona działka albo nowa kraina. Towar trafia najpierw na półkę, warsztaty dostają tylko część świeżego, a robota rusza sama, także pod nieobecność gracza. Nową krainę otwiera już sam gracz.
10. **Kiedy rozpędzić miasto.** Barometr podaje następną pogodę, więc Kołowrotek można zostawić na deszcz (uprawy) albo wiatr (puch, mąka, patyki).

## 6. Mieszkańcy
Każdy ma imię (gracz może je zmienić), sierść (14 codziennych i 16 rzadkich), strój, dom, pracę, poziom doświadczenia, talent (7), cechę (14 + 5 dla wychowanych w mieście), przyjaciół i serduszka. Chodzą do pracy, noszą towar w policzkach i na wózkach, śpią, rozmawiają, bawią się, piknikują. Ośmioro **bohaterów** ma warunek zaproszenia wynikający z gry (np. Babcia Migdałowa przychodzi do Piekarni 4. poziomu) i dodaje +75 % we „swoim” zakładzie.

### Przyjaźnie
Chomiki, które razem pracują, mieszkają albo bawią się w jednej scence, zbliżają się do siebie; para ma stałe dopasowanie (cechy, ulubiony przysmak), więc jedni zaprzyjaźniają się od razu, inni powoli. Każdy ma najwyżej 3 przyjaciół i jednego **nierozłącznego**. Widać to na ulicy: spacerują ramię w ramię, siedzą we dwoje na ławce, tańczą i przytulają się przy powitaniu. Przyjaciele w jednym zakładzie pracują szybciej (+8 %, nierozłączni +12 %, razem do +20 %), a miasto pełne przyjaciół ma lepszy nastrój. Automatyczny przydział pracy bierze to pod uwagę.

### Maluchy
Nierozłączna para prosi czasem o zgodę na opiekę nad maluchem znalezionym w łupinie orzecha. Maluch ma sierść jednego opiekuna i łatki drugiego, drepcze za nimi, jeździ na głowie, naśladuje ich pracę, skacze po kałużach i zasypia, gdzie popadnie. Po 20 godzinach gracz wybiera jego drogę: śladem jednego z opiekunów (poziom 4) albo własną, z rzadką cechą (poziom 2). Dorosły wychowanek uczy się o 25 % szybciej. Nie potrzebuje łóżka, dopóki jest mały; nic mu nie grozi, gdy gracz nie zagląda.

### Garderoba
44 elementy stroju w pięciu miejscach (głowa, ucho, pyszczek, szyja, plecy) i 12 kolorów. Kapelusze robocze przychodzą razem z zakładem, resztę kupuje się raz dla całego miasta, każdą rzecz można najpierw przymierzyć. Chomik staje przed kamerą, pozuje i cieszy się z nowości. Strój nie daje premii: to wyłącznie wygląd, a spełnione życzenie „brakuje mi tylko…” daje serduszko jak każde inne.

### Rzadkie sierści
Szesnaście odmian, których nie da się kupić ani wylosować. Każda przychodzi sama, gdy miasto ma to, co lubi (mgła, pierwszy śnieg, tęcza, zapas dżemu, 20 przyjaźni…), opisane w albumie zagadką. Zostaje na zawsze, śpi we własnym hamaku i przynosi mały stały dar. Między przybyszami mija 14–42 godzin.

### Pomnik mieszkańca
Od Rozkwitu 11 dowolny mieszkaniec może stanąć na cokole. Gracz wybiera **kogo**, jedną z sześciu **póz** (macha, z dumą, przy pracy, gra, świętuje, czyta), **metal** (brąz, srebro, złoto) i **napis** na tabliczce; napisy biorą się z tego, co ten chomik naprawdę przeżył: jego pracy, talentu, cechy, przyjaźni, opieki nad maluchem. Rzeźba nosi strój, który mieszkaniec miał na sobie.
- Kto ma pomnik, pracuje szybciej o 10 / 20 / 35 %, a przechodząc obok staje przy nim w tej samej pozie.
- Osobę, pozę i napis zmienia się za darmo. Metal kosztuje 45 i 135 żołędzi, następny cokół o 15 więcej od poprzedniego; schowanie pomnika oddaje połowę.

### Co dzieje się na ulicach
Co pół minuty reżyser szuka wolnego kawałka trawy w pobliżu tego, na co patrzy gracz, zbiera prawdziwych mieszkańców i gra jedną z **24 scenek**: piknik, mecz orzechem, orkiestrę na pudełku zapałek, ognisko, urodziny, lepienie bałwana, kąpiel z Wielką Żółtą Kaczką, cień Kota sunący nad ogrodem… Scenki zależą od pory dnia, pory roku i pogody. Nad scenką pojawia się aparat: stuknięcie robi **prawdziwe zdjęcie tego miasta**, które trafia do **Albumu chwil** z imionami, porą roku i dniem. Pierwsze zdjęcie chwili daje żołądź i pomysły, kolejne drobne pestki (do 12 dziennie). Puste strony albumu podpowiadają, kiedy zaglądać.

### Pogoda
Siedem zjawisk: deszcz, tęcza, wiatr, mgła, upał, śnieżyca, spadające gwiazdy. Każde komuś pomaga (np. deszcz przyspiesza uprawy o 25 % i zostawia grzyby), żadne nie szkodzi i żadne nie liczy się podczas nieobecności. W deszczu chomiki rozkładają parasole i skaczą po kałużach.

### Goście i podarta pocztówka
Od Rozkwitu 3 do miasta zaglądają podróżni: wróbel-listonosz, jeż-zegarmistrz, mysz-malarka, ślimaczyca-podróżniczka, mała biedronka, kret-inżynier, żaba-śpiewaczka i wiewiórka-kupcowa. Gość przychodzi po swojemu (wróbel ląduje, kret się wykopuje, żaba skacze), rozbija obóz tam, gdzie widać go z kamery, a sąsiedzi przychodzą posłuchać.
- **Trzy rozmowy z wyborem.** Każda odpowiedź daje coś innego: mały stały efekt (np. ceny +2 %), prezent, radość kilku mieszkańców albo coś do oddania. Gość pamięta poprzednią odpowiedź.
- **Tempo:** najwyżej dwie nowe rozmowy dziennie, historie przeplatają się. Po trzeciej rozmowie zostaje pamiątka (jedna z 8 dekoracji, pierwsza sztuka gratis) i kawałek pocztówki, którą podarł wiatr. Osiem kawałków składa list od właścicielki budzika.
- **Bez presji:** gość czeka, ile trzeba, także przez noc. Po zakończeniu historii wraca jako przyjaciel z drobną przysługą.

### Święta pór roku
Pora roku zmienia się co prawdziwą dobę, a każda ma własne święto na placu ze starej płyty gramofonowej (Rozkwit 7): **Święto Wstążek**, **Noc Wianków**, **Święto Dyni**, **Święto Światełek**.
- **Trzy kroki przygotowań** za towary, które miasto naprawdę wytwarza (najwyżej 20 minut pracy na towar). Plac zmienia się na oczach gracza: maszt i wstążki, ognisko i kwietne koła, dyniowe lampiony, świerk w naparstku. Po pierwszym kroku gracz wybiera jeden z trzech wyglądów.
- **Taniec** na środku płyty: korowód wokół słupa, skoki przez ognisko, pochód z lampionami, wspólne zapalanie światełek. Powstaje osobna strona w albumie, 3 żołędzie i jedna z 12 sezonowych dekoracji (pierwsza sztuka gratis), a dar pory roku działa tego dnia podwójnie.
- **Nic nie przepada:** niedokończone przygotowania czekają, aż pora roku wróci. Po tańcu miasto zaczyna odkładać towar na jutrzejsze święto.

### Malowanie
Dziesięć par kolorów farby na każdy budynek, z podglądem na żywo. Farba to czysta ozdoba za niewielkie pestki. Całą okolicę można pomalować za jednym razem.

### Wielkie budowle
Cztery wspólne dzieła, każde w trzech etapach, które widać z daleka i które zmieniają całe miasto:
- **Karuzela z pozytywki** (Rozkwit 10) kręci się naprawdę: mieszkańcy ustawiają się w kolejce, wsiadają i zsiadają. Co kilka godzin gracz zaprasza trzy pary, które po przejażdżce są sobie bliższe.
- **Obserwatorium z globusa** (14): nocą przez lunetę widać gwiazdozbiór, który gracz sam wyszywa palcem na granatowym płótnie. Dwanaście gwiazdozbiorów, każdy ze swoją historią i darem; jeden wybrany patronuje miastu.
- **Kolejka na sprężynę** (16, po złożeniu pocztówki) jeździ na szczudłach dookoła wszystkich krain, zabiera towar albo pasażerów i skraca drogi do magazynu. Można się nią przejechać.
- **Balon z cebuli** (22) lata na wyprawy po pocztówki z daleka i skarby.

### Dzielnice
Od Rozkwitu 11 każda okolica może dostać bramę z charakterem: **rzemiosło** (nożyce), **ogrody** (strąk groszku na marchewkach), **handel** (markiza na stosach guzików), **zabawa** (laski cukrowe), **cisza** (kołdra na klamerkach).
- Pasujący budynek daje 1 punkt, od 5. poziomu 2 punkty, pasująca ozdoba 1 punkt. Kopie się nie liczą, więc opłaca się różnorodność i dbanie o domy.
- Punkty (najwyżej 12) przyspieszają pasujące budynki **w tej okolicy** o 2–3 % za punkt i dają drobną premię całemu miastu. Cicha dzielnica dokłada łóżka.
- Przy 6 punktach brama dostaje chorągiewki, przy 12 lampki. Pierwszy raz to 2 i 5 żołędzi oraz wpis w kronice.
- Panel dzielnicy pokazuje, czego brakuje, i jednym stuknięciem buduje to tutaj albo przenosi najmniej potrzebną kopię z innej okolicy. Przenoszenie jest darmowe, więc miasto można układać od nowa.
- Mieszkańcy przechodzą pod bramami i zatrzymują się przy nich: pod nożycami ktoś majsterkuje, pod groszkiem podjada, na klamerkach drzemie.

### Nakręcanki
Blaszani pomocnicy na kluczyk z Warsztatu zabawek. Każdy bierze na siebie jedną drobną czynność, ale najpierw czeka 40 sekund na gracza, więc nikomu nie zabiera zabawy.

| Nakręcanka | Rozkwit | Co robi |
|---|---|---|
| Mysz Zguba | 12 | zbiera znaleziska z trawy |
| Żaba Ciach | 13 | przecina wstęgi (prezent większy o 50 % na poziom), ostatnią zostawia graczowi |
| Kaczka Kwita | 14 | wysyła listy, do których wszystko jest gotowe |
| Krab Boczek | 15 | ładuje statek i wysyła pełny |
| Słoń Konewka | 17 | podlewa uprawy: zbiory +6 / 12 / 18 % |
| Miś Bumcyk | 18 | rozpędza Kołowrotek, gdy ma pełny zapas |

Sprężyna wystarcza na kilka czynności w ciągu ośmiu godzin i ma trzy stopnie mocy. Nakręcanki chodzą po mieście własnym krokiem, można je zaczepić, podejrzeć i wysłać na odpoczynek. Pracują też pod nieobecność gracza, a karta powrotu mówi, co zrobiły.

## 7. Krainy
| Kraina | Od Rozkwitu | Nowy towar → wyrób | Czym się wyróżnia |
|---|---|---|---|
| Polana | 1 | ziarno, patyki, kamyki, puch | start, stary wąż ogrodowy |
| Grządka | 5 | truskawki → dżem | rozbite doniczki |
| Staw | 9 | glina → garnuszki, cegiełki | przystań i łódź |
| Skalniak | 13 | szkiełka → lampiony | krasnal, światło nocą |
| Sad | 17 | miód → torciki | pień i ule |
| Klosz | 21 | kakao → praliny | szklany klosz z egzotyką |

## 8. Postęp
- **Rozkwit** — poziom miasta; odblokowuje budynki, limity, dekoracje i krainy. Punkty daje się tylko za nowe rekordy, nie za burzenie i stawianie od nowa.
- **Cele** — 75 kroków od nakręcenia budzika po piąty Festyn. Kto utknął na jednym, oddaje bez czekania gotowe spośród sześciu następnych. Po ostatnim zaczynają się **marzenia mieszkańców**: jedno naraz, wymyślone przez konkretnego chomika na miarę miasta, bez końca.
- **Badania** — 24 w czterech gałęziach (handel, praca, dom, technika); ostatnie w każdej gałęzi można rozwijać bez końca.
- **Osiągnięcia** — 24 × 3 stopnie. **Skarby** — 30 w 6 zestawach ze stałą premią; trzy powtórki wymieniają się na brakujący.
- **Festyn** (Rozkwit 20) — odpowiednik prestiżu, który **niczego nie zabiera**: wielkie święto za towary, w zamian jedna z czterech stałych wstęg.

## 9. Handel
Targ sprzedaje sam (skrzynka uczciwości działa nawet bez sprzedawcy). **Listy** proszą o 1–3 towary po lepszej cenie. **Łódź** co 3 h zabiera skrzynie za podwójną cenę; pełna wraca z żołędziem. **Karawana żuka** staje na 25 min i płaci 2,4× za jeden towar.

## 10. Sprężyna i nieobecność
Budzik nakręcony przez gracza pracuje **8 godzin**. Zysk liczy ten sam kod ekonomii co na żywo, z wydajnością od 55 % (Ratusz 1) do 100 %. Powrót pokazuje, co wyprodukowano, co zrobiły Nakręcanki, które plany gracza się spełniły (te są zawsze na górze), kto przyszedł i co zatrzymywało miasto. **Wielki Kołowrotek** to aktywny odpowiednik: ładuje się co 2 h (najwyżej 3) i rozpędza miasto na 10 min.

## 11. Trzy etapy gry
- **Początek (pierwsza godzina):** wiosna, przewodnik gestami, pierwszy łańcuch ziarno → mąka → bułeczki, pierwsi mieszkańcy z imionami. Ratusz 2 ok. 20. minuty, potem Kołowrotek i druga kraina.
- **Środek (dni 2–10):** kilka łańcuchów konkuruje o materiały i pracowników, dochodzą łódź, karawana, badania, bohaterowie i logistyka między krainami.
- **Późna gra (od ok. 2. tygodnia):** Sad i Klosz, złożone wyroby, wielkie budowle, dzielnice, Festyny, komplety skarbów, pomniki, marzenia i badania bez końca.

## 12. Po co wracać (bez przymusu)
Zawsze coś się skończyło: budowa, łódź, wyprawa. Pora roku zmienia się każdego dnia, ktoś ma życzenie, ktoś awansował. **Czego nie ma:** energii, kar za nieobecność, serii logowań, odliczania „ostatniej szansy”, przepadających nagród. Zadania dnia są dobrowolne.

## Monetyzacja (tylko projekt)
W grze **nie ma** żadnych płatności, reklam ani miejsc na nie. Gdyby kiedyś miały powstać, granice są takie:
- **Dopuszczalne:** jednorazowy zakup „Pełna spiżarnia” (wsparcie twórców + zestaw strojów), paczki dekoracji i strojów, dobrowolna reklama zamiast czekania na ładunek Kołowrotka — najwyżej 3 dziennie, bez żadnej straty dla tych, którzy odmówią.
- **Niedopuszczalne:** losowe skrzynki za pieniądze, energia, sprzedaż mocy produkcyjnej, bohaterów lub krain, wyskakujące oferty, waluta kupna z ukrytym przelicznikiem.
- **Dlaczego tak:** Złote Żołędzie są dziś wyłącznie nagrodą. Sprzedawanie ich zmieniłoby bohaterów i przyspieszenia w płacenie za przewagę.
