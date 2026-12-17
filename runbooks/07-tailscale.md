# 7. Tailscale: přístup mimo místní síť

Volitelné. V domácí síti není potřeba. Slouží k tomu, aby se dalo připojit k počítači, který je
u někoho jiného doma, bez otevírání portů na routeru. SSH server nikdy nevystavovat přímo do internetu.

Postup je sestavený podle dokumentace Tailscale a **zatím nebyl vyzkoušený**.

## 1. Počítač obsluhy (macOS)

```
brew install --cask tailscale-app
```

Spustit aplikaci a přihlásit se.

## 2. Cílový počítač

Nejdřív ho připravit podle [README](../README.md#příprava-notebooku-který-čeká-na-diagnostiku)
a ověřit SSH v místní síti. Pak v PowerShellu jako správce:

```powershell
winget install --id Tailscale.Tailscale -e
```

Zavřít okno, otevřít nové (aby se načetla cesta k programu) a připojit ho. Režim `--unattended` drží spojení
i bez přihlášeného uživatele a po restartu:

```powershell
tailscale up --unattended
```

Otevře se prohlížeč s přihlášením. Přihlašuje se účtem obsluhy, ne majitele počítače.

Povolit SSH z adres Tailscale. Základní pravidlo z přípravy platí jen pro soukromou síť, proto zvláštní pravidlo:

```powershell
New-NetFirewallRule -Name Windiag-SSH-Tailscale -DisplayName 'SSH pres Tailscale' -Direction Inbound -Protocol TCP -LocalPort 22 -Action Allow -RemoteAddress 100.64.0.0/10
```

Zjistit adresu počítače:

```powershell
tailscale ip -4
```

## 3. Administrace Tailscale

- U cílového počítače vypnout vypršení klíče (Machines → Disable key expiry). Jinak se zhruba po 180 dnech odpojí
  a na dálku to nepůjde spravit. Dělat jen u počítačů, kterým věříte.
- **Omezit, kam se počítač dostane.** Ve výchozím nastavení na sebe všechna zařízení v síti vidí, tedy i cizí notebook
  na váš počítač. V Access controls povolit jen směr od obsluhy k cílům na port 22:

  ```json
  "grants": [
    { "src": ["vas-ucet@example.com"], "dst": ["tag:servis"], "ip": ["22"] }
  ]
  ```

  Štítek `tag:servis` je potřeba založit v `tagOwners` a přiřadit cílovým počítačům. Pozor, tento zápis nahrazuje
  výchozí pravidlo, takže případné další použití sítě je nutné povolit zvlášť.

## 4. Připojení

V `~/.ssh/config` změnit `HostName` na adresu 100.x.y.z z kroku 2, jednou se připojit ručně a ověřit `bin/windiag ping`.

## Odebrání

U počítače, před vrácením majiteli. Potom ho ještě smazat v administraci (Machines → Remove).

```powershell
tailscale logout
winget uninstall --id Tailscale.Tailscale -e
Remove-NetFirewallRule -Name Windiag-SSH-Tailscale
```
