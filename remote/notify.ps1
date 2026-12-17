# Zobrazi prihlasenemu uzivateli informacni bublinu. Volat pres SSH:
#   scp zprava.txt <host>:C:/Diag/out/notify.txt   (UTF-8: nadpis + text)
#   powershell -File C:\Diag\scripts\notify.ps1 [-Seconds 25] [-Dialog]
# Vychozi je toast v rohu obrazovky. -Dialog pouzije okno uprostred
# obrazovky (msg.exe), ktere se po -Seconds zavre samo.
param([int]$Seconds = 10, [switch]$Dialog)
$u = (Get-CimInstance Win32_ComputerSystem).UserName   # DOMENA\uzivatel prihlaseny na konzoli
if (-not $u) { 'Nikdo neni prihlasen, bublinu nelze zobrazit.'; exit 1 }
if ($Dialog) {
    $t = (Get-Content C:\Diag\out\notify.txt -Encoding UTF8) -join "`r`n"
    msg.exe ($u -replace '^.*\\', '') /TIME:$Seconds $t
    'dialog odeslan'; exit 0
}
$a = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File C:\Diag\scripts\notify-show.ps1 -Seconds $Seconds"
$p = New-ScheduledTaskPrincipal -UserId $u -LogonType Interactive
Register-ScheduledTask -TaskName 'Diag-Notify' -Action $a -Principal $p -Force | Out-Null
Start-ScheduledTask -TaskName 'Diag-Notify'
Start-Sleep 6
Unregister-ScheduledTask -TaskName 'Diag-Notify' -Confirm:$false
Get-Content C:\Diag\out\notify.log -Tail 1
