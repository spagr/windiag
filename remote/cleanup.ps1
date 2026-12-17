# Faze 8: uklid. Odstrani ulohy Diag-*, vrati napajeni (z power_before.txt),
# vrati DevicePasswordLessBuildVersion. C:\Diag a nastroje ponecha.
# -KeepMonitor: nechat bezet monitor (napr. pres test pameti).
# -KeepPower: nesahat na napajeni (kdyz si ho majitel po diagnostice nastavil jinak).
param([switch]$KeepMonitor, [switch]$KeepPower, [string]$Root = 'C:\Diag')
Get-ScheduledTask -TaskName 'Diag-*' | Where-Object { $_.TaskName -ne 'Diag-SshGuard' -and -not ($KeepMonitor -and $_.TaskName -eq 'Diag-Monitor') } | ForEach-Object { Stop-ScheduledTask -TaskName $_.TaskName -ErrorAction SilentlyContinue; Unregister-ScheduledTask -TaskName $_.TaskName -Confirm:$false; "odstranena uloha $($_.TaskName)" }
if (-not $KeepPower) {
$map = @{ 'SUB_SLEEP STANDBYIDLE' = 'standby-timeout'; 'SUB_SLEEP HIBERNATEIDLE' = 'hibernate-timeout'; 'SUB_VIDEO VIDEOIDLE' = 'monitor-timeout' }
foreach ($l in Get-Content "$Root\out\power_before.txt" -Encoding UTF8) {
    $m = [regex]::Match($l, '^\W*(SUB_\w+ \w+) AC=(\d+) DC=(\d+)'); if (-not $m.Success) { continue }
    $k = $map[$m.Groups[1].Value]; if ($k) { powercfg /change "$k-ac" ([int]$m.Groups[2].Value / 60); "vraceno $k-ac = $([int]$m.Groups[2].Value / 60) min" }
}
$lid = [regex]::Match((Get-Content "$Root\out\power_before.txt" -Raw), 'LIDACTION AC=(\d+)'); $lv = if ($lid.Success) { [int]$lid.Groups[1].Value } else { 1 }   # neznamo -> vychozi 1 = uspat
powercfg /setacvalueindex SCHEME_CURRENT SUB_BUTTONS LIDACTION $lv; powercfg /setactive SCHEME_CURRENT; "vraceno: zavreni vika na siti = $lv"
} else { 'napajeni ponechano' }
if (Test-Path "$Root\out\netplwiz.txt") { Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\PasswordLess\Device' -Name DevicePasswordLessBuildVersion -Value 2 -Type DWord; 'vraceno: DevicePasswordLessBuildVersion = 2' }
Remove-Item "$Root\tmp" -Recurse -Force -ErrorAction SilentlyContinue
'UKLID HOTOV'
