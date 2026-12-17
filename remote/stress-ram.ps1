# RAM: alokuje -Percent % aktualne volne pameti po 64MB blocich, kazdy blok
# naplni nahodnymi daty, jejichz otisk (SHA-256) zna z jineho mista pameti,
# a po zapsani vsech bloku otisky overi. Opakuje -Minutes minut.
# Nealokuje vic, aby system nezacal strankovat (to by test znehodnotilo).
param([int]$Minutes = 15, [int]$Percent = 70, [string]$Tag = 'a', [string]$Root = 'C:\Diag')
$csv = "$Root\out\ram_$Tag.csv"
'time,pass,chunks,tested_mb,mismatches,free_mb_after_alloc,seconds' | Out-File $csv -Encoding utf8
$freeMb = (Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory).AvailableMBytes
$chunk = 64MB; $n = [math]::Floor($freeMb * $Percent / 100 / 64) - 1   # -1 = pracovni blok
if ($n -lt 1) { 'malo volne pameti'; exit 1 }
$bufs = New-Object 'byte[][]' $n
for ($i = 0; $i -lt $n; $i++) { $bufs[$i] = New-Object byte[] $chunk }
$scratch = New-Object byte[] $chunk
$sha = [Security.Cryptography.SHA256]::Create()
$end = (Get-Date).AddMinutes($Minutes); $pass = 0; $totalBad = 0
while ((Get-Date) -lt $end) {
    $pass++; $sw = [Diagnostics.Stopwatch]::StartNew(); $exp = New-Object string[] $n
    for ($i = 0; $i -lt $n; $i++) {
        (New-Object Random ($pass * 100000 + $i)).NextBytes($scratch)
        $exp[$i] = [BitConverter]::ToString($sha.ComputeHash($scratch))
        [Buffer]::BlockCopy($scratch, 0, $bufs[$i], 0, $chunk)
    }
    $bad = 0
    for ($i = 0; $i -lt $n; $i++) { if ([BitConverter]::ToString($sha.ComputeHash($bufs[$i])) -ne $exp[$i]) { $bad++ } }
    $totalBad += $bad
    '{0},{1},{2},{3},{4},{5},{6}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $pass, $n, ($n * 64), $bad, (Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory).AvailableMBytes, [int]$sw.Elapsed.TotalSeconds | Add-Content $csv -Encoding UTF8
}
"ram hotovo: $pass pruchodu, $($n*64) MB, neshod $totalBad"
