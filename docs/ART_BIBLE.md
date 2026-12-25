# Art Bible — „Hamster City: Miasto na sprężynę”

## Kierunek
Diorama z letniego popołudnia: miękkie kształty z lekką fazą, matowe kolory plakatowe, przedmioty codziennego użytku w skali chomika (1 pole ≈ 1 chomik szerokości z zapasem). Nic nie jest „plastikowe low-poly”: krawędzie są sfazowane, powierzchnie mają malowany odcień, a detal jest tam, gdzie patrzy gracz (drzwi, okna, szyldy).

## Zasady kształtu
- Każdy budynek poznaje się po sylwetce z daleka: jedna duża rzecz (toster, imbryk, but) + 2–4 ślady życia (drzwi, okno, lampion, skrzynki).
- Trzy wyglądy: poziomy 1–3, 4–7, 8–10. Kolejny wygląd dodaje bryłę, nie tylko kolor.
- Drzwi, okna i lampiony są wspólne dla całego miasta (biblioteka `tools/blender/hc/kit.py`), dzięki temu świat jest spójny.
- Coś się rusza: skrzydła, para, koła, chorągiewki — animacja zapisana w wierzchołkach, liczona w shaderze.

## Paleta (`hc/kit.py → PALETTE`, `src/ui/ui.gd`)
Akcenty: czerwień budzika, morski turkus dachów, musztarda, krem, drewno. Zieleń trawy ciepła, cienie chłodne, nigdy czarne. Interfejs: krem papieru, atramentowy brąz, pomarańcz przycisków głównych, zieleń „odbierz”.

## Krainy
| Kraina | Nastrój | Znaki szczególne |
|---|---|---|
| Polana | słoneczny trawnik | wąż ogrodowy-wodospad, budzik, dmuchawce |
| Grządka | warzywnik | słoneczniki, dynie, łopatka, doniczka |
| Staw | chłodna woda | mostek-linijka, trzciny, przystań z łódką |
| Skalniak | piach i kamień | krasnal, kryształy, sukulenty |
| Sad | rdzawa jesień | pniak, liście, prawdziwki |
| Szklany Klosz | wilgotna dżungla | szklany klosz, monstery, storczyki |

## Chomiki
Kulista sylwetka, krótkie łapki, ogromne oczy, policzki, które rosną od ziarna. 14 umaszczeń codziennych i 16 rzadkich (tygrys, porcelana, gwiazdy, arbuz, panda…), 12 kolorów ubrań, 44 elementy stroju, 14 narzędzi i 14 rodzajów niesionego ładunku. Rzadkie sierści mają wzór czytelny z daleka i jeden pomysł na odmianę; oczy, nos i łapki zostają takie same, żeby nadal byli z tej samej rodziny. Maluch ma większą głowę, krótsze nogi i kiełek zamiast czapki, a na sierści łatki drugiego opiekuna. Animacje (32) liczone w shaderze z części ciała, z naprzemiennym naciskiem i rozciągnięciem. Pracujący chomik nigdy nie stoi tyłem do gracza — pilnuje tego `tools/python/make_spots.py`.

## Goście
Obce sylwetki mają się odróżniać od chomików na pierwszy rzut oka: kolce jeża, dom z kominem na skorupie, ogon wiewiórki, kask kreta. Każdy ma jeden mocny kolor, jeden rekwizyt zawodu i obóz z zagubionych rzeczy (blat z zegarem, herbata na kapslu, scena na bębenku). Oczy mają tę samą budowę co u chomików, żeby wszyscy należeli do jednego świata.

## Światło, pogoda, pory
Doba w shaderach: ciepły poranek, jasne południe, różowy wieczór, granatowa noc z ciepłymi oknami i lampionami. Pora roku zmienia trawę, liście, śnieg na poziomych powierzchniach i to, co unosi się w powietrzu.

**Pogoda** jest czytelna bez napisów: smugi deszczu i kręgi na wodzie, kałuże, łuk tęczy nad horyzontem, mgła przy ziemi, drgające światło upału, meteory. Parasole to liść, bibułka z koktajlu i kapelusz muchomora.

**Ogień** świeci własnym kolorem (czerwień → pomarańcz → żółć), okna i lampiony ciepłą bielą. Lampy rozjaśniają ziemię, więc nocą światło zawsze ma źródło.

**Święta** stoją na płycie gramofonowej: tuba jest głośnikiem, a środek płyty parkietem. Każde ma jeden znak widoczny z daleka (maszt z wstążkami, kwietne koła i ognisko, korowód dyń, świerk w naparstku) i własne światło: poranek, zachód, zmierzch, noc. Wystrój pojawia się też na progach domów.

**Plany** wyglądają jak robota chomików: cztery zapałki, czerwona nitka i biały rysunek domu na niebieskim papierze. Na ekranie są kartkami z pinezką: żółta to ulepszenie, niebieska budowa, zielona nowa kraina.

**Wielkie budowle** widać z drugiego końca ogrodu: czerwono-kremowy dach karuzeli, globus z lunetą na stosie książek, tor na kolorowych kredkach wokół całej dioramy, pasiasty balon. Trzy etapy to trzy różne sylwetki, a nie rusztowanie i gotowy budynek.

**Bramy dzielnic** to zgubione rzeczy dość duże, by pod nimi przejść. Każda ma herb na korkowej podkładce (tryb i młotek, kiełek, pestka, gwiazda, księżyc) i własny kolor, który wraca na mapie, w panelach i na chorągiewkach.

**Nakręcanki** to blacha, nie futro: gładkie, błyszczące bryły z malowanym wzorem, widoczny szew i duży mosiężny kluczyk, który obraca się podczas ruchu. Każda porusza się inaczej (mysz śmiga, żaba skacze, kaczka się kołysze, krab idzie bokiem, słoń się toczy, miś maszeruje), więc widać z daleka, kto idzie.

**Pomniki** są odlane z prawdziwych mieszkańców: ta sama bryła, sierść czytelna jako jaśniejszy i ciemniejszy metal, strój i rekwizyt w łapce. Metal odbija namalowany ogród (jasne niebo, ciemna linia żywopłotu, ciepła ziemia), a zimą nosi śnieg. Figura patrzy odrobinę obok tabliczki, w stronę widza, żeby poza była czytelna z domyślnej kamery.

**Skraj dioramy** jest z ziemi: tam, gdzie spotykają się dwa poziomy tarasu, narożnik jest zaokrąglony, żeby z okna kolejki nie było widać szczelin.

**Scenki** używają rekwizytów w skali chomika: piłka z orzecha, scena z pudełka zapałek, koc z serwetki. Trawa pod scenką jest wydeptana, a kompozycja otwarta w stronę kamery. Zdjęcia w albumie mają papierową ramkę i lekki przechył.

**Farba** zastępuje tylko czerwienie i turkusy modelu oraz ścianki oznaczone w Blenderze; drewno, szkło i cień zostają, więc każda para kolorów pasuje do reszty miasta.

## Interfejs
Papier z przeszyciem, materiałowe guziki z grubszą dolną krawędzią, własny krój **Pestka** (zaokrąglony, z symbolami gry). Bez gradientów, bez neonów, bez kart „szkło”. Miasto zawsze zostaje na ekranie: panele wjeżdżają od dołu, a kamera przesuwa się tak, żeby wybrany budynek był widoczny.

## Czego unikamy
Losowych emoji, ikon z internetu, tekstu na budynkach, czystej czerni i bieli, animacji bez przyczyny, pustych placów bez śladu życia.
