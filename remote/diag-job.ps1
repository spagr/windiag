# Zaregistruje a spusti ulohu Diag-<Name>, ktera pres job-wrap.ps1 provede
# zadany prikaz. Bez -Interactive bezi pod SYSTEM (session 0), s -Interactive
# na plose prave prihlaseneho uzivatele (nutne pro vse s oknem); bez -Elevated
# bezi s beznymi pravy (prohlizec nema bezet povyseny), s -Elevated jako spravce.
param([Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][string]$Command, [switch]$Interactive, [switch]$Elevated, [string]$Root = 'C:\Diag')
$out = "$Root\out"
Remove-Item "$out\job_$Name.done" -ErrorAction SilentlyContinue
$Command | Out-File "$out\job_$Name.spec" -Encoding utf8
$a = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File $Root\scripts\job-wrap.ps1 -Name $Name -Root $Root"
if ($Interactive) {
    $u = (Get-CimInstance Win32_ComputerSystem).UserName
    if (-not $u) { 'NOUSER: na plose neni nikdo prihlasen'; exit 1 }
    $p = New-ScheduledTaskPrincipal -UserId $u -LogonType Interactive -RunLevel $(if ($Elevated) { 'Highest' } else { 'Limited' })
} else { $p = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest }
$s = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Register-ScheduledTask -TaskName "Diag-$Name" -Action $a -Principal $p -Settings $s -Force | Out-Null
Start-ScheduledTask -TaskName "Diag-$Name"
"STARTED $Name $(Get-Date -Format HH:mm:ss)"
