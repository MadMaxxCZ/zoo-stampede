# Lobby se zahrádkami

Schválil Max 31. 12. 2026. Vzor: [Baxovo video o Last Warzone](https://www.youtube.com/watch?v=Gvqll8lIVDs).

## Proč

Hráči mají být spolu: pobíhat, vylepšovat se, mít svoji zahrádku a vyrážet na cestu.

## Jak to je

- **Plácek před startem** je začátek cesty. Chodí se vlastním avatarem, kreslené stádo jde za ním. Vidět jsou i ostatní a jejich stáda.
- **Postava je hráčův avatar**, čistě 3D bez obrysu; kreslený ošetřovatel zrušen. **V lobby jsou všichni 3D.** V běhu vidí hráč svou postavu jako **papírovou figurku** (`Controllers/Paper.lua`): ploché barvy, tlustá linka, hopsá, zepředu nebo zezadu. Ostatní hráči zůstávají 3D, figurka je 18 kopií avatara a na plný server by to bylo na telefon moc.
- **Zahrádky** jsou kreslené jako zvířata (`tools/garden.html`, `assets/ui/garden.png`): plůtek, brána se jménem, stodola, jezírko, seno, keř, květiny a strom. Hranaté díly Max dvakrát odmítl.
- **Rychlost v lobby 32** (dvojnásobek běžné). Max chce být rychlý, plácek nemá zdržovat.
- **Tři cedule** u cesty: všechny v řadě vlevo (Max je chce pohromadě), úzké, aby byly vidět naráz; když na vylepšení máš, cedule svítí a skáče nad ní `UPGRADE!`. Koupí se kliknutím nebo ťuknutím na ceduli, u cedule i klávesou E.
- **Přechod startovní čáry** spustí běh. Totéž dělá tlačítko `RUN` dole. Mezerník v lobby skáče (dřív spouštěl běh a kdo chtěl vyskočit, začal hrát).
- **Po pokusu** je hráč pár kroků před čárou, nahoře výplata, dole `RUN AGAIN`.
- **20 zahrádek** v kruhu kolem kulatého náměstí, otevřeném jen k cestě, každá s jménem majitele. Pasou se v ní ukázky jeho stáda a zlatá zvířata, která dovedl. Zahrádka nahrazuje ostrov.
- **20 hráčů na server.**
- **Během běhu** hráč nevidí ostatní, jen svůj běh.

## Zvažované cesty

| Cesta | Proč ano / ne |
| --- | --- |
| Lobby v tomtéž 3D světě, kreslená zvířata | **vybráno**, zkouška ukázala, že kresba při chůzi funguje |
| Kreslená obrazovka se zahrádkou | nikdo spolu neběhá |
| Zvířata v lobby jako 3D modely | jiný vzhled než v běhu, klukům se líbila kresba |

## Rozhodl stavitel (k opravě)

- Jedna cesta místo dvou drah. Plán počítal se šesti a s cizími stády vedle; to u 20 lidí nejde a zatím to postavené nebylo.
- V lobby jsou zvířata menší (velká nejvíc), u sebe nejvýš 6, u cizích 3, v zahrádce 5. Zvíře před postavou zprůhlední.
- Tlačítko `RUN` zůstává, aby šla hra hrát jen myší.

## Co v tom není

Ukládání, výdělek zahrádek, nabídky za Robuxy (u cedulí nikdy), úpravy zahrádky.

## Zkouška

V Play: dojít k ceduli a koupit, přejít čáru, doběhnout, vrátit se před čáru, znovu do 10 vteřin. Na telefonu změřit snímky s plným serverem.
