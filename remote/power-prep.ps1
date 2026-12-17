# Faze 0: ulozi puvodni nastaveni napajeni a pak vypne uspavani, hibernaci
# a zhasinani displeje pri napajeni ze site. Zavreni vika na siti = nic.
# Puvodni hodnoty: C:\Diag\out\power_before.txt (vraci je cleanup.ps1).
$out = 'C:\Diag\out'
if (-not (Test-Path "$out\power_before.txt")) {
    $lines = @()
    foreach ($s in @('SUB_SLEEP STANDBYIDLE', 'SUB_SLEEP HIBERNATEIDLE', 'SUB_VIDEO VIDEOIDLE', 'SUB_BUTTONS LIDACTION')) {
        $p = $s.Split(' ')
        if ($p[1] -eq 'LIDACTION') { powercfg -attributes SUB_BUTTONS LIDACTION -ATTRIB_HIDE | Out-Null }   # akce vika byva skryta
        $q = powercfg /query SCHEME_CURRENT $p[0] $p[1]
        # radek s "AC" indexem obsahuje hex hodnotu; je predposledni z dvojice AC/DC
        $hex = @($q | Select-String '0x[0-9a-fA-F]{8}' | ForEach-Object { $_.Matches[0].Value })
        # posledni dve hex hodnoty vypisu jsou AC a DC
        if ($hex.Count -ge 2) { $lines += "$s AC=$([Convert]::ToInt32($hex[-2], 16)) DC=$([Convert]::ToInt32($hex[-1], 16))" } else { $lines += "$s AC=neznamo DC=neznamo" }
    }
    $lines | Out-File "$out\power_before.txt" -Encoding utf8
}
powercfg /change standby-timeout-ac 0
powercfg /change hibernate-timeout-ac 0
powercfg /change monitor-timeout-ac 0
powercfg /setacvalueindex SCHEME_CURRENT SUB_BUTTONS LIDACTION 0
powercfg /setactive SCHEME_CURRENT
Get-Content "$out\power_before.txt"
$b = Get-CimInstance Win32_Battery
"BATTERY: status=$($b.BatteryStatus) charge=$($b.EstimatedChargeRemaining)  (status 2 = na siti)"
