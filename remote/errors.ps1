# Prehled chyb v systemovem a aplikacnim logu za -Days dni. Jen cteni.
# 1) klicove ukazatele (pady, tvrda vypnuti, hardware, disk, grafika)
# 2) nejcastejsi kriticke a chybove udalosti podle zdroje a ID
param([int]$Days = 30, [int]$Top = 25)
$since = (Get-Date).AddDays(-$Days)
function Count-Ev($log, $provider, $ids) {
    @(Get-WinEvent -FilterHashtable @{ LogName = $log; ProviderName = $provider; Id = $ids; StartTime = $since } -ErrorAction SilentlyContinue).Count
}
"KLICOVE UKAZATELE za $Days dni:"
"  modre obrazovky (BugCheck 1001):        $(Count-Ev 'System' 'Microsoft-Windows-WER-SystemErrorReporting' 1001)"
"  tvrda vypnuti (Kernel-Power 41):        $(Count-Ev 'System' 'Microsoft-Windows-Kernel-Power' 41)"
"  hardwarove chyby (WHEA):                $(Count-Ev 'System' 'Microsoft-Windows-WHEA-Logger' @(1,17,18,19,20,47))"
"  chyby disku (disk 7/51/153, Ntfs 55):   $((Count-Ev 'System' 'disk' @(7,51,153)) + (Count-Ev 'System' 'Ntfs' 55))"
"  pady grafiky (Display 4101):            $(Count-Ev 'System' 'Display' 4101)"
"  zamrzle aplikace (Application Hang):    $(Count-Ev 'Application' 'Application Hang' 1002)"
"  pady aplikaci (Application Error):      $(Count-Ev 'Application' 'Application Error' 1000)"
"  minidumpy v C:\Windows\Minidump:        $(@(Get-ChildItem C:\Windows\Minidump -ErrorAction SilentlyContinue).Count)"
''
"NEJCASTEJSI KRITICKE A CHYBOVE UDALOSTI (top $Top):"
Get-WinEvent -FilterHashtable @{ LogName = 'System', 'Application'; Level = 1, 2; StartTime = $since } -ErrorAction SilentlyContinue |
    Group-Object ProviderName, Id | Sort-Object Count -Descending | Select-Object -First $Top | ForEach-Object {
        $e = $_.Group[0]; $m = ("$($e.Message)" -replace '\s+', ' '); if ($m.Length -gt 110) { $m = $m.Substring(0, 110) }
        "  $($_.Count)x  $($e.ProviderName) $($e.Id)  naposledy $($e.TimeCreated.ToString('yyyy-MM-dd HH:mm'))  $m"
    }
