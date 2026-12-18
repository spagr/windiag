# Zapne nebo vypne listu na plose (banner.ps1) pro prave prihlaseneho uzivatele.
# Uloha Diag-Banner se spousti pri jeho prihlaseni, takze lista prezije restart. Bezi s beznymi pravy
# a bez okna (conhost --headless, jinak po startu zustane na plose okno terminalu).
#   banner-install.ps1            zapnout (nebo po "windiag push" restartovat s novou verzi)
#   banner-install.ps1 -Remove    vypnout a odstranit ulohu; zaznam odezvy v C:\Diag\banner zustava
param([switch]$Remove, [string]$Root = 'C:\Diag')
$ErrorActionPreference = 'Stop'; $n = 'Diag-Banner'; $dir = "$Root\banner"
if (Get-ScheduledTask $n -ErrorAction SilentlyContinue) { Stop-ScheduledTask $n; if ($Remove) { Unregister-ScheduledTask $n -Confirm:$false } }
if ($Remove) { "lista vypnuta, uloha $n odstranena"; exit 0 }
$u = (Get-CimInstance Win32_ComputerSystem).UserName   # DOMENA\uzivatel prihlaseny na konzoli
if (-not $u) { 'NOUSER: na plose neni nikdo prihlasen, listu nelze zobrazit'; exit 1 }
$null = New-Item -ItemType Directory -Force $dir
# uzivatel bez prav spravce musi do slozky zapisovat zaznam odezvy
icacls $dir /grant "${u}:(OI)(CI)M" | Out-Null
if (-not (Test-Path "$dir\stav.txt")) { [IO.File]::WriteAllText("$dir\stav.txt", '') }
$a = New-ScheduledTaskAction -Execute 'conhost.exe' -Argument "--headless powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File $Root\scripts\banner.ps1 -Dir $dir"
$t = New-ScheduledTaskTrigger -AtLogOn -User $u
$p = New-ScheduledTaskPrincipal -UserId $u -LogonType Interactive -RunLevel Limited
$s = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew
$null = Register-ScheduledTask $n -Action $a -Trigger $t -Principal $p -Settings $s -Force -Description 'windiag: servisni lista na plose, po servisu odstranit'
Start-ScheduledTask $n; Start-Sleep 12
"lista pro $u : uloha $((Get-ScheduledTask $n).State), vysledek $((Get-ScheduledTaskInfo $n).LastTaskResult)"
