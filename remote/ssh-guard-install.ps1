# Pojistka: pri kazdem startu vrati sluzbu sshd na automaticke spousteni a spusti ji.
# Duvod: upgrade verze Windows prepnul sshd na rucni start a stroj byl nedostupny.
# Uloha Diag-SshGuard (SYSTEM, pri startu). Odebrat: Unregister-ScheduledTask Diag-SshGuard
$a = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -Command "Set-Service sshd -StartupType Automatic; Start-Service sshd"'
$t = New-ScheduledTaskTrigger -AtStartup
$p = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -RunLevel Highest
Register-ScheduledTask -TaskName 'Diag-SshGuard' -Action $a -Trigger $t -Principal $p -Force | Out-Null
(Get-ScheduledTask -TaskName 'Diag-SshGuard').State
