# Zjisti stav displeje a vika (musi bezet na plose: diag-job.ps1 -Interactive).
# Windows posle aktualni stav hned po registraci k odberu zmen napajeni.
# Vystup: lid=open|closed|? display=on|off|dimmed|? session_locked=...
Add-Type -ReferencedAssemblies System.Windows.Forms @'
using System; using System.Runtime.InteropServices; using System.Windows.Forms;
public class PwrWin : Form {
  [DllImport("user32.dll")] static extern IntPtr RegisterPowerSettingNotification(IntPtr h, ref Guid g, int f);
  [StructLayout(LayoutKind.Sequential, Pack = 4)] struct PBS { public Guid g; public int len; public byte data; }
  static Guid LID = new Guid("BA3E0F4D-B817-4094-A2D1-D56379E6A0F3"), DISP = new Guid("6FE69556-704A-47A0-8F24-C28D936FDA47");
  public string Lid = "?", Disp = "?";
  protected override void OnHandleCreated(EventArgs e) { base.OnHandleCreated(e); RegisterPowerSettingNotification(Handle, ref LID, 0); RegisterPowerSettingNotification(Handle, ref DISP, 0); }
  protected override void WndProc(ref Message m) {
    if (m.Msg == 0x218 && (int)m.WParam == 0x8013) { PBS p = (PBS)Marshal.PtrToStructure(m.LParam, typeof(PBS));
      if (p.g == LID) Lid = p.data == 0 ? "closed" : "open";
      if (p.g == DISP) Disp = p.data == 0 ? "off" : (p.data == 1 ? "on" : "dimmed"); }
    base.WndProc(ref m); }
}
'@
$w = New-Object PwrWin; $w.ShowInTaskbar = $false; $w.Opacity = 0; $w.Show()
$t = [Diagnostics.Stopwatch]::StartNew(); while ($t.ElapsedMilliseconds -lt 1500) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 50 }
"lid=$($w.Lid) display=$($w.Disp) locked=$([bool](Get-Process LogonUI -ErrorAction SilentlyContinue)) $(Get-Date -Format HH:mm:ss)"
$w.Close()
