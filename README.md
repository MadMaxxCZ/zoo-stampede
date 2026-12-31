# Zoo Stampede

Roblox hra: vedeš stádo zvířat ze zoo domů na ostrov. Cestou nabíráš další, prorážíte zdi, a když na některou nestačíte, vyděláš na silnější stádo a běžíš znovu.

![Čtyři cesty z webové zkoušky](docs/concepts/zkouska-ctyri-mista.png)

- Plán: [docs/PLAN.md](docs/PLAN.md)
- Co je hotové a co je další: [docs/STAV.md](docs/STAV.md)
- Zadání pro Claude Code: [docs/zadani/](docs/zadani/)
- Webová zkouška, kterou hráli kluci: [docs/zkouska/index.html](docs/zkouska/index.html) (stáhnout a otevřít v prohlížeči)

## Začít na počítači

1. Naklonuj repo do `C:\Users\Admin\Documents\GitHub\zoo-stampede` (vedle `elevator-heist`).
2. V té složce jednou v terminálu:

   ```
   claude plugin marketplace update roblox-forge
   claude plugin install forge@roblox-forge --scope project
   ```

3. V Roblox Studiu založ nové místo (Baseplate) a ulož ho na Roblox pod skupinu. Studio nech otevřené a ostatní hry v něm zavři, ať Claude nestaví do špatné.
4. Ve složce spusť `claude` a napiš: `Postav prototyp podle docs/zadani/1-prototyp.md.`

## Test čísel bez Studia

```
lune run tools/tests/run.luau
lune run tools/sim/robot.luau
```

První zkontroluje pravidla, druhý nechá robota přehrát celou hru a vypíše každý pokus.
