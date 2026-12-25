# Testy

Wszystkie automatyczne naraz: `bash tools/test_all.sh` (~3,5 min, najwyżej 9 gier naraz). Pojedynczo: `tools/g.sh suite <nazwa>` i `tools/g.sh play part=<nazwa>`.

| Zestaw | Co sprawdza | Ostatni wynik |
|---|---|---|
| `suite save` | pełny zapis i odczyt, uszkodzony/ucięty plik, przerwany zapis, dwie zniszczone kopie, sesja `Game` | 82/82 |
| `suite afk` | limit 8 h (8 h = 30 h), brak podwójnej wypłaty, krótkie przerwy ≈ jedna długa, zgodność z grą na żywo, cofnięty i przyszły zegar | 49/49 |
| `suite rules` | odmowy stawiania, dokładne ceny, zwroty, pętle bez zysku, osiągalność kosztów, specjalizacje, malowanie, pogoda, album, motek | 299/299 |
| `suite gone` | każdy rodzaj budynku zburzony do ostatniego, potem 5 minut gry i 8 godzin nieobecności bez błędu | 40/40 |
| `suite ways` | każda kolejność odkrywania krain, ogród z prawdziwymi krzakami i głazami, trzy miasta zabudowane tak gęsto, jak pozwalają reguły, przenosiny, otwarcie reszty krain, port i stacja: wszędzie da się dojść do każdych drzwi | 156/156 |
| `suite guests` | każda odpowiedź w 24 rozmowach: cena, efekt, nagroda, brak podwójnej wypłaty, teksty, zapis; kolejność i tempo historii, przyjaciele, pamiątki | 902/902 |
| `suite people` | przyjaźnie (tempo, limity, premia), maluchy (prośba, opieka, dorastanie, łóżka), warunki 16 rzadkich sierści, szafa i ceny, stare zapisy | 750/750 |
| `suite feasts` | dane czterech świąt, ceny z tego, co miasto wytwarza, kroki, taniec i nagrody, dekoracje, powrót po latach, przygotowania po północy | 923/923 |
| `suite party` | 12 tańców na prawdziwym placu: wszyscy na miejscach, nikt się nie przenika, sprzątanie, zdjęcie | 279/279 |
| `suite shelf` | kto na co czeka, uzbieranie mimo głodnych warsztatów, jeden duży zakup, pierwszy pracownik, kartki w domu i pod nieobecność, zakup ręczny, zajęta działka, krainy, zapis, północ | 128/128 |
| `suite works` | etapy i ceny czterech wielkich budowli, przejażdżki, 12 gwiazdozbiorów i ich dary, trasa i ładunek kolejki, wyprawy balonu, zapis | 866/866 |
| `suite rides` | trzy minuty życia karuzeli, przystanki i pasażerowie kolejki, lot balonu, astronom przy globusie | 101/101 |
| `suite districts` | dane pięciu charakterów, punkty, etapy i jednorazowe nagrody, premie tylko we własnej okolicy, łóżka, przejście pod bramą, przenoszenie, malowanie okolicy, zapis, trzy minuty ruchu pod bramami | 1069/1069 |
| `suite toys` | dane sześciu Nakręcanek, ceny, czekanie na gracza, każda czynność na żywo i przez 8 godzin nieobecności, odpoczynek, zapis, ruch w mieście | 998/998 |
| `suite statues` | ceny i metale, duma, napisy, schowanie, stare zapisy, figury i ich dane; każda dostępna ozdoba jest w sklepie na każdym poziomie | 1198/1198 |
| `suite goals` | wszystkie 75 celów osiągalne i po kolei, oddawanie z wyprzedzeniem, marzenia, badania bez końca, zapowiedzi poziomów | 1602/1602 |
| `suite family` | na ulicy: dreptanie za opiekunem, jazda na głowie, uścisk, spacer we dwoje, pozowanie, stroje widoczne od razu, 15 minut życia miasta, dorastanie | 47/47 |
| `suite visitors` | ośmioro gości w trzech miastach: dojście, miejsce blisko zegara i widoczne, obóz, rozmowa, odejście, zabudowanie obozu, powrót po nieobecności | 370/370 |
| `suite monkey` | 3300 losowych poleceń na trzech miastach + kontrola spójności | 14 029/14 029 |
| `suite texts` | komplet pl/en, zgodne luki `{0}`, każdy znak w czcionce, nazwy danych | 4256/4256 |
| `play start` | nowy gracz prowadzony łapką, prawdziwy dotyk; telefon 540×1140 i okno 1280×720 | 7/7 i 7/7 |
| `suite scenes1–3` | 24 scenki od początku do końca w późnym mieście: miejsce, obsada, zdjęcie, posprzątanie po sobie | 322/322 |
| `play hands` | mysz na sprzęcie z ekranem dotykowym, przesuwanie, przybliżanie (także z palcem na budynku), stawianie, obrót, malowanie bruku, przenoszenie, zdjęcie scenki; telefon i szerokie okno | 34/34 i 34/34 |
| `play menus` | wszystkie panele i przyciski; telefon i szerokie okno | 36/36 i 36/36 |
| `play buttons1` | przyciski wszystkich paneli i zakładek poza rozmową z gościem, najwyżej 12 na zakładkę, do trzech razy z rzędu (część 1 z 6); telefon i szerokie okno | 903/903 i 715/715 |
| `play buttons2` | przyciski wszystkich paneli i zakładek poza rozmową z gościem, najwyżej 12 na zakładkę, do trzech razy z rzędu (część 2 z 6); telefon i szerokie okno | 660/660 i 333/333 |
| `play buttons3` | przyciski wszystkich paneli i zakładek poza rozmową z gościem, najwyżej 12 na zakładkę, do trzech razy z rzędu (część 3 z 6); telefon i szerokie okno | 351/351 i 223/223 |
| `play buttons4` | przyciski wszystkich paneli i zakładek poza rozmową z gościem, najwyżej 12 na zakładkę, do trzech razy z rzędu (część 4 z 6); telefon i szerokie okno | 403/403 i 260/260 |
| `play buttons5` | przyciski wszystkich paneli i zakładek poza rozmową z gościem, najwyżej 12 na zakładkę, do trzech razy z rzędu (część 5 z 6); telefon i szerokie okno | 402/402 i 366/366 |
| `play buttons6` | przyciski wszystkich paneli i zakładek poza rozmową z gościem, najwyżej 12 na zakładkę, do trzech razy z rzędu (część 6 z 6); telefon i szerokie okno | 376/376 i 669/669 |
| `play guest` | trzy rozmowy dotykiem (postać, dymek, przycisk), odpowiedzi, pamiątka, księga gości; telefon i szerokie okno | 32/32 i 32/32 |
| `play family` | karta z przyjaciółmi, przymiarka, zakup, farbowanie, losowy strój, zmiana imienia, dymek malucha i wybór drogi, album sierści; telefon i szerokie okno | 17/17 i 17/17 |
| `play feast` | dymek nad placem, trzy kroki, wybór wyglądu, taniec, karta z nagrodą, kalendarz; telefon i szerokie okno | 27/27 i 27/27 |
| `play plans` | przypięcie i zdjęcie kartki, wytyczenie działki, samoczynny start, kraina; telefon i szerokie okno | 21/21 i 21/21 |
| `play works` | bilety na karuzelę, gwiazdozbiór wyszyty palcem, stacja, przejażdżka kolejką, lot; telefon i szerokie okno | 36/36 i 36/36 |
| `play district` | mapa, wybór charakteru, stawianie, obrót, dotyk bramy, sprowadzenie warsztatu, malowanie okolicy, zmiana charakteru, przenoszenie przytrzymaniem; telefon i szerokie okno | 25/25 i 25/25 |
| `play toys` | drzwi w panelu miasta, zakup myszy, jej pierwsza praca, zaczepienie na ulicy, odpoczynek, podgląd, mocniejsza sprężyna; telefon i szerokie okno | 16/16 i 16/16 |
| `play statue` | zakup, wybór osoby, pozy, napisu i metalu, dotyk pomnika, przeniesienie, schowanie; telefon i szerokie okno | 18/18 i 18/18 |
| `reopen` | osobne procesy: zamknięcie, ponowne otwarcie, 5 h przerwy, zabicie procesu | 11/11 |
| `tools/same.sh` | osiem widoków późnego miasta namalowanych przez renderer telefonu i przeglądarki, porównane plamami | 8/8 |
| `test_audio` | każdy dźwięk z kodu istnieje | 57, brak braków |

## Wydajność (RTX 4060, obraz 1080×2280; **bez pomiaru na telefonie**)
| Widok | Wywołania (obraz + cień) | Trójkąty |
|---|---|---|
| wczesne miasto | ~106 + 37 | ~95 tys. |
| średnie miasto | ~112–168 + 90 | ~156–200 tys. |
| późne, bardzo blisko (22) | 240 + 176 | 328 tys. (najniższa jakość 277 tys.) |
| późne, zwykły widok (34) | 275 + 181 | 375 tys. (najniższa 322 tys., najwyższa 412 tys.) |
| późne, cała mapa (92) | 291 + 70 | 334 tys. (najniższa 287 tys., najwyższa 426 tys.) |

Późne miasto przekracza założony budżet 150 wywołań. Najwięcej biorą budynki (228 tys. trójkątów w 37 wywołaniach) i świat (126 wywołań).

## Renderer przeglądarkowy
Zdjęcia tego samego miasta w rendererze Mobile i Compatibility porównane obok siebie: dzień, noc, deszcz, zima, portrety, stawianie budynku, całe okno gry. Średnie kolory różnią się o mniej niż 5 na 255 w kanałach R i G. Strona startowa obejrzana w 375×812 i 1280×760, pobieranie w częściach i pamięć podręczna działają.

**Gra w przeglądarce (Chromium, WebGL2, RTX 4060), sprawdzona ręcznie:** karta powitalna, nakręcanie zegara, nagroda za cel, menu budowania, postawienie domku i pola, budowa, zmiana rozmiaru okna, zapis po odświeżeniu, dźwięk (kontekst 48 kHz, sygnał obecny), konsola bez błędów. W późnym mieście: panel miasta z dwunastoma drzwiami, Nakręcanki, karta pomnika po dotknięciu figury, tablica planów, dwa kroki święta, karta mieszkańca. W wydaniu z 25.12 jeszcze raz: nowe miasto z łapką przy zegarze oraz stawianie i przeciąganie domku w późnym mieście, także na miejsce niedozwolone.

| Pomiar | Wynik |
|---|---|
| zupełnie pierwszy start, materiały kompilowane od zera | 7,2 s (było ok. 25 s) |
| kolejny start | ok. 4 s |
| klatka wczesnego miasta | mediana 4,5 ms, najgorsza 7 ms |
| klatka późnego miasta (101 mieszkańców, 59 budynków), 899 klatek w wydaniu z 25.12 | mediana 5,6 ms = pełne 180 Hz, najgorsza 5,8 ms |
| w ramce artefaktu | start 6,6 s, ok. 62 klatki/s, zapis przetrwał nową wersję |

## Błędy znalezione przez testy i boty w tym cyklu
- Przybliżanie dwoma palcami po 0,4 s podnosiło budynek spod pierwszego palca (`play hands`).
- Magazyn zatrzymywał się o jedną sztukę przed potrzebną ilością, więc list lub kartka mogły czekać bez końca (`suite shelf`).
- Pod nieobecność miasto pracowało z wczorajszą porą roku; towary zużywane przez warsztaty nigdy się nie zbierały (bot).
- W przeglądarce mapa ogrodu była pusta: niebo stało bliżej niż miasto (ręczne przejście późnego miasta; teraz pilnuje tego `tools/same.sh`).
- Rozebranie wielkiej budowli gubiło żołędzie i pomysły, a pełna karuzela potrafiła się zakleszczyć (`suite works`, `suite rides`).
- Brama przy granicy dwóch okolic była odrzucana bez powodu; część tancerzy obchodziła pół miasta i spóźniała się na święto (`suite districts`, `suite party`).
- **Zawieszenie wersji przeglądarkowej (zgłoszenie z iPhone'a, 25.12.2026).** Po zmianie trybu towaru w Magazynie stary wiersz znikał, ale jego odświeżanie działało dalej i sięgało po usunięte elementy. Silnik w wersji wydaniowej nie sprawdza takich odwołań, więc cała gra stawała na błędzie pamięci. Ten sam skutek miały: „Zburz budynek → Tak” i „Zacznij od nowa → Tak” (odpowiedź korzystała z zamkniętego już panelu), panel Planów z towarem odłożonym na bramę oraz zburzenie poczty (zamówienia pytały o jej poziom).
- Testy dotykowe i zestawy reguł nie zwracały uwagi na błędy wypisywane przez silnik. Teraz `tests/errors.gd` zbiera je wszystkie i każdy kończy się niezaliczonym testem.
- Pasek stawiania z czterema surowcami wychodził poza ekran telefonu (zdjęcia ekranów).
- Pomnika nie było w sklepie, dopóki trzy inne ozdoby pozostawały zablokowane; dotknięcie pomnika otwierało dom za nim (`play statue`).
- Karta skarbu od blaszanej myszy wyskakiwała w środku innej czynności (`play hands`).
- Pasek celu tracił tło i zjeżdżał na przyciski, gdy następny cel miał dokładnie ten sam rozmiar (zdjęcia ekranów).
- Po postawieniu magazynu młode miasto przez 10 minut prawie nic nie zarabiało (bot z zapisem co minutę).
- Karta powrotu przemilczała ulepszenia z tablicy planów (zdjęcia ekranów, teraz `suite afk`).
- Przyciski schowane na czas święta dalej łapały dotyk w dolnej części ekranu (`play feast`).
- Na sprzęcie z ekranem dotykowym mysz działała tylko na przyciski, a miasto na nią nie reagowało (ręczne przejście w przeglądarce, teraz `play hands`).
- Jeden budynek na przesmyku odcinał cały wschodni brzeg stawu (218 pól); w testowych miastach cztery domy nie miały drogi do Ratusza (`suite scenes2`, teraz `suite ways`).
- Schody do krainy pod chmurami można było zabudować, zanim ktokolwiek je zobaczył (`suite monkey`).
- Na półki w Skalniaku i w Sadzie prowadziła droga tylko przez Klosz, kilka krain dalej (`suite ways`).

## Czego nie sprawdzono
- Przeglądarka: Firefox. Na iPhonie gra się uruchamia i rysuje poprawnie (zrzut ekranu z 25.12.2026), ale płynność i dłuższa gra nie były mierzone.
- Prawdziwy telefon z Androidem (brak SDK i szablonów eksportu).
- Dźwięk uchem człowieka: potwierdzono strojenie, głośność, brak przesterowań i widma, nie wrażenie.
