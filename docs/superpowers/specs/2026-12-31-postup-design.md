# Jak bude Zoo Stampede fungovat dlouhodobě

Návrh z 31. 12. 2026, **čeká na Maxovo schválení**. Nic z toho není postavené. U čísel je napsané, jestli jsou ověřená, spočítaná (robot nad čísly z `Balance`), nebo odhad.

**Jednou větou:** peníze tě dostanou dál po cestě, nová hvězda na cestě ti dá gemy a za gemy roste zahrádka, ve které žijí zvířata, která jsi dovedl.

## Odpovědi na Maxovy otázky

| Otázka | Doporučení |
| --- | --- |
| Jak má mít hra hlavu a patu? | Dvě měny, každá jeden úkol. **Peníze** za každý pokus kupují sílu na cestu. **Gemy** za novou hvězdu kupují zahrádku. Nic se nemíchá |
| Aby se lidi vraceli? | Každý den nová cesta a zvíře dne, v zahrádce plný košík peněz a rozestavěná zahrádka. Za vynechaný den se nic neztrácí |
| Co budeme vylepšovat? | Tři věci: stádo (HERD, HORNS, MONEY), zahrádku (120 nákupů, začneme se 48) a zlatá zvířata (hvězdy) |
| Jak budou vypadat další levely? | Svět = 4 cesty a **jedna nová věc k dělání**. Každá cesta má 10 hvězd, od druhé hvězdy na ní přibývají překážky |
| Aby šla hra rozšiřovat? | Cesta, věc do zahrádky i zvíře = řádek v tabulce a kresba. Programuje se jen nová činnost, jednou na svět |
| Dělá upgrade zahrádky něco? | **Hlavně paráda, a k tomu malý bonus:** každá hotová část dá navždy o 10 % víc peněz, dohromady nejvýš +50 %. Víc ne, spočítal jsem, že by to hru rozbilo (kapitola 3) |
| Dá gemy každá cesta jen jednou? | **Každá hvězda jednou.** Cesta má 10 hvězd, takže dá gemy desetkrát, pokaždé za těžší běh. Stejná hvězda podruhé gemy nedá. K tomu každý den gemy za cestu dne |
| Je toho dost na dlouho? | Při půlhodině denně vydrží první svět 8 dní (4 hodiny) a čtyři světy 26 dní (13 hodin). Celá zahrádka se dostaví asi za 80 dní. Pak drží cesta dne a nové světy |

## 1. Smyčka

| Kdy | Co hráč dělá | Co si říká |
| --- | --- | --- |
| **Minuta** | Běh (30 s), karta s penězi, jeden až dva nákupy na cedulích, další běh | „Chyběl kousek“ |
| **Sezení (30 min)** | Asi 30 běhů, 5 až 6 nových hvězd, první dny 5 až 12 nákupů do zahrádky | „Ještě tuhle hvězdu, ať mám na jezírko“ |
| **Druhý den** | Vybere košík v zahrádce, zaběhne cestu dne, dá zvíře dne domů | „Co je dnes za cestu?“ |
| **Týden** | Otevře druhou část zahrádky, má skoro všech sedm zvířat dne, zkouší druhý svět | „V tom světě za mnou běží T-Rex“ |
| **Měsíc** | Má dohrané všechny hotové světy, zahrádku ze dvou třetin, ukazuje ji ostatním | „Podívej, co mám já“ |

## 2. Měny a vylepšení

### Peníze: za každý pokus

Vzorec výplaty zůstává (vzdálenost × cedule MONEY, výhra dvakrát). Mění se to, **že je vidět, za co jsou**:

- **V běhu:** u každé proražené zdi vyskočí `+$`. Peníze tak vznikají tam, kde se něco stalo.
- **Na kartě** jsou řádky, které dají přesně součet. Příklad ze Zoo, konec na 46 %, MONEY na úrovni 3, jedna část zahrádky:

| Řádek na kartě | Částka |
| --- | --- |
| `1 wall smashed` | $63 |
| `Extra distance` | $45 |
| `MONEY sign` | +$89 |
| `Garden +5%` | +$10 |
| **Celkem** | **$207** |

Za počet dovedených zvířat peníze nedávat: velké stádo už dojde dál, platilo by se dvakrát za totéž.

**Každý svět má vlastní peníze a vlastní tři cedule od nuly** (v džungli třeba kosti místo dolarů). Kdyby se nosily dál, hráč z pláže by nový svět přeběhl napoprvé. Nic se nemaže: když se vrátí do prvního světa, má tam všechno, jak to nechal.

### Gemy: za něco nového

| Za co | Gemů | Jak často |
| --- | --- | --- |
| Nová hvězda na cestě | 10 | 40krát na svět |
| Zlaté zvíře dovedené na té hvězdě | +5 | 40krát na svět |
| Cesta dne: 10 za každou její třetinu | až 30 | jednou denně, pořád |
| Obří zeď v sobotu (později) | 20 | jednou týdně |

Kdo zlaté zvíře nedovede, může si hvězdu zaběhnout znovu a získat ho. Za druhé doběhnutí téže hvězdy jsou jen peníze.

### Proč žádná měna neskončí ve slepé uličce

| Měna | Vždy jde vydělat | Vždy je co koupit |
| --- | --- | --- |
| Peníze | každý pokus platí | cedule nemají poslední úroveň |
| Gemy | další hvězda, další svět, cesta dne | po dokončení zahrádky **Big Tree**: strom za 50 gemů povyroste, bez konce, jen na parádu a na chlubení |

**Gemy se nesmí prodávat za Robuxy.** Zahrádka dává víc peněz, takže by se prodávaly peníze. Za Robuxy jen vzhled (sníh, bonbony), který bonus nedává.

## 3. Zahrádka

**K čemu je:** ukazuje, co hráč dokázal, bydlí v ní zvířata a každý den v ní něco čeká.

| Co dělá | Číslo | Stav |
| --- | --- | --- |
| Bonus k penězům | část má všechno na 1. úrovni: +5 %, všechno na 3. úrovni: dalších +5 % | spočítáno |
| **Basket (košík)** od zlatých zvířat | plní se 8 hodin, i když hráč nehraje. První zvíře dá peníze za jeden běh, s každou další hvězdou zvířete víc, **nejvýš za tři běhy** | spočítáno se třemi běhy |
| Zvířata věci používají | koza se houpe, slon se sprchuje v jezírku | návrh |

**Proč jen +50 %.** S bonusem +50 % dojde hráč na hvězdu asi za 4 pokusy místo 6 a hra drží. V dřívější variantě výpočtu s +150 % stačil na většinu hvězd jediný pokus a „skoro jsem to dal“ zmizelo.

**Proč košík, a ne peníze za minutu.** Pevná částka je na začátku moc a později k ničemu. „Tři běhy“ znamenají totéž první den i za měsíc.

### Části a ceny

Nejvýš 8 hráčů na serveru, pozemek 60 × 60 studů. Na začátku je skoro prázdný (tráva, plot, cedule se jménem). Dnešní stodola, jezírko, seno a květiny se z něj stanou věcmi ke koupi.

| Část | Otevře se | Cena věci na 1., 2. a 3. úroveň | 8 věcí celkem |
| --- | --- | --- | --- |
| **Lawn** (trávník) | hned | 5 / 10 / 20 | 280 |
| **Pond** (jezírko) | po 12 nákupech na trávníku | 10 / 20 / 40 | 560 |
| **Jungle** (džungle) | po 12 nákupech u jezírka | 15 / 30 / 60 | 840 |
| **Mountains** (hory) | po 12 nákupech v džungli | 20 / 40 / 80 | 1 120 |
| **Castle** (hrad) | po 12 nákupech v horách | 25 / 50 / 100 | 1 400 |

Celkem 40 věcí, 120 nákupů, 4 200 gemů.
- **Trávník:** Flower Bed, Apple Tree, Hay Pile, Bench, Lantern, Swing, Bird House, Barn.
- **Jezírko:** Pond, Duck House, Bridge, Slide, Fountain, Boat, Frog Rock, Water Lilies.
- **Úroveň musí být vidět:** malý stromek, velký strom, strom s houpačkou. Jen jiná barva nestačí (na tom už jedna hra narazila).
- **První výhra dá 10 až 15 gemů**, takže hráč hned koupí dvě věci.
- Věci mají pevné místo a kupují se ťuknutím na jejich obrys. Volné rozmisťování je na telefonu těžké a hodně práce.

### Zlatá zvířata

Z každé cesty jedno. Když ho hráč dovede na vyšší hvězdě, **nepřibude druhé, ale povýší**: Goat ★3. Zahrádka se tak nezaplní a každé zvíře má pořád cenu.

Dnešní kód ukládá nejvýš 6 zvířat a sedmé tiše zahodí (`GameService`, `#session.saved < 6`). Odporuje to pravidlu, že o dovedené zvíře hráč nepřijde. Opraví to krok 4.

## 4. Levely

### Co je teď špatně

Robot našel tři věci, které je potřeba spravit dřív, než přibude obsah:

1. **V přístavu a na pláži už není co volit.** U bran s `x2` je `x2` lepší v 96 a 99 % případů (v Zoo jen ve 35 %).
2. **Klece jsou tam skoro zadarmo.** Klec na pláži má 240 až 900, jeden slon dá ránu za 20 tisíc. Riziko zmizelo.
3. **Opakovaná pláž se nejdřív vyhrává napoprvé** a od deváté výhry chce 8 až 15 pokusů, protože zdi rostou a výplata ne.

Oprava: brány a klece porostou se stádem (na pláži se `+9 elephants` změní na `+470`). V přístavu a na pláži pak `x2` není nejlepší asi v 60 % případů a počet pokusů zůstal 5, 5, 6, 8. Spočítáno, děti to nehrály.

### Světy

| Svět | Co je v něm nové k dělání | Čtyři cesty |
| --- | --- | --- |
| **1. Way Home** (máme) | brány, klece, zdi | Zoo, Town, Harbor, Beach |
| **2. Dino Jungle** | **Honí tě T-Rex.** Každý náraz stojí čas. Koho dožene, ten si sedne s hvězdičkami | *Fern Trail:* pomalý T-Rex. *Rope Bridge:* velké stádo přechází déle. *Tar Pits:* těžká zvířata zpomalí, slepice ne. *Volcano:* T-Rex je nejrychlejší |
| **3. Ice Land** | **Klouže to.** Stádo zatáčí se zpožděním, brány se vybírají dopředu | *Ski Slope:* klouzání. *Frozen Lake:* tenký led unese jen malé stádo. *Snowball:* koule roste a prorazí zeď za tebe. *Igloo Town:* všechno dohromady |
| **4. vyberou kluci** | jedna nová věc | odhad: vesmír nebo sladkosti |

Nový svět má vlastních pět zvířat a otevře se po první hvězdě na všech cestách předchozího.

### Deset hvězd na každé cestě

Po Beach ★1 pokračuje Zoo ★2. Hráč si může na tabuli vybrat i jiný svět nebo už hotovou hvězdu.

| Hvězda | Co je jinak |
| --- | --- |
| ★1 | cesta, jak ji známe |
| ★2 | **Split Wall:** zeď má dvě půlky s různými čísly. Za tou těžší je klec se zvířaty |
| ★3 | **Moving Gate:** půlky brány si v pravidelném rytmu mění místo |
| ★4 | **Swap Gate:** `10 hens → 1 cow`, nebo si slepice necháš |
| ★5 | dvě zlaté klece, ale druhá stojí před nejtěžší zdí |
| ★6 až ★10 | dvojice předchozích překážek, pro všechny stejné |

Čísla jsou vždy vidět předem a nic se nelosuje. Rozhodnutí u Split Wall se posílá na server stejně jako volba brány.

**Obtížnost:** každá další cesta chce asi 3,8krát silnější stádo. Hráč průměrně potřebuje 5 až 7 pokusů, na žádné z prvních deseti hvězd nepotřeboval robot víc než 11. **Po desáté hvězdě konec:** čísla by přerostla přesnost, se kterou Roblox počítá.

## 5. Důvody k návratu

| Kdy | Důvod | Pravidlo |
| --- | --- | --- |
| Každý den | **Road of the Day:** poskládaná z hotových kusů podle data, pro všechny stejná | zdi se nastaví podle síly stáda **při prvním dnešním pokusu a pak se nemění**, jinak by vylepšování nepomáhalo |
| Každý den | **Zvíře dne:** pondělí má své, úterý jiné, celkem sedm | kdo pondělí vynechá, získá ho příští pondělí |
| Každý den | Plný košík | po 8 hodinách čeká, nepropadne |
| Každý týden | Obří zeď v sobotu v 16:00, později | odměna pro každého, kdo pomohl |
| Pořád | Rozestavěná část zahrádky a cena další věci na očích | hráč ví, kolik gemů chybí |
| Později | **Leader:** zlaté zvíře s ★3 běží v čele a něco umí (koza přeskočí první zeď) | na různé cesty se hodí různé |

**Jak to mají jiní:** Bee Swarm Simulator (2018) otevírá nová místa podle počtu včel, ne podle času ([wiki](https://bee-swarm-simulator.fandom.com/wiki/Basic_Bee_Gate)), a dnes ho hrálo 222 tisíc lidí (ověřeno). Roblox radí mít krátké i dlouhé cíle a hlídat, aby postup nebyl moc rychlý ani pomalý ([dokumentace](https://create.roblox.com/docs/production/analytics/retention)). Last Warzone začíná v novém světě peníze od nuly a gemy nechává (rozbor videa ve forge).

**Osm hráčů je správně.** Ověřeno dnes přes Roblox: Grow a Garden má 4 na server, +1 Animal Rampage 5, Build an Army! a Bee Swarm 6, Last Warzone 25.

## 6. Spočtené tempo

**Odkud čísla jsou:** přepsal jsem `Rules` a robota do Pythonu. Dnešní hru odehrál stejně jako v plánu (5, 5, 6, 8 pokusů, 12 minut), takže přepis sedí. Hráč vybírá 7 z 10 bran správně, hraje 30 minut denně, je o třetinu pomalejší než robot a každý den doběhne cestu dne. **Světy 2 až 4 počítám se stejným tempem jako první a bez nových překážek**, protože ještě neexistují.

| Co je ve hře | ★5 na všech cestách | ★10 na všech cestách | Hodin do ★10 | Zahrádka hotová |
| --- | --- | --- | --- | --- |
| 1 svět, 2 části zahrádky | 4. den | 8. den | 4 | 14. den |
| 2 světy, 3 části | 7. den | 14. den | 7 | 27. den |
| 4 světy, 5 částí | 13. den | 26. den | 13 | 80. den |

**Poctivě:** po poslední hvězdě zbude na den jen cesta dne (asi 5 minut) a šetření na zahrádku. „Hodně na dlouho“ tedy neudělá zahrádka sama, ale nové světy. Jeden svět navíc = týden hraní.

- **Nezasekne se to:** do poslední hvězdy neměl robot jediný den bez nové hvězdy. Gemy pak dává cesta dne (30 denně), což je věc do zahrádky nebo Big Tree nejpozději za 4 dny.
- **Proč 30 gemů za cestu dne:** s 10 gemy by po dohrání čtyř světů trvalo dokončit zahrádku ještě asi 200 dní.
- **První výhra** přijde asi ve 3. minutě.
- **Nákupů do zahrádky** je první týden 6 až 7 denně, ve čtvrtém týdnu (čtyři světy) jeden až dva.
- **Kdo hraje 3 hodiny denně, dojde na hvězdy šestkrát dřív.** První svět dohraje za den a půl. Druhý svět proto musí být hotový, než pustíme reklamu.

## 7. Rozšiřování

| Co přidat | Co je data | Co je nová práce | Odhad práce |
| --- | --- | --- | --- |
| Hvězda na cestě | nic, počítá se sama | nic | hotové pro všechny cesty naráz |
| **Cesta** | tabulka v `Balance.Tracks` | kulisa, vyladění robotem | 1 večer |
| **Věc do zahrádky** | řádek: jméno, část, cena, místo | 3 kresby | půl večera |
| Část zahrádky | řádek a 8 věcí | podklad, 24 kreseb | 3 až 5 večerů |
| **Zvíře** | řádek: jméno, síla | kresby zepředu, zezadu a v kroku, zvuk | 1 večer |
| Překážka (třeba Swap Gate) | pak už jen slovo v tabulce cesty | pravidlo v `Rules`, test, kreslení | 1 až 2 večery, jednou |
| **Svět** | tabulka světa | 1 nová činnost, 4 cesty, 5 zvířat | 10 až 15 večerů |

Aby to platilo, musí se jednou předělat tři věci: seznam zvířat a cen patří ke světu (dnes je jeden pro celou hru), zahrádka se staví z tabulky věcí a uložená data znají světy podle jména, ne podle pořadí.

## 8. Pořadí stavby

Každý krok jde zahrát sám. Nejdřív platí 1. brána z plánu: David i Adam si dají přes 10 pokusů, aniž jim to někdo řekne. Když ne, ladí se běh, ne zahrádka.

| Krok | Co vznikne | Hotovo, když | Jak vyzkoušet v Play |
| --- | --- | --- | --- |
| **1. Za co jsou peníze** | `+$` u zdi, řádky na kartě | řádky dají přesně součet a David řekne, za co peníze dostal | doběhnout k druhé zdi, sečíst kartu |
| **2. Volby mají smysl** | brány a klece rostou se stádem; nárazy se počítají po skupinách, ne po jednom zvířeti | robot: `x2` není nejlepší aspoň ve 40 % bran, pokusů zůstane 5 až 10 na cestu | na pláži zkusit bránu `+` i `x2` a porovnat sílu |
| **3. Hvězdy a gemy** | ★1 až ★10, tabule cest, gemy, Split Wall od ★2 | po Beach ★1 přijde Zoo ★2 a stejná hvězda dá gemy jen jednou | vyhrát Zoo, zkontrolovat gemy, zaběhnout ji znovu |
| **4. Zahrádka 1** | 8 hráčů, větší pozemek, trávník s 8 věcmi, zvířata s hvězdami | první výhra koupí dvě věci a sedmé zvíře se neztratí | vyhrát, koupit Flower Bed, vylepšit ho |
| **5. Ukládání a košík** | všechno se uloží, košík se plní i mimo hru | po odchodu a návratu je vše stejné, **2. brána: 3 z 5 testerů přijdou druhý den sami** | koupit věc, zastavit Play, spustit znovu |
| **6. Cesta dne** | denní cesta, 7 zvířat dne | dva hráči mají stejnou cestu, zítra je jiná | v admin panelu přepnout den |
| **7. Tiché vydání** | jezírko, překážky ★3 až ★5, měření, odznaky, kontrola před vydáním | `/forge:pred-vydanim` bez nálezů, telefon má aspoň 30 snímků za vteřinu | celý první den na telefonu |
| **8. Dino Jungle** | druhý svět, džungle v zahrádce | kluci sami řeknou, že je to jiná hra než Zoo | doběhnout Fern Trail, nechat se dohnat |
| **9. Reklama, pak další** | sobotní zeď, Leader, Ice Land | jedna novinka = jedno číslo, které má zvednout | podle novinky |

**Nutné minimum k vydání jsou kroky 1 až 7.** Vydat potichu, bez reklamy, pro kamarády a první náhodné hráče. Reklamu pustit až s krokem 8, protože první svět vystačí pilnému hráči na den nebo dva.

**Co se změní v mapě (krok 4):** `PlayersPerServer` 8, pozemek 60 × 60, kruh zahrádek o poloměru asi 125 místo 116, lobby hluboké 270 místo 240 a do stran 165 místo 130. Vychází to na papíře, v Play neověřeno.

## 9. Rizika a co je odhad

| Riziko | Co s tím |
| --- | --- |
| **Hvězdy budou působit jako totéž s většími čísly** | největší riziko. Překážky od ★2 jsou nutné, ne navíc. Když kluky ★2 nebaví, zkrátit na 5 hvězd a dělat radši světy |
| **Kreslení nestíháme** | 48 kreseb pro vydání, 120 celkem. Začít s trávníkem, změřit čas na jednu věc |
| **Obrovská čísla** | na ★3 má stádo statisíce zvířat a na ★4 miliony. Kód počítá náraz po jednom zvířeti a server by se zasekl. Proto krok 2 před krokem 3. Chybí i zkratky za `T` |
| **Telefon** | 8 velkých zahrádek jsme neměřili. Cizí zahrádky kreslit zjednodušeně |
| **Hra je pořád spíš sólo** | zahrádka na chlubení pomůže, sobotní zeď až po vydání |
| **Uložená data** | zapsat hned se světy. Předělávat je po vydání je nejdražší chyba |

**Odhad, ne měření:** rychlost dětí, večery práce, ceny v zahrádce, obtížnost cesty dne (cíl 3 až 5 pokusů), síla překážek, všechno o světech 2 až 4. Robot neví, co je zábava. `lune`, kterým se pouští robot i testy, na tomhle počítači není; před krokem 2 ho nainstalovat.

## 10. V čem se to liší od plánu a od rozhovoru

| Bylo | Teď | Proč |
| --- | --- | --- |
| PLAN: zvíře dá navždy +2 % síly | malý bonus k penězům | dva trvalé bonusy se nedají vyladit a síla by zkazila začátek nového světa |
| PLAN: zvíře vydělává 40 % výplaty cesty za minutu | košík, nejvýš tři běhy | pevná částka brzy nic neznamená |
| PLAN: nekonečná cesta | deset hvězd na každé cestě | půlka už v kódu je (`round`) a hvězda dá i gemy |
| PLAN: bez druhého světa nevydávat | tiché vydání ano, reklama ne | hvězdy dají 4 hodiny místo 15 minut, zahrádka 14 dní |
| PLAN: zdi cesty dne podle síly stáda | podle síly při prvním pokusu dne | jinak vylepšení nepomáhá |
| PLAN: zvíře dne se vrátí za měsíc | vrátí se za týden | stačí 7 kreseb a nikdo o nic nepřijde |
| PLAN: duhová a zlatá zvířata náhodně | odložit | hvězdy zvířat dají stejný cíl bez losování |
| Rozhovor: gemy za doběhnutí cesty | za každou novou hvězdu | čtyři cesty by daly jen 40 gemů |
| Rozhovor: 8 hráčů, 60 × 60, části, 3 úrovně | beru | sedí s výpočtem i s velikostí serverů u hitů |
| Lobby: 20 hráčů a 20 zahrádek | 8 a 8 | větší pozemky, lehčí pro telefon |

## 11. Tři otázky pro Maxe a kluky

**Odpovědi (Max, 1. 1. 2027):** v zahrádce pevná místa; čtvrtý svět později; tiché vydání zatím neschválené. Kroky 1 až 4 jsou postavené (1. 1. 2027), s 5 hvězdami místo 10 a bez dělené zdi a nových překážek za hvězdu.

1. **Max:** vydat potichu po kroku 7 bez druhého světa, nebo počkat na dinosaury? Doporučuju vydat, ať víme, jestli se lidi vracejí, dřív než postavíme další svět.
2. **David a Adam:** stačí, když má každá věc v zahrádce své místo, nebo ji chcete stavět, kam se vám líbí? Doporučuju pevná místa.
3. **David a Adam:** jaký má být čtvrtý svět a co se v něm **dělá** jinak?

**Další krok:** Max řekne ano nebo ne ke kroku 1 (za co jsou peníze). Je nejmenší a odpovídá na otázku, která padla při hraní.
