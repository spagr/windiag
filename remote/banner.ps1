# Lista na plose: rika prihlasenemu uzivateli, co se s pocitacem prave deje, a meri odezvu plochy.
# Stav cte ze souboru <Dir>\stav.txt (1. radek text, 2. radek konec platnosti yyyy-MM-dd HH:mm): platny text = cervena,
# prazdny soubor = zelena "volno", prosla platnost = oranzova. Odezvu plochy, hlavniho panelu a okna v popredi zapisuje
# kazdou sekundu do <Dir>\odezva.csv. Nezapisuje nazvy oken, jen jmena programu. Spousti ji uloha Diag-Banner (banner-install.ps1).
param([string]$Dir = 'C:\Diag\banner')
$dir = $Dir
$m = New-Object Threading.Mutex($false, 'Local\windiag-banner'); if (-not $m.WaitOne(0)) { return }
Add-Type -WarningAction SilentlyContinue -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System; using System.IO; using System.Text; using System.Drawing; using System.Threading; using System.Diagnostics; using System.Windows.Forms; using System.Runtime.InteropServices; using System.Globalization;
public class Prouzek : Form {
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr FindWindow(string c, string t);
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll", SetLastError=true)] static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, IntPtr l, uint f, uint ms, out IntPtr r);
  string dir; Label l = new Label();
  protected override bool ShowWithoutActivation { get { return true; } }
  protected override CreateParams CreateParams { get { CreateParams c = base.CreateParams; c.ExStyle |= 0x08000000 | 0x80 | 0x20 | 0x80000 | 0x8; return c; } }
  public Prouzek(string d) {
    dir = d; FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; TopMost = true; StartPosition = FormStartPosition.Manual; Opacity = 0.92;
    l.AutoSize = true; l.Font = new Font("Segoe UI", 12, FontStyle.Bold); l.ForeColor = Color.White; l.Padding = new Padding(14, 7, 14, 7); Controls.Add(l); AutoSize = true; AutoSizeMode = AutoSizeMode.GrowAndShrink;
    var t = new System.Windows.Forms.Timer(); t.Interval = 2000; t.Tick += delegate { Obnov(); }; t.Start(); Obnov();
    var th = new Thread(Mer); th.IsBackground = true; th.Start();
  }
  void Obnov() {
    string s = "Servis: nic neb\u011b\u017e\u00ed, notebook je voln\u00fd"; Color c = Color.FromArgb(22, 120, 60);
    try { string[] x = File.ReadAllLines(Path.Combine(dir, "stav.txt"), Encoding.UTF8);
      if (x.Length >= 2 && x[0].Trim() != "") { DateTime k = DateTime.ParseExact(x[1].Trim(), "yyyy-MM-dd HH:mm", CultureInfo.InvariantCulture);
        if (DateTime.Now <= k) { s = x[0]; c = Color.FromArgb(185, 28, 28); } else { s = "Servis: test u\u017e m\u011bl skon\u010dit, stav nezn\u00e1m"; c = Color.FromArgb(150, 90, 0); } } } catch { }
    if (l.Text != s || BackColor != c) { l.Text = s; BackColor = c; }
    Rectangle a = Screen.PrimaryScreen.WorkingArea; Location = new Point(a.Left + (a.Width - Width) / 2, a.Top + 6);
  }
  static double Ping(IntPtr h) { if (h == IntPtr.Zero) return -1; IntPtr r; var w = Stopwatch.StartNew(); IntPtr ok = SendMessageTimeout(h, 0, IntPtr.Zero, IntPtr.Zero, 0, 10000, out r); double ms = w.Elapsed.TotalMilliseconds; return (ok == IntPtr.Zero && ms > 9000) ? 10000 : ms; }
  void Mer() {
    string f = Path.Combine(dir, "odezva.csv"); var b = new StringBuilder(); DateTime z = DateTime.Now; int n = 0;
    while (true) { Thread.Sleep(1000); n++;
      double p = Ping(FindWindow("Progman", null)), t = Ping(FindWindow("Shell_TrayWnd", null)); IntPtr g = GetForegroundWindow(); double o = Ping(g); string jm = "";
      if (g != IntPtr.Zero) { uint id; GetWindowThreadProcessId(g, out id); try { using (var q = Process.GetProcessById((int)id)) jm = q.ProcessName; } catch { } }
      b.AppendFormat(CultureInfo.InvariantCulture, "{0:yyyy-MM-dd HH:mm:ss};{1:0.0};{2:0.0};{3:0.0};{4}\r\n", DateTime.Now, p, t, o, jm);
      if ((DateTime.Now - z).TotalSeconds > 30) { try { File.AppendAllText(f, b.ToString()); b.Clear(); } catch { } z = DateTime.Now; } } }
}
'@
[Windows.Forms.Application]::Run((New-Object Prouzek $dir))
