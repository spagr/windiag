# Upgrade Windows 11 na verzi z ISO pri zachovani programu a dat (in-place).
# Pro hardware mimo seznam podporovanych procesoru: vypina kontrolu procesoru
# (hodnota MoSetup zdokumentovana Microsoftem + parametr /product server).
# POUZIVAT JEN NA VYSLOVNY POKYN MAJITELE. Prijima licencni podminky (/eula accept).
# Spoustet jako ulohu pod SYSTEM; instalator sam restartuje.
# Prubeh: HKLM\SYSTEM\Setup\MoSetup\Volatile\SetupProgress, C:\$WINDOWS.~BT\Sources\Panther\setupact.log
param([Parameter(Mandatory)][string]$Iso, [string]$Root = 'C:\Diag')
$o = "$Root\out\upgrade.txt"
"START $(Get-Date -Format o) $Iso" | Out-File $o -Encoding utf8
$sig = $null
$img = Get-DiskImage -ImagePath $Iso; if (-not $img.Attached) { $img = Mount-DiskImage $Iso -PassThru }
$d = ($img | Get-Volume).DriveLetter
$sig = Get-AuthenticodeSignature "$d`:\setup.exe"
"setup.exe podpis: $($sig.Status) $($sig.SignerCertificate.Subject)" | Add-Content $o -Encoding UTF8
if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') { 'STOP: instalator nema platny podpis Microsoftu' | Add-Content $o -Encoding UTF8; exit 1 }
New-Item 'HKLM:\SYSTEM\Setup\MoSetup' -Force | Out-Null
Set-ItemProperty 'HKLM:\SYSTEM\Setup\MoSetup' -Name AllowUpgradesWithUnsupportedTPMOrCPU -Value 1 -Type DWord
$a = '/product server /auto upgrade /quiet /eula accept /dynamicupdate disable /compat ignorewarning /copylogs C:\Diag\out\setuplogs'
"spoustim: $d`:\setup.exe $a" | Add-Content $o -Encoding UTF8
$p = Start-Process "$d`:\setup.exe" -ArgumentList $a -PassThru -Wait
# sem se skript dostane jen kdyz instalator skonci bez restartu (chyba nebo odmitnuti)
"setup skoncil bez restartu, exit=0x$('{0:X}' -f $p.ExitCode) $(Get-Date -Format o)" | Add-Content $o -Encoding UTF8
