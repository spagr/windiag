# Faze 6/2: Windows Update pres modul PSWindowsUpdate. Musi bezet jako uloha
# pod SYSTEM (WU API odmita vzdalenou relaci). Jedno kolo: vyhleda, nainstaluje
# vse nabizene (vcetne ovladacu), nerestartuje. Restart ridi obsluha.
# Vystup: <Root>\out\wu_round_<N>.txt, stav kol: <Root>\out\wu_state.json
# -Skip: KB cisla nebo casti nazvu, ktere se maji preskocit (smycky).
param([int]$Round = 1, [string[]]$Skip = @(), [string]$Root = 'C:\Diag')
$o = "$Root\out\wu_round_$Round.txt"
"START $(Get-Date -Format o) kolo $Round skip=$($Skip -join ',')" | Out-File $o -Encoding utf8
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    if (-not (Get-Module -ListAvailable PSWindowsUpdate)) {
        Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force -Scope AllUsers | Out-Null
        Install-Module PSWindowsUpdate -Force -Scope AllUsers -AllowClobber
        "modul PSWindowsUpdate nainstalovan" | Add-Content $o -Encoding UTF8
    }
    Import-Module PSWindowsUpdate
    # dve hledani: bezne aktualizace + volitelne ovladace (Type='Driver')
    $list = @(Get-WindowsUpdate -ErrorAction SilentlyContinue) + @(Get-WindowsUpdate -UpdateType Driver -ErrorAction SilentlyContinue)
    $list = @($list | Sort-Object Title -Unique)
    "NABIZENO: $($list.Count)" | Add-Content $o -Encoding UTF8
    foreach ($u in $list) { "  [$($u.KB)] $($u.Title) ($($u.Size))" | Add-Content $o -Encoding UTF8 }
    $todo = @($list | Where-Object { $t = $_; -not ($Skip | Where-Object { $_ -and ($t.KB -eq $_ -or $t.Title -like "*$_*") }) })
    "INSTALUJI: $($todo.Count)" | Add-Content $o -Encoding UTF8
    if ($todo.Count) {
        $r = @(Get-WindowsUpdate -AcceptAll -Install -IgnoreReboot -NotTitle ($(if ($Skip.Count) { ($Skip | ForEach-Object { [regex]::Escape($_) }) -join '|' } else { 'ZZZ-nic-ZZZ' })) -ErrorAction SilentlyContinue)
        $r += @(Get-WindowsUpdate -UpdateType Driver -AcceptAll -Install -IgnoreReboot -ErrorAction SilentlyContinue)
        foreach ($x in $r) { "  VYSLEDEK [$($x.KB)] $($x.Result) $($x.Title)" | Add-Content $o -Encoding UTF8 }
    }
    "RESTART POTREBA: $(Get-WURebootStatus -Silent)" | Add-Content $o -Encoding UTF8
} catch { "CHYBA: $($_.Exception.Message)" | Add-Content $o -Encoding UTF8 }
"KONEC $(Get-Date -Format o)" | Add-Content $o -Encoding UTF8
