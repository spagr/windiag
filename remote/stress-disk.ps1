# Disk: opakovane zapise -SizeGB nahodnych dat (bez cache zapisu), precte je
# zpet, porovna SHA-256 a soubor smaze. Meri MB/s a nejdelsi odezvu bloku.
param([int]$Minutes = 10, [int]$SizeGB = 2, [string]$Tag = 'a', [string]$Root = 'C:\Diag')
$csv = "$Root\out\disk_$Tag.csv"; $dir = "$Root\tmp"; $f = "$dir\disktest.bin"
New-Item -ItemType Directory -Force $dir | Out-Null
'time,pass,write_mbs,read_mbs,max_write_block_ms,max_read_block_ms,hash_ok' | Out-File $csv -Encoding utf8
$blk = 4MB; $blocks = $SizeGB * 1GB / $blk; $buf = New-Object byte[] $blk; $rng = New-Object Random
$end = (Get-Date).AddMinutes($Minutes); $pass = 0; $bad = 0
while ((Get-Date) -lt $end) {
    $pass++
    $sha = [Security.Cryptography.SHA256]::Create(); $sw = [Diagnostics.Stopwatch]::StartNew(); $maxW = 0
    $fs = New-Object IO.FileStream($f, [IO.FileMode]::Create, [IO.FileAccess]::Write, [IO.FileShare]::None, $blk, [IO.FileOptions]::WriteThrough)
    for ($i = 0; $i -lt $blocks; $i++) { $rng.NextBytes($buf); $null = $sha.TransformBlock($buf, 0, $blk, $null, 0); $t = $sw.ElapsedMilliseconds; $fs.Write($buf, 0, $blk); $d = $sw.ElapsedMilliseconds - $t; if ($d -gt $maxW) { $maxW = $d } }
    $fs.Close(); $null = $sha.TransformFinalBlock($buf, 0, 0); $h1 = [BitConverter]::ToString($sha.Hash); $wSec = $sw.Elapsed.TotalSeconds
    $sha = [Security.Cryptography.SHA256]::Create(); $sw.Restart(); $maxR = 0
    $fs = New-Object IO.FileStream($f, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None, $blk, [IO.FileOptions]::SequentialScan)
    while ($true) { $t = $sw.ElapsedMilliseconds; $r = $fs.Read($buf, 0, $blk); $d = $sw.ElapsedMilliseconds - $t; if ($d -gt $maxR) { $maxR = $d }; if ($r -le 0) { break }; $null = $sha.TransformBlock($buf, 0, $r, $null, 0) }
    $fs.Close(); $null = $sha.TransformFinalBlock($buf, 0, 0); $h2 = [BitConverter]::ToString($sha.Hash); $rSec = $sw.Elapsed.TotalSeconds
    if ($h1 -ne $h2) { $bad++ }
    # cas zapisu i cteni zahrnuje generovani dat a pocitani otisku, realna rychlost disku je o neco vyssi
    '{0},{1},{2},{3},{4},{5},{6}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $pass, [int]($SizeGB * 1024 / $wSec), [int]($SizeGB * 1024 / $rSec), $maxW, $maxR, ($h1 -eq $h2) | Add-Content $csv -Encoding UTF8
    Remove-Item $f -Force
}
"disk hotovo: $pass pruchodu, neshod $bad"
