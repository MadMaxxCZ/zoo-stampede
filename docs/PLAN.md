# Zoo Stampede: návrh hry pro Roblox

Založeno 31. 12. 2026 podle webové zkoušky ([docs/zkouska/index.html](zkouska/index.html)), kterou hráli David, Adam a Max a bavila je. Co je ověřené a co odhad, je u každé části napsané.

![Čtyři cesty z webové zkoušky](concepts/zkouska-ctyri-mista.png)

## O čem hra je

**Jsem vůdce stáda, chci dovést zvířata ze zoo domů na ostrov, proto prorazíme všechno, co stojí v cestě.**

Stádo běží samo, hráč ho jen vede doleva a doprava. Vybírá brány (+4 slepice, nebo x2), otvírá klece a stádo naráží do zdí s číslem. Když je stádo silnější než číslo, zeď se rozletí. Když není, zvířata si sednou s hvězdičkami, hráč dostane peníze, vylepší stádo a za pár vteřin běží znovu, o kus dál než předtím.

- **Nápad na jádro je Maxův:** hra, kde na začátku nemáš šanci dojít do konce, ale každý pokus ti zaplatí a „skoro jsem to dal, příště to dám“. Vzorem byl Last Warzone, pravidla jsou ve forge v `rules/prohra-ktera-plati.md`.
- **Krátké vzrušení:** stádo se dvakrát zdvojnásobí a prorazí cihlovou zeď.
- **Dlouhý cíl:** ostrov plný zvířat, která jsi sám dovedl, a stádo, které došlo dál než ostatní.

**Od 31. 12. 2026 je před startem lobby** se zahrádkami a cedulemi ([návrh](superpowers/specs/2026-12-31-lobby-design.md)). Kde se plán níž liší (startovní obrazovka, ostrov, šest drah, „postavou se nechodí“), platí návrh lobby.

## Co víme a co je odhad

| | Stav |
| --- | --- |
| Jádro (běh, brány, zdi, karta, tři cedule) baví kluky i Maxe | vyzkoušené na webu 31. 12. 2026, počet pokusů jsme si nezapsali |
| Čtyři cesty trvají 24 až 30 pokusů, tedy 12 až 15 minut | spočítal robot, ne měření dětí |
| Čísla zdí, bran, klecí a cen | ze zkoušky; výplata je od té doby upravená (níž) |
| Ostrov, cesta dne, druhý svět, nekonečná cesta | návrh, nikdo nehrál |
| Desítky zvířat najednou na telefonu | nevíme, zkusit hned v prototypu |

## Jeden pokus

| Co se děje | Podrobně |
| --- | --- |
| **Start** | Stádo stojí před hráčem, dole jsou tři vylepšení a velké `RUN`. Po kliknutí běží stádo samo, asi 37 studů za vteřinu, a postava hned za ním. Díky tomu je vidět každý náraz |
| **Řízení** | Celá hra jde myší nebo prstem: klik na tlačítka, v běhu pohyb myši nebo tažení prstem. Klávesnice jde taky (1 2 3, A a D; mezerník v lobby skáče), ale není potřeba. Postavou se nechodí |
| **Brána** | Dvě poloviny: `+4` slepice, nebo `+1` koza. `x2`, nebo `+5` krav. Co je lepší, záleží na tom, koho máš |
| **Klec** | Stojí na jedné straně, má číslo a uvnitř zvířata. Vrazíš do ní, ztratíš kus stáda a získáš větší. Nebo proběhneš kolem |
| **Zeď** | Přes celou cestu, obejít nejde. Číslo je zelené, když na něj stádo stačí, a červené, když ne |
| **Náraz** | Zvířata vrážejí jedno po druhém, nejslabší první. Každé dá jednu ránu a sedne si s hvězdičkami |
| **Zlaté zvíře** | V jedné kleci na každé cestě s nápisem `SAVE ME!`. Na ostrov se dostane, jen když **doběhne až do konce**. Do zdi jde vždy jako poslední |
| **Pruh cesty** | Celou dobu u kraje: kde jsem, vlaječka v cíli, žlutá čárka BEST, hvězda u zlatého zvířete |

**V běhu nic nelosujeme.** Číslo na zdi je vidět předem a rozhoduje síla a volba. Proto smí karta poctivě říct „SO CLOSE!“.

Dovednost je v počítání za běhu (je lepší x2, nebo +5 krav?), v riziku u klece a v tom, dovést zlaté zvíře až na konec.

### Karta po pokusu

Asi za vteřinu a půl po posledním nárazu (ať jsou vidět hvězdičky) je hráč zpátky na startu. Nahoře karta s výplatou, dole vylepšení a jedno velké zelené tlačítko.

- **Nový rekord:** částka, `NEW BEST! 45%`, `RUN AGAIN`.
- **Bez rekordu:** jen částka a `RUN AGAIN`.
- **Zbylo nejvýš 13 % zdi:** `SO CLOSE! 1 left`.
- **Výhra:** zvířata přeběhnou most na ostrov, zlaté dostane jméno a začne vydělávat, `NEXT`.
- **Nikdy:** slovo lost, nabídka za Robuxy, odpočet.

### Tři vylepšení na startu

| Tlačítko | Co dělá | První cena | Každá další |
| --- | --- | --- | --- |
| **HERD** | silnější stádo na startu (+30 %), slepice se samy mění na kozy, krávy, nosorožce a slony | 30 | 1,36krát dražší |
| **HORNS** | každé zvíře dá větší ránu (+20 %) | 30 | 1,36krát dražší |
| **MONEY** | víc peněz za pokus (+22 %) | 40 | 1,5krát dražší |

Kupuje se kliknutím na tlačítko na startovní obrazovce (od 31. 12. 2026; Max: chození k cedulím bylo zmatené). Na tlačítku je napsané, co vylepšení dělá a co se změní, nad tlačítky síla stáda a číslo první zdi.

**Výplata se od zkoušky změnila.** Ve zkoušce dalo rychlé nabourání do první zdi za vteřinu o chlup víc než poctivý běh. Teď platí, že kdo dojde dál, má víc i za vteřinu, a hlídá to test. Délka hry zůstala zhruba stejná (ve zkoušce robot potřeboval 25 až 27 pokusů).

**Tichá pomoc:** po třech pokusech bez nového rekordu je stádo při každém dalším o 5 % silnější, nejvýš o 25 %. Nikde se to nepíše.

## První minuta nového hráče

| Čas | Co vidí a dělá |
| --- | --- |
| 0 s | Stojí na startu, před ním tři slepice, kus dál dvě brány a na zemi šipka. Žádné okno ani film |
| do 5 s | První krok rozběhne stádo. Nahoře `Drag to steer!` |
| 3 s po startu | První brána, z tří slepic je sedm |
| 8 s po startu | První zeď má osm. Zbude jedna cihla: `SO CLOSE! 1 left`, `+$63` |
| asi 15. s | Dvě cedule svítí zeleně, na obě má |
| asi 20. s | Druhý pokus, první zeď se rozletí, dojde na 45 % |
| do 1 min | Třetí pokus kolem 70 %, potkal zlatou kozu |
| 2 až 4 min | První výhra, asi pátý pokus. Koza stojí na ostrově a vydělává |

První pokus prohraje skoro každý, a to schválně: trvá 8 vteřin, zaplatí a chybí jediná rána.

Co na startu **není**: Shop, denní odměna, pozvánka, album. Přijdou po první výhře jedno po druhém (`YardStages` z forge).

## Čtyři cesty první verze

| Cesta | Zeď na konci | Zlaté zvíře | Co je na ní nové |
| --- | --- | --- | --- |
| **The Zoo** | 84 | koza | brány, první klec |
| **The Town** | 960 | kráva | krávy na startu nestačí, z klece se pustí nosorožci |
| **The Harbor** | 99K | nosorožec | první sloni, brána `+4` slonů proti `x2` |
| **The Beach** | 12M | slon | obří stádo, poslední zeď před ostrovem |

Robot, který hru hraje podle čísel v `Balance` (`lune run tools/sim/robot.luau`):

| Jak vybírá brány | První výhra | Pokusů po cestách | Celkem |
| --- | --- | --- | --- |
| vždy správně | 5. pokus | 5, 4, 7, 7 | 23 pokusů, 12 minut |
| sedm z deseti správně | 5. až 6. | 5, 5, 7, 8 | 25 pokusů, 13 minut |
| čtyři z deseti správně | 5. až 6. | 6, 5, 7, 9 | 26 pokusů, 14 minut |

Od 1. 1. 2027 mají brány a klece čísla tak, aby se v Town, Harbor a Beach opravdu volilo: `x2` je lepší asi v polovině případů a klec stojí čtvrtinu až třetinu stáda.

Děti budou pomalejší, robot nečte a nerozhlíží se. Žádný běh netrvá přes 45 vteřin a z prvních tří pokusů je vždycky na co utratit, obojí hlídá test.

**Čtvrt hodiny je na vydání málo.** Tohle je první svět pro prototyp a zkoušku návratu. Před vydáním musí být hotový druhý svět, cesta dne a nekonečná cesta.

**Pro další svět:** ke konci pláže by hráč startoval s víc než 54 slony, a tolik jich nakreslíme. Nový svět proto začíná s cedulemi od nuly a má vlastní, silnější zvířata.

## Zvířata

| Zvíře | Síla | Čím je k smíchu (návrh, vymyslí kluci) |
| --- | --- | --- |
| Slepice | 1 | mává křídly a křičí |
| Koza | 3 | skáče přes ostatní |
| Kráva | 8 | běží nejklidněji ze všech a žvýká |
| Nosorožec | 25 | zavře oči a jde do všeho |
| Slon | 70 | troubí, když vidí červené číslo |

Styl jako ve zkoušce: kulatá, nafouklá, tmavý obrys, velké oči. Jedno zvíře = jeden model do 2 000 trojúhelníků, žádné kosti; běh je jen poskakování a kývání. Díky tomu jich může být hodně a nové zvíře je práce na večer (odhad).

## Ostrov

- Ostrov je hráčův pozemek hned vedle startu. **Je na něm vidět, co všechno dovedl**, a stádo na něj po výhře přeběhne po mostě. V zahrádce do ní vběhnou jen ti, kdo v ní zůstanou: zlaté zvíře a startovní stádo (Max, 2. 1. 2027).
- Každé zlaté zvíře tam žije napořád a vydělává. Výchozí odhad: 40 % základní výplaty své cesty za minutu a mimo hru desetina, nejvýš za 8 hodin. Robot s ním nepočítá.
- **Každé zvíře na ostrově přidá navždy 2 % síly stádu** (návrh). Tak má i první koza po měsíci cenu a do nového světa si hráč něco nese.
- Ostrov roste: pláž, výběh, jezírko, džungle. Přibývají místa a kulisa, ne okna.

### Vzácné kusy

Zvíře v kleci `SAVE ME!` může být obyčejné (90 %), zlaté (9 %), nebo duhové (1 %). Je to vidět už z dálky.

**A hlavně: vzácný kus v té kleci zůstane, dokud ho nedovedeš.** Losuje se jen nové zvíře po tom, co staré doběhlo. Hráč tak nepřijde o štěstí kvůli prohře a má přesný důvod jít znovu: „na 58 % na mě čeká duhová koza“. Proto se vyplatí vracet i na staré cesty. Naprázdno nevyjde nikdy, nějaké zvíře dostaneš pokaždé.

V prototypu to není, tam je zvíře prostě zlaté.

## Proč se hráč vrátí

| Kdy | Co nově **dělá** |
| --- | --- |
| **2. den** | **Cesta dne.** Každý den jiná, pro všechny stejná, a na 80 % čeká zvíře, které je jen dnes. Počet pokusů bez omezení, do půlnoci UTC. Zdi se počítají podle síly tvého stáda, takže ji dá nováček i zkušený |
| **Změna 1. 1. 2027** | Max: džungle, dinosauři a další místa jsou cesty za pláží v prvním světě, ne druhý svět s vlastními penězi |
| **7. den** | **Druhý svět, džungle s dinosaury.** Za stádem běží tyranosaurus. Kdo se u klece zdrží, toho dožene. Poprvé tedy rozhoduje čas, ne jen síla |
| **14. den** | **Vůdce stáda.** Jedno zvíře z ostrova běží v čele a něco umí: koza přeskočí první zeď, slepice snese během cesty další slepice, slon rozbije první klec zadarmo. Na různé cesty se hodí různý |
| **30. den** | **Nekonečná cesta.** Zdi rostou pořád, konec nemá, na tabuli jsou stáda, která došla nejdál. Vedle toho album: každé zvíře obyčejné, zlaté a duhové |
| **Každou sobotu v 16:00** | **Obří zeď.** Jedna pro celý server, číslo v milionech, všichni do ní běží naráz a čísla se sčítají. Kdo se zúčastní, má zvíře toho týdne |

Za vynechaný den se nic neztrácí. Zvíře dne se jednou za měsíc vrátí.

### S kamarádem

- Vedle sebe je šest drah. Kdo běží vedle, toho stádo vidíš, i kolik mu chybí.
- V sobotu obří zeď pro všechny.
- Za přítele na serveru +10 % peněz (máme hotové).
- Nápad na později: dvě stáda na jedné široké cestě, síla se sčítá, každý vede svou polovinu.

Sám si hráč užije všechno kromě soboty, a tu dá i pár lidí: číslo se počítá podle toho, kolik jich přišlo.

## Zkouška podle hitů

| Otázka | Odpověď |
| --- | --- |
| Pochopí dítě hru z názvu a ikony do 10 vteřin? | Z ikony ano: slon, nosorožec a slepice prorážejí zeď a za nimi běží kluk. Slovo Stampede nemusí mladší dítě znát, ikona to musí říct za něj |
| Zrychlí odměna další kolo? | Ano, silnější stádo dojde dál a dál je víc peněz |
| Je v hlavní činnosti překvapení? | Částečně: zdi, co se rozletí, a vzácný kus v kleci. V běhu samém náhoda není, schválně |
| Proč přijít zítra? | Cesta dne a ostrov |
| Je to s ostatními lepší? | Nejslabší místo. Zatím jen vedlejší dráhy a sobota |

**Známé (80 %):** běh s bránami zná každý z reklam na mobilní hry, „doběhni dál a vylepši se“ z Last Warzone. **Nové (20 %):** stádo zvířat místo vojáků, zlaté zvíře, které musí doběhnout s tebou, a ostrov, na kterém pak žije.

## Kdo už něco takového má (živě 31. 12. 2026)

| Hra | Hraje ji | Čím je blízko |
| --- | --- | --- |
| [Build an Army!](https://www.roblox.com/games/85665362410523) | 12,6 tisíce, 15 milionů návštěv, 98 % | Nejbližší úspěch: armáda jde co nejdál, vydělá a vylepší se. Losují se vojáci, neřídí se |
| [Last Warzone](https://www.roblox.com/games/93424865142343) | 43 tisíc, 23,8 milionu, 94 % | Stejný pocit z prohry, ale střílí se |
| [+1 Animal Rampage](https://www.roblox.com/games/91379343125946) | 38,5 tisíce | Téma zvířat a ničení, jiná smyčka |
| [Smash Walls for Animals](https://www.roblox.com/games/86133157990257) | 1,4 tisíce | Zdi a zvířata, zdi rozbíjí hráč |
| [Animals VS Fence](https://www.roblox.com/games/114296577046125) | 82, ale 2,4 milionu návštěv, 97 % | **Jsi zvíře, trénuješ a prorážíš ploty.** Bez stáda, bran a cesty |
| Crowd Wars, Those Army Ads, Walk 100 Dogs | 76, 29 a 12 | Dav a brány jako z reklamy |

**Co z toho plyne:** hry jen s bránami a davem, které jsme našli, mají desítky hráčů, hra „jak daleko dojde tvoje armáda“ tisíce. Rozdíl vidíme v tom, že tam mezi pokusy něco roste (náš výklad, ne měření). Proto jsou cedule, ostrov a zvířata stejně důležité jako běh.

**Jméno:** hru ani komunitu Zoo Stampede jsme na Robloxu nenašli. Pozor na mobilní [Rodeo Stampede: Sky Zoo Safari](https://apps.apple.com/app/id1047961826), má v názvu Stampede i Zoo. Na ikoně proto žádný kovboj, laso ani létající zoo. Před vydáním jméno ověřit znovu.

## Peníze

**Prodáváme vzhled, nikdy sílu, peníze ani pokusy.** Tabulka nejdál došlých stád pak znamená, kdo hraje nejlíp, ne kdo zaplatil.

| Položka | Hráč zaplatí | My dostaneme |
| --- | --- | --- |
| Klobouky pro celé stádo (149 R$) | 45 Kč / 1,95 USD | 9 Kč / 0,40 USD |
| Duhová stopa za stádem (99 R$) | 30 Kč / 1,30 USD | 6 Kč / 0,27 USD |
| Vzhled ostrova: sníh, bonbony, vesmír (149 R$) | 45 Kč / 1,95 USD | 9 Kč / 0,40 USD |
| VIP: zlatá cedule, tráva, jméno (199 R$) | 60 Kč / 2,61 USD | 12 Kč / 0,53 USD |
| Gemy na zahrádku: 50 / 150 / 500 (49 / 129 / 399 R$) | 15 / 39 / 120 Kč | 3 / 8 / 24 Kč |

Přepočet podle `rules/robuxy.md` ve forge: 100 R$ je asi 30 Kč / 1,31 USD, nám zůstane asi 6 Kč / 0,27 USD.

Shop se otevírá tlačítkem `SHOP` nebo klikem na gemy v lobby, záložka s gemy za Robuxy až po první výhře (Max, 1. 1. 2027). Zahrádka nedává žádný bonus k penězům. Od 2. 1. 2027 (Max) se v Shopu prodává x2 peníze na 15 min / 1 h / 24 h hraní za gemy (30 / 80 / 300) nebo Robuxy (29 / 69 / 249), takže i gemy za Robuxy vedou k penězům. Na farmě přibylo 5 atrakcí (250 až 1000 gemů), balíčků gemů je 5 (přibylo 1200 za 799 R$ a 3000 za 1699 R$). Trvalý gamepass „x2 Gems“ za 299 R$ dává dvojnásobek gemů za výhru. Na kartě po pokusu, u cedulí a během běhu nikdy: Last Warzone tam nabídku má, a přesně to nechceme.

## Jak to postavit

- **Klient kreslí, server přepočítá.** Server při startu zapíše čas a úrovně cedulí. Klient běh ukáže a na konci pošle jen svoje volby. Server z nich spočítá výsledek stejnou funkcí `Rules.play`, zkontroluje, že uběhlo dost času, a zaplatí. Kdo by chtěl podvádět, nemá co poslat.
- **Zvířata jsou jen na klientovi:** žádný Humanoid, jeden díl na zvíře, jedna společná smyčka, která jimi hýbe naráz (`workspace:BulkMoveTo`). Nejvýš 54 vlastních a 8 z každého cizího stáda. Číslo nad stádem říká skutečný počet.
- **Cesta je data a kulisa.** Seznam v `Balance.Tracks` říká, co stojí na kolika procentech. Klient staví jen to, co je blízko, a za hráčem to bere pryč.
- **Mapa:** šest drah vedle sebe, 1 200 studů. U každé dráhy ostrov a start. Mění se jen kulisa, takže nový svět nepotřebuje novou mapu.
- **Hráčova postava** běží za stádem a řídí ji hra. V prototypu se volně nechodí; jak se dostat na ostrov, se rozhodne v kroku 2.

### Postup po krocích

| Krok | Co vznikne | Hotovo, když |
| --- | --- | --- |
| 0 | Repo, plán, čísla a pravidla s testem | hotovo 31. 12. 2026 |
| **1** | **Prototyp z kvádrů:** jedna dráha, cesta The Zoo, tři cedule, karta. K tomu zkouška 54 zvířat na telefonu | **1. brána: David i Adam si dají přes 10 pokusů, aniž jim to někdo řekne** |
| 2 | Další tři cesty, zlaté zvíře a ostrov, zvuky a rozletěné zdi | první výhra do 6. pokusu, celé čtyři cesty za jedno odpoledne |
| 3 | Ukládání, výdělek ostrova i mimo hru, víc hráčů vedle sebe, cesta dne | **2. brána: 3 z 5 testerů přijdou druhý den sami** |
| 4 | Pět zvířat z Blenderu, kulisy čtyř cest, okna a ikony podle forge | na Galaxy A16 aspoň 30 snímků za vteřinu s plným stádem |
| 5 | Džungle, vůdce stáda, nekonečná cesta s tabulkou | nová činnost, ne jen větší čísla |
| 6 | Sobotní zeď, album, vzácné kusy, Shop jen se vzhledem, admin panel, měření | `/forge:pred-vydanim` bez nálezů |
| 7 | Vydání, i schválení pro děti (poplatek a 100 aktivních hráčů od 16 let, jako u Elevator Heist) | **3. brána: druhý den se vrátí aspoň 10 % nových hráčů, dobré je 20 %** |

Když brána neprojde, nepřidávat nic nového a ladit běh, zdi a kartu.

**Nejdůležitější číslo od prvního dne:** kolik lidí po první prohře zmáčkne `RUN AGAIN`. Do měření zapsat 1. pokus, 2. pokus, první nákup, první výhru a konec každé cesty.

## Updaty po vydání

Jeden update = jedna změna = jedno číslo, v sobotu v 16:00.

| Update | Co přibude | Které číslo má zvednout |
| --- | --- | --- |
| 1 | Třetí svět podle toho, co děti chtějí (odhad: vesmír nebo sladkosti) | návrat po týdnu |
| 2 | Dvě stáda na jedné cestě | hraní s přáteli |
| 3 | Nový vůdce stáda každý měsíc | návrat po měsíci |
| Kdykoli | Co letí na Robloxu, stane se kulisou jedné cesty dne | spuštění hry |

## Pilíře

| Pilíř | Odpověď |
| --- | --- |
| Příběh a cíl | Zvířata ze zoo chtějí domů. Na konci je plný ostrov |
| Sbírka drží hodnotu | Každé zvíře navždy vydělává a přidává sílu (návrh) |
| Čím se machruje | Velikost stáda na vedlejší dráze, duhové zvíře na ostrově, tabulka nejdál došlých |
| Rozhodnutí a dovednost | Brány, klece, dovést zlaté zvíře do konce, později výběr vůdce |
| Spolu | Slabé, viz výš. Hlavní je sobotní zeď |
| Zítra, za týden, za měsíc | Cesta dne, džungle, vůdce, nekonečná cesta |
| Základ platformy | Odznaky: první výhra, každá cesta, první duhové zvíře, sobotní zeď. V seznamu hráčů sloupec `Best` (nejdelší cesta). Upozornění na zvíře dne až po vydání |

## Co hra musí mít a kdy to bude

Podle tabulky v `rules/nova-hra.md`.

| Kdy | Co | U nás | Krok |
| --- | --- | --- | --- |
| Před kliknutím | název, ikona, popis | ikona s nárazem do zdi, vyzkoušet na pěti dětech | 6 |
| 0 až 15 s | hráč drží první věc, žádné okno | stádo před ním, první brána ve 3. vteřině běhu | 1 |
| Do 60 s | první odměna jako scéna | peníze po prvním pokusu, zeď, která se rozletí ve druhém | 1 |
| Do 90 s | první nákup, který je znát | dvě cedule hned po prvním pokusu | 1 |
| Do 5 min | něco opravdu nového | ostrov po první výhře a druhá cesta | 2 |
| Celé sezení | jedno číslo, další cíl na dohled | síla stáda, pruh cesty, čárka BEST | 1 |
| | překvapení | vzácný kus v kleci | 6 |
| Při odchodu | doma něco běží | ostrov vydělává | 3 |
| 2. den | přivítání a nový úkol | `Your island earned $X` a cesta dne | 3 |
| 2. týden | nová činnost | džungle, vůdce stáda | 5 |
| 2. měsíc | cíl bez konce | nekonečná cesta, album | 5 a 6 |
| Pořád | s kamarádem lepší | sobotní zeď; **zatím nejslabší místo** | 6 |
| | čistá obrazovka | v běhu jen síla, pruh a peníze | 1 |
| | styl, kterého zvládneme hodně | zvíře bez kostí z jednoho dílu | 4 |
| | obsah z dílů | cesta = tabulka a kulisa | 0, hotovo |
| | příjem bez tlaku | jen vzhled, nic po prohře | 6 |

## Co vzít z pluginu forge

| Máme hotové | Nové |
| --- | --- |
| Ukládání a nákupy (`DataService`, `ReceiptRules`, `MonetizationService`, `PassService`) | Běh, stádo a jeho kreslení |
| Okna, ikony a HUD (`ShopStyle`, `ShopKit`, `UIKit`, `Toasts`) | Zdi, které se rozletí |
| Postupné přidávání věcí (`YardStages`), šipky | Ostrov |
| Výdělek mimo hru, přátelé, odznaky, telemetrie, admin panel | Cesta dne ze semínka |
| Denní losování podle data UTC, tabulka s `OrderedDataStore` | Sobotní zeď pro celý server |

## Rizika

- **Vlna může opadnout.** Last Warzone je na světě 17 dní a nevíme, kde bude za dva měsíce. Proto ostrov a sbírka, které na vlně nestojí. Když 1. a 2. brána vyjdou, dává smysl nečekat.
- **Výkon na telefonu.** Bez desítek zvířat to není stampede. Proto je zkouška hned v kroku 1. Nouzové řešení: 30 zvířat a větší číslo.
- **Obsah na 15 minut.** Bez druhého světa, cesty dne a nekonečné cesty nevydávat.
- **Zvířata nesmí působit týraně.** Hvězdičky, legrační zvuky, na konci vstanou a běží domů. Na ikoně nikdo neleží.
- **Jméno** je blízko mobilní hře Rodeo Stampede.
- **Dvě hry naráz.** Doporučení: začít stavět až po vydání Elevator Heist, ať nejsou obě napůl.

## Otázky pro Davida a Adama

1. Kolik pokusů jste si dali na webu, než vás to přestalo bavit, a na které cestě to bylo?
2. Které zvíře má být nejsilnější a co má dělat, když vrazí do zdi?
3. Co má být za světem s dinosaury?
4. Chcete běžet za stádem jako na webu, nebo na největším zvířeti jet?

## Zdroje

- Živá čísla: games.roblox.com a stránky her, 31. 12. 2026 kolem 10:30. Je to jeden okamžik.
- Smyčka a karta po prohře: forge `rules/prohra-ktera-plati.md` a snímky v `docs/pruzkum/2026-12-31-prohra-ktera-plati/`.
- Proč se hry drží roky, brány a updaty: forge `rules/navrat.md`. První vteřiny: `rules/prvni-vteriny.md`.
- Tempo: `tools/sim/robot.luau` nad `Shared/Balance`. Model, ne měření.
