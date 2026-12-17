# Faze 6/1: bod obnovy, DISM RestoreHealth, sfc /scannow. Spoustet jako ulohu
# pod SYSTEM (trva desitky minut). Vysledek: <Root>\out\repair.txt
param([string]$Root = 'C:\Diag')
$o = "$Root\out\repair.txt"
"START $(Get-Date -Format o)" | Out-File $o -Encoding utf8
try { Enable-ComputerRestore -Drive 'C:\' -ErrorAction Stop; Checkpoint-Computer -Description 'Diag pred opravami' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop; "BOD OBNOVY: vytvoren" | Add-Content $o -Encoding UTF8 }
catch { "BOD OBNOVY: CHYBA $($_.Exception.Message)" | Add-Content $o -Encoding UTF8 }
(Get-ComputerRestorePoint | Select-Object -Last 2 | ForEach-Object { "  RP $($_.SequenceNumber) $($_.Description) $($_.CreationTime)" }) | Add-Content $o -Encoding UTF8
"DISM START $(Get-Date -Format HH:mm:ss)" | Add-Content $o -Encoding UTF8
$d = dism /Online /Cleanup-Image /RestoreHealth /English
"DISM EXIT=$LASTEXITCODE $(Get-Date -Format HH:mm:ss)" | Add-Content $o -Encoding UTF8
($d | Where-Object { $_ -match 'restore|corrupt|Error|success|source' }) | Add-Content $o -Encoding UTF8
"SFC START $(Get-Date -Format HH:mm:ss)" | Add-Content $o -Encoding UTF8
$s = (sfc /scannow) -replace "`0", '' | Where-Object { $_.Trim() }
"SFC EXIT=$LASTEXITCODE $(Get-Date -Format HH:mm:ss)" | Add-Content $o -Encoding UTF8
# text sfc je lokalizovany; rozhodujici je navratovy kod a radky [SR] v CBS.log
($s | Select-Object -Last 4) | Add-Content $o -Encoding UTF8
$sr = Select-String -Path C:\Windows\Logs\CBS\CBS.log -Pattern '\[SR\] (Repairing|Cannot repair|Repaired)' | Select-Object -Last 20
"CBS [SR] oprav/neopravitelnych radku: $(@($sr).Count)" | Add-Content $o -Encoding UTF8
($sr | ForEach-Object { '  ' + $_.Line }) | Add-Content $o -Encoding UTF8
"DISM CheckHealth po oprave: $((dism /Online /Cleanup-Image /CheckHealth /English | Where-Object { $_ -match 'corruption|repairable' }) -join ' ')" | Add-Content $o -Encoding UTF8
"KONEC $(Get-Date -Format o)" | Add-Content $o -Encoding UTF8
