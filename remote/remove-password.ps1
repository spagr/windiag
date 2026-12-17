# POZOR, oslabuje zabezpeceni: jen na vyslovnou zadost majitele a jen na stroji
# bez dat. Odstrani heslo uctu -User, aby se notebook po restartu prihlasil sam.
# SSH se dal prihlasuje klicem, heslo k nemu neni potreba.
param([Parameter(Mandatory)][string]$User)
Stop-Process -Name Netplwiz -ErrorAction SilentlyContinue   # zavrit drive otevreny dialog
try {
    Set-LocalUser -Name $User -Password ([securestring]::new()) -ErrorAction Stop
    'HESLO ODSTRANENO'
} catch { 'CHYBA: ' + $_.Exception.Message }
Get-LocalUser $User | Select-Object Name,Enabled,PasswordRequired,PasswordLastSet | Format-List | Out-String
