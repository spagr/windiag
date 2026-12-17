# 6. Úklid

Po skončení práce. Odstraní pomocné úlohy (kromě pojistky pro SSH) a vrátí napájení
na hodnoty uložené před zátěží. Složku `C:\Diag` ponechá.

```bash
bin/windiag cleanup
```

Když si majitel mezitím nastavil napájení jinak a má zůstat:

```bash
bin/windiag cleanup keep-power
```

Stáhnout si předtím výsledky:

```bash
bin/windiag fetch
```

Kontrola, že po úklidu nezůstalo nic rozbitého:

```bash
bin/windiag ping
```

## Před vrácením počítače majiteli

Když se k počítači už nebudete vracet, zavřete i vzdálený přístup. Dělá se **u počítače**, v PowerShellu jako správce
(po SSH byste si pod sebou zavřeli spojení). Zatím nevyzkoušeno jako celek.

```powershell
Unregister-ScheduledTask Diag-SshGuard -Confirm:$false -ErrorAction SilentlyContinue
Stop-Service sshd; Set-Service sshd -StartupType Disabled
Remove-Item "$env:ProgramData\ssh\administrators_authorized_keys"
Disable-NetFirewallRule -Name OpenSSH-Server-In-TCP
Remove-Item C:\Diag -Recurse -Force
```

Příkaz maže **všechny** klíče správců. Pokud počítač na dálku spravuje ještě někdo jiný, smažte ze souboru jen svůj řádek
a službu nechte běžet.
