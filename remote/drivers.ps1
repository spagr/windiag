# Vypise zarizeni, ktera Spravce zarizeni hlasi s chybou (chybi ovladac, nejde
# spustit, vypnuto...). Jen cteni. Kod = ConfigManagerErrorCode (28 = chybi ovladac).
# Pocita i zarizeni s kodem 0, ktera nejsou v poradku (stav Degraded apod.).
$bad = @(Get-CimInstance Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -ne 0 -or ($_.Status -and $_.Status -ne 'OK') })
"ZARIZENI S CHYBOU: $($bad.Count)"
foreach ($d in $bad) { "  kod=$($d.ConfigManagerErrorCode) stav=$($d.Status) | $($d.Name) | $($d.DeviceID)" }
''
'NEJSTARSI OVLADACE JINYCH VYROBCU (10):'
Get-CimInstance Win32_PnPSignedDriver | Where-Object { $_.DriverProviderName -and $_.DriverProviderName -ne 'Microsoft' -and $_.DriverDate } |
    Sort-Object DriverDate | Select-Object -First 10 | ForEach-Object { "  $($_.DriverDate.ToString('yyyy-MM-dd')) $($_.DriverVersion) | $($_.DeviceName) | $($_.DriverProviderName)" }
