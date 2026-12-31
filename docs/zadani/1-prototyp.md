# Zadání 1: prototyp

Postaví krok 1 z `docs/PLAN.md`. Pošli Claude Code: **„Postav prototyp podle docs/zadani/1-prototyp.md.“**

Pro Claude Code, než začneš:

- Přečti ve forge `rules/prohra-ktera-plati.md` a otevři `docs/zkouska/index.html`. Prototyp má působit stejně: tempo, velikost čísel, náraz.
- Všechna čísla jsou v `src/ReplicatedStorage/Shared/Balance.lua` a celý pokus, ceny, výplata i pomoc zaseknutému v `src/ReplicatedStorage/Shared/Rules.lua`. Použij je, nepiš je znovu.
- Texty ve hře jsou anglicky, slovníček je v `CLAUDE.md`.

```
Postav v Roblox Studiu prototyp hry Zoo Stampede. Cíl: ověřit, jestli je
zábava vést stádo, prorážet zdi a po prohře to hned zkusit znovu silnější.
Grafika ze základních dílů stačí.

DRÁHA
- Dvě rovné dráhy vedle sebe, ať jde zkoušet ve dvou. Délka
  Balance.Length, šířka asi 36 studů.
- Cesta je Balance.Tracks[1]: brány, klece a zdi stojí na svých
  procentech. Kulisa: tráva, pár stromů, plot zoo.
- Na začátku start a před ním tři cedule: HERD, HORNS, MONEY. Na každé
  úroveň, co se zlepší (staré > nové) a cena. Zelená, když na ni mám.
  Koupí se přiběhnutím.

BĚH
- První krok za čáru startu rozběhne stádo. Postava pak běží sama
  dopředu rychlostí Balance.Speed, hráč jen řídí doleva a doprava:
  na telefonu tažením prstu, na počítači myší nebo A a D.
- Kamera zezadu a shora: dole hráč, před ním celé stádo, za ním cesta.
- Zvířata běží v houfu před hráčem a poskakují. Slepice, koza, kráva,
  nosorožec a slon z pár kvádrů, na první pohled různě velcí.
- Vedle hráče velké číslo: síla stáda. U kraje pruh cesty s vlaječkou
  v cíli, čárkou BEST a hvězdou u zlatého zvířete.

BRÁNY, KLECE, ZDI
- Brána má dvě poloviny a na každé je napsáno, co dá. Platí ta, do které
  vede střed stáda. Nová zvířata naskáčou do stáda.
- Klec stojí na jedné straně. Kdo do ní vrazí, platí jako u zdi a pustí
  zvířata ven. Kdo ji mine, nic neztratí.
- Zeď je přes celou dráhu, má na sobě číslo. Zelené, když stádo stačí,
  jinak červené.
- Náraz: zvířata vrážejí jedno po druhém, nejslabší první, tempem
  z Balance. Číslo na zdi klesá s každou ranou, odletují cihly, kamera se
  lehce zatřese. Zvíře, které dalo ránu, si sedne vedle s hvězdičkami.
- Když zeď padne, rozletí se na kusy a zbytek stáda běží dál bez
  zastavení.
- Zvířatům se nic nestane: žádná krev, žádné mizení. Sedí a točí se jim
  hvězdičky.

PO POKUSU
- Do vteřiny karta: vydělané peníze velkým písmem, NEW BEST! a procenta,
  když je to rekord, SO CLOSE! a kolik zbylo, jen když to říká
  Rules.close. Jedno velké tlačítko RUN AGAIN.
- Slovo lost ani failed nikde. Nic za Robuxy.
- RUN AGAIN postaví hráče před cedule, stádo čeká na startu. Od prohry
  do dalšího běhu nejvýš 10 vteřin i s nákupem.
- Výhra: fanfára, zvířata přeběhnou most na malý ostrov vedle startu.
  Zlatá koza tam zůstane, když doběhla. Pak se běží znovu tatáž cesta
  se dvojnásobnými zdmi, ať jde zkoušet dál.

SERVER
- Při startu si server zapíše čas a úrovně cedulí. Na konci klient pošle
  jen seznam voleb. Server spočítá výsledek přes Rules.play, ověří, že
  od startu uběhlo aspoň 0,9 násobku Seconds, a zaplatí Rules.pay.
- Peníze, sílu ani výsledek od klienta nebere. Nákup cedule taky ověřuje.

VÝKON
- Zvířata jen na klientovi, bez Humanoidu, jeden díl na zvíře nebo málo
  dílů svařených, bez stínů a kolizí. Jedna smyčka pro celé stádo.
- Připrav zkoušku: atribut workspace.HerdTest = 54 ukáže plné stádo slonů.

PRAVIDLA
- Zatím žádné ukládání, obchod, menu ani další cesty.

POSTUP: nejdřív napiš plán souborů. Pak stav po částech (dráha a řízení,
stádo, brány, zdi a náraz, karta a cedule, server) a po každé spusť hru,
zkontroluj Output a oprav chyby.
```

## Hotovo, když

- První pokus skončí na první zdi s `SO CLOSE! 1 left`, druhý ji prorazí.
- První výhra přijde kolem pátého pokusu a po prohře běžíš do 10 vteřin znovu.
- Na telefonu s `HerdTest = 54` hra neseká. **Tohle vyzkoušej dřív než cokoli dalšího.**
- **David i Adam si dají přes 10 pokusů, aniž jim to řekneš (1. brána).** Počítej je a zapiš do `docs/STAV.md`, i na čem skončili. Když to nevyjde, nepřidávej nic nového a laď náraz, rychlost a kartu.
