# Stav

Krátce: co je hotové, co je netestované, co je další. Starší záznamy zkracuj, ať má soubor nejvýš 150 řádků.

## Další krok

**Max zahraje s ukládáním** (Play, vyhrát a koupit, Stop, Play znovu), potom **David a Adam zahrají**.

## Hotové

- 31. 12. 2026: webová zkouška `docs/zkouska/index.html` (čtyři cesty, zvuk, tlačítko Start over). Max a kluci ji hráli a bavila je; počty pokusů nemáme zapsané.
- 31. 12. 2026: založené repo, plugin forge 0.39.1, plán, zadání. `Balance` (všechna čísla a čtyři cesty) a `Rules` (jeden pokus, výplata, pomoc zaseknutému) s testem `tools/tests/rules_test.lua`, který nechá robota celou hru 60krát přehrát.

- 31. 12. 2026: kód prototypu (server, stádo, brány a zdi, karta, cedule, mapa ze skriptu). Pravidla běží po krocích (`Rules.ramOne`), takže klient a server počítají stejně; 2468 kontrol prošlo v Lune. Založené místo `Zoo Stampede` (ID ve `forge.json`).

- 31. 12. 2026: po Maxově zkoušce jedno ovládání. Zrušené chození a cedule; startovní obrazovka se třemi vylepšeními s popisem a tlačítkem `RUN`, karta po pokusu je na ní. V Play na počítači prošlo: RUN myší i mezerníkem, nákup myší i klávesou, dva pokusy.

- 31. 12. 2026: vzhled podle webové zkoušky (pruhovaná cesta a tráva, stromy, mraky, dřevěné zdi, světlo, startovní okno s paprsky).

- 31. 12. 2026: zvířata jako modely z Blenderu (5 druhů a zlaté varianty, jeden `MeshPart` na zvíře, 1 900 až 2 700 trojúhelníků). Skript `tools/animals_model.py`, soubor `assets/animals.fbx`, asset `83730752698565` pod skupinou, ve hře `ReplicatedStorage.Animals` (uložené v místě, ne v repu).

- 31. 12. 2026: zvuky (`Controllers/Sfx`, knihovna Robloxu) a rozbíjení zdí (`Controllers/Fx`): prkna během nárazů vypadávají, při proražení výbuch, prach, jiskry, konfety a záblesk. V Play na počítači vyfoceno, v konzoli bez chyb.

- 31. 12. 2026: **vzhled jako na webu** (klukům se líbil víc než 3D): kresby z webové zkoušky (`assets/ui/atlas.png`, asset `96021062844511` pod skupinou) místo 3D zvířat, kreslená postava místo avatara, stejná kamera, ploché světlo a barvy, velká čísla, vyskakující `+4`, `x2`, `GOLDEN!`. V Play na počítači prošlo: brány, klec, rozbití zdi, „SO CLOSE!“, nákup HORNS; na simulovaném iPhonu 13 okno a 10 slonů. Konzole bez chyb.


- 31. 12. 2026: ozdoby (vlaječky, brána, plůtek, keře, balonky) Max odmítl a jsou pryč: chce lepší zvířata a postavu, ne víc věcí. Zvířata a kluk překreslení (`tools/atlas.html`): ohlížejí se, mají obličeje a stínování, chůze ze dvou obrázků (`atlas.png`, `atlas_step.png`, assety `105600781686679` a `116798145744930`). Karta MONEY má kreslený pytel. V Play na počítači prohlédnuto.
- 31. 12. 2026: při běhu chodila zvířata „pozpátku“ (byla čelem k hráči, a běžela od něj). Teď se při běhu kreslí zezadu (`atlas_back.png`, `atlas_back_step.png`, assety `79448856397954` a `100043062420101`), čelem jsou, jen když stojí nebo sedí. V Play na počítači viděné slepice.

- 31. 12. 2026: **lobby se zahrádkami** místo startovního okna: plácek za čárou, brána START, tři cedule, 20 zahrádek se jménem, stádo za hráčem, jedna cesta, rychlost chůze 32, server pro 20 hráčů. V Play na počítači (jeden hráč) prošlo: přechod čáry, prohra se `SO CLOSE!`, návrat, nákup kliknutím na ceduli, výhra.
- 31. 12. 2026: po Maxově zkoušce: tři cedule pohromadě a hezčí (svítí, `UPGRADE!`, konfety po koupi), bohatší zahrádky, vlastní avatar s obrysem místo kresleného kluka, pryč čára vedle postavy (kresby si v atlasu zasahovaly do sousedního pole). Po běhu se hráč vrací na stejné místo jako po připojení, jinak se cedule MONEY ořízla. V Play na počítači prošlo: cedule, zahrádky, běh, návrat, koupě HERD. Snímkovací nástroj nezachytí popisky s `AlwaysOnTop`.
- 31. 12. 2026: zahrádky předělané podle Maxe: kreslené (obrázek `90078042972930` pod skupinou), v kruhu kolem náměstí místo dvou řad, zvířata menší (slepice v lobby i v běhu pod hráčem). V Play na počítači prošlo. Neprohlédnutý přeběh stáda do zahrádky po výhře; na telefonu změřit 20 zahrádek. Obrázek pro skupinu se nahrává přes Open Cloud s `groupId`, nástroj `upload_image` ho dá na osobní účet a ve hře se nenačte.
- 31. 12. 2026: vlastní postava v běhu jako papírová figurka, v lobby 3D bez obrysu (Max schválil zkoušku). `ViewportFrame` se v billboardu vykreslí jen, když billboard leží v `PlayerGui`. Netestované: telefon (výkon a paměť), jiné avatary, respawn, pohled z boku (ukazuje se záda).
- 31. 12. 2026: podél cesty zhruba třetina stromů (Max: je jich moc). V Play zatím neprohlédnuto.
- 31. 12. 2026: **čtyři cesty** (Max schválil): výhra posune hráče na další, po pláži se opakuje s tvrdšími zdmi (`Rules.advance`). Barvy trávy, cesty, zdí a kopců podle cesty jsou v `Shared/Looks` a maluje si je klient; cesta za čárou je model `Map.Way` (Persistent, kvůli streamování). V Play na počítači prošla výhra v Zoo, karta s `Next: The Town` a prohraný běh ve městě; přístav a pláž jen vzhled.
- 31. 12. 2026: opraveno zapadání nohou v lobby: nádvoří a trávník zahrádek mají kolizi (byly 0,3 nad zemí, na které se stálo). Nádvoří ověřeno v běžícím Play, zahrádky po novém spuštění zatím ne.
- 31. 12. 2026: **kulisy cest** (`Controllers/Scenery`, staví klient): Zoo stromy a klece, město domky, přístav kontejnery na molech a loďky, pláž palmy a slunečníky. Stromy podél cesty už nestaví server. V Play na počítači prohlédnuté všechny čtyři z lobby, bez chyb v konzoli. **Neprohlédnuté za běhu a na telefonu** (město má přes 700 dílků).
- 31. 12. 2026: zahrádky hlubší (24 → 32), kruh o 8 studů dál a o něco užší, v zahrádce až 8 zvířat místo 5 (podle stáda). V Play zatím neprohlédnuto, telefon s 20 zahrádkami neměřen.
- 1. 1. 2027: **za co jsou peníze** (krok 1 z návrhu postupu): u proražené zdi vyskočí `+$`, na kartě jsou řádky (`Rules.receipt`), které dají přesně vyplacenou částku. Nové kontroly (328) prošly ve Studiu, v Play na počítači viděná prohra a výhra v Zoo. Neprohlédnuté: řádek `MONEY sign`, telefon. Částky od 1 000 výš se zkracují (`1.4K`), takže součet řádků pak sedí jen přibližně na pohled.
- 1. 1. 2027: **brány a klece se dají opravdu volit** (krok 2 z návrhu): v Town, Harbor a Beach je `x2` lepší ve 46 až 62 % bran a klec stojí 23 až 33 % stáda (dřív 0 % a `x2` skoro vždy). Zoo beze změny. Zdi v Town zhruba poloviční (první 24 místo 47). Celý test v Lune prošel (2662), robot: 23 až 27 pokusů. Děti to nehrály. Nárazy po skupinách (potřeba před hvězdami) nepostavené.
- 1. 1. 2027: **hvězdy, gemy a zahrádky** (kroky 3 a 4 z návrhu). Po pláži jdou cesty znovu s hvězdou, zatím 5 hvězd = 20 kol (`Rules.trackFor(level)`). Velká stáda narážejí po skupinách (`Rules.ram`). Za každé nově vyhrané kolo 10 gemů, se zlatým zvířetem 15; zlaté zvíře v zahrádce nese hvězdy. Server pro 8, zahrádky 60 × 60, na začátku prázdné; Lawn a Pond po 8 věcech × 3 úrovně za gemy (Pond po 12 koupích), hotová část dává +5 % peněz. Obchod je `Controllers/GardenShop` (tlačítka nad místy). Lune: 2995 kontrol, robot projde všech 20 kol. V Play na počítači: výhra v Zoo (+15 gemů), koupě balíku sena kliknutím, prohra, vzhled všech věcí na 3. úrovni, cesta 20. kola z lobby, bez chyb.
- 1. 1. 2027: **ukládání** (`DataService` 0.4.1 z forge, tvar v `DataSchema`, úložiště `PlayerData_v1`): peníze, vylepšení, kolo, gemy, zahrádka, zlatá zvířata. `playGuard` pryč, před Play nad skutečnými daty `/forge:play-test`. Server nastavený na 8 hráčů přes Open Cloud. Lune 3004; v Play s náhradním úložištěm v paměti prošlo načtení, nákupy a poslední uložení.
- 1. 1. 2027: **ukládání ověřené na skutečném úložišti** (Play ve Studiu, Max zapnul API): nový hráč, uložení po Stop a uvolněný zámek, načtení po dalším Play (peníze, vylepšení, kolo, gemy, zahrádka, zlatá kráva, i na obrazovce). Testovací uložení smazané (před zkouškou žádné nebylo).
- 1. 1. 2027: **kreslené lokace** (Max: kvádry vypadaly hrozně): `tools/scenery.html` → `assets/ui/scenery_*.png`, `Art.standing`, `Scenery` (kresby, chodník, molo, moře), kulaté kopce. Zoo, Town, Harbor, Beach v Play prohlédnuté z lobby, bez chyb. Džungle a Egypt jsou ve hře připravené; dinosauři, Měsíc, oceán, cukrová země a zima jen nakreslené v `tools/scenery.html?more`. **Žádná z nich nemá trať** (čísla v `Balance.Tracks`), čeká na Maxovo rozhodnutí o pořadí. Telefon a pohled za běhu netestované.
- 1. 1. 2027: **11 cest** (Max schválil pořadí): po pláži džungle, dinosauři, Egypt, oceán, sníh, cukrová země, Měsíc; hvězdy začínají až po nich (55 kol). První čtyři cesty beze změny, další mají tvar pláže a sílí podle pořadí (`Stars.From`), `Wall` 3,69 a `Ease` naladěné robotem: všech 55 kol do 9 pokusů (5429 kontrol). Džungle až Egypt s první hvězdou vycházejí lehké (1 až 4 pokusy). V Play prohlédnutý Měsíc (noc), dinosauři a oceán, všech 11 se postaví; běh na nové cestě hráčem neodehraný. Zlatá zvířata jsou zatím jen z pětice.
- 1. 1. 2027: **bossové na všech 11 cestách** (Max schválil): poslední zeď je kreslená postava s číslem (`tools/scenery.html?boss=N` → `assets/ui/boss_*.png`, `Art.standing("Boss" .. Id)`, `Course`). Při zásahu poskočí a zčervená, poražený odletí, nikomu se nic nestane. Pravidla a čísla beze změny. V Play prohlédnutá brána v Zoo a velryba, zásah a odlet vyzkoušené přímým voláním; **doběhnutí k bossovi hráčem a telefon netestované**.
- 1. 1. 2027: velryba a T-Rex překreslení (Max: byli divní). **Návrh ikony a thumbnailu** z herních kreseb: `tools/store.html` → `assets/store/` (`icon_a.png` stádo, `icon_b.png` slepice proti T-Rexovi, `thumbnail.png`). Na stránku hry nenahrané, čeká na Maxův výběr.
- 1. 1. 2027: **zlaté zvíře každé cesty** (`Balance.Pets`): džungle opička, dinosauři T-Rexík, Egypt velbloud, oceán duhová chobotnice, sníh tučňák, cukrová země perníkový pejsek, Měsíc mimozemšťan; první čtyři koza, kráva, nosorožec, slon. Síla stejná jako u zvířete, které tam bylo dřív, tempo beze změny. Kresby `tools/atlas.html?pets` → `assets/ui/pets*.png`. V Play viděných všech 11 v zahrádce (přes atribut, ne výhrou). **Netestované:** klec s novým zvířetem a jeho běh se stádem.
- 1. 1. 2027: **triky cest** (Max: „postav klouzání, mumii a T-Rexe“): na sněhu stádo klouže (`Balance.Ice`), v Egyptě stojí na půlce cesty mumie a u dinosaurů ze strany vyskočí T-Rex (`Balance.Hazard`, `Rules.catch`: kdo neuhne, tomu si pětina stáda sedne). Lune 5704, robot 43 pokusů. V Play na počítači: mumie chytila („WRAPPED!“), T-Rexovi se uhnulo klávesou A, led klouže. Cedule T-Rexe zvednutá, po úpravě neprohlédnutá. **Netestované:** myš a prst na ledu, hraní dětmi, telefon.
- 1. 1. 2027: **výběr cesty** (Max schválil): po výhře `NEXT ROAD` / `PLAY AGAIN`, v lobby `ROADS` (jen objevené). Opakovaná cesta platí peníze bez dvojnásobku za výhru, nedá gemy a neposune postup. Výběr se neukládá. V Play na počítači prošlo, server neplatný výběr odmítá.
- 1. 1. 2027: **triky na zbylých cestách** (Max: „nápady vše“; Zoo bez triku): město rozdělená zeď, přístav jeřáb (+30 % stáda), pláž hrad s pokladem, džungle brána `EVOLVE` (o stupeň silnější, slonů o polovinu víc), oceán víry, cukrová země dort (x2 na další zeď), Měsíc kráter a rampa. Čísla v `Balance`, Lune 5851. V Play na počítači viděné všechny; **netestované:** skok z rampy, jak silně táhne vír, myš a prst, telefon, hraní dětmi. `run.luau` teď překládá i klientské skripty.
- 1. 1. 2027: **čísla sedí** (Max): síla stáda se zaokrouhluje dolů, zdi nahoru (`Rules.formatPower`); brány a klece ukazují přidanou sílu místo počtu zvířat (`Rules.joinPower`, `shownGain`). `x2` může kvůli desetinám dát o 1 víc; Max to nechal být. Lune prošlo, ve Studiu změněno, **netestované v Play**.
- 1. 1. 2027: **admin panel** (Max): tlačítko `ADMIN` v lobby: skok na cestu, síla „akorát“ / „SO CLOSE“, peníze, gemy, zahrádka, zlatá zvířata, reset. Admin: ve Studiu každý, v ostré hře vlastník a role Admin; Adam mini (jen na sebe). Kostra je jádro forge 0.40.0, hra píše `AdminMenu`, `AdminCommands`, `AdminConfig`. Lune prošlo, kontrola rizik opravená. **Netestované v Play**, na telefonu a se dvěma hráči.
- **Gemy:** nejvýš 825 (55 kol × 15), trávník a jezírko stojí 840.

## Netestované

- **Ukládání:** odchod a návrat ve vydané hře (jiný server, zámek relace), víc hráčů najednou. Před vydáním Max přidá v Creator Hubu vzor RTBF `User_{UserId}` pro `PlayerData_v1` a `PlayerBackup_forge`.
- **Hvězdy a zahrádky:** hra od 2. hvězdy (jen robot), část Pond koupená ve hře, bonus +5 %, zlaté zvíře se dvěma hvězdami po výhře, 8 hráčů a cizí zahrádky, telefon (tlačítka v zahrádce, výkon). Nástroj na snímky neukáže tlačítka navrchu (`AlwaysOnTop`); vzhled ověřen s vypnutým, klikání se zapnutým.
- **Cesty:** výhra ve městě, přístavu a na pláži, opakování pláže, zlatá kráva, nosorožec a slon v zahrádce, dva hráči na různých cestách.
- **Lobby:** dva a víc hráčů (cizí stáda a zahrádky), 20 hráčů, telefon (dotyk, výška obrazovky, snímky), otáčení kamerou, klávesa E u cedule, přeběh stáda do zahrádky po výhře (kamera), respawn během běhu.
- **Zvuky poslechem** (v Play se jen načetly), hlasitosti. Slepice a kráva vlastní hlas nemají.
- Výkon: 54 kreslených zvířat, stromy a rozbití zdi **změřit na telefonu**. Zlaté zvíře v kleci, ostrov a okno po výhře v kresleném vzhledu neprohlédnuté.
- Atlas se po nahrání poprvé načítal dlouho (byly vidět jen stíny). Ověřit na telefonu, jestli nestojí za `PreloadAsync`.
- Nová obrazovka na telefonu a v nízkém okně; tlačítko `NEXT` po výhře; číslo síly vedle postavy (nástroj na snímky ho nezachytí).
- Starší zkouška ve Studiu (před novým ovládáním) prošla: rozběh, brána, náraz do zdi, karta, nákup HORNS, výhra se zlatou kozou na ostrově, `NEXT`. **Netestované:** tažení prstem a myší, klávesy během běhu jen krátce, dva hráči, telefon, výkon. Cizí stáda na vedlejší dráze se nekreslí.
- `rules_test.lua` ve Studiu (běžel jen v Lune).
- Webová zkouška na skutečném telefonu (běžela v Chrome ve velikosti telefonu).
- 54 zvířat najednou na telefonu v Robloxu. **Zkusit hned v prototypu**, na tom stojí celá hra.

## Čeká na Maxe

- Uložit místo ve Studiu (Ctrl+S) a zahrát si nové ovládání.
- Posoudit kreslený vzhled, zvuky a rozbíjení zdí.
- Kdy začít: doporučení je po vydání Elevator Heist.
- `releaseBy` ve `forge.json` je prázdné: termín vydání není určený.
- Otázky pro kluky jsou na konci `docs/PLAN.md`.
