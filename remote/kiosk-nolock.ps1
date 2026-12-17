# Kiosk: ucet -User se po zhasnuti displeje ani probuzeni nezamkne (ucet bez hesla
# by jinak ukazoval prihlasovaci obrazovku s tlacitkem). Meni:
#   powercfg CONSOLELOCK = 0 (sit i baterie)  a  HKCU uctu ...\Policies\System\DisableLockWorkstation = 1
# Ucet musi byt prihlaseny (jeho registr nacteny). Zpet: -Undo
param([Parameter(Mandatory)][string]$User, [switch]$Undo)
$v = if ($Undo) { 1 } else { 0 }
powercfg /SETACVALUEINDEX SCHEME_CURRENT SUB_NONE CONSOLELOCK $v; powercfg /SETDCVALUEINDEX SCHEME_CURRENT SUB_NONE CONSOLELOCK $v; powercfg /SETACTIVE SCHEME_CURRENT
$sid = (Get-LocalUser $User).SID.Value; $k = "Registry::HKEY_USERS\$sid\Software\Microsoft\Windows\CurrentVersion\Policies\System"
if (-not (Test-Path "Registry::HKEY_USERS\$sid")) { "CHYBA: ucet $User neni prihlaseny, registr neni nacteny"; exit 1 }
New-Item $k -Force | Out-Null
Set-ItemProperty $k -Name DisableLockWorkstation -Value $(if ($Undo) { 0 } else { 1 }) -Type DWord
"zamykani pro ${User}: $(if ($Undo) { 'zapnuto' } else { 'vypnuto' })"
