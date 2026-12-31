# Stav

Krátce: co je hotové, co je netestované, co je další. Starší záznamy zkracuj, ať má soubor nejvýš 150 řádků.

## Další krok

**Zkouška 54 zvířat na telefonu** (`workspace.HerdTest = 54`), pak krok 1 z plánu uzavře 1. brána: David i Adam si dají přes 10 pokusů, aniž jim to někdo řekne.

## Hotové

- 31. 12. 2026: webová zkouška `docs/zkouska/index.html` (čtyři cesty, zvuk, tlačítko Start over). Max a kluci ji hráli a bavila je; počty pokusů nemáme zapsané.
- 31. 12. 2026: založené repo, plugin forge 0.39.1, plán, zadání. `Balance` (všechna čísla a čtyři cesty) a `Rules` (jeden pokus, výplata, pomoc zaseknutému) s testem `tools/tests/rules_test.lua`, který nechá robota celou hru 60krát přehrát.

- 31. 12. 2026: kód prototypu (server, stádo, brány a zdi, karta, cedule, mapa ze skriptu). Pravidla běží po krocích (`Rules.ramOne`), takže klient a server počítají stejně; 2468 kontrol prošlo v Lune. Založené místo `Zoo Stampede` (ID ve `forge.json`).

## Netestované

- Ve Studiu v Play (na počítači) prošlo: rozběh, brána, náraz do zdi, karta, nákup HORNS, výhra se zlatou kozou na ostrově, `NEXT`. **Netestované:** tažení prstem a myší, klávesy během běhu jen krátce, dva hráči, telefon, výkon. Zvuky a fanfára v prototypu chybí. Cizí stáda na vedlejší dráze se nekreslí.
- `rules_test.lua` ve Studiu (běžel jen v Lune).
- Webová zkouška na skutečném telefonu (běžela v Chrome ve velikosti telefonu).
- 54 zvířat najednou na telefonu v Robloxu. **Zkusit hned v prototypu**, na tom stojí celá hra.

## Čeká na Maxe

- Uložit místo ve Studiu (Ctrl+S) a zahrát si prototyp.
- Kdy začít: doporučení je po vydání Elevator Heist.
- `releaseBy` ve `forge.json` je prázdné: termín vydání není určený.
- Otázky pro kluky jsou na konci `docs/PLAN.md`.
