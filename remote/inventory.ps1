# Faze 1: inventura, jen cteni. Surova data uklada do C:\Diag\out (UTF-8),
# strucny souhrn do C:\Diag\out\summary.txt.
# Udalosti se filtruji podle ID a zdroje (texty jsou lokalizovane).
$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\Diag\out'
$since = (Get-Date).AddDays(-30)
$S = New-Object System.Collections.Generic.List[string]
function Note($t) { $S.Add([string]$t) }
function SaveJson($n, $o) { $o | ConvertTo-Json -Depth 4 | Out-File "$out\$n.json" -Encoding utf8 }
function SaveCsv($n, $o) { $o | Export-Csv "$out\$n.csv" -Encoding UTF8 -NoTypeInformation }
function Ev($log, $prov, $ids) {
    $f = @{LogName = $log; ProviderName = $prov; StartTime = $since }
    if ($ids) { $f.Id = $ids }
    @(Get-WinEvent -FilterHashtable $f -ErrorAction SilentlyContinue)
}

Note "=== INVENTURA $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ==="

# ---------- system a hardware ----------
$cs = Get-CimInstance Win32_ComputerSystem; $bios = Get-CimInstance Win32_BIOS
$os = Get-CimInstance Win32_OperatingSystem; $cpu = Get-CimInstance Win32_Processor
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
SaveJson 'system' @{cs = $cs; bios = $bios; os = $os; cpu = $cpu }
Note "MODEL: $($cs.Manufacturer) $($cs.Model) SN=$($bios.SerialNumber)"
Note "BIOS: $($bios.SMBIOSBIOSVersion) datum=$($bios.ReleaseDate.ToString('yyyy-MM-dd'))"
Note "CPU: $($cpu.Name) jadra=$($cpu.NumberOfCores) vlakna=$($cpu.NumberOfLogicalProcessors)"
Note "OS: $($os.Caption) $($cv.DisplayVersion) build $($cv.CurrentBuild).$($cv.UBR) instalace=$($os.InstallDate.ToString('yyyy-MM-dd')) start=$($os.LastBootUpTime.ToString('yyyy-MM-dd HH:mm'))"
Note "TPM: present=$((Get-Tpm).TpmPresent) ready=$((Get-Tpm).TpmReady) spec=$((Get-CimInstance -Namespace root\cimv2\Security\MicrosoftTpm -ClassName Win32_Tpm).SpecVersion)  SecureBoot=$(Confirm-SecureBootUEFI)"

$mem = @(Get-CimInstance Win32_PhysicalMemory); $arr = Get-CimInstance Win32_PhysicalMemoryArray
SaveJson 'memory' @{modules = $mem; array = $arr }
Note "RAM: celkem=$([math]::Round($cs.TotalPhysicalMemory/1GB,2)) GB, moduly=$($mem.Count), sloty=$($arr.MemoryDevices), max desky=$([math]::Round($arr.MaxCapacity/1MB)) GB"
foreach ($m in $mem) { Note "  modul: $($m.DeviceLocator) $([math]::Round($m.Capacity/1GB)) GB $($m.Speed) MHz $($m.Manufacturer) $($m.PartNumber)" }
Note "RAM ted: volno=$([math]::Round($os.FreePhysicalMemory/1KB)) MB, commit=$([math]::Round(($os.TotalVirtualMemorySize-$os.FreeVirtualMemory)/1KB)) / $([math]::Round($os.TotalVirtualMemorySize/1KB)) MB"
$pf = Get-CimInstance Win32_PageFileUsage
Note "PAGEFILE: $($pf.Name) alokovano=$($pf.AllocatedBaseSize) MB pouzito=$($pf.CurrentUsage) MB spicka=$($pf.PeakUsage) MB"
$top = Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 8
Note ("TOP RAM: " + (($top | ForEach-Object { "$($_.ProcessName)=$([math]::Round($_.WorkingSet64/1MB))" }) -join ', '))

# ---------- disk ----------
$pd = Get-PhysicalDisk; $rel = $pd | Get-StorageReliabilityCounter
SaveJson 'disk' @{physical = ($pd | Select-Object *); reliability = ($rel | Select-Object *); volumes = (Get-Volume | Select-Object *) }
foreach ($d in $pd) { Note "DISK: $($d.FriendlyName) typ=$($d.MediaType) bus=$($d.BusType) $([math]::Round($d.Size/1GB)) GB health=$($d.HealthStatus) op=$($d.OperationalStatus) fw=$($d.FirmwareVersion)" }
foreach ($r in $rel) { Note "  spolehlivost: wear=$($r.Wear) teplota=$($r.Temperature) C hodin=$($r.PowerOnHours) chybyCteni=$($r.ReadErrorsTotal) chybyZapisu=$($r.WriteErrorsTotal) neopravitelne=$($r.ReadErrorsUncorrected)" }
$c = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
Note "C: $([math]::Round($c.FreeSpace/1GB)) GB volnych z $([math]::Round($c.Size/1GB)) GB; dirty bit: $((fsutil dirty query C:) -join ' ')"
Note "TRIM: $((fsutil behavior query DisableDeleteNotify) -join ' | ')"

# ---------- grafika ----------
$vc = Get-CimInstance Win32_VideoController
SaveJson 'video' ($vc | Select-Object *)
foreach ($v in $vc) { Note "GPU: $($v.Name) ovladac=$($v.DriverVersion) datum=$($v.DriverDate.ToString('yyyy-MM-dd')) status=$($v.Status) $($v.CurrentHorizontalResolution)x$($v.CurrentVerticalResolution)" }

# ---------- baterie ----------
powercfg /batteryreport /output "$out\battery.html" | Out-Null
$bd = (Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData).DesignedCapacity
$bf = (Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity).FullChargedCapacity
$bc = (Get-CimInstance -Namespace root\wmi -ClassName BatteryCycleCount).CycleCount
if ($bd) { Note "BATERIE: navrh=$bd mWh, plna=$bf mWh, opotrebeni=$([math]::Round(100-100*$bf/$bd)) %, cykly=$bc" } else { Note "BATERIE: kapacitu se nepodarilo precist z WMI (viz battery.html)" }

# ---------- aktualizace ----------
$hf = Get-HotFix | Sort-Object InstalledOn -Descending
SaveCsv 'hotfix' ($hf | Select-Object HotFixID, Description, InstalledOn)
Note ("HOTFIX (poslednich 5): " + (($hf | Select-Object -First 5 | ForEach-Object { "$($_.HotFixID) $($_.InstalledOn.ToString('yyyy-MM-dd'))" }) -join ', '))
$rp = (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') -or (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')
Note "CEKAJICI RESTART: $rp"
$dism = dism /Online /Cleanup-Image /CheckHealth /English
$dism | Out-File "$out\dism_checkhealth.txt" -Encoding utf8
Note ("DISM CheckHealth: " + (($dism | Where-Object { $_ -match 'corruption|repairable|healthy|Error' }) -join ' '))

# ---------- zarizeni a ovladace ----------
$bad = @(Get-PnpDevice -PresentOnly | Where-Object { $_.Status -ne 'OK' })
SaveCsv 'pnp_problem' ($bad | Select-Object FriendlyName, Class, Status, Problem, ConfigManagerErrorCode, InstanceId)
pnputil /enum-devices /problem | Out-File "$out\pnputil_problem.txt" -Encoding utf8
Note "ZARIZENI S CHYBOU: $($bad.Count)"
foreach ($b in $bad) { Note "  $($b.FriendlyName) [$($b.Class)] status=$($b.Status) problem=$($b.Problem) id=$($b.InstanceId)" }
$drv = Get-CimInstance Win32_PnPSignedDriver | Where-Object { $_.DeviceName }
SaveCsv 'drivers' ($drv | Select-Object DeviceName, DeviceClass, DriverVersion, DriverDate, Manufacturer, DriverProviderName, InfName, IsSigned)
$oldLimit = (Get-Date).AddYears(-5)
$old = $drv | Where-Object { $_.DeviceClass -in 'DISPLAY', 'SYSTEM', 'SCSIADAPTER', 'HDC', 'NET' -and $_.DriverProviderName -ne 'Microsoft' -and $_.DriverDate -lt $oldLimit } | Sort-Object DriverDate
Note "OVLADACE STARSI 5 LET (grafika/cipset/uloziste/sit, mimo Microsoft): $(@($old).Count)"
foreach ($o in $old) { Note "  $($o.DriverDate.ToString('yyyy-MM-dd')) [$($o.DeviceClass)] $($o.DeviceName) v$($o.DriverVersion) ($($o.DriverProviderName))" }
$uns = @($drv | Where-Object { $_.IsSigned -eq $false })
Note "NEPODEPSANE OVLADACE: $($uns.Count) $(($uns | ForEach-Object DeviceName) -join '; ')"

# ---------- logy za 30 dni ----------
$sys = @(Get-WinEvent -FilterHashtable @{LogName = 'System'; Level = 1, 2; StartTime = $since })
SaveCsv 'system_errors' ($sys | Select-Object TimeCreated, Id, ProviderName, Level, Message)
Note "SYSTEM LOG 30 dni: kriticke+chyby=$($sys.Count)"
$sys | Group-Object ProviderName, Id | Sort-Object Count -Descending | Select-Object -First 15 | ForEach-Object { Note "  $($_.Count)x $($_.Name)  posledni=$(($_.Group | Select-Object -First 1).TimeCreated.ToString('MM-dd HH:mm'))" }
$app = @(Get-WinEvent -FilterHashtable @{LogName = 'Application'; Level = 1, 2; StartTime = $since })
SaveCsv 'application_errors' ($app | Select-Object TimeCreated, Id, ProviderName, Level, Message)
Note "APPLICATION LOG 30 dni: kriticke+chyby=$($app.Count)"
$app | Group-Object ProviderName, Id | Sort-Object Count -Descending | Select-Object -First 10 | ForEach-Object { Note "  $($_.Count)x $($_.Name)" }

$k41 = Ev 'System' 'Microsoft-Windows-Kernel-Power' 41
$bug = Ev 'System' 'Microsoft-Windows-WER-SystemErrorReporting' 1001
$whea = Ev 'System' 'Microsoft-Windows-WHEA-Logger' $null
$dsk = Ev 'System' 'disk' @(7, 11, 51, 153)
$stor = Ev 'System' 'stornvme' $null; $stah = Ev 'System' 'storahci' $null
$ntfs = @(Ev 'System' 'Ntfs' 55) + @(Ev 'System' 'Microsoft-Windows-Ntfs' 55)
$disp = Ev 'System' 'Display' 4101
$red = Ev 'System' 'Microsoft-Windows-Resource-Exhaustion-Detector' 2004
$kpp = Ev 'System' 'Microsoft-Windows-Kernel-Processor-Power' 37
$e6008 = Ev 'System' 'EventLog' 6008
$hang = Ev 'Application' 'Application Hang' 1002
$aerr = Ev 'Application' 'Application Error' 1000
Note "KLICOVE UDALOSTI: Kernel-Power41=$($k41.Count) BugCheck1001=$($bug.Count) WHEA=$($whea.Count) disk7/11/51/153=$($dsk.Count) stornvme=$($stor.Count) storahci=$($stah.Count) Ntfs55=$($ntfs.Count) Display4101=$($disp.Count) ResourceExhaustion2004=$($red.Count) ProcPower37=$($kpp.Count) NecekaneVypnuti6008=$($e6008.Count) AppHang1002=$($hang.Count) AppError1000=$($aerr.Count)"
foreach ($e in $k41) { Note "  Kernel-Power 41: $($e.TimeCreated.ToString('yyyy-MM-dd HH:mm')) bugcheck=$($e.Properties[0].Value)" }
foreach ($e in $bug) { Note "  BugCheck: $($e.TimeCreated.ToString('yyyy-MM-dd HH:mm')) $($e.Properties[0].Value)" }
foreach ($e in ($whea | Select-Object -First 5)) { Note "  WHEA: $($e.TimeCreated.ToString('yyyy-MM-dd HH:mm')) id=$($e.Id)" }
foreach ($e in ($kpp | Select-Object -First 3)) { Note "  ProcPower37: $($e.TimeCreated.ToString('yyyy-MM-dd HH:mm'))" }
$hang | Group-Object { $_.Properties[0].Value } | Sort-Object Count -Descending | Select-Object -First 8 | ForEach-Object { Note "  hang: $($_.Count)x $($_.Name)" }
$aerr | Group-Object { $_.Properties[0].Value } | Sort-Object Count -Descending | Select-Object -First 8 | ForEach-Object { Note "  pad aplikace: $($_.Count)x $($_.Name)" }
SaveCsv 'key_events' (@($k41) + @($bug) + @($whea) + @($dsk) + @($ntfs) + @($disp) + @($red) + @($kpp) + @($e6008) | Select-Object TimeCreated, Id, ProviderName, Message)

$md = @(Get-ChildItem C:\Windows\Minidump -Filter *.dmp)
Note "MINIDUMPY: $($md.Count) $(($md | ForEach-Object { $_.LastWriteTime.ToString('yyyy-MM-dd') }) -join ', ')  MEMORY.DMP=$(Test-Path C:\Windows\MEMORY.DMP)"
$mdr = @(Get-WinEvent -FilterHashtable @{LogName = 'System'; ProviderName = 'Microsoft-Windows-MemoryDiagnostics-Results' })
Note "DRIVEJSI TESTY PAMETI: $($mdr.Count) $(($mdr | ForEach-Object { "$($_.TimeCreated.ToString('yyyy-MM-dd')) id=$($_.Id)" }) -join ', ')"

# ---------- spolehlivost ----------
$sm = @(Get-CimInstance Win32_ReliabilityStabilityMetric | Sort-Object TimeGenerated -Descending)
if ($sm.Count) {
    $m30 = $sm | Where-Object { $_.TimeGenerated -gt $since }
    Note "INDEX STABILITY (1-10): posledni=$([math]::Round($sm[0].SystemStabilityIndex,2)) min30d=$([math]::Round(($m30 | Measure-Object SystemStabilityIndex -Minimum).Minimum,2)) max30d=$([math]::Round(($m30 | Measure-Object SystemStabilityIndex -Maximum).Maximum,2))"
} else { Note "INDEX STABILITY: zadna data" }
$rr = @(Get-CimInstance Win32_ReliabilityRecords | Where-Object { $_.TimeGenerated -gt $since })
SaveCsv 'reliability' ($rr | Select-Object TimeGenerated, SourceName, EventIdentifier, ProductName, Message)
$rr | Group-Object SourceName | Sort-Object Count -Descending | Select-Object -First 8 | ForEach-Object { Note "  spolehlivost: $($_.Count)x $($_.Name)" }

# ---------- software ----------
$un = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
$prog = Get-ItemProperty $un | Where-Object { $_.DisplayName -and -not $_.SystemComponent } | Select-Object DisplayName, DisplayVersion, Publisher, InstallDate | Sort-Object DisplayName -Unique
SaveCsv 'programs' $prog
Note "PROGRAMY: $(@($prog).Count)"
Note ("  " + (($prog | ForEach-Object { $_.DisplayName }) -join ' | '))
$remote = $prog | Where-Object { $_.DisplayName -match 'TeamViewer|AnyDesk|RustDesk|VNC|Remote Desktop|LogMeIn|Splashtop|Ammyy|Supremo|ScreenConnect|Radmin' }
Note "VZDALENY PRISTUP: $(($remote | ForEach-Object DisplayName) -join ', ')"
$st = Get-CimInstance Win32_StartupCommand
SaveCsv 'startup' ($st | Select-Object Name, Command, Location, User)
Note "PO SPUSTENI: $(@($st).Count)"
foreach ($x in $st) { Note "  $($x.Name) => $($x.Command) [$($x.Location)]" }
$tasks = Get-ScheduledTask | Where-Object { $_.TaskPath -notlike '\Microsoft\*' }
SaveCsv 'tasks' ($tasks | Select-Object TaskName, TaskPath, State, @{n = 'Action'; e = { ($_.Actions | ForEach-Object { "$($_.Execute) $($_.Arguments)" }) -join ' ; ' } })
Note ("ULOHY MIMO MICROSOFT: $(@($tasks).Count): " + (($tasks | ForEach-Object TaskName) -join ', '))
$svc = Get-CimInstance Win32_Service | Where-Object { $_.PathName -and $_.PathName -notmatch '\\Windows\\' }
SaveCsv 'services_thirdparty' ($svc | Select-Object Name, DisplayName, State, StartMode, PathName)
Note ("SLUZBY TRETICH STRAN: $(@($svc).Count): " + (($svc | ForEach-Object { "$($_.Name)[$($_.State)/$($_.StartMode)]" }) -join ', '))

# ---------- bezpecnost ----------
$mp = Get-MpComputerStatus
SaveJson 'defender' ($mp | Select-Object *)
Note "DEFENDER: AV=$($mp.AntivirusEnabled) realtime=$($mp.RealTimeProtectionEnabled) tamper=$($mp.IsTamperProtected) definice=$($mp.AntivirusSignatureLastUpdated.ToString('yyyy-MM-dd')) (stari $($mp.AntivirusSignatureAge) d) quickscan pred $($mp.QuickScanAge) d"
$th = @(Get-MpThreatDetection)
SaveJson 'defender_threats' $th
Note "DEFENDER DETEKCE: $($th.Count)"
$av = Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntivirusProduct
Note ("ANTIVIRY: " + (($av | ForEach-Object displayName) -join ', '))
$fw = Get-NetFirewallProfile
Note ("FIREWALL: " + (($fw | ForEach-Object { "$($_.Name)=$($_.Enabled)" }) -join ' '))
$hosts = @(Get-Content C:\Windows\System32\drivers\etc\hosts | Where-Object { $_ -and $_ -notmatch '^\s*#' })
Note "HOSTS (aktivni radky): $($hosts.Count) $($hosts -join ' ; ')"
$is = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
Note "PROXY: enable=$($is.ProxyEnable) server=$($is.ProxyServer) autoconfig=$($is.AutoConfigURL)"
Note ("UCTY: " + ((Get-LocalUser | ForEach-Object { "$($_.Name)[enabled=$($_.Enabled)]" }) -join ', '))
Note ("SPRAVCI: " + ((Get-LocalGroupMember -SID 'S-1-5-32-544' | ForEach-Object Name) -join ', '))
$f4625 = @(Get-WinEvent -FilterHashtable @{LogName = 'Security'; Id = 4625; StartTime = $since })
Note "NEUSPESNA PRIHLASENI 4625: $($f4625.Count)"
$f4625 | Group-Object { "$($_.Properties[5].Value) z $($_.Properties[19].Value)" } | Sort-Object Count -Descending | Select-Object -First 5 | ForEach-Object { Note "  $($_.Count)x $($_.Name)" }

# rozsireni prohlizecu (jen seznam)
$ext = @()
foreach ($b in @(@('Edge', "$env:LOCALAPPDATA\Microsoft\Edge\User Data"), @('Chrome', "$env:LOCALAPPDATA\Google\Chrome\User Data"))) {
    Get-ChildItem "$($b[1])\*\Extensions\*\*\manifest.json" | ForEach-Object {
        $j = Get-Content $_.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
        $ext += [pscustomobject]@{Browser = $b[0]; Id = $_.Directory.Parent.Name; Name = $j.name; Version = $j.version }
    }
}
SaveCsv 'extensions' $ext
Note ("ROZSIRENI PROHLIZECU: $($ext.Count): " + (($ext | ForEach-Object { "$($_.Browser):$($_.Name)" }) -join ', '))

# ---------- ruzne ----------
Note "RYCHLE SPUSTENI (Hiberboot): $((Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power').HiberbootEnabled)"
$tz = Get-CimInstance -Namespace root/wmi -ClassName MSAcpi_ThermalZoneTemperature
if ($tz) { Note ("TEPLOTA ACPI: " + (($tz | ForEach-Object { [math]::Round($_.CurrentTemperature / 10 - 273.15, 1) }) -join ', ') + " C") } else { Note "TEPLOTA ACPI: nedostupna" }
Note "PLAN NAPAJENI: $((powercfg /getactivescheme) -join ' ')"

$S | Out-File "$out\summary.txt" -Encoding utf8

# dxdiag az nakonec (trva nejdele), s limitem 2 minuty
$p = Start-Process dxdiag -ArgumentList '/t', "$out\dxdiag.txt" -PassThru
if (-not $p.WaitForExit(120000)) { $p.Kill(); 'dxdiag: timeout' } else { 'dxdiag: hotovo' }
'INVENTURA HOTOVA'
