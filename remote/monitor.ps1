# Faze 2: trvaly monitor. Bezi pod SYSTEM (uloha Diag-Monitor), kazdych 30 s
# zapise radek do C:\Diag\monitor\heartbeat.csv. Mezera mezi radky > 90 s
# znamena zamrznuti (nebo restart - rozlisit podle udalosti 6005/6006/1074).
# Pouziva jazykove neutralni CIM tridy, ne Get-Counter (ceske nazvy citacu).
$csv = 'C:\Diag\monitor\heartbeat.csv'
if (-not (Test-Path $csv)) {
    'time,cpu_pct,free_mb,commit_pct,pagefile_used_mb,pagefile_alloc_mb,pages_per_sec,disk_active_pct,disk_queue,top_mem,top_cpu' | Out-File $csv -Encoding utf8
}
$cores = [Environment]::ProcessorCount
$prev = @{}; $prevT = Get-Date
foreach ($p in Get-Process) { $prev[$p.Id] = $p.TotalProcessorTime.TotalSeconds }
while ($true) {
    Start-Sleep -Seconds 30
    try {
        $now = Get-Date
        $cpu = (Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'").PercentProcessorTime
        $m = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory
        $d = Get-CimInstance Win32_PerfFormattedData_PerfDisk_PhysicalDisk -Filter "Name='_Total'"
        $pf = Get-CimInstance Win32_PageFileUsage | Select-Object -First 1
        $procs = Get-Process
        # 3 procesy s nejvetsi pameti (working set, MB)
        $tm = ($procs | Sort-Object WorkingSet64 -Descending | Select-Object -First 3 | ForEach-Object { "$($_.ProcessName):$([int]($_.WorkingSet64/1MB))" }) -join '|'
        # 3 procesy s nejvetsim CPU od minuleho vzorku (% celeho procesoru)
        $el = ($now - $prevT).TotalSeconds; $cur = @{}; $delta = @()
        foreach ($p in $procs) {
            $t = $p.TotalProcessorTime.TotalSeconds
            if ($null -ne $t) {
                $cur[$p.Id] = $t
                if ($prev.ContainsKey($p.Id)) { $delta += [pscustomobject]@{n = $p.ProcessName; v = [int](100 * ($t - $prev[$p.Id]) / $el / $cores) } }
            }
        }
        $tc = ($delta | Sort-Object v -Descending | Select-Object -First 3 | ForEach-Object { "$($_.n):$($_.v)" }) -join '|'
        $prev = $cur; $prevT = $now
        $line = '{0},{1},{2},{3},{4},{5},{6},{7},{8},{9},{10}' -f $now.ToString('yyyy-MM-dd HH:mm:ss'), $cpu, $m.AvailableMBytes, $m.PercentCommittedBytesInUse, $pf.CurrentUsage, $pf.AllocatedBaseSize, $m.PagesPersec, [math]::Max(0, [math]::Min(100, 100 - [int]$d.PercentIdleTime)), $d.CurrentDiskQueueLength, $tm, $tc
        Add-Content -Path $csv -Value $line -Encoding UTF8
    } catch {
        Add-Content -Path 'C:\Diag\monitor\monitor_errors.log' -Value "$(Get-Date -Format o) $($_.Exception.Message)" -Encoding UTF8
    }
}
