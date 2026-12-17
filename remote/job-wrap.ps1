# Obal ulohy: precte prikaz z job_<Name>.spec, spusti ho, vystup pise do
# job_<Name>.log (UTF-8) a na konci vytvori job_<Name>.done s navratovym kodem.
param([Parameter(Mandatory)][string]$Name, [string]$Root = 'C:\Diag')
$out = "$Root\out"; $log = "$out\job_$Name.log"
$spec = (Get-Content "$out\job_$Name.spec" -Raw -Encoding UTF8).Trim()
"START $(Get-Date -Format o) $spec" | Out-File $log -Encoding utf8
$code = 0
try {
    Invoke-Expression "$spec 2>&1" | ForEach-Object { ("$_" -replace "`0", '') } | Out-File $log -Encoding utf8 -Append
    $code = $LASTEXITCODE
} catch { "EXCEPTION $($_.Exception.Message)" | Out-File $log -Encoding utf8 -Append; $code = -1 }
"exit=$code $(Get-Date -Format o)" | Out-File "$out\job_$Name.done" -Encoding ascii
