# 3. Údržba

Tyto operace počítač mění. Každá se před spuštěním zeptá; `--yes` dotaz přeskočí.
Dlouhé operace běží na cíli jako úloha, takže přežijí i výpadek spojení.

Dát uživateli vědět, že se bude pracovat (bublina zmizí sama):

```bash
bin/windiag notify "Údržba počítače" "Za chvíli proběhne aktualizace a restart. Uložte si prosím práci." 30
```

Windows Update, jedno kolo. Nainstaluje vše nabízené včetně ovladačů a firmwaru, nerestartuje:

```bash
bin/windiag update 1
```

Restart a čekání na návrat (vypíše, kdo je po startu na ploše):

```bash
bin/windiag reboot
```

Druhé kolo po restartu. Opakovat, dokud není nabízeno 0:

```bash
bin/windiag update 2
```

Aktualizace programů přes winget. Potřebuje přihlášenou plochu a účet na ploše musí být správce;
v režimu kiosk (běžný účet) nefunguje:

```bash
bin/windiag apps
```

Oprava systémových souborů: bod obnovy, DISM, sfc. Desítky minut:

```bash
bin/windiag repair
```

```bash
bin/windiag wait repair 3600
```

```bash
bin/windiag run-out repair.txt
```

## Pozor

- `update` instaluje i **BIOS a firmware**, pokud je výrobce posílá přes Windows Update. Notebook musí být na nabíječce.
- Po restartu s aktualizacemi se počítač nemusí sám přihlásit na plochu, i když má automatické přihlášení.
- **Upgrade na novou verzi Windows** (`remote/win-upgrade.ps1`) schválně nemá tlačítko. Obchází kontrolu hardwaru
  a přepíná službu SSH na ruční spouštění; pouštět jen na výslovné přání majitele a s nainstalovanou pojistkou z runbooku Připojení.
