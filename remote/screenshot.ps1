# Jeden snimek plochy prihlaseneho uzivatele do C:\Diag\out\screenshot.png.
# SSH bezi v relaci 0 a plochu nevidi, proto snimek poridi jednorazova uloha Diag-Screenshot
# v relaci uzivatele (tento skript s -Shot). Uloha se hned odstrani; soubor si stahne "windiag screenshot".
param([switch]$Shot, [string]$Root = 'C:\Diag')
$f = "$Root\out\screenshot.png"
if ($Shot) {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    Add-Type -Namespace W -Name D -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();'
    [void][W.D]::SetProcessDPIAware()   # jinak je snimek pri zvetseni zobrazeni orezany
    $r = [Windows.Forms.Screen]::PrimaryScreen.Bounds; $b = New-Object Drawing.Bitmap $r.Width, $r.Height
    $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen($r.Location, [Drawing.Point]::Empty, $r.Size)
    $b.Save($f, [Drawing.Imaging.ImageFormat]::Png); exit 0
}
$ErrorActionPreference = 'Stop'; $n = 'Diag-Screenshot'
$u = (Get-CimInstance Win32_ComputerSystem).UserName
if (-not $u) { 'NOUSER: na plose neni nikdo prihlasen'; exit 1 }
Remove-Item $f -Force -ErrorAction SilentlyContinue
icacls "$Root\out" /grant "${u}:(OI)(CI)M" | Out-Null
$a = New-ScheduledTaskAction -Execute 'conhost.exe' -Argument "--headless powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File $Root\scripts\screenshot.ps1 -Shot -Root $Root"
$p = New-ScheduledTaskPrincipal -UserId $u -LogonType Interactive -RunLevel Limited
$null = Register-ScheduledTask $n -Action $a -Principal $p -Settings (New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries) -Force
try {
    Start-ScheduledTask $n; for ($i = 0; $i -lt 30 -and -not (Test-Path $f); $i++) { Start-Sleep 1 }; Start-Sleep 2
    if (Test-Path $f) { "OK $([int]((Get-Item $f).Length / 1KB)) kB, plocha uzivatele $u" } else { "CHYBA: snimek nevznikl (zamcena obrazovka?), vysledek ulohy $((Get-ScheduledTaskInfo $n).LastTaskResult)"; exit 1 }
} finally { Unregister-ScheduledTask $n -Confirm:$false }
