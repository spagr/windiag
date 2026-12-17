# Bezi v relaci prihlaseneho uzivatele (spousti ho notify.ps1 pres ulohu).
# Precte C:\Diag\out\notify.txt (1. radek = nadpis, zbytek = text, UTF-8)
# a zobrazi systemovou bublinu (toast), ktera sama zmizi.
param([int]$Seconds = 10)
try {
    $lines = @(Get-Content C:\Diag\out\notify.txt -Encoding UTF8)
    $title = $lines[0]; $body = ($lines | Select-Object -Skip 1) -join "`n"
    [void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
    [void][Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]
    $dur = if ($Seconds -gt 10) { 'long' } else { 'short' }   # short ~7 s, long ~25 s
    $esc = { param($s) [System.Security.SecurityElement]::Escape($s) }
    $xml = New-Object Windows.Data.Xml.Dom.XmlDocument
    $xml.LoadXml("<toast duration='$dur'><visual><binding template='ToastGeneric'><text>$(& $esc $title)</text><text>$(& $esc $body)</text></binding></visual></toast>")
    $toast = New-Object Windows.UI.Notifications.ToastNotification $xml
    $toast.ExpirationTime = [DateTimeOffset]::Now.AddMinutes(10)   # pak zmizi i z centra oznameni
    $appId = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'
    [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($appId).Show($toast)
    "OK $(Get-Date -Format o) $title" | Out-File C:\Diag\out\notify.log -Append -Encoding utf8
    Start-Sleep 2
} catch { "CHYBA $(Get-Date -Format o) $($_.Exception.Message)" | Out-File C:\Diag\out\notify.log -Append -Encoding utf8 }
