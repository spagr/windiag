# 1. Připojení

Jednorázová příprava cílového počítače a ověření spojení. Kroky v první části se dělají
u počítače, zbytek na dálku.

## U cílového počítače

Zapnutí SSH a povolení klíče popisuje [README](../README.md#příprava-notebooku-který-čeká-na-diagnostiku)
(jeden příkaz, nebo blok k vložení).

Ještě zkontrolovat, že se Wi-Fi připojí i bez přihlášeného uživatele, jinak bude počítač po restartu
nedostupný. `netsh wlan show profiles` má síť vypsat jako profil pro všechny uživatele.

## Na počítači obsluhy

Do `~/.ssh/config` přidat alias (jméno je libovolné):

```
Host notebook-jana
    HostName 100.x.y.z        # adresa v Tailscale nebo v místní síti
    User spravce
    ConnectTimeout 15
```

Poprvé se připojit ručně (`ssh notebook-jana`) a potvrdit otisk počítače.

Zvolit počítač pro další příkazy:

```bash
bin/windiag use notebook-jana
```

Ověřit spojení (vypíše verzi Windows, práva a kdo je na ploše):

```bash
bin/windiag ping
```

Nahrát skripty do `C:\Diag\scripts`:

```bash
bin/windiag push
```

Pojistka, která po každém startu vrátí službu SSH na automatické spouštění
(upgrade verze Windows ji umí přepnout na ruční):

```bash
bin/windiag run ssh-guard-install.ps1
```

Počítač mimo místní síť: [07-tailscale.md](07-tailscale.md).
