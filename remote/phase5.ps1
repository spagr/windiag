# Faze 5 (cast bez plochy) v jednom behu pod SYSTEM: 7-Zip -> klid -> RAM ->
# klid -> winsat disk -> chkdsk /scan -> cteni/zapis. Prubeh: <Root>\out\phase5.txt
param([string]$Root = 'C:\Diag', [string]$Tag = 'a', [int]$Rest = 300, [int]$Min7z = 30, [int]$MinRam = 15, [int]$MinDisk = 10)
$o = "$Root\out\phase5_$Tag.txt"; function M($t) { "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $t" | Add-Content $o -Encoding UTF8 }
M '7z start';   M (& "$Root\scripts\stress-7z.ps1" -Minutes $Min7z -Tag $Tag -Root $Root)
Start-Sleep $Rest
M 'ram start';  M (& "$Root\scripts\stress-ram.ps1" -Minutes $MinRam -Tag $Tag -Root $Root)
Start-Sleep $Rest
M 'winsat disk start'; (winsat disk -drive c) -replace "`0", '' | Out-File "$Root\out\winsat_disk_$Tag.txt" -Encoding utf8; M "winsat disk exit=$LASTEXITCODE"
M 'chkdsk start'; (chkdsk C: /scan) | Out-File "$Root\out\chkdsk_$Tag.txt" -Encoding utf8; M "chkdsk /scan exit=$LASTEXITCODE (0 = bez chyb)"
M 'disk start'; M (& "$Root\scripts\stress-disk.ps1" -Minutes $MinDisk -Tag $Tag -Root $Root)
M 'KONEC'
