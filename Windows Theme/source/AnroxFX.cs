// ANROX OS for Windows: the parts a Windows theme can't do. Boot screen, monitor glass, background hum.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;
using Timer = System.Windows.Forms.Timer;

static class Native
{
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
    [StructLayout(LayoutKind.Sequential)] public struct PT { public int X, Y; public PT(int x, int y) { X = x; Y = y; } }
    [StructLayout(LayoutKind.Sequential, Pack = 1)] public struct BLEND { public byte Op, Flags, Alpha, Format; }
    [StructLayout(LayoutKind.Sequential)] public class MEM { public int Length = 64, Load; public ulong Total, Free, A, B, C, D, E; }
    [StructLayout(LayoutKind.Sequential, Pack = 2)] public struct WAVEFORMAT { public short Tag, Channels; public int Rate, Bytes; public short Align, Bits, Extra; }
    [StructLayout(LayoutKind.Sequential)] public struct WAVEHDR { public IntPtr Data; public int Length, Recorded; public IntPtr User; public int Flags, Loops; public IntPtr Next, Reserved; }
    [DllImport("user32.dll", SetLastError = true)] public static extern bool UpdateLayeredWindow(IntPtr h, IntPtr dst, ref PT pos, ref PT size, IntPtr src, ref PT from, int key, ref BLEND b, int flags);
    [DllImport("user32.dll")] public static extern IntPtr GetDC(IntPtr h);
    [DllImport("user32.dll")] public static extern int ReleaseDC(IntPtr h, IntPtr dc);
    [DllImport("gdi32.dll")] public static extern IntPtr CreateCompatibleDC(IntPtr dc);
    [DllImport("gdi32.dll")] public static extern bool DeleteDC(IntPtr dc);
    [DllImport("gdi32.dll")] public static extern IntPtr SelectObject(IntPtr dc, IntPtr o);
    [DllImport("gdi32.dll")] public static extern bool DeleteObject(IntPtr o);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int w, int hh, int flags);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
    [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr h, int id, int mod, int key);
    [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr h, int id);
    [DllImport("user32.dll", SetLastError = true)] public static extern IntPtr OpenInputDesktop(int flags, bool inherit, int access);
    [DllImport("user32.dll")] public static extern bool CloseDesktop(IntPtr h);
    [DllImport("wtsapi32.dll", EntryPoint = "WTSQuerySessionInformationW")] public static extern bool WTSQuerySessionInformation(IntPtr server, int session, int what, out IntPtr data, out int size);
    [DllImport("wtsapi32.dll")] public static extern void WTSFreeMemory(IntPtr p);
    [DllImport("kernel32.dll")] public static extern bool GlobalMemoryStatusEx([In, Out] MEM m);
    [DllImport("winmm.dll")] public static extern int waveOutOpen(out IntPtr h, int dev, ref WAVEFORMAT f, IntPtr cb, IntPtr inst, int flags);
    [DllImport("winmm.dll")] public static extern int waveOutPrepareHeader(IntPtr h, IntPtr hdr, int size);
    [DllImport("winmm.dll")] public static extern int waveOutUnprepareHeader(IntPtr h, IntPtr hdr, int size);
    [DllImport("winmm.dll")] public static extern int waveOutWrite(IntPtr h, IntPtr hdr, int size);
    [DllImport("winmm.dll")] public static extern int waveOutReset(IntPtr h);
    [DllImport("winmm.dll")] public static extern int waveOutClose(IntPtr h);
}

static class Session
{
    // Windows may start this program behind the lock screen or the "Welcome" picture: nobody sees the desktop yet
    public static bool Visible()
    {
        IntPtr p; int n;
        if (Native.WTSQuerySessionInformation(IntPtr.Zero, -1, 25, out p, out n))       // WTSSessionInfoEx: state 0 = active, flags 0 = locked
        {
            bool away = n >= 20 && (Marshal.ReadInt32(p, 12) != 0 || Marshal.ReadInt32(p, 16) == 0);
            Native.WTSFreeMemory(p); if (away) return false;
        }
        IntPtr d = Native.OpenInputDesktop(0, false, 1);        // the sign-in desktop refuses ordinary programs
        if (d == IntPtr.Zero) return false;
        Native.CloseDesktop(d); return true;
    }
}

static class Cfg
{
    const string Key = @"Software\ANROX OS", Run = @"Software\Microsoft\Windows\CurrentVersion\Run";
    static int Get(string n, int d) { using (var k = Registry.CurrentUser.CreateSubKey(Key)) { object v = k.GetValue(n); return v is int ? (int)v : d; } }
    static void Set(string n, int v) { using (var k = Registry.CurrentUser.CreateSubKey(Key)) k.SetValue(n, v, RegistryValueKind.DWord); }
    public static int Crt { get { return Get("Crt", 1); } set { Set("Crt", value); } }
    public static int Hum { get { return Get("Hum", 12); } set { Set("Hum", value); } }
    // what happens while a game, film or presentation fills the screen
    public static bool HideFull { get { return Get("HideFull", 1) != 0; } set { Set("HideFull", value ? 1 : 0); } }
    public static bool MuteFull { get { return Get("MuteFull", 1) != 0; } set { Set("MuteFull", value ? 1 : 0); } }
    public static int Boot { get { return Get("Boot", 1); } set { Set("Boot", value); } }
    // Hum and sounds play only while the ANROX OS sound scheme is the one chosen in Windows
    public static bool Muted { get { return !OurSounds(@"AppEvents\Schemes\Apps\.Default"); } }
    static bool OurSounds(string events)
    {
        foreach (string n in new[] { "SystemHand", ".Default", "SystemNotification" })
            using (var k = Registry.CurrentUser.OpenSubKey(events + "\\" + n + "\\.Current"))
                if (k != null && (k.GetValue("") as string ?? "").IndexOf(@"\ANROX OS\sounds\", StringComparison.OrdinalIgnoreCase) >= 0) return true;
        return false;
    }
    public static bool Autostart
    {
        get { using (var k = Registry.CurrentUser.CreateSubKey(Run)) return k.GetValue("ANROX OS") != null; }
        set { using (var k = Registry.CurrentUser.CreateSubKey(Run)) if (value) k.SetValue("ANROX OS", "\"" + Application.ExecutablePath + "\" --login"); else k.DeleteValue("ANROX OS", false); }
    }
}

// One sound on one output; looping is gapless because the driver repeats the buffer itself.
sealed class Wave : IDisposable
{
    IntPtr dev, hdr, data;
    static readonly int Size = Marshal.SizeOf(typeof(Native.WAVEHDR));
    static readonly List<Wave> live = new List<Wave>();

    public Wave(string name, double gain, bool loop)
    {
        byte[] f;
        try { f = File.ReadAllBytes(Path.Combine(Program.Dir, "sounds", name + ".wav")); } catch (IOException) { return; }
        int at = 12, len = 0; var fmt = new Native.WAVEFORMAT();
        while (at + 8 <= f.Length)
        {
            string id = Encoding.ASCII.GetString(f, at, 4); len = Math.Min(BitConverter.ToInt32(f, at + 4), f.Length - at - 8); at += 8;
            if (id == "fmt ") { fmt.Tag = 1; fmt.Channels = BitConverter.ToInt16(f, at + 2); fmt.Rate = BitConverter.ToInt32(f, at + 4); fmt.Bits = 16; }
            if (id == "data") break;
            at += len + (len & 1);
        }
        fmt.Align = (short)(fmt.Channels * 2); fmt.Bytes = fmt.Rate * fmt.Align; len &= ~1;
        for (int i = at; i + 1 < at + len; i += 2)
        {
            int v = Math.Max(-32768, Math.Min(32767, (int)(BitConverter.ToInt16(f, i) * gain)));
            f[i] = (byte)v; f[i + 1] = (byte)(v >> 8);
        }
        if (len == 0 || Native.waveOutOpen(out dev, -1, ref fmt, IntPtr.Zero, IntPtr.Zero, 0) != 0) { dev = IntPtr.Zero; return; }
        data = Marshal.AllocHGlobal(len); Marshal.Copy(f, at, data, len);
        hdr = Marshal.AllocHGlobal(Size);
        Marshal.StructureToPtr(new Native.WAVEHDR { Data = data, Length = len }, hdr, false);
        Native.waveOutPrepareHeader(dev, hdr, Size);
        if (loop)
        {
            var h = (Native.WAVEHDR)Marshal.PtrToStructure(hdr, typeof(Native.WAVEHDR));
            h.Flags |= 4 | 8; h.Loops = int.MaxValue; Marshal.StructureToPtr(h, hdr, false);
        }
        Native.waveOutWrite(dev, hdr, Size);
    }

    bool Done { get { return dev == IntPtr.Zero || (((Native.WAVEHDR)Marshal.PtrToStructure(hdr, typeof(Native.WAVEHDR))).Flags & 1) != 0; } }

    public void Dispose()
    {
        if (dev == IntPtr.Zero) return;
        Native.waveOutReset(dev); Native.waveOutUnprepareHeader(dev, hdr, Size); Native.waveOutClose(dev);
        Marshal.FreeHGlobal(hdr); Marshal.FreeHGlobal(data); dev = IntPtr.Zero;
    }

    public static void Play(string name, double gain)
    {
        if (Cfg.Muted) return;
        live.RemoveAll(w => { if (!w.Done) return false; w.Dispose(); return true; });
        live.Add(new Wave(name, gain, false));
    }
}

// A picture floating above everything that the mouse passes through.
class Glass : Form
{
    public Glass() { FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; StartPosition = FormStartPosition.Manual; Text = "ANROX glass"; }
    protected override bool ShowWithoutActivation { get { return true; } }
    protected override CreateParams CreateParams
    {
        get { var p = base.CreateParams; p.ExStyle |= 0x80000 | 0x20 | 0x80 | 0x8000000 | 0x8; return p; }
    }

    public void Put(Bitmap b, int x, int y)
    {
        IntPtr screen = Native.GetDC(IntPtr.Zero), mem = Native.CreateCompatibleDC(screen), bmp = b.GetHbitmap(Color.FromArgb(0)), old = Native.SelectObject(mem, bmp);
        var pos = new Native.PT(x, y); var size = new Native.PT(b.Width, b.Height); var from = new Native.PT(0, 0);
        var blend = new Native.BLEND { Alpha = 255, Format = 1 };
        Native.UpdateLayeredWindow(Handle, screen, ref pos, ref size, mem, ref from, 0, ref blend, 2);
        Native.SelectObject(mem, old); Native.DeleteObject(bmp); Native.DeleteDC(mem); Native.ReleaseDC(IntPtr.Zero, screen);
    }

    public void MoveTo(int x, int y) { Native.SetWindowPos(Handle, new IntPtr(-1), x, y, 0, 0, 0x11); }

    public static Bitmap Still(int w, int h)
    {
        var b = new Bitmap(w, h, PixelFormat.Format32bppPArgb);
        var d = b.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, b.PixelFormat);
        var row = new int[w]; var rnd = new Random(7); int step = Math.Max(1, h / 1080) * 3;
        var dx2 = new double[w];
        for (int x = 0; x < w; x++) { double dx = (x - w / 2.0) / (w / 2.0); dx2[x] = dx * dx; }
        for (int y = 0; y < h; y++)
        {
            double dy = (y - h / 2.0) / (h / 2.0); double line = y % step >= step - step / 3 ? 52 / 255.0 : 0;
            for (int x = 0; x < w; x++)
            {
                double k = (Math.Sqrt((dx2[x] + dy * dy) / 2) - 0.62) / 0.38;
                double v = k <= 0 ? 0 : (Math.Min(1, k) * 107 + rnd.NextDouble()) / 255;
                row[x] = (int)(255 * (1 - (1 - v) * (1 - line))) << 24;
            }
            Marshal.Copy(row, 0, new IntPtr(d.Scan0.ToInt64() + (long)y * d.Stride), w);
        }
        b.UnlockBits(d);
        return b;
    }

    public static Bitmap Band(int w)
    {
        var b = new Bitmap(w, 120, PixelFormat.Format32bppPArgb);
        using (var g = Graphics.FromImage(b))
            for (int y = 0; y < 120; y++)
                using (var br = new SolidBrush(Color.FromArgb((int)(22 * (1 - Math.Abs(y - 60) / 60.0)), 240, 90, 90))) g.FillRectangle(br, 0, y, w, 1);
        return b;
    }

    public static Bitmap Noise(int w)
    {
        var b = new Bitmap(w, 46, PixelFormat.Format32bppPArgb); var r = new Random();
        using (var g = Graphics.FromImage(b))
        {
            g.Clear(Color.FromArgb(36, 255, 70, 70));
            for (int i = 0; i < w / 4; i++)
                using (var br = new SolidBrush(Color.FromArgb(r.Next(20, 110), 240, 90, 90))) g.FillRectangle(br, r.Next(w), 8 + r.Next(6) * 2, r.Next(2, 14), 2);
            using (var br = new SolidBrush(Color.FromArgb(112, 240, 90, 90))) g.FillRectangle(br, 0, 30, w, 2);
        }
        return b;
    }
}

class Boot : Form
{
    static readonly string[] Checks = { "Проверка каналов связи", "Шифрование", "Целостность ядра Citadel-Sys", "Сжатие метаданных", "Журнал событий",
        "Реестр сотрудников", "Архив документов", "Протокол допуска", "Периметр безопасности" };
    readonly List<string> lines = new List<string>(); readonly bool main; readonly string[] banner;
    readonly Timer timer = new Timer(); public int Lit; int phase;
    public event Action Finished;

    public Boot(Rectangle area, bool main)
    {
        this.main = main; FormBorderStyle = FormBorderStyle.None; StartPosition = FormStartPosition.Manual; Bounds = area; TopMost = true;
        ShowInTaskbar = false; BackColor = Color.Black; DoubleBuffered = true; KeyPreview = true; Text = "ANROX OS";
        var m = new Native.MEM(); Native.GlobalMemoryStatusEx(m);
        lines.AddRange(new[] { "!Anrox OS // ЗАКРЫТАЯ КОРПОРАТИВНАЯ СЕТЬ", "версия: Anrox Citadel-Sys", "METADATA COMPRESSOR", "+Память: " + m.Total / 1048576 + " МБ" });
        foreach (string c in Checks) lines.Add("+" + c);
        lines.Add(""); lines.Add("!ДОСТУП К СЕТИ ОТКРЫТ");
        string path = Path.Combine(Program.Dir, "banner.txt"); banner = File.Exists(path) ? File.ReadAllLines(path) : new string[0];
        KeyDown += (s, e) => Finish(); MouseDown += (s, e) => Finish();
        timer.Interval = 700; timer.Tick += Tick;
    }

    protected override void OnShown(EventArgs e)
    {
        base.OnShown(e);
        if (!main) return;
        Cursor.Hide(); Activate(); Wave.Play("post", 0.6); timer.Start();
    }

    public void Finish() { if (main && phase == 0) { Lit = lines.Count; phase = 1; timer.Interval = 15; timer.Start(); Invalidate(); } }

    void Tick(object s, EventArgs e)
    {
        if (phase == 0)
        {
            if (Lit == 0) Wave.Play("start", 0.8);
            if (Lit >= lines.Count) { Finish(); return; }
            Lit++; Wave.Play("tick", 0.6); timer.Interval = Lit == lines.Count ? 650 : 170; Invalidate(); return;
        }
        // an old tube switching off: the picture collapses into a line, the line into a point
        int w = Width, h = Height; double k = phase++ / 11.0;
        if (k < 1) h = Math.Max(4, (int)(h * (1 - k * k))); else { h = 4; w = (int)(w * (2 - k)); }
        if (w <= 0 || k >= 2) { timer.Stop(); Cursor.Show(); if (Finished != null) Finished(); return; }
        Region = new Region(new Rectangle((Width - w) / 2, (Height - h) / 2, w, h));
        if (k >= 1) BackColor = Color.FromArgb(255, 170, 170);
    }

    protected override void OnPaint(PaintEventArgs e) { if (main) Draw(e.Graphics, ClientSize); }

    public void Draw(Graphics g, Size size)
    {
        if (phase > 11) return;
        float px = Math.Max(10, size.Height / 60f);
        using (var font = new Font("Consolas", px, FontStyle.Regular, GraphicsUnit.Pixel))
        {
            var fmt = StringFormat.GenericTypographic; fmt = new StringFormat(fmt); fmt.FormatFlags |= StringFormatFlags.MeasureTrailingSpaces;
            float cell = g.MeasureString("0000000000", font, 9999, fmt).Width / 10, lh = px * 1.35f;
            int cols = 0; foreach (string l in banner) cols = Math.Max(cols, l.Length);
            float x = (size.Width - cols * cell) / 2, y = (size.Height - (banner.Length * px * 1.17f + lh * (lines.Count + 1))) / 2;
            Action<string, float, Color> put = (t, tx, c) => { using (var b = new SolidBrush(c)) g.DrawString(t, font, b, tx, y, fmt); };
            foreach (string l in banner) { put(l, x, Color.FromArgb(210, 30, 30)); y += px * 1.17f; }
            y += lh;
            for (int i = 0; i < Math.Min(Lit, lines.Count); i++, y += lh)
            {
                string l = lines[i]; bool ok = l.StartsWith("+"), title = l.StartsWith("!");
                if (ok || title) l = l.Substring(1);
                put(ok ? (l + " ").PadRight(38, '.') : l, x, title ? Color.FromArgb(255, 241, 241) : Color.FromArgb(240, 90, 90));
                if (ok) put(" OK", x + 38 * cell, Color.FromArgb(93, 255, 149));
            }
        }
        int step = Math.Max(1, size.Height / 1080) * 3;
        using (var b = new SolidBrush(Color.FromArgb(52, 0, 0, 0))) for (int y2 = step - step / 3; y2 < size.Height; y2 += step) g.FillRectangle(b, 0, y2, size.Width, step / 3);
    }
}

class Colors : ProfessionalColorTable
{
    static readonly Color Bg = Color.FromArgb(5, 0, 0), Red = Color.FromArgb(158, 0, 0), Line = Color.FromArgb(98, 5, 5);
    public override Color ToolStripDropDownBackground { get { return Bg; } }
    public override Color ImageMarginGradientBegin { get { return Bg; } }
    public override Color ImageMarginGradientMiddle { get { return Bg; } }
    public override Color ImageMarginGradientEnd { get { return Bg; } }
    public override Color MenuBorder { get { return Red; } }
    public override Color MenuItemBorder { get { return Red; } }
    public override Color MenuItemSelected { get { return Red; } }
    public override Color SeparatorDark { get { return Line; } }
    public override Color SeparatorLight { get { return Bg; } }
    public override Color CheckBackground { get { return Line; } }
    public override Color CheckSelectedBackground { get { return Line; } }
    public override Color ButtonSelectedBorder { get { return Red; } }
}

class Hub : Form
{
    readonly NotifyIcon tray = new NotifyIcon(); readonly List<Glass> still = new List<Glass>(); readonly List<Boot> boots = new List<Boot>();
    readonly Timer watch = new Timer { Interval = 1000 }, roll = new Timer { Interval = 40 };
    readonly Random rnd = new Random(); Wave hum; int humNow = -1, seconds, nextGlitch = 9; bool covered, booting; Glass band, glitch; int bandY; Rectangle bandArea;

    public Hub(bool login)
    {
        Text = "ANROX OS"; ShowInTaskbar = false; FormBorderStyle = FormBorderStyle.None; CreateHandle();
        Native.RegisterHotKey(Handle, 1, 0x4000 | 1 | 2, 0x7B);         // Ctrl+Alt+F12
        tray.Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); tray.Text = "ANROX OS"; tray.Visible = true;
        tray.ContextMenuStrip = new ContextMenuStrip { Renderer = new ToolStripProfessionalRenderer(new Colors { UseSystemColors = false }) { RoundedEdges = false }, Font = new Font("Consolas", 10) };
        tray.ContextMenuStrip.Opening += (s, e) => { Fill(); e.Cancel = false; }; Fill();
        SystemEvents.DisplaySettingsChanged += (s, e) => BeginInvoke(new Action(Rebuild));
        watch.Tick += Watch; watch.Start(); roll.Tick += Roll;
        if (login && Cfg.Boot != 0) BootWhenSeen(); else Rebuild();
    }

    protected override void SetVisibleCore(bool v) { base.SetVisibleCore(false); }

    protected override void WndProc(ref Message m)
    {
        if (m.Msg == 0x312) { SetCrt((Cfg.Crt + 1) % 3); Wave.Play("key", 0.8); }
        base.WndProc(ref m);
    }

    void SetCrt(int v) { Cfg.Crt = v; Rebuild(); }

    ToolStripMenuItem Item(string text, bool on, Action act)
    {
        var i = new ToolStripMenuItem(text) { Checked = on, ForeColor = Color.FromArgb(255, 107, 107) };
        i.Click += (s, e) => act(); return i;
    }

    void Fill()
    {
        var m = tray.ContextMenuStrip.Items; m.Clear(); int crt = Cfg.Crt, h = Cfg.Hum;
        m.Add(Item("Экран: без эффекта", crt == 0, () => SetCrt(0)));
        m.Add(Item("Экран: строки", crt == 1, () => SetCrt(1)));
        m.Add(Item("Экран: строки и помехи", crt == 2, () => SetCrt(2)));
        m.Add(new ToolStripSeparator());
        if (Cfg.Muted) m.Add(new ToolStripMenuItem("Звук молчит: в Windows выбраны не звуки ANROX OS") { Enabled = false });
        m.Add(Item("Гул: выключен", h == 0, () => Cfg.Hum = 0));
        m.Add(Item("Гул: тихий", h == 12, () => Cfg.Hum = 12));
        m.Add(Item("Гул: громкий", h == 35, () => Cfg.Hum = 35));
        m.Add(new ToolStripSeparator());
        m.Add(Item("Скрывать эффекты в полноэкранных программах", Cfg.HideFull, () => { Cfg.HideFull = !Cfg.HideFull; Rebuild(); }));
        m.Add(Item("Выключать звук в полноэкранных программах", Cfg.MuteFull, () => { Cfg.MuteFull = !Cfg.MuteFull; Hum(); }));
        m.Add(new ToolStripSeparator());
        m.Add(Item("Терминал", false, Terminal));
        m.Add(Item("Показать экран загрузки", false, ShowBoot));
        m.Add(Item("Экран загрузки при входе", Cfg.Boot != 0, () => Cfg.Boot = Cfg.Boot == 0 ? 1 : 0));
        m.Add(Item("Запускать вместе с Windows", Cfg.Autostart, () => Cfg.Autostart = !Cfg.Autostart));
        m.Add(Item("Темы Windows...", false, () => Process.Start("ms-settings:themes")));
        m.Add(new ToolStripSeparator());
        m.Add(Item("Выход", false, Quit));
    }

    void Terminal() { Process.Start(new ProcessStartInfo(Path.Combine(Program.Dir, "terminal.cmd")) { UseShellExecute = true, WindowStyle = ProcessWindowStyle.Hidden }); }

    void Quit() { tray.Visible = false; if (hum != null) hum.Dispose(); Native.UnregisterHotKey(Handle, 1); Application.Exit(); }

    void Drop(ref Glass g) { if (g != null) { g.Close(); g = null; } }

    void Rebuild()
    {
        foreach (var g in still) g.Close();
        still.Clear(); roll.Stop(); Drop(ref band); Drop(ref glitch); seconds = 0; Hum();
        if (!ShowGlass(Cfg.Crt, covered, booting, Cfg.HideFull)) return;
        foreach (var s in Screen.AllScreens)
        {
            var g = new Glass(); g.Show();
            using (var b = Glass.Still(s.Bounds.Width, s.Bounds.Height)) g.Put(b, s.Bounds.X, s.Bounds.Y);
            still.Add(g);
        }
        GC.Collect();
    }

    void Hum()
    {
        int want = HumLevel(Cfg.Hum, covered, booting || Cfg.Muted, Cfg.MuteFull);
        if (want == humNow) return;
        humNow = want; if (hum != null) hum.Dispose();
        hum = want > 0 ? new Wave("loop", want / 100.0, true) : null; GC.Collect();
    }

    static bool ShowGlass(int crt, bool full, bool booting, bool hideFull) { return crt != 0 && !booting && !(full && hideFull); }
    static int HumLevel(int hum, bool full, bool silent, bool muteFull) { return silent || (full && muteFull) ? 0 : hum; }

    // a game, film or presentation covers the whole screen
    bool Fullscreen()
    {
        IntPtr h = Native.GetForegroundWindow(); int pid; Native.RECT r;
        if (h == IntPtr.Zero || !Native.GetWindowRect(h, out r)) return false;
        Native.GetWindowThreadProcessId(h, out pid); if (pid == Process.GetCurrentProcess().Id) return false;
        var name = new StringBuilder(64); Native.GetClassName(h, name, 64); string c = name.ToString();
        if (c == "Progman" || c == "WorkerW" || c == "Shell_TrayWnd" || c == "Windows.UI.Core.CoreWindow" || c == "XamlExplorerHostIslandWindow" || c == "MultitaskingViewFrame") return false;
        return Screen.FromHandle(h).Bounds == Rectangle.FromLTRB(r.L, r.T, r.R, r.B);
    }

    void Watch(object s, EventArgs e)
    {
        bool now = !booting && Fullscreen();
        if (now != covered) { covered = now; if (Cfg.HideFull) Rebuild(); }
        Hum();
        if (still.Count == 0 || Cfg.Crt < 2) return;
        Drop(ref glitch); seconds++;
        if (seconds % 16 == 0 && band == null)
        {
            bandArea = Screen.PrimaryScreen.Bounds; bandY = -120; band = new Glass(); band.Show();
            using (var b = Glass.Band(bandArea.Width)) band.Put(b, bandArea.X, bandArea.Y - 120);
            roll.Start();
        }
        if (seconds >= nextGlitch)
        {
            nextGlitch = seconds + rnd.Next(7, 21); var a = Screen.PrimaryScreen.Bounds; glitch = new Glass(); glitch.Show();
            using (var b = Glass.Noise(a.Width)) glitch.Put(b, a.X, a.Y + rnd.Next(a.Height - 60));
            var off = new Timer { Interval = 170 }; off.Tick += (x, y) => { off.Dispose(); Drop(ref glitch); }; off.Start();
        }
    }

    void Roll(object s, EventArgs e)
    {
        if (band == null) { roll.Stop(); return; }
        bandY += 14; if (bandY > bandArea.Height) { roll.Stop(); Drop(ref band); } else band.MoveTo(bandArea.X, bandArea.Y + bandY);
    }

    void BootWhenSeen()
    {
        booting = true; Rebuild(); int seen = 0; var wait = new Timer { Interval = 300 };
        wait.Tick += (s, e) => { seen = Session.Visible() ? seen + 1 : 0; if (seen < 3) return; wait.Dispose(); booting = false; ShowBoot(); };
        wait.Start();
    }

    void ShowBoot()
    {
        if (booting) return;
        booting = true; Rebuild(); Boot first = null;
        foreach (var s in Screen.AllScreens) { var b = new Boot(s.Bounds, s.Primary); boots.Add(b); if (s.Primary) first = b; }
        first.Finished += () => { foreach (var b in boots) b.Close(); boots.Clear(); booting = false; Rebuild(); };
        foreach (var b in boots) if (b != first) { b.MouseDown += (s, e) => first.Finish(); b.KeyDown += (s, e) => first.Finish(); b.Show(); }
        first.Show();
    }
}

static class Program
{
    public static readonly string Dir = AppDomain.CurrentDomain.BaseDirectory;

    [STAThread]
    static void Main(string[] args)
    {
        if (args.Length == 2 && args[0] == "--render") { Render(args[1]); return; }
        bool first;
        using (new Mutex(true, @"Local\AnroxFX", out first))
        {
            if (!first) return;
            Application.EnableVisualStyles();
            var hub = new Hub(Array.IndexOf(args, "--login") >= 0);
            Application.Run(); GC.KeepAlive(hub);
        }
    }

    // draws the pictures into files without showing anything: used for checking a build
    static void Render(string dir)
    {
        using (var b = new Bitmap(1920, 1080))
        using (var g = Graphics.FromImage(b))
        using (var boot = new Boot(new Rectangle(0, 0, 1920, 1080), true))
        {
            g.Clear(Color.Black); boot.Lit = 99; boot.Draw(g, b.Size); b.Save(Path.Combine(dir, "boot.png"));
            using (var wall = Image.FromFile(Path.Combine(Dir, "wallpaper.png")))
            using (var glass = Glass.Still(1920, 1080)) { g.InterpolationMode = InterpolationMode.HighQualityBicubic; g.DrawImage(wall, 0, 0, 1920, 1080); g.DrawImage(glass, 0, 0, 1920, 1080); }
            using (var n = Glass.Noise(1920)) g.DrawImage(n, 0, 300, 1920, 46);
            b.Save(Path.Combine(dir, "desk.png"));
        }
    }
}
