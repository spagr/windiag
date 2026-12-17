# CPU + RAM: opakovany benchmark 7-Zip po dobu -Minutes. Benchmark si overuje
# spravnost dat, takze jakakoli chyba = nestabilni CPU/RAM. Klesajici MIPS
# nebo frekvence mezi koly = prehrivani a brzdeni.
param([int]$Minutes = 30, [string]$Tag = 'a', [string]$Root = 'C:\Diag', [string]$Exe = 'C:\Program Files\7-Zip\7z.exe')
$csv = "$Root\out\7z_$Tag.csv"; $tmp = "$Root\out\7z_last.txt"
'time,round,exit,errors,mips_1thread,thread_steps,mips_all_threads,perf_pct_min,perf_pct_avg,acpi_max_c,free_mb_min' | Out-File $csv -Encoding utf8
$end = (Get-Date).AddMinutes($Minutes); $i = 0
while ((Get-Date) -lt $end) {
    $i++
    $p = Start-Process $Exe -ArgumentList 'b', '-mmt=*', '-md23' -RedirectStandardOutput $tmp -NoNewWindow -PassThru; $null = $p.Handle
    $perf = @(); $free = @(); $temp = 0
    while (-not $p.HasExited) {
        Start-Sleep 5
        # PercentProcessorPerformance: 100 = jmenovita frekvence, vic = turbo, min = brzdeni
        $perf += (Get-CimInstance Win32_PerfFormattedData_Counters_ProcessorInformation -Filter "Name='_Total'").PercentProcessorPerformance
        $free += (Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory).AvailableMBytes
        $z = Get-CimInstance -Namespace root/wmi -ClassName MSAcpi_ThermalZoneTemperature -ErrorAction SilentlyContinue
        if ($z) { $m = ($z | ForEach-Object { $_.CurrentTemperature / 10 - 273.15 } | Measure-Object -Maximum).Maximum; if ($m -gt $temp) { $temp = [int]$m } }
    }
    $t = Get-Content $tmp -Raw
    $err = ([regex]::Matches($t, '(?i)error')).Count
    # -mmt=* spusti postupne 1, 2, ... N vlaken; kazdy beh konci radkem 'Tot: usage R/U rating'
    $tm = [regex]::Matches($t, 'Tot:\s+\d+\s+\d+\s+(\d+)'); $t1 = $tm[0].Groups[1].Value; $tN = $tm[$tm.Count - 1].Groups[1].Value
    $pm = $perf | Measure-Object -Minimum -Average
    '{0},{1},{2},{3},{4},{5},{6},{7},{8},{9},{10}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $i, $p.ExitCode, $err, $t1, $tm.Count, $tN, [int]$pm.Minimum, [int]$pm.Average, $temp, ($free | Measure-Object -Minimum).Minimum | Add-Content $csv -Encoding UTF8
    if ($err -or $p.ExitCode) { Copy-Item $tmp "$Root\out\7z_error_$Tag`_$i.txt" }
}
"7z hotovo: $i kol"
