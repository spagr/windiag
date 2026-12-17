# Zjisti, zda je plocha prihlaseneho uzivatele zamcena. Musi bezet v jeho relaci
# (uloha -Interactive). Zamceno = vstupni plocha neni "Default" (nebo ji nelze otevrit).
# Vystup: <Root>\out\lock_state.txt
param([string]$Root = 'C:\Diag')
Add-Type @'
using System; using System.Runtime.InteropServices; using System.Text;
public class DeskProbe {
  [DllImport("user32.dll", SetLastError=true)] static extern IntPtr OpenInputDesktop(uint f, bool i, uint a);
  [DllImport("user32.dll", SetLastError=true)] static extern bool GetUserObjectInformation(IntPtr h, int n, StringBuilder b, int l, out int needed);
  [DllImport("user32.dll")] static extern bool CloseDesktop(IntPtr h);
  public static string Name() {
    IntPtr h = OpenInputDesktop(0, false, 0x0001);
    if (h == IntPtr.Zero) return "NELZE-OTEVRIT err=" + Marshal.GetLastWin32Error();
    StringBuilder b = new StringBuilder(256); int n;
    GetUserObjectInformation(h, 2, b, 256, out n); CloseDesktop(h); return b.ToString();
  }
}
'@
$n = [DeskProbe]::Name()
"$(Get-Date -Format HH:mm:ss) plocha=$n zamceno=$($n -ne 'Default') LogonUI=$(@(Get-Process LogonUI -ErrorAction SilentlyContinue).Count) uzivatel=$env:USERNAME" | Out-File "$Root\out\lock_state.txt" -Encoding utf8
