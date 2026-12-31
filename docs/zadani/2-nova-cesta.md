# Zadání 2: nová cesta

Jedna cesta = jedna tabulka v `Balance.Tracks` a jedna kulisa. Zbytek hry se nemění.

```
Přidej do hry Zoo Stampede novou cestu: [NÁZEV A MÍSTO].
Zlaté zvíře: [KDO]. Co je na ní nové: [JEDNA VĚC, třeba že klec stojí
hned za zdí].

- Přidej ji do Balance.Tracks ve stejném tvaru jako ostatní.
- Pay a WallScale nalaď robotem: lune run tools/sim/robot.luau.
  Nová cesta má trvat 5 až 10 pokusů, žádný běh přes 45 vteřin.
- Spusť test: lune run tools/tests/run.luau.
- Kulisa ze sady, kterou už máme, plus nejvýš tři nové kusy.
- Nejdřív mi ukaž tabulku cesty a výpis robota, pak teprve stav.
```

Hotovo, když test projde a kluci cestu dojdou na počet pokusů, který řekl robot, s odchylkou nejvýš tří.
