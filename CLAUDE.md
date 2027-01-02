# CLAUDE.md

Kontext pro Claude Code v tomhle repu. **Drž ho do 100 řádků.** Co je postavené a co netestované patří do `docs/STAV.md`, ne sem.

## Projekt

Roblox hra **Zoo Stampede**. Hráč vede stádo zvířat ze zoo domů na ostrov. Vybírá brány (+4 slepice, nebo x2), otvírá klece a stádo proráží zdi s číslem. Když na zeď nestačí, zvířata si sednou s hvězdičkami, hráč dostane peníze, vylepší stádo a běží znovu.

- `docs/PLAN.md` je zdroj pravdy pro návrh a pořadí práce. Když se plán a kód rozcházejí, zeptej se, nehádej.
- `docs/STAV.md` čti na začátku práce a po každé hotové věci ho uprav.
- `docs/zadani/` jsou připravená zadání (prototyp, nová cesta, nové zvíře).
- `docs/zkouska/index.html` je webová zkouška, která kluky bavila. Tak má hra působit: tempo, čísla, dojem z nárazu.

Autor je Max, začátečník v Robloxu. Hru testují jeho synové David a Adam. Mluv česky, stručně a na konci vždy řekni další krok a jak ho vyzkoušet v Play.

## Forge

Obecná pravidla a postupy jsou v pluginu **forge** (`MadMaxxCZ/roblox-forge`), výtah se vkládá na začátek konverzace. Platí hlavně:

- **`rules/prohra-ktera-plati.md` čti celé před každou změnou jádra hry.** Na něm hra stojí.
- Změna = `/forge:zmena`: návrh, Maxův souhlas, stavba. Větší nová část = `/forge:funkce`, zkouška = `/forge:play-test`, 3D model = `/forge:model-3d`.
- Chyba nebo poučení = `/forge:poucit`, ne do paměti a ne sem.
- Hra ukládá (`PlayerData_v1`), takže před Play ve Studiu `/forge:play-test` (záloha a obnova).

## Kde co je

| Cesta | Co |
| --- | --- |
| `src/ReplicatedStorage/Shared/Balance.lua` | Všechna čísla: zvířata, vylepšení, výplata a cesty (`Tracks`). Čísla nikam jinam nepiš |
| `src/ReplicatedStorage/Shared/Rules.lua` | Čistá pravidla: stádo, jeden pokus (`play`), výplata, „so close“, pomoc zaseknutému |
| `src/ReplicatedStorage/Shared/Layout.lua` | Rozměry mapy (kde jsou dráhy, start, cedule, ostrov) |
| `src/ReplicatedStorage/Shared/Looks.lua` | Barvy kulisy každé cesty (tráva, cesta, zdi, kopce) |
| `src/ServerScriptService/` | `Main.server.lua`, `MapBuilder` (mapa vzniká ze skriptu při startu) a `GameService` |
| `src/StarterPlayer/StarterPlayerScripts/` | `Main.client.lua` a controllery |
| `Shared/AdminMenu.lua`, `Services/AdminCommands.lua`, `AdminConfig.lua` | Karty, příkazy a práva admin panelu; `AdminPanel`, `AdminService`, `AdminRules` jsou jádro forge, neupravovat |
| `src/ServerScriptService/Services/DataSchema.lua` | Co se o hráči ukládá. Nové pole = výchozí hodnota v `defaults`; `DataService.lua` je jádro forge, neupravovat |
| `tools/tests/rules_test.lua` | Test pravidel i tempa (`lune run tools/tests/run.luau`, nebo Studio v Edit) |
| `tools/sim/RobotPlayer.lua`, `robot.luau` | Robot přehraje celou hru. Pustit po každé změně čísla |
| `tools/studio_bundle.py` | Zabalí skripty pro přenos do Studia |
| `Shared/Art.lua`, `assets/ui/atlas.png`, `tools/atlas.html` | Kresby z webové zkoušky (zvířata, postava, strom, mrak): tím se ve hře kreslí |
| `tools/animals_model.py`, `assets/animals.fbx` | 3D zvířata (teď nepoužitá, kresby se klukům líbily víc) |

Složky v `src/` odpovídají místům ve Studiu. `*.server.lua` je Script, `*.client.lua` LocalScript, ostatní ModuleScript.

## Pravidla téhle hry

- **Ovládání:** v lobby se chodí jako v Robloxu; cedule i `RUN` jdou i jen myší nebo prstem, takže chodit se nemusí. Běh se řídí myší nebo tažením, klávesy jsou jen navíc.
- **Klient běh kreslí, server ho přepočítá.** Klient pošle jen volby (vlevo, vpravo, klec ano nebo ne), server z nich spočítá výsledek přes `Rules.play`, ověří čas od startu a zaplatí. Peníze, sílu ani „vyhrál jsem“ od klienta nebere.
- **V běhu nic nerozhoduje náhoda.** Číslo na zdi je vidět předem. Proto smí hra říct „SO CLOSE!“, a jen když to říká `Rules.close`.
- **Každý pokus zaplatí a do 10 vteřin od prohry běží další.** Slovo „lost“ ani „failed“ ve hře není.
- **Zvířatům se nic nestane.** Sednou si s hvězdičkami a při dalším běhu jsou zpátky. Zvíře na ostrově hráč nikdy neztratí.
- **Po prohře žádná nabídka za Robuxy** a vedle tlačítek s vylepšením taky ne. Síla ani pokusy se neprodávají; peníze jen jako časové x2 v Shopu, za gemy i Robuxy (Max, 2. 1. 2027, `Balance.Boost`).
- **Cesta je samostatný díl:** jedna tabulka v `Balance.Tracks` a jedna kulisa. Nová cesta nesahá na zbytek hry.
- **Zvířata jsou jen na klientovi**, bez Humanoidu, nejvýš `Balance.ShownAnimals` najednou. Po každé změně zvířat změřit telefon.

## Slovníček

Kód a texty ve hře anglicky, s Maxem česky.

| Česky | Ve hře a v kódu |
| --- | --- |
| Stádo, rohy, peníze (tři vylepšení) | Herd, Horns, Money |
| Cesta (11: zoo, město, přístav, pláž, džungle, dinosauři, Egypt, oceán, sníh, cukrová země, Měsíc) | Track (Id v `Balance.Tracks`) |
| Jeden pokus | Run |
| Brána, klec, zeď | Gate, Cage, Wall |
| Zlaté zvíře v kleci | Special (ve hře SAVE ME!) |
| Zahrádka (dřív ostrov), lobby | Garden, Lobby |
| Cesta dne | Road of the Day |

## Git

Pushuje se do `main`. Před commitem `git pull`, commitovat jen vlastní soubory. Soubory místa (`.rbxl`) do repa nepatří.
