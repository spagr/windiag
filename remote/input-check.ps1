# Analyza "zamrzani vstupu" (klavesnice / touchpad), jen cteni.
# Vystup: <Root>\out\input.txt
param([string]$Root = 'C:\Diag')
$ErrorActionPreference = 'SilentlyContinue'
$o = New-Object System.Collections.Generic.List[string]
# 1) historie tvrdych vypnuti (cela historie logu, ne jen 30 dni)
$first = (Get-WinEvent -LogName System -Oldest -MaxEvents 1).TimeCreated
$o.Add("SYSTEM LOG sahá od: $($first.ToString('yyyy-MM-dd HH:mm'))")
$k41 = @(Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-Kernel-Power'; Id=41})
$e6008 = @(Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='EventLog'; Id=6008})
$o.Add("TVRDA VYPNUTI: Kernel-Power 41 = $($k41.Count), EventLog 6008 = $($e6008.Count)")
foreach ($e in $e6008) {
    # 6008: vlastnosti [0]=cas, [1]=datum posledniho zivota systemu pred vypadkem
    $o.Add("  6008 zapsano $($e.TimeCreated.ToString('yyyy-MM-dd HH:mm:ss')): system bezel naposledy $($e.Properties[1].Value) $($e.Properties[0].Value)")
    # co se delo 15 minut pred nasledujicim startem (posledni udalosti pred vypadkem)
    $prev = Get-WinEvent -FilterHashtable @{LogName='System'; StartTime=$e.TimeCreated.AddHours(-3); EndTime=$e.TimeCreated.AddSeconds(-20)} -MaxEvents 6
    foreach ($p in $prev) { $o.Add("      pred tim: $($p.TimeCreated.ToString('HH:mm:ss')) $($p.ProviderName) $($p.Id) L$($p.Level)") }
}
# delka behu pred kazdym startem: 6005 (start logu) / 6006 (ciste vypnuti) / 1074 / 42 (sleep) / 107,1 (probuzeni)
$boots = Get-WinEvent -FilterHashtable @{LogName='System'; Id=6005,6006,6008,41,42,107,1074,109; StartTime=(Get-Date).AddDays(-30)} | Sort-Object TimeCreated
$o.Add("PRUBEH NAPAJENI 30 dni (6005 start, 6006 ciste vypnuti, 1074 pozadavek, 42 uspani, 107 probuzeni, 41/6008 tvrde):")
$o.Add("  " + (($boots | ForEach-Object { "$($_.TimeCreated.ToString('MM-dd HH:mm'))=$($_.Id)" }) -join ' '))
# 2) vstupni zarizeni a jejich ovladace
$drv = Get-CimInstance Win32_PnPSignedDriver
$o.Add("VSTUPNI ZARIZENI:")
Get-PnpDevice -PresentOnly | Where-Object { $_.Class -in 'Keyboard','Mouse','HIDClass' -or $_.FriendlyName -match 'Synaptics|I2C|SMBus|Touch|PS/2' } | ForEach-Object {
    $d = $drv | Where-Object DeviceID -eq $_.InstanceId | Select-Object -First 1
    $o.Add("  [$($_.Class)] $($_.FriendlyName) status=$($_.Status) | $($_.InstanceId) | ovladac $($d.DriverProviderName) $($d.DriverVersion) $(if($d.DriverDate){$d.DriverDate.ToString('yyyy-MM-dd')}) $($d.InfName)")
}
# 3) udalosti ovladacu vstupu a PnP (cela historie)
$o.Add("UDALOSTI OVLADACU VSTUPU / PnP:")
foreach ($prov in 'i8042prt','kbdclass','mouclass','SynTP','SynTPEnhService','hidi2c','HidUsb','iaLPSS2i2c','iaLPSS2_I2C','ACPI','Microsoft-Windows-Kernel-PnP','Microsoft-Windows-DriverFrameworks-UserMode','Microsoft-Windows-UserModePowerService','BTHUSB','Microsoft-Windows-Kernel-Power') {
    $ev = @(Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName=$prov; Level=1,2,3})
    if ($ev.Count) { $ev | Group-Object Id | ForEach-Object { $o.Add("  $prov id=$($_.Name): $($_.Count)x posledni $($_.Group[0].TimeCreated.ToString('yyyy-MM-dd HH:mm')) | $(($_.Group[0].Message -split "`n")[0])") } }
}
# pady / zaseknuti procesu Synaptics a shellu
$ae = @(Get-WinEvent -FilterHashtable @{LogName='Application'; ProviderName='Application Error','Application Hang','Windows Error Reporting'} | Where-Object { $_.Message -match 'SynTP|explorer|dwm|csrss|ctfmon|TextInput' })
$o.Add("PADY SynTP/explorer/dwm/ctfmon: $($ae.Count)")
$ae | Select-Object -First 8 | ForEach-Object { $o.Add("  $($_.TimeCreated.ToString('yyyy-MM-dd HH:mm')) $($_.ProviderName) $($_.Id) $($_.Properties[0].Value)") }
# 4) nastaveni, ktera umi "vypnout" vstup
$acc = 'HKCU:\Control Panel\Accessibility'
$o.Add("USNADNENI: FilterKeys Flags=$((Get-ItemProperty "$acc\Keyboard Response").Flags) (liche cislo = zapnuto; 126/122 = vypnuto se zkratkou) StickyKeys=$((Get-ItemProperty "$acc\StickyKeys").Flags) ToggleKeys=$((Get-ItemProperty "$acc\ToggleKeys").Flags)")
$o.Add("SLUZBY: " + ((Get-Service SynTPEnhService, TabletInputService, TextInputManagementService, hidserv | ForEach-Object { "$($_.Name)=$($_.Status)" }) -join ' '))
$syn = Get-ItemProperty 'HKLM:\SOFTWARE\Synaptics\SynTP\Install'
$o.Add("SYNAPTICS instalace: $($syn.DriverVersion) $($syn.InstallDate)")
$tp = Get-ItemProperty 'HKCU:\Software\Synaptics\SynTP\TouchPadSMB2cTM3142','HKCU:\Software\Synaptics\SynTPEnh' 
$o.Add("SYNAPTICS uzivatelske klice: $(($tp | ForEach-Object { $_.PSChildName }) -join ', ')")
$o.Add("PRECISION TOUCHPAD: $((Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PrecisionTouchPad\Status').Enabled)")
# rizeni spotreby u vstupnich zarizeni a USB
$o.Add("USB selective suspend AC/DC: " + ((powercfg /query SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 | Select-String '0x[0-9a-f]{8}' | ForEach-Object { $_.Matches[0].Value }) -join ' '))
$o.Add("Modern standby (S0): $((powercfg /a | Select-String 'S0|S3') -join ' | ')")
$o | Out-File "$Root\out\input.txt" -Encoding utf8
'input-check hotovo'
