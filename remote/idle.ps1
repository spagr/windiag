# Vypise, kolik sekund uplynulo od posledniho vstupu uzivatele (klavesnice,
# mys, touchpad). Musi bezet na plose (diag-job.ps1 -Interactive).
# Hodi se k rozliseni "nekdo u pocitace sedi" vs. "bezi bez obsluhy".
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class IdleT { [StructLayout(LayoutKind.Sequential)] struct LII { public uint cb; public uint t; }
  [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref LII p);
  public static uint Sec() { LII l = new LII(); l.cb = 8; GetLastInputInfo(ref l); return ((uint)Environment.TickCount - l.t) / 1000; } }
'@
"idle_s=$([IdleT]::Sec()) $(Get-Date -Format HH:mm:ss)"
