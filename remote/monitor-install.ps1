# Zaregistruje a spusti ulohu Diag-Monitor (SYSTEM, pri startu + hned).
# Odstraneni: Stop-ScheduledTask / Unregister-ScheduledTask -TaskName Diag-Monitor
$a = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File C:\Diag\scripts\monitor.ps1'
$t = New-ScheduledTaskTrigger -AtStartup
$p = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
# bez casoveho limitu, bezi i na baterii, pri padu se restartuje
$s = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1)
Register-ScheduledTask -TaskName 'Diag-Monitor' -Action $a -Trigger $t -Principal $p -Settings $s -Force | Out-Null
Start-ScheduledTask -TaskName 'Diag-Monitor'
Start-Sleep 3
(Get-ScheduledTask -TaskName 'Diag-Monitor').State
