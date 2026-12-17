# Zapne automaticke prihlaseni uctu -User (ucet nema heslo, takze se
# do registru zadne heslo neuklada - DefaultPassword je prazdny retezec).
# Nutne proto, ze na stroji je vic povolenych uctu a Windows by jinak
# cekaly na kliknuti na prihlasovaci obrazovce.
param([Parameter(Mandatory)][string]$User)
$k = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
Set-ItemProperty $k -Name AutoAdminLogon    -Value '1' -Type String
Set-ItemProperty $k -Name DefaultUserName   -Value $User -Type String
Set-ItemProperty $k -Name DefaultDomainName -Value $env:COMPUTERNAME -Type String
Set-ItemProperty $k -Name DefaultPassword   -Value '' -Type String
Get-ItemProperty $k | Select-Object AutoAdminLogon,DefaultUserName,DefaultDomainName | Format-List | Out-String
