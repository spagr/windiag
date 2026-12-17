# Doplnkove detaily k nalezum inventury: WHEA, Windows Update chyby,
# brzdeni procesoru (Kernel-Processor-Power 37), baterie.
$ErrorActionPreference = 'SilentlyContinue'
$o = New-Object System.Collections.Generic.List[string]
$since = (Get-Date).AddDays(-30)
$w = @(Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-WHEA-Logger'; StartTime=$since})
$o.Add("WHEA celkem=$($w.Count)")
$w | Group-Object Id, Level | ForEach-Object { $o.Add("  id,level=$($_.Name) pocet=$($_.Count)") }
$w | Group-Object { $_.TimeCreated.ToString('yyyy-MM-dd') } | Sort-Object Name | ForEach-Object { $o.Add("  den $($_.Name): $($_.Count)") }
$x = [xml]$w[0].ToXml()
$o.Add("  WHEA posledni XML data: " + (($x.Event.EventData.Data | ForEach-Object { "$($_.Name)=$($_.'#text')" }) -join '; '))
$o.Add("  WHEA zprava: " + $w[0].Message)
# rozdeleni podle zarizeni (Bus:Device:Function, VendorID:DeviceID)
$w | Group-Object { $e=[xml]$_.ToXml(); $d=@{}; $e.Event.EventData.Data | ForEach-Object { $d[$_.Name]=$_.'#text' }; "$($d.PrimaryBusNumber):$($d.PrimaryDeviceNumber):$($d.PrimaryFunctionNumber) ven=$($d.PrimaryDeviceName) $($d.VendorID):$($d.DeviceID) typ=$($d.ErrorSource)" } | ForEach-Object { $o.Add("  zarizeni $($_.Name): $($_.Count)") }
$u = @(Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-WindowsUpdateClient'; Id=20; StartTime=$since})
$o.Add("WU chyby instalace (id 20): $($u.Count)")
$u | ForEach-Object { $o.Add("  $($_.TimeCreated.ToString('MM-dd HH:mm')) kod=$($_.Properties[0].Value) $($_.Properties[1].Value)") }
$k = @(Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-Kernel-Processor-Power'; Id=37; StartTime=$since})
$o.Add("ProcPower37: $($k.Count)")
$k | Group-Object { $_.TimeCreated.ToString('yyyy-MM-dd HH:mm') } | ForEach-Object { $o.Add("  $($_.Name): $($_.Count)x  vlastnosti=$((($_.Group[0].Properties | ForEach-Object Value) -join ','))") }
$o.Add("  zprava: " + $k[0].Message)
$h = Get-Content C:\Diag\out\battery.html -Raw
foreach ($p in 'DESIGN CAPACITY','FULL CHARGE CAPACITY','CYCLE COUNT','CHEMISTRY','MANUFACTURER') {
    $m = [regex]::Match($h, "(?s)$p</span></td><td>(.*?)</td>")
    $o.Add("BATERIE $p = " + ($m.Groups[1].Value -replace '<[^>]+>','' -replace '\s+',' ').Trim())
}
$o.Add("Kernel-Power 41 dnes 18:40 + predchozi udalosti:")
Get-WinEvent -FilterHashtable @{LogName='System'; StartTime=(Get-Date '2026-12-10 18:00'); EndTime=(Get-Date '2026-12-10 18:50'); Id=41,6008,1074,6005,6006,109} | ForEach-Object { $o.Add("  $($_.TimeCreated.ToString('HH:mm:ss')) $($_.ProviderName) $($_.Id)") }
$o.Add("Volsnap 36 / SCM 7034,7043:")
Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Service Control Manager'; Id=7034,7043,7016; StartTime=$since} | ForEach-Object { $o.Add("  $($_.TimeCreated.ToString('MM-dd HH:mm')) $($_.Id) $($_.Properties[0].Value)") }
$o | Out-File C:\Diag\out\detail1.txt -Encoding utf8
