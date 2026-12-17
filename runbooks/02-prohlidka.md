# 2. Prohlídka

Nic z toho na počítači nic nemění. Dá se pouštět kdykoli a opakovaně.

Spojení a základní údaje:

```bash
bin/windiag ping
```

Chyby v logu za posledních 30 dní: modré obrazovky, tvrdá vypnutí, hardware, disk, grafika
a nejčastější chybové události:

```bash
bin/windiag errors 30
```

Zařízení, která Správce zařízení hlásí s chybou, a nejstarší ovladače:

```bash
bin/windiag drivers
```

Úplná inventura (hardware, SMART, baterie, programy, položky po spuštění, Defender, firewall).
Trvá pár minut, vypíše souhrn:

```bash
bin/windiag inventory
```

Historie tvrdých vypnutí a stav klávesnice a touchpadu (při stížnostech na zamrzání):

```bash
bin/windiag input
```

Stáhnout surová data do `hosts/<počítač>/out`:

```bash
bin/windiag fetch
```

## Jak číst výsledek

- **Modré obrazovky, chyby disku, pády grafiky > 0**: hardware nebo ovladač, řešit před čímkoli dalším.
- **Tvrdá vypnutí (Kernel-Power 41)**: zeptat se uživatele, jestli vypínal tlačítkem. Pokud ne, napájení nebo zamrzání.
- **WHEA**: opravené hardwarové chyby. Pár kusů nevadí, stovky ukazují na konkrétní zařízení (v detailu je sběrnice).
- **Zařízení s kódem 28**: chybí ovladač, obvykle vyřeší Windows Update (runbook Údržba).
