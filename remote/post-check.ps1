# Po zatezi: nove udalosti od -Since (WHEA, disk, grafika, brzdeni CPU, pady).
param([Parameter(Mandatory)][string]$Since, [string]$Tag = 'a', [string]$Root = 'C:\Diag')
$ErrorActionPreference = 'SilentlyContinue'; $s = Get-Date $Since; $o = @("UDALOSTI OD $Since (do $(Get-Date -Format 'HH:mm:ss')):")
$q = @(
 @('System','Microsoft-Windows-WHEA-Logger',$null,'WHEA'), @('System','disk',@(7,11,51,153),'disk'), @('System','storahci',$null,'storahci'),
 @('System','Ntfs',55,'Ntfs55'), @('System','Display',4101,'Display4101'), @('System','Microsoft-Windows-Kernel-Processor-Power',37,'ProcPower37'),
 @('System','Microsoft-Windows-Kernel-Power',41,'KernelPower41'), @('System','Microsoft-Windows-WER-SystemErrorReporting',1001,'BugCheck'),
 @('System','Microsoft-Windows-Resource-Exhaustion-Detector',2004,'ResourceExhaustion'), @('Application','Application Hang',1002,'AppHang'),
 @('Application','Application Error',1000,'AppError'), @('System','EventLog',6008,'Necekane6008'))
foreach ($x in $q) { $f = @{LogName=$x[0]; ProviderName=$x[1]; StartTime=$s}; if ($x[2]) { $f.Id = $x[2] }
    $e = @(Get-WinEvent -FilterHashtable $f); $o += "  $($x[3])=$($e.Count)" + $(if ($e.Count -and $x[3] -match 'App') { ' (' + (($e | ForEach-Object { $_.Properties[0].Value } | Select-Object -Unique) -join ',') + ')' }) }
$all = @(Get-WinEvent -FilterHashtable @{LogName='System'; Level=1,2; StartTime=$s})
$o += "  System kriticke+chyby celkem=$($all.Count): " + (($all | Group-Object ProviderName, Id | ForEach-Object { "$($_.Count)x $($_.Name)" }) -join '; ')
$o | Out-File "$Root\out\postcheck_$Tag.txt" -Encoding utf8; $o
