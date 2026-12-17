# 5. Domácí „kiosk"

Cíl: počítač po zapnutí naběhne rovnou na plochu běžného účtu bez hesla, správu drží zvláštní účet s heslem.

**Na pořadí záleží.** Při špatném pořadí přijdete o správcovský přístup na dálku. Proto jsou kroky
psané jako příkazy k opsání, ne jako tlačítka, a `uzivatel` / `spravce` jsou jen příklady jmen.

1. Vytvořit správce a zařadit ho do skupiny správců:

   ```powershell
   New-LocalUser -Name spravce -NoPassword
   Add-LocalGroupMember -SID S-1-5-32-544 -Member spravce
   ```

2. Ověřit, že se na něj dá přihlásit klíčem (`ssh <host> -l spravce whoami`). Teprve potom pokračovat.
3. **Heslo správce nastaví majitel u počítače** (`net user spravce *`). Na dálku se hesla nezadávají.
4. Z relace nového správce přeřadit původní účet mezi běžné uživatele:

   ```powershell
   Add-LocalGroupMember -SID S-1-5-32-545 -Member uzivatel
   Remove-LocalGroupMember -SID S-1-5-32-544 -Member uzivatel
   Set-LocalUser spravce -PasswordNeverExpires $true
   ```

5. V `~/.ssh/config` přepnout `User` na nového správce a ověřit `bin/windiag ping`.
6. Zakázat ostatní správcovské účty bez hesla (`Disable-LocalUser`) a zapnout firewall pro všechny profily.

Automatické přihlášení běžného účtu bez hesla (účet nesmí mít heslo, do registru se žádné neukládá):

```bash
bin/windiag run set-autologon.ps1 -User uzivatel
```

Vypnout zamykání, jinak se po zhasnutí displeje objeví přihlašovací obrazovka (účet musí být právě přihlášený):

```bash
bin/windiag run kiosk-nolock.ps1 -User uzivatel
```

Ověřit restartem, že je po startu na ploše správný účet:

```bash
bin/windiag reboot
```

Běžný účet bez hesla chrání systém, ne data v profilu: kdokoli u počítače se dostane k tomu,
co je uložené v prohlížeči.
