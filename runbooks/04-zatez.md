# 4. Sledování a zátěž

## Sledování

Zapnout záznam stavu (paměť, procesor, disk každých 30 s, přežije restart):

```bash
bin/windiag monitor on
```

Stáhnout záznam a vyhodnotit. Mezera delší než 90 s znamená zamrznutí nebo restart:

```bash
bin/windiag monitor get
```

Vypnout:

```bash
bin/windiag monitor off
```

## Zátěž

Před zátěží zapnout sledování a zajistit, že notebook neusne (`bin/windiag run power-prep.ps1`,
vrací ho úklid).

Procesor a paměť, 7-Zip benchmark 30 minut (vyžaduje nainstalovaný 7-Zip). Jakákoli chyba = nestabilní hardware:

```bash
bin/windiag stress cpu 30
```

Paměť, 15 minut:

```bash
bin/windiag stress ram 15
```

Disk, zápis a zpětné čtení s kontrolou otisku, 10 minut:

```bash
bin/windiag stress disk 10
```

Počkat a přečíst výsledek (stejně pro `stress-ram` a `stress-disk`):

```bash
bin/windiag wait stress-cpu 2400
```

```bash
bin/windiag log stress-cpu
```

Test v prohlížeči (`browse.ps1`, `webgl-listener.ps1`) a test paměti při startu zatím tlačítko nemají;
postup je v hlavičkách skriptů.
