# Architektura techniczna

Godot 4.8 (renderer „Mobile”, Vulkan), GDScript. Cel: Android w pionie, gra działa też w oknie na komputerze.

## Warstwy
```
data/*.json ──► Defs ──► src/sim (City, Economy, Population, Progress, Trade, Stories, CityGrid, PathNet)
                              │  polecenia: build(), upgrade(), assign() …      ▲
                              │  zdarzenie: happened(kind, data)                │
                              ▼                                                 │
                    src/city, src/hamsters, src/world (obraz)      src/ui, src/build (dotyk, panele)
```
- **Symulacja nie zna obrazu.** `City` da się uruchomić bez okna; tak działają testy, bot balansu i obliczanie nieobecności.
- **Obraz niczego nie rozstrzyga.** Czyta stan i reaguje na `happened`.
- **Dane osobno.** Koszty, czasy, odblokowania i teksty (pl/en) są w JSON.

## Najważniejsze klasy
| Klasa | Rola |
|---|---|
| `CityState` | wszystko, co trafia do zapisu |
| `City` | polecenia, czas, premie, nastrój, nieobecność |
| `Economy` | model przepływów: towar = zbiornik, warsztat = rura; `solve()` znajduje stan ustalony, `advance()` skacze między zdarzeniami |
| `Population` | mieszkańcy, przydział pracy, doświadczenie |
| `Trade`, `Stories`, `Progress` | zamówienia, łódź, karawana; życzenia, znaleziska, skarby, bohaterowie; cele, poziomy, osiągnięcia |
| `Guests` | kolejność i tempo wizyt, ceny, odpowiedzi, stałe efekty, pamiątki; stan w `CityState.guests` |
| `Bonds` | przyjaźnie (`CityState.friends`, znajomości w `bonds`), premia za wspólną pracę, maluchy i ich dorastanie |
| `Coats`, `Wardrobe` | warunki i dary rzadkich sierści; szafa miasta, wkładanie, zdejmowanie i farbowanie |
| `Feasts` | trzy kroki święta, wygląd, cena ustalona raz na krok, taniec, wspomnienia lat; stan w `CityState.feasts` |
| `Shelf` | co miasto odkłada i dla kogo (`sort_out`, `apply` → `Economy.hold`, `keep`) oraz tablica planów (`CityState.plans`); `tick()` kupuje sam, także w `catch_up()` |
| `Works` | cztery wielkie budowle: etapy, przejażdżki, gwiazdozbiory, trasa i ładunek kolejki, balon; stan w `CityState.works` |
| `Districts` | charakter okolic: `count()` liczy raz na przeliczenie miasta, co gdzie stoi, `help(b)` i `beds(b)` oddają premię budynkowi, `collect()` całemu miastu; stan w `CityState.districts` |
| `Toys` | sześć Nakręcanek: sprężyny, czekanie na gracza (`POLITE`), wykonywanie czynności na żywo i w krokach nieobecności; `paw` mówi, że to zabawka, a nie gracz, coś zrobiła |
| `Statues` | pomniki; wszystko jest zapisane w samej ozdobie (`who, look, wear, pose, metal, words, paid`), duma trafia do `Resident.pride` |
| `CityGrid`, `PathNet` | zajęte pola i reguły stawiania; graf dróg (AStar), wydeptane i brukowane trasy są tańsze, krzaki (`thick`) dwadzieścia razy droższe, więc każdy je obchodzi |
| `CityGrid.check_house`, `PathNet.severs` | jedno pytanie dla palca gracza, tablicy planów i bram: czy ściany na tych polach zamkną jedyne przejście. Odpowiada graf „jak będzie” (`later`: wszystkie krainy otwarte, działki portu i stacji zajęte, bez krzaków i kolejki linowej), a dopóki są chmury, także dzisiejszy (`star`). Zakamarki do 10 pól (`POCKET`) są pomijane i nikt do nich nie idzie. Koszt: ok. 0,3–0,9 ms na każde nowe pole pod palcem |
| `Game`, `SaveFile`, `Prefs` | sesja, zapis, ustawienia |
| `CityView`, `BuildingLayer`, `Crowd`, `Brain`, `Traffic`, `World`, `Atmosphere`, `Fx`, `Life` | widok |
| `Moments`, `StreetScene`, `Visitors` | reżyser scenek ulicznych; aktor gościa poruszany zwykłym kodem (jest zawsze jeden) |
| `FeastLayer`, `FeastScene` | wystrój placu i tańce; na czas tańca interfejs się chowa (`GameUi.curtain`), a doba przyspiesza do właściwej pory (`Atmosphere.hurry`) |
| `WorksLayer`, `CarouselRide`, `RailwayLine`, `BalloonFlight` | ruch wielkich budowli; pasażerów prowadzi `Agent.carried`, a jazdę i lot ogląda się kamerą na siedzeniu (`CameraRig.seated`) |
| `GateLayer` | bramy dzielnic: siatka zależna od charakteru i etapu, dotyk, drobne iskry i liście; słupki blokują drogę, środkowy rząd pól (`CityGrid.lanes`) przyciąga przechodniów |
| `ToyLayer` | chód, praca i odpoczynek Nakręcanek; ruch części liczony w kodzie, bo jest ich najwyżej sześć |
| `StatueLayer` | figury pomników: jedna `MultiMesh` na ciało i na każdy element stroju, dane instancji takie same jak u tłumu |
| `PlanLayer`, `Note` | wytyczone działki (cztery kołki, nitka, rysunek domu) i kartki z tablicy na ekranie |
| `Sight` | czy kawałek ziemi widać od strony kamery: promienie przez prawdziwe wysokości domów, ozdób i roślin |
| `GameUi`, `Hud`, `Sheet` + `src/ui/sheets/*`, `Overlay`, `Guide`, `Placer` | interfejs i budowanie |

## Czas i nieobecność
- Na żywo `Game` wywołuje `City.tick(0,25 s)`. Po powrocie `City.catch_up(unix)` liczy najwyżej 8 h tym samym kodem ekonomii w ok. 50 krokach (8 h dużego miasta: ok. 90 ms na komputerze testowym).
- Nieobecność jest dzielona o północy UTC: godziny przed nią mają wczorajszą porę roku i święto, godziny po niej dzisiejsze.
- `last_seen` pilnuje, żeby ta sama godzina nie była zapłacona dwa razy. Gdy zegar telefonu cofnie się po „pobraniu” przyszłych godzin, powstaje dług (`debt`, najwyżej 8 h), który najpierw trzeba odczekać.
- Wydajność nieobecności: 55–100 % zależnie od ratusza i badań.

## Grafik pracy i targ
- `Population.auto_assign` rozdaje łapki po jednej tam, gdzie dają najwięcej. Warsztat bez surowca ocenia **razem z jego dostawcą**, bo młyn i piekarnia osobno są warte zero, a razem najwięcej w mieście. Działa po każdej zmianie, a poza tym co 90 s.
- `City._market_floor` mówi targowi, ile zostawić: półproduktom zapas na 4 minuty pracy warsztatów (+10 sztuk), wyrobom 4 sztuki, materiałom i rzeczom z półki to, na co ktoś czeka.

## Zapis
Plik: nagłówek, SHA-256, skompresowane dane. Zapis do `.tmp` → ponowny odczyt i sprawdzenie → stary plik jako `.bak` → podmiana. Odczyt wybiera najnowszą kompletną kopię; uszkodzony plik zostaje jako `.broken`. Autozapis co 20 s, a po każdym poleceniu gracza w ciągu 1,5 s. „Nowe miasto” zachowuje stare jako `.old`.

## Rysowanie tanim kosztem
- Jeden wspólny materiał świata; ruch części budynków w shaderze (bez węzłów animacji).
- Chomiki, stroje, rośliny, ozdoby i trawa to `MultiMesh`; ciała chomików ustawia shader, więc nie ma szkieletów.
- Ziemię (podwórka, bruk, ścieżki, światło latarni) opisują małe tekstury 96×96 aktualizowane tylko po zmianie.
- Poziomy szczegółów siatek + trzy poziomy jakości: skala obrazu, wygładzanie, cienie, gęstość trawy, liczba widocznych chomików.
- Wygląd chomika to jedna liczba (`Resident.code`: sierść, kolor, ziarno, sierść drugiego opiekuna, maluch). Razem z fazą ruchu jedzie w dwóch wolnych polach macierzy instancji, bo w przeglądarce dane dodatkowe mają tylko połowę precyzji.
- `Crowd.join` każe chomikowi trzymać się innego (za nim, obok albo na jego głowie); `Crowd.spotlight` usuwa z kadru tych, którzy zasłaniają bohatera zbliżenia.
- Trzy poziomy jakości (`CityView.set_quality`) zmieniają też liczbę widocznych chomików (40 / 80 / 140), odległość prostych siatek, gęstość roślin i to, które drobiazgi rzucają cień. Co ile kosztuje, pokazuje `tools/g.sh test res://tests/tris.tscn -- dist=92 stage=late`.
- Mapa ogląda ogród bardziej z góry im wyższy ekran (`CameraRig.pitch_for`), dzięki czemu na telefonie zajmuje ok. 45 % obrazu zamiast 36 %.
- Chomiki poza ekranem myślą co ósmą klatkę; dalekie mają prostszą siatkę i nie noszą dodatków.

## Rozszerzanie
Nowy towar, budynek, badanie, cel lub cecha = wpis w JSON + nazwa w `data/text`. Nowe zdarzenie symulacji = `emit_event("nazwa", {…})` i reakcja w `CityView`/`GameUi`/`Soundscape`.
