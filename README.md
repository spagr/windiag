# windiag

Vzdálená diagnostika a údržba Windows počítačů přes SSH, z macOS nebo Linuxu.
Bez agenta na cíli: stačí vestavěný OpenSSH Server a PowerShell.

## Jak je to složené

| Složka | Co v ní je |
|---|---|
| `remote/` | PowerShell skripty, které běží na cílovém počítači. Jedna operace na soubor, každý má v hlavičce popis a parametry. |
| `bootstrap/` | Příprava nového počítače: zapne SSH a povolí klíč. Spouští se u něj. |
| `bin/windiag` | Spouštěč pro počítač obsluhy. Nahraje skripty, spustí operaci, u dlouhých věcí založí úlohu a čeká na ni. |
| `runbooks/` | Postupy v Markdownu. Každý blok `bash` je jeden příkaz, který se dá spustit tlačítkem. |
| `lib/` | Pomocné nástroje pro vyhodnocení na straně obsluhy. |
| `.claude/skills/` | Návody pro Claude Code, kdy a jak jednotlivé operace použít. |
| `hosts/` | Stažená data z jednotlivých počítačů. Není ve verzování. |

## Příprava notebooku, který čeká na diagnostiku

Dělá se jednou, přímo u něj. Windows 10 nebo 11, připojený k internetu a ke stejné síti jako počítač
obsluhy, na nabíječce, přihlášený účtem správce.

### Varianta A: jeden příkaz

Start → napsat `powershell` → pravým tlačítkem **Spustit jako správce** → vložit:

```powershell
irm https://raw.githubusercontent.com/spagr/windiag/main/bootstrap/prepare.ps1 | iex
```

Skript se zeptá na jméno GitHub účtu a povolí přihlášení jeho veřejnými klíči
(`https://github.com/<účet>.keys`). **Zadejte svůj vlastní účet:** kdo má k těm klíčům soukromou část,
získá nad počítačem plná práva správce. Na konci vypíše blok pro `~/.ssh/config`.
Obsah si můžete předem přečíst: [bootstrap/prepare.ps1](bootstrap/prepare.ps1).

### Varianta B: příkazy k vložení

Totéž bez stahování skriptu. Nejdřív upravte jméno na prvním řádku, pak vložte celý blok
do PowerShellu spuštěného jako správce:

```powershell
$ucet = 'VAS-GITHUB-UCET'

# 1) SSH server
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
Set-Service sshd -StartupType Automatic
Start-Service sshd

# 2) PowerShell jako výchozí shell
New-ItemProperty 'HKLM:\SOFTWARE\OpenSSH' -Name DefaultShell -PropertyType String -Force -Value "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"

# 3) klíče z GitHubu, přístup k souboru jen pro správce a systém
$soubor = "$env:ProgramData\ssh\administrators_authorized_keys"
(Invoke-WebRequest "https://github.com/$ucet.keys" -UseBasicParsing).Content.Trim() | Add-Content $soubor -Encoding Ascii
icacls.exe $soubor /inheritance:r /grant '*S-1-5-32-544:F' /grant '*S-1-5-18:F'

# 4) firewall: SSH jen v soukromé síti
Set-NetFirewallRule -Name OpenSSH-Server-In-TCP -Enabled True -Profile Private

# 5) údaje pro připojení
"Uživatel: $env:USERNAME"
(Get-NetIPConfiguration | Where-Object IPv4DefaultGateway).IPv4Address.IPAddress
Get-NetConnectionProfile | Select-Object Name, NetworkCategory
```

Pokud je u sítě `Public` a jde o vaši domácí síť, přepněte ji (název podle výpisu),
jinak firewall spojení nepustí:

```powershell
Set-NetConnectionProfile -Name 'NAZEV-SITE' -NetworkCategory Private
```

### První připojení z počítače obsluhy

Blok `Host …` vložte do `~/.ssh/config` a jednou se připojte ručně, aby se uložil otisk počítače
(na dotaz odpovědět `yes`, odejít `exit`). Bez toho spouštěč hlásí, že počítač neodpovídá.

```
ssh <jméno-z-configu>
```

Pak v kořeni repozitáře:

```
bin/windiag use <jméno-z-configu>
bin/windiag ping
bin/windiag push
bin/windiag run power-prep.ps1
```

Poslední příkaz vypne uspávání na nabíječce, aby spojení během práce nespadlo. Vrátí ho `bin/windiag cleanup`.

Od té chvíle může na počítači pracovat i Claude Code: stačí mu říct jméno z `~/.ssh/config` a ukázat mu tento repozitář.

Když spojení nefunguje: na notebooku ověřit `Get-Service sshd` (má být Running), síť vedenou jako
`Private` a že počítač neusnul.

## Začátek

```bash
bin/windiag help
```

Počítač je připravený a připojený, dál podle čísel:

1. [Připojení](runbooks/01-pripojeni.md)
2. [Prohlídka](runbooks/02-prohlidka.md) – jen čtení
3. [Údržba](runbooks/03-udrzba.md) – aktualizace, opravy, restart
4. [Sledování a zátěž](runbooks/04-zatez.md)
5. [Domácí „kiosk"](runbooks/05-kiosk.md)
6. [Úklid](runbooks/06-uklid.md)
7. [Tailscale](runbooks/07-tailscale.md) – volitelné, pro počítače mimo místní síť
8. [Plocha uživatele](runbooks/08-plocha.md) – lišta „co se právě děje", měření odezvy a snímek plochy

## Spouštění bloků z Markdownu

- **JetBrains (PhpStorm, IntelliJ…)**: u bloků `bash` je v okraji tlačítko pro spuštění.
- **VS Code**: rozšíření [Runme](https://runme.dev) přidá tlačítko ke každému bloku; z terminálu `runme` nabídne seznam bloků.
- **Bez editoru**: příkaz z bloku zkopírovat do terminálu v kořeni repozitáře.

Bloky `powershell` jsou určené k opsání na cílovém počítači, ne ke spuštění odsud.

## Zásady

- **Čtení a zásahy jsou oddělené.** Prohlídka nic nemění. Operace, které mění systém, se ptají (`--yes` dotaz přeskočí).
- **Hesla se na dálku nezadávají ani neukládají.** Přihlášení je SSH klíčem, hesla nastavuje majitel u počítače.
- **Jen nativní cesty.** Aktualizace přes Windows Update a winget, opravy přes DISM a sfc. Žádné čističe registru ani „driver updatery".
- **Dlouhé operace běží jako naplánovaná úloha** `Diag-<jméno>` v `C:\Diag`, takže přežijí výpadek spojení.
- **SSH jen po místní síti nebo přes VPN** (Tailscale), nikdy vystavené do internetu.

## Stav

Vyzkoušeno na jednom notebooku (HP ProBook, Windows 11 26H2, české prostředí):
`ping`, `push`, `inventory`, `errors`, `drivers`, `input`, `fetch`, `update`, `reboot`, `notify`,
`monitor on|off|get`, `stress ram`, `wait`, `log`, `run`, `job`, `cleanup keep-power`.
Na druhém notebooku (HP ProBook, Windows 11 Home): `banner on|set|clear|get` a `screenshot`.

Přes spouštěč zatím neproběhly: `apps`, `repair`, `stress cpu`, `stress disk` a `cleanup` s vrácením napájení
(skripty pod nimi ano). Tlačítka v editorech a část o Tailscale vyzkoušené nejsou.

`bootstrap/prepare.ps1` proběhl na počítači, kde už SSH server byl. Instalace na úplně čistých Windows a varianta B
zatím vyzkoušené nejsou.

Upgrade verze Windows maže historii systémového logu, takže `errors` a `input` po něm vidí jen nové události.
