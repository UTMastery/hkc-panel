# =============================================================================
#  HKC-Panel.ps1  -  Bedienpanel fuer den HKC G27M7 Pro (DDC/CI), Tray-App
#
#  https://github.com/UTMastery/hkc-panel  -  MIT-Lizenz, kein offizielles HKC-Produkt
#
#  Installieren:   Install.cmd doppelklicken   (oder: HKC-Panel.ps1 -Install)
#  Entfernen:      Uninstall.cmd doppelklicken (oder: HKC-Panel.ps1 -Uninstall)
#  Der Ordner muss nach der Installation an seinem Ort bleiben.
#
#  Tastenkuerzel (global, sofort):
#    Ctrl+Alt+F9  dunkler      Ctrl+Alt+F10  heller
#    Ctrl+Alt+F11 Helligkeit 30 Ctrl+Alt+F12  Helligkeit 80
#    Ctrl+Alt+S   Bildschirm teilen: aktives + naechstes Fenster links/rechts fixieren;
#                 nochmals druecken = Teilung aufheben, Fenster zurueck an alte Position
#  Linksklick aufs Sonnen-Symbol im Tray = Panel, Rechtsklick = Menue
# =============================================================================
param([switch]$Install, [switch]$Uninstall)

$MonitorEdid = 'HKC2727'   # Short Monitor ID des G27M7 Pro
$Step        = 10          # Schrittweite fuer heller/dunkler
$ScriptPath  = $MyInvocation.MyCommand.Path
$StartupLnk  = Join-Path ([Environment]::GetFolderPath('Startup')) 'HKC Panel.lnk'
$StartMenuLnk = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\HKC Panel.lnk'

# ----------------------------------------------------------------- Sprache: Deutsch oder Englisch, nach Windows-Anzeigesprache
$Lang = if ((Get-UICulture).TwoLetterISOLanguageName -eq 'de') { 'de' } else { 'en' }
function T([string]$Key) { return $Texts[$Lang][$Key] }
$Texts = @{
    de = @{
        ShortcutDesc   = 'HKC G27M7 Pro Bedienpanel'
        InstShortcuts  = 'Startmenü-Eintrag und Autostart angelegt.'
        InstStarted    = 'HKC Panel gestartet – Sonnen-Symbol im Tray (evtl. unter ^).'
        Uninst1        = 'HKC Panel entfernt: Autostart, Startmenü-Eintrag und laufende Instanz.'
        Uninst2        = 'Den Ordner kannst du jetzt löschen.'
        Connected      = 'Verbunden: HKC G27M7 Pro'
        WriteFailed    = 'Schreiben fehlgeschlagen (VCP {0:X2})'
        Connecting     = 'Verbinde ...'
        NoResponse     = 'Monitor antwortet nicht'
        SecBrightness  = 'Helligkeit'
        Brightness     = 'Helligkeit'
        Contrast       = 'Kontrast'
        SecScene       = 'Szenario-Modus'
        ModeGame       = 'Spiel'
        SecColorTemp   = 'Farbtemperatur'
        CtStandard     = 'Standard'
        CtWarm         = 'Warm'
        CtCool         = 'Kalt'
        CtUser         = 'Benutzer'
        SecRgb         = 'RGB (schaltet auf Benutzer)'
        Red            = 'Rot'
        Green          = 'Grün'
        Blue           = 'Blau'
        SecInput       = 'Eingang'
        OsdBrightness  = 'Helligkeit   {0} %'
        SplitOff       = 'Teilung aufgehoben'
        SplitNeed2     = 'Mindestens 2 Fenster öffnen'
        SplitOn        = 'Geteilt  -  Ctrl+Alt+S hebt auf'
        MenuOpen       = 'Panel öffnen'
        MenuAuto       = 'Mit Windows starten'
        MenuExit       = 'Beenden'
        BalloonNoResp  = 'Monitor {0} antwortet nicht – DDC/CI prüfen.'
        BalloonHotkeys = 'Mindestens ein Tastenkürzel (Ctrl+Alt+F9–F12 / Ctrl+Alt+S) ist schon belegt.'
    }
    en = @{
        ShortcutDesc   = 'HKC G27M7 Pro control panel'
        InstShortcuts  = 'Start menu entry and autostart created.'
        InstStarted    = 'HKC Panel started – sun icon in the tray (maybe under ^).'
        Uninst1        = 'HKC Panel removed: autostart, Start menu entry and running instance.'
        Uninst2        = 'You can now delete the folder.'
        Connected      = 'Connected: HKC G27M7 Pro'
        WriteFailed    = 'Write failed (VCP {0:X2})'
        Connecting     = 'Connecting ...'
        NoResponse     = 'Monitor not responding'
        SecBrightness  = 'Brightness'
        Brightness     = 'Brightness'
        Contrast       = 'Contrast'
        SecScene       = 'Scene mode'
        ModeGame       = 'Game'
        SecColorTemp   = 'Colour temperature'
        CtStandard     = 'Standard'
        CtWarm         = 'Warm'
        CtCool         = 'Cool'
        CtUser         = 'User'
        SecRgb         = 'RGB (switches to User)'
        Red            = 'Red'
        Green          = 'Green'
        Blue           = 'Blue'
        SecInput       = 'Input'
        OsdBrightness  = 'Brightness   {0} %'
        SplitOff       = 'Split removed'
        SplitNeed2     = 'Open at least 2 windows'
        SplitOn        = 'Split  -  Ctrl+Alt+S to undo'
        MenuOpen       = 'Open panel'
        MenuAuto       = 'Start with Windows'
        MenuExit       = 'Exit'
        BalloonNoResp  = 'Monitor {0} is not responding – check DDC/CI.'
        BalloonHotkeys = 'At least one hotkey (Ctrl+Alt+F9–F12 / Ctrl+Alt+S) is already in use.'
    }
}

function New-PanelShortcut([string]$Path) {
    $ws  = New-Object -ComObject WScript.Shell
    $lnk = $ws.CreateShortcut($Path)
    $lnk.TargetPath  = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $lnk.Arguments   = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $ScriptPath + '"'
    $lnk.WindowStyle = 7
    $lnk.Description = (T 'ShortcutDesc')
    $lnk.Save()
}

# ----------------------------------------------------------------- Installation
if ($Install) {
    New-PanelShortcut $StartMenuLnk
    New-PanelShortcut $StartupLnk
    Write-Host (T 'InstShortcuts')
    Start-Process -FilePath (Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe') `
        -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $ScriptPath + '"') -WindowStyle Hidden
    Write-Host (T 'InstStarted')
    exit 0
}

# ----------------------------------------------------------------- Deinstallation
if ($Uninstall) {
    foreach ($l in @($StartupLnk, $StartMenuLnk)) {
        if (Test-Path $l) { Remove-Item -Path $l -Force }
    }
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
        Where-Object { $_.CommandLine -like '*HKC-Panel.ps1*' -and $_.ProcessId -ne $PID } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Write-Host (T 'Uninst1')
    Write-Host (T 'Uninst2')
    exit 0
}

# ----------------------------------------------------------------- Einzelinstanz
$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, 'Local\HKCPanelSingleton', [ref]$createdNew)
if (-not $createdNew) { exit 0 }

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ----------------------------------------------------------------- Native Teil
$cs = @'
using System;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;

public static class HkcDdc
{
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct MONITORINFOEX
    {
        public int cbSize;
        public RECT rcMonitor;
        public RECT rcWork;
        public uint dwFlags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string szDevice;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DISPLAY_DEVICE
    {
        public int cb;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)]  public string DeviceName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceString;
        public int StateFlags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceID;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceKey;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct PHYSICAL_MONITOR
    {
        public IntPtr hPhysicalMonitor;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string szPhysicalMonitorDescription;
    }

    private delegate bool MonitorEnumProc(IntPtr hMonitor, IntPtr hdc, ref RECT rect, IntPtr data);

    [DllImport("user32.dll")] private static extern bool EnumDisplayMonitors(IntPtr hdc, IntPtr clip, MonitorEnumProc proc, IntPtr data);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern bool GetMonitorInfo(IntPtr hMonitor, ref MONITORINFOEX info);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern bool EnumDisplayDevices(string device, uint index, ref DISPLAY_DEVICE dd, uint flags);
    [DllImport("dxva2.dll", SetLastError = true)] private static extern bool GetNumberOfPhysicalMonitorsFromHMONITOR(IntPtr hMonitor, out uint count);
    [DllImport("dxva2.dll", SetLastError = true)] private static extern bool GetPhysicalMonitorsFromHMONITOR(IntPtr hMonitor, uint count, [Out] PHYSICAL_MONITOR[] monitors);
    [DllImport("dxva2.dll", SetLastError = true)] private static extern bool DestroyPhysicalMonitors(uint count, PHYSICAL_MONITOR[] monitors);
    [DllImport("dxva2.dll", SetLastError = true)] private static extern bool GetVCPFeatureAndVCPFeatureReply(IntPtr hMonitor, byte code, out uint type, out uint current, out uint maximum);
    [DllImport("dxva2.dll", SetLastError = true)] private static extern bool SetVCPFeature(IntPtr hMonitor, byte code, uint value);

    private static IntPtr _handle = IntPtr.Zero;
    private static bool _connected = false;   // Handle 0 ist ein gueltiger Monitor-Handle, darum eigenes Flag
    private static PHYSICAL_MONITOR[] _all = null;
    private static readonly object _lock = new object();
    public static Rectangle WorkArea = Rectangle.Empty;

    public static bool IsConnected { get { return _connected; } }

    [DllImport("user32.dll")] private static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);

    private static IntPtr FindMonitor(string edidId, out RECT workOut)
    {
        IntPtr found = IntPtr.Zero;
        RECT work = new RECT();
        MonitorEnumProc cb = delegate (IntPtr hMon, IntPtr hdc, ref RECT r, IntPtr d)
        {
            MONITORINFOEX mi = new MONITORINFOEX();
            mi.cbSize = Marshal.SizeOf(typeof(MONITORINFOEX));
            if (!GetMonitorInfo(hMon, ref mi)) return true;
            DISPLAY_DEVICE dd = new DISPLAY_DEVICE();
            dd.cb = Marshal.SizeOf(typeof(DISPLAY_DEVICE));
            for (uint i = 0; EnumDisplayDevices(mi.szDevice, i, ref dd, 0); i++)
            {
                if (dd.DeviceID != null && dd.DeviceID.IndexOf(edidId, StringComparison.OrdinalIgnoreCase) >= 0)
                {
                    found = hMon;
                    work = mi.rcWork;
                    return false;
                }
                dd = new DISPLAY_DEVICE();
                dd.cb = Marshal.SizeOf(typeof(DISPLAY_DEVICE));
            }
            return true;
        };
        EnumDisplayMonitors(IntPtr.Zero, IntPtr.Zero, cb, IntPtr.Zero);
        GC.KeepAlive(cb);
        workOut = work;
        return found;
    }

    // Arbeitsbereich des Monitors in echten Pixeln (Per-Monitor-DPI), fuer das Fenster-Teilen
    public static Rectangle GetWorkAreaPm(string edidId)
    {
        IntPtr old = SetThreadDpiAwarenessContext(new IntPtr(-4));
        try
        {
            RECT w;
            IntPtr m = FindMonitor(edidId, out w);
            if (m == IntPtr.Zero) return Rectangle.Empty;
            return Rectangle.FromLTRB(w.Left, w.Top, w.Right, w.Bottom);
        }
        finally
        {
            if (old != IntPtr.Zero) SetThreadDpiAwarenessContext(old);
        }
    }

    public static string Info = "";
    public static string LastGet = "";
    public static string LastSet = "";

    public static bool Connect(string edidId)
    {
        lock (_lock)
        {
            Release();
            RECT work;
            IntPtr found = FindMonitor(edidId, out work);
            if (found == IntPtr.Zero) { Info = "Monitor " + edidId + " nicht in der Anzeige-Liste"; return false; }

            uint n;
            if (!GetNumberOfPhysicalMonitorsFromHMONITOR(found, out n) || n == 0) { Info = "Keine physischen Monitore, Fehler " + Marshal.GetLastWin32Error(); return false; }
            _all = new PHYSICAL_MONITOR[n];
            if (!GetPhysicalMonitorsFromHMONITOR(found, n, _all)) { Info = "Handle-Fehler " + Marshal.GetLastWin32Error(); _all = null; return false; }
            _handle = _all[0].hPhysicalMonitor;
            _connected = true;
            Info = "n=" + n + " desc='" + _all[0].szPhysicalMonitorDescription + "' handle=0x" + _handle.ToInt64().ToString("X");
            WorkArea = Rectangle.FromLTRB(work.Left, work.Top, work.Right, work.Bottom);
            return true;
        }
    }

    public static void Release()
    {
        lock (_lock)
        {
            if (_all != null)
            {
                DestroyPhysicalMonitors((uint)_all.Length, _all);
                _all = null;
            }
            _handle = IntPtr.Zero;
            _connected = false;
        }
    }

    // Liefert den aktuellen Wert oder -1 bei Fehler
    public static int Get(byte code, out int max)
    {
        max = 0;
        lock (_lock)
        {
            if (!_connected) { LastGet = "nicht verbunden"; return -1; }
            for (int attempt = 0; attempt < 3; attempt++)
            {
                uint typ, cur, mx;
                bool ok = GetVCPFeatureAndVCPFeatureReply(_handle, code, out typ, out cur, out mx);
                int err = Marshal.GetLastWin32Error();
                LastGet = "ok=" + ok + " cur=" + cur + " max=" + mx + " type=" + typ + " err=0x" + err.ToString("X8") + " try=" + (attempt + 1);
                if (ok && mx > 0)
                {
                    max = (int)mx;
                    return (int)cur;
                }
                Thread.Sleep(50);
            }
            return -1;
        }
    }

    public static bool Set(byte code, int value, bool verify)
    {
        lock (_lock)
        {
            if (!_connected) { LastSet = "nicht verbunden"; return false; }
            for (int attempt = 0; attempt < 3; attempt++)
            {
                bool sok = SetVCPFeature(_handle, code, (uint)value);
                int serr = Marshal.GetLastWin32Error();
                LastSet = "set ok=" + sok + " err=0x" + serr.ToString("X8") + " try=" + (attempt + 1);
                if (sok)
                {
                    if (!verify) return true;
                    Thread.Sleep(60);
                    uint typ, cur, mx;
                    bool gok = GetVCPFeatureAndVCPFeatureReply(_handle, code, out typ, out cur, out mx);
                    LastSet += " | verify ok=" + gok + " cur=" + cur + " max=" + mx;
                    if (gok && mx > 0 && cur == (uint)value) return true;
                }
                Thread.Sleep(50);
            }
            return false;
        }
    }
}

public static class HkcSplit
{
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
    [StructLayout(LayoutKind.Sequential)]
    public struct WINDOWPLACEMENT
    {
        public int length;
        public int flags;
        public int showCmd;
        public POINT ptMinPosition;
        public POINT ptMaxPosition;
        public RECT rcNormalPosition;
    }

    private delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll")] private static extern bool EnumWindows(EnumWindowsProc cb, IntPtr lParam);
    [DllImport("user32.dll")] private static extern bool IsWindow(IntPtr hWnd);
    [DllImport("user32.dll")] private static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")] private static extern bool IsIconic(IntPtr hWnd);
    [DllImport("user32.dll")] private static extern bool IsZoomed(IntPtr hWnd);
    [DllImport("user32.dll")] private static extern IntPtr GetWindow(IntPtr hWnd, uint cmd);
    [DllImport("user32.dll")] private static extern int GetWindowLong(IntPtr hWnd, int index);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern int GetWindowTextLength(IntPtr hWnd);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern int GetClassName(IntPtr hWnd, System.Text.StringBuilder sb, int max);
    [DllImport("user32.dll")] private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
    [DllImport("user32.dll")] private static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
    [DllImport("user32.dll")] private static extern bool SetWindowPos(IntPtr hWnd, IntPtr after, int x, int y, int cx, int cy, uint flags);
    [DllImport("user32.dll")] private static extern bool ShowWindow(IntPtr hWnd, int cmd);
    [DllImport("user32.dll")] private static extern bool GetWindowPlacement(IntPtr hWnd, ref WINDOWPLACEMENT wp);
    [DllImport("user32.dll")] private static extern bool SetWindowPlacement(IntPtr hWnd, ref WINDOWPLACEMENT wp);
    [DllImport("user32.dll")] private static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] private static extern short GetAsyncKeyState(int vKey);
    [DllImport("user32.dll")] private static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
    [DllImport("dwmapi.dll")] private static extern int DwmGetWindowAttribute(IntPtr hWnd, int attr, out RECT value, int size);
    [DllImport("dwmapi.dll", EntryPoint = "DwmGetWindowAttribute")] private static extern int DwmGetWindowAttributeInt(IntPtr hWnd, int attr, out int value, int size);

    private static IntPtr[] _windows = new IntPtr[0];
    private static WINDOWPLACEMENT[] _saved = new WINDOWPLACEMENT[0];
    private static Rectangle[] _slots = new Rectangle[0];
    private static RECT[] _placed = new RECT[0];

    public static bool Active { get { return _windows.Length > 0; } }

    private static bool IsCandidate(IntPtr h, uint ownPid)
    {
        if (!IsWindowVisible(h) || IsIconic(h)) return false;
        if (GetWindow(h, 4) != IntPtr.Zero) return false;               // GW_OWNER: Dialoge/Popups
        int ex = GetWindowLong(h, -20);                                  // GWL_EXSTYLE
        if ((ex & 0x00000080) != 0) return false;                        // WS_EX_TOOLWINDOW
        if ((ex & 0x08000000) != 0) return false;                        // WS_EX_NOACTIVATE
        if (GetWindowTextLength(h) == 0) return false;
        int cloaked;
        if (DwmGetWindowAttributeInt(h, 14, out cloaked, 4) == 0 && cloaked != 0) return false;   // DWMWA_CLOAKED
        uint pid;
        GetWindowThreadProcessId(h, out pid);
        if (pid == ownPid) return false;
        System.Text.StringBuilder sb = new System.Text.StringBuilder(256);
        GetClassName(h, sb, 256);
        string c = sb.ToString();
        if (c == "Progman" || c == "WorkerW" || c == "Shell_TrayWnd" || c == "Shell_SecondaryTrayWnd") return false;
        return true;
    }

    private static RECT Place(IntPtr h, Rectangle slot)
    {
        if (IsZoomed(h) || IsIconic(h)) ShowWindow(h, 9);                // SW_RESTORE
        RECT wr, fr;
        GetWindowRect(h, out wr);
        int l = 0, t = 0, r = 0, b = 0;
        if (DwmGetWindowAttribute(h, 9, out fr, Marshal.SizeOf(typeof(RECT))) == 0)   // unsichtbare Raender ausgleichen
        {
            l = fr.Left - wr.Left; t = fr.Top - wr.Top; r = wr.Right - fr.Right; b = wr.Bottom - fr.Bottom;
        }
        RECT target;
        target.Left = slot.Left - l;
        target.Top = slot.Top - t;
        target.Right = slot.Right + r;
        target.Bottom = slot.Bottom + b;
        SetWindowPos(h, IntPtr.Zero, target.Left, target.Top, target.Right - target.Left, target.Bottom - target.Top, 0x0004 | 0x0010);
        RECT now;
        GetWindowRect(h, out now);
        return now;
    }

    // Teilt die Flaeche: aktives Fenster links, naechstes Fenster rechts. Rueckgabe: Anzahl gefundener Fenster.
    public static int Split(Rectangle area)
    {
        IntPtr old = SetThreadDpiAwarenessContext(new IntPtr(-4));
        try
        {
            uint own = (uint)System.Diagnostics.Process.GetCurrentProcess().Id;
            System.Collections.Generic.List<IntPtr> list = new System.Collections.Generic.List<IntPtr>();
            IntPtr fg = GetForegroundWindow();
            if (fg != IntPtr.Zero && IsCandidate(fg, own)) list.Add(fg);
            EnumWindowsProc cb = delegate (IntPtr h, IntPtr lp)
            {
                if (list.Count >= 2) return false;
                if (!list.Contains(h) && IsCandidate(h, own)) list.Add(h);
                return true;
            };
            EnumWindows(cb, IntPtr.Zero);
            GC.KeepAlive(cb);
            if (list.Count < 2) return list.Count;

            int half = area.Width / 2;
            _windows = list.ToArray();
            _slots = new Rectangle[] {
                new Rectangle(area.Left, area.Top, half, area.Height),
                new Rectangle(area.Left + half, area.Top, area.Width - half, area.Height)
            };
            _saved = new WINDOWPLACEMENT[2];
            _placed = new RECT[2];
            for (int i = 0; i < 2; i++)
            {
                WINDOWPLACEMENT wp = new WINDOWPLACEMENT();
                wp.length = Marshal.SizeOf(typeof(WINDOWPLACEMENT));
                GetWindowPlacement(_windows[i], ref wp);
                _saved[i] = wp;
                _placed[i] = Place(_windows[i], _slots[i]);
            }
            return 2;
        }
        finally
        {
            if (old != IntPtr.Zero) SetThreadDpiAwarenessContext(old);
        }
    }

    // Haelt die Fenster an ihrem Platz. false = Teilung beendet (ein Fenster wurde geschlossen).
    public static bool Enforce()
    {
        if (!Active) return false;
        if ((GetAsyncKeyState(0x01) & 0x8000) != 0) return true;         // Maustaste gedrueckt: nicht dazwischenfunken
        IntPtr old = SetThreadDpiAwarenessContext(new IntPtr(-4));
        try
        {
            for (int i = 0; i < _windows.Length; i++)
            {
                if (!IsWindow(_windows[i])) { Stop(); return false; }
            }
            for (int i = 0; i < _windows.Length; i++)
            {
                IntPtr h = _windows[i];
                if (IsIconic(h)) continue;
                RECT cur;
                GetWindowRect(h, out cur);
                RECT p = _placed[i];
                bool moved = Math.Abs(cur.Left - p.Left) > 2 || Math.Abs(cur.Top - p.Top) > 2 ||
                             Math.Abs(cur.Right - p.Right) > 2 || Math.Abs(cur.Bottom - p.Bottom) > 2;
                if (IsZoomed(h) || moved) _placed[i] = Place(h, _slots[i]);
            }
            return true;
        }
        finally
        {
            if (old != IntPtr.Zero) SetThreadDpiAwarenessContext(old);
        }
    }

    // Hebt die Teilung auf und stellt die alten Positionen wieder her.
    public static void Stop()
    {
        IntPtr old = SetThreadDpiAwarenessContext(new IntPtr(-4));
        try
        {
            for (int i = 0; i < _windows.Length; i++)
            {
                if (!IsWindow(_windows[i])) continue;
                WINDOWPLACEMENT wp = _saved[i];
                SetWindowPlacement(_windows[i], ref wp);
            }
        }
        finally
        {
            if (old != IntPtr.Zero) SetThreadDpiAwarenessContext(old);
            _windows = new IntPtr[0];
        }
    }
}

public class HkcHotkeys : NativeWindow, IDisposable
{
    [DllImport("user32.dll")] private static extern bool RegisterHotKey(IntPtr hWnd, int id, uint modifiers, uint vk);
    [DllImport("user32.dll")] private static extern bool UnregisterHotKey(IntPtr hWnd, int id);

    public event EventHandler Pressed;
    public int LastId;
    private readonly System.Collections.Generic.List<int> _ids = new System.Collections.Generic.List<int>();

    public HkcHotkeys() { CreateHandle(new CreateParams()); }

    // modifiers: 1 = Alt, 2 = Ctrl, 4 = Shift, 8 = Win; 0x4000 = keine Wiederholung beim Halten
    public bool Register(int id, uint modifiers, uint vk)
    {
        bool ok = RegisterHotKey(Handle, id, modifiers | 0x4000, vk);
        if (ok) _ids.Add(id);
        return ok;
    }

    protected override void WndProc(ref Message m)
    {
        if (m.Msg == 0x0312)
        {
            LastId = m.WParam.ToInt32();
            EventHandler h = Pressed;
            if (h != null) h(this, EventArgs.Empty);
        }
        base.WndProc(ref m);
    }

    public void Dispose()
    {
        foreach (int id in _ids) UnregisterHotKey(Handle, id);
        _ids.Clear();
        DestroyHandle();
    }
}

public class HkcOsd : Form
{
    private readonly Label _label;
    private readonly System.Windows.Forms.Timer _timer;

    public HkcOsd()
    {
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        StartPosition = FormStartPosition.Manual;
        BackColor = Color.FromArgb(28, 28, 30);
        ForeColor = Color.White;
        _label = new Label();
        _label.Dock = DockStyle.Fill;
        _label.TextAlign = ContentAlignment.MiddleCenter;
        _label.Font = new Font("Segoe UI Semibold", 14f);
        _label.ForeColor = Color.White;
        Controls.Add(_label);
        _timer = new System.Windows.Forms.Timer();
        _timer.Interval = 1200;
        _timer.Tick += delegate { _timer.Stop(); Hide(); };
    }

    protected override bool ShowWithoutActivation { get { return true; } }

    protected override CreateParams CreateParams
    {
        get
        {
            CreateParams cp = base.CreateParams;
            cp.ExStyle |= 0x08000000 | 0x00000080 | 0x00000008; // NOACTIVATE | TOOLWINDOW | TOPMOST
            return cp;
        }
    }

    public void Flash(string text, Rectangle area, int width, int height)
    {
        _label.Text = text;
        Size = new Size(width, height);
        Location = new Point(area.Left + (area.Width - width) / 2, area.Bottom - height - height);
        if (!Visible) Show();
        _timer.Stop();
        _timer.Start();
    }
}

public static class HkcNative
{
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
}
'@
Add-Type -TypeDefinition $cs -ReferencedAssemblies System.Windows.Forms, System.Drawing

[void][HkcNative]::SetProcessDPIAware()
[System.Windows.Forms.Application]::EnableVisualStyles()

# ----------------------------------------------------------------- Skalierung & Farben
$gfx = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
$Scale = $gfx.DpiX / 96.0
$gfx.Dispose()
function Px([double]$v) { return [int][Math]::Round($v * $Scale) }

$cBg     = [System.Drawing.Color]::FromArgb(28, 28, 30)
$cPanel  = [System.Drawing.Color]::FromArgb(45, 45, 50)
$cBorder = [System.Drawing.Color]::FromArgb(70, 70, 76)
$cText   = [System.Drawing.Color]::FromArgb(235, 235, 235)
$cDim    = [System.Drawing.Color]::FromArgb(150, 150, 156)
$cAccent = [System.Drawing.Color]::FromArgb(0, 120, 215)
$fontUi    = New-Object System.Drawing.Font('Segoe UI', 9.5)
$fontHead  = New-Object System.Drawing.Font('Segoe UI Semibold', 12)
$fontSect  = New-Object System.Drawing.Font('Segoe UI Semibold', 8.5)

# ----------------------------------------------------------------- Zustand
$script:suppress = $false
$script:pending  = @{}
$script:bright   = -1
$script:lastHide = [DateTime]::MinValue
$sliders = New-Object System.Collections.Generic.List[object]

# ----------------------------------------------------------------- Panel
$W = Px 360
$form = New-Object System.Windows.Forms.Form
$form.FormBorderStyle = 'None'
$form.ShowInTaskbar   = $false
$form.TopMost         = $true
$form.StartPosition   = 'Manual'
$form.AutoScaleMode   = 'None'
$form.BackColor       = $cBg
$form.ForeColor       = $cText
$form.Font            = $fontUi
$form.KeyPreview      = $true
$script:y = Px 14

function Add-Label([string]$Text, $Font, $Color) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $Text
    $l.Font = $Font
    $l.ForeColor = $Color
    $l.AutoSize = $true
    $l.Location = New-Object System.Drawing.Point((Px 16), $script:y)
    $form.Controls.Add($l)
    $script:y += $l.PreferredHeight + (Px 6)
    return $l
}

function Add-Section([string]$Text) {
    $script:y += Px 6
    [void](Add-Label $Text.ToUpper() $fontSect $cDim)
}

function Add-Slider([string]$Title, [byte]$Code) {
    $lt = New-Object System.Windows.Forms.Label
    $lt.Text = $Title
    $lt.AutoSize = $true
    $lt.ForeColor = $cText
    $lt.Location = New-Object System.Drawing.Point((Px 16), $script:y)
    $lv = New-Object System.Windows.Forms.Label
    $lv.Text = '-'
    $lv.AutoSize = $false
    $lv.TextAlign = 'MiddleRight'
    $lv.ForeColor = $cDim
    $lv.Size = New-Object System.Drawing.Size((Px 60), (Px 22))
    $lv.Location = New-Object System.Drawing.Point(($W - (Px 76)), ($script:y - (Px 2)))
    $form.Controls.Add($lt)
    $form.Controls.Add($lv)
    $script:y += Px 22

    $tb = New-Object System.Windows.Forms.TrackBar
    $tb.Minimum   = 0
    $tb.Maximum   = 100
    $tb.TickStyle = 'None'
    $tb.AutoSize  = $false
    $tb.BackColor = $cBg
    $tb.Size      = New-Object System.Drawing.Size(($W - (Px 24)), (Px 30))
    $tb.Location  = New-Object System.Drawing.Point((Px 10), $script:y)
    $tb.Tag       = [pscustomobject]@{ Code = $Code; ValueLabel = $lv }
    $tb.Add_ValueChanged({
        param($s, $e)
        $s.Tag.ValueLabel.Text = [string]$s.Value
        if ($script:suppress) { return }
        if ($s.Tag.Code -eq 0x10) { $script:bright = $s.Value }
        $script:pending[$s.Tag.Code] = $s.Value
        $debounce.Stop()
        $debounce.Start()
    })
    $form.Controls.Add($tb)
    $sliders.Add($tb)
    $script:y += Px 34
    return $tb
}

function Set-Active($Group, [int]$Value) {
    foreach ($b in $Group) {
        if ($b.Tag.Value -eq $Value) { $b.BackColor = $cAccent } else { $b.BackColor = $cPanel }
    }
}

# Defs: Array von @{ Text=...; Value=... }. Mode: 'slider' (setzt $Slider), 'vcp' (schreibt Code direkt)
function Add-ButtonRow($Defs, [byte]$Code, [string]$Mode, $Slider, [bool]$Verify) {
    $n   = $Defs.Count
    $gap = Px 6
    $bw  = [int][Math]::Floor(($W - (Px 32) - ($gap * ($n - 1))) / $n)
    $x   = Px 16
    $group = New-Object System.Collections.Generic.List[object]
    foreach ($d in $Defs) {
        $b = New-Object System.Windows.Forms.Button
        $b.Text      = $d.Text
        $b.FlatStyle = 'Flat'
        $b.FlatAppearance.BorderColor = $cBorder
        $b.FlatAppearance.BorderSize  = 1
        $b.BackColor = $cPanel
        $b.ForeColor = $cText
        $b.Size      = New-Object System.Drawing.Size($bw, (Px 30))
        $b.Location  = New-Object System.Drawing.Point($x, $script:y)
        $b.Tag = [pscustomobject]@{ Code = $Code; Value = [int]$d.Value; Mode = $Mode; Slider = $Slider; Verify = $Verify; Group = $null }
        $b.Add_Click({
            param($s, $e)
            $t = $s.Tag
            if ($t.Mode -eq 'slider') {
                $t.Slider.Value = [Math]::Min($t.Value, $t.Slider.Maximum)
            } else {
                $ok = Write-Vcp $t.Code $t.Value $t.Verify
                # Farbtemperatur ist in den meisten Szenario-Modi gesperrt (z.B. sRGB):
                # dann zuerst auf Szenario-Modus Standard wechseln und nochmals versuchen
                if (-not $ok -and $t.Code -eq 0x14 -and (Enable-ColorControls)) {
                    $ok = Write-Vcp $t.Code $t.Value $t.Verify
                }
                if ($ok) {
                    Set-Active $t.Group $t.Value
                    # Bildmodus und Farbtemperatur haben eigene Helligkeits-/Kontrast-/RGB-Werte:
                    # nach dem Umschalten alles frisch vom Monitor lesen
                    if ($t.Code -eq 0xDC -or $t.Code -eq 0x14) {
                        Start-Sleep -Milliseconds 300
                        Sync-FromMonitor
                    }
                }
            }
        })
        $form.Controls.Add($b)
        $group.Add($b)
        $x += $bw + $gap
    }
    foreach ($b in $group) { $b.Tag.Group = $group }
    $script:y += Px 38
    return ,$group
}

# Mehrere Knopfreihen, die zusammen eine Auswahlgruppe bilden
function Add-ButtonGrid($Defs, [byte]$Code, [int]$PerRow, [bool]$Verify) {
    $all = New-Object System.Collections.Generic.List[object]
    for ($i = 0; $i -lt $Defs.Count; $i += $PerRow) {
        $last  = [Math]::Min($i + $PerRow, $Defs.Count) - 1
        $chunk = @($Defs[$i..$last])
        $row   = Add-ButtonRow $chunk $Code 'vcp' $null $Verify
        foreach ($b in $row) { $all.Add($b) }
    }
    foreach ($b in $all) { $b.Tag.Group = $all }
    return ,$all
}

# ----------------------------------------------------------------- DDC: direkt (dxva2)
$PanelLog = Join-Path $PSScriptRoot 'panel-log.txt'
$script:useCli = $false   # Ausweichweg entfernt, bleibt immer aus

function Write-PanelLog([string]$Text) {
    try { Add-Content -Path $PanelLog -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') + '  ' + $Text) } catch { }
}

function Write-Vcp([byte]$Code, [int]$Value, [bool]$Verify) {
    if (-not [HkcDdc]::IsConnected) { [void][HkcDdc]::Connect($MonitorEdid) }
    $ok = [HkcDdc]::Set($Code, $Value, $Verify)
    if (-not $ok -and [HkcDdc]::Connect($MonitorEdid)) { $ok = [HkcDdc]::Set($Code, $Value, $Verify) }
    if (-not $ok) { Write-PanelLog ('Schreiben fehlgeschlagen: VCP {0:X2}={1} | {2} | {3}' -f $Code, $Value, [HkcDdc]::LastSet, [HkcDdc]::Info) }
    if ($ok) { $status.Text = (T 'Connected') }
    else     { $status.Text = ((T 'WriteFailed') -f $Code) }
    return $ok
}

# --- Kopfzeile
[void](Add-Label 'HKC G27M7 Pro' $fontHead $cText)

# --- Helligkeit
Add-Section (T 'SecBrightness')
$sliderBright = Add-Slider (T 'Brightness') 0x10
$null = Add-ButtonRow @(
    @{ Text = '10';  Value = 10 },
    @{ Text = '30';  Value = 30 },
    @{ Text = '50';  Value = 50 },
    @{ Text = '80';  Value = 80 },
    @{ Text = '100'; Value = 100 }
) 0x10 'slider' $sliderBright $false
$sliderContrast = Add-Slider (T 'Contrast') 0x12

# --- Bild: Szenario-Modi. Zuordnung kommt aus hkc-modes.json (erzeugt von HKC-Modes-Scan.ps1)
Add-Section (T 'SecScene')
$ModesJson = Join-Path $PSScriptRoot 'hkc-modes.json'
$modeDefs = @(
    @{ Text = 'Standard'; Value = 0 },
    @{ Text = 'Movie';    Value = 3 },
    @{ Text = (T 'ModeGame'); Value = 5 }
)
if (Test-Path $ModesJson) {
    try {
        $loaded = @(Get-Content -Path $ModesJson -Raw -Encoding UTF8 | ConvertFrom-Json)
        if ($loaded.Count -gt 0) {
            $modeDefs = @($loaded | ForEach-Object { @{ Text = [string]$_.Text; Value = [int]$_.Value } })
        }
    } catch {
        Write-PanelLog ('hkc-modes.json nicht lesbar: ' + $_.Exception.Message)
    }
}
$modeButtons = Add-ButtonGrid $modeDefs 0xDC 4 $true

Add-Section (T 'SecColorTemp')
$presetButtons = Add-ButtonRow @(
    @{ Text = (T 'CtStandard'); Value = 11 },
    @{ Text = (T 'CtWarm');     Value = 5 },
    @{ Text = (T 'CtCool');     Value = 8 },
    @{ Text = (T 'CtUser');     Value = 12 }
) 0x14 'vcp' $null $true

Add-Section (T 'SecRgb')
$null = Add-Slider (T 'Red')   0x16
$null = Add-Slider (T 'Green') 0x18
$null = Add-Slider (T 'Blue')  0x1A

# --- Eingang
Add-Section (T 'SecInput')
$inputButtons = Add-ButtonRow @(
    @{ Text = 'HDMI 1'; Value = 5 },
    @{ Text = 'HDMI 2'; Value = 6 },
    @{ Text = 'DP';     Value = 7 },
    @{ Text = 'USB-C';  Value = 8 }
) 0x60 'vcp' $null $false

# --- Status
$script:y += Px 4
$status = Add-Label (T 'Connecting') $fontSect $cDim
$form.ClientSize = New-Object System.Drawing.Size($W, ($script:y + (Px 8)))

$form.Add_Paint({
    param($s, $e)
    $p = New-Object System.Drawing.Pen($cBorder, 1)
    $e.Graphics.DrawRectangle($p, 0, 0, $s.ClientSize.Width - 1, $s.ClientSize.Height - 1)
    $p.Dispose()
})
$form.Add_Deactivate({
    $script:lastHide = Get-Date
    $form.Hide()
})
$form.Add_KeyDown({
    param($s, $e)
    if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape) { $form.Hide() }
})

# --- RGB wirkt nur in der OSD-Farbtemperatur 'Benutzer' (VCP 14 = 12): bei Bedarf vorher umschalten
function Get-StandardSceneValue {
    foreach ($b in $modeButtons) { if ($b.Text -eq 'Standard') { return [int]$b.Tag.Value } }
    return 0
}

# Szenario-Modus auf Standard stellen, damit Farbtemperatur und RGB verstellbar sind
function Enable-ColorControls {
    $std = Get-StandardSceneValue
    if (Write-Vcp 0xDC $std $true) {
        Set-Active $modeButtons $std
        Start-Sleep -Milliseconds 300
        return $true
    }
    return $false
}

function Set-UserPresetIfNeeded {
    $max = 0
    $p = Read-Vcp 0x14 ([ref]$max)
    if ($p -eq 12) { return }
    $ok = Write-Vcp 0x14 12 $true
    if (-not $ok -and (Enable-ColorControls)) { $ok = Write-Vcp 0x14 12 $true }
    if ($ok) {
        Set-Active $presetButtons 12
        Start-Sleep -Milliseconds 200
    }
}

# --- Verzoegertes Schreiben beim Ziehen der Regler
$debounce = New-Object System.Windows.Forms.Timer
$debounce.Interval = 120
$debounce.Add_Tick({
    $debounce.Stop()
    $items = @($script:pending.GetEnumerator())
    $script:pending.Clear()
    $rgbCodes = @(0x16, 0x18, 0x1A)
    $hasRgb = @($items | Where-Object { $rgbCodes -contains [int]$_.Key }).Count -gt 0
    if ($hasRgb) { Set-UserPresetIfNeeded }
    foreach ($kv in $items) {
        $ok = Write-Vcp ([byte]$kv.Key) ([int]$kv.Value) $true
        # RGB abgelehnt (Szenario-Modus sperrt Farben): Standard + Benutzer setzen, dann nochmals
        if (-not $ok -and ($rgbCodes -contains [int]$kv.Key) -and (Enable-ColorControls)) {
            if (Write-Vcp 0x14 12 $true) { Set-Active $presetButtons 12; Start-Sleep -Milliseconds 200 }
            [void](Write-Vcp ([byte]$kv.Key) ([int]$kv.Value) $true)
        }
    }
})

# ----------------------------------------------------------------- Werte lesen
function Read-Vcp([byte]$Code, [ref]$Max) {
    $m = 0
    $v = [HkcDdc]::Get($Code, [ref]$m)
    if ($v -lt 0) { Write-PanelLog ('Lesen fehlgeschlagen: VCP {0:X2} | {1} | {2}' -f $Code, [HkcDdc]::LastGet, [HkcDdc]::Info) }
    $Max.Value = $m
    return $v
}

function Sync-FromMonitor {
    if (-not $script:useCli) { [void][HkcDdc]::Connect($MonitorEdid) }
    $max = 0
    $probe = Read-Vcp 0x10 ([ref]$max)
    if ($probe -lt 0) { $status.Text = (T 'NoResponse'); return }
    $script:suppress = $true
    try {
        foreach ($tb in $sliders) {
            $max = 0
            $v = Read-Vcp $tb.Tag.Code ([ref]$max)
            if ($v -ge 0) {
                if ($max -gt 0 -and $max -ne $tb.Maximum) { $tb.Maximum = $max }
                $tb.Value = [Math]::Min($v, $tb.Maximum)
                $tb.Tag.ValueLabel.Text = [string]$tb.Value
                if ($tb.Tag.Code -eq 0x10) { $script:bright = $v }
            }
        }
        $v = Read-Vcp 0xDC ([ref]$max); if ($v -ge 0) { Set-Active $modeButtons $v }
        $v = Read-Vcp 0x14 ([ref]$max); if ($v -ge 0) { Set-Active $presetButtons $v }
        $v = Read-Vcp 0x60 ([ref]$max); if ($v -ge 0) { Set-Active $inputButtons ($v -band 0xFF) }
        $status.Text = (T 'Connected')
    } finally {
        $script:suppress = $false
    }
}

function Get-WorkArea {
    if ([HkcDdc]::WorkArea.Width -gt 0) { return [HkcDdc]::WorkArea }
    return [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
}

function Show-Panel {
    $wa = Get-WorkArea
    $form.Location = New-Object System.Drawing.Point(($wa.Right - $form.Width - (Px 12)), ($wa.Bottom - $form.Height - (Px 12)))
    $form.Show()
    $form.Activate()
    $form.Refresh()
    Sync-FromMonitor
}

function Switch-Panel {
    if ($form.Visible) { $form.Hide(); return }
    if (((Get-Date) - $script:lastHide).TotalMilliseconds -lt 400) { return }
    Show-Panel
}

# ----------------------------------------------------------------- Hotkeys + OSD
$osd = New-Object HkcOsd

# Liest die Helligkeit immer live vom Monitor (keine zwischengespeicherten Werte),
# damit auch Aenderungen ueber das Monitor-Menue oder andere Programme beruecksichtigt werden.
function Get-LiveBrightness {
    # Frische Verbindung: alte Handles werden nach Standby/Bildschirm-Aus ungueltig
    if (-not $script:useCli) { [void][HkcDdc]::Connect($MonitorEdid) }
    $max = 0
    return (Read-Vcp 0x10 ([ref]$max))
}

function Show-Brightness([int]$Value) {
    $script:bright = $Value
    $script:suppress = $true
    $sliderBright.Value = [Math]::Min($Value, $sliderBright.Maximum)
    $sliderBright.Tag.ValueLabel.Text = [string]$Value
    $script:suppress = $false
    $osd.Flash(((T 'OsdBrightness') -f $Value), (Get-WorkArea), (Px 260), (Px 56))
}

function Set-Brightness([int]$Value) {
    $Value = [Math]::Max(0, [Math]::Min(100, $Value))
    if (-not $script:useCli) { [void][HkcDdc]::Connect($MonitorEdid) }
    [void](Write-Vcp 0x10 $Value $true)
    $actual = Get-LiveBrightness
    if ($actual -lt 0) {
        $osd.Flash((T 'NoResponse'), (Get-WorkArea), (Px 300), (Px 56))
        return
    }
    Show-Brightness $actual
}

function Step-Brightness([int]$Delta) {
    $cur = Get-LiveBrightness
    if ($cur -lt 0) {
        $osd.Flash((T 'NoResponse'), (Get-WorkArea), (Px 300), (Px 56))
        return
    }
    Set-Brightness ($cur + $Delta)
}

$hotkeys = New-Object HkcHotkeys
$hkOk = $true
$hkOk = $hotkeys.Register(1, 3, 0x78) -and $hkOk   # Ctrl+Alt+F9  dunkler
$hkOk = $hotkeys.Register(2, 3, 0x79) -and $hkOk   # Ctrl+Alt+F10 heller
$hkOk = $hotkeys.Register(3, 3, 0x7A) -and $hkOk   # Ctrl+Alt+F11 30
$hkOk = $hotkeys.Register(4, 3, 0x7B) -and $hkOk   # Ctrl+Alt+F12 80
$hkOk = $hotkeys.Register(5, 3, 0x53) -and $hkOk   # Ctrl+Alt+S   Bildschirm teilen / aufheben
$hotkeys.add_Pressed({
    switch ($hotkeys.LastId) {
        1 { Step-Brightness (-$Step) }
        2 { Step-Brightness $Step }
        3 { Set-Brightness 30 }
        4 { Set-Brightness 80 }
        5 { Switch-Split }
    }
})

# ----------------------------------------------------------------- Bildschirm teilen
$splitTimer = New-Object System.Windows.Forms.Timer
$splitTimer.Interval = 400
$splitTimer.Add_Tick({
    if (-not [HkcSplit]::Enforce()) {
        $splitTimer.Stop()
        $osd.Flash((T 'SplitOff'), (Get-WorkArea), (Px 300), (Px 56))
    }
})

function Switch-Split {
    if ([HkcSplit]::Active) {
        $splitTimer.Stop()
        [HkcSplit]::Stop()
        $osd.Flash((T 'SplitOff'), (Get-WorkArea), (Px 300), (Px 56))
        return
    }
    $area = [HkcDdc]::GetWorkAreaPm($MonitorEdid)
    if ($area.Width -le 0) { $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea }
    $n = [HkcSplit]::Split($area)
    if ($n -lt 2) {
        $osd.Flash((T 'SplitNeed2'), (Get-WorkArea), (Px 340), (Px 56))
        return
    }
    $splitTimer.Start()
    $osd.Flash((T 'SplitOn'), (Get-WorkArea), (Px 380), (Px 56))
}

# ----------------------------------------------------------------- Tray
function New-SunIcon {
    $bmp = New-Object System.Drawing.Bitmap(32, 32)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::Transparent)
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::Black, [single]2.6)
    $g.FillEllipse([System.Drawing.Brushes]::Black, 10, 10, 12, 12)
    for ($i = 0; $i -lt 8; $i++) {
        $a = $i * [Math]::PI / 4
        $g.DrawLine($pen,
            [single](16 + 9.5 * [Math]::Cos($a)), [single](16 + 9.5 * [Math]::Sin($a)),
            [single](16 + 14.5 * [Math]::Cos($a)), [single](16 + 14.5 * [Math]::Sin($a)))
    }
    $pen.Dispose()
    $g.Dispose()
    return [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
}

$tray = New-Object System.Windows.Forms.NotifyIcon
$tray.Icon = New-SunIcon
$tray.Text = 'HKC Panel'
$menu = New-Object System.Windows.Forms.ContextMenuStrip
$miOpen = New-Object System.Windows.Forms.ToolStripMenuItem((T 'MenuOpen'))
$miAuto = New-Object System.Windows.Forms.ToolStripMenuItem((T 'MenuAuto'))
$miAuto.Checked = Test-Path $StartupLnk
$miExit = New-Object System.Windows.Forms.ToolStripMenuItem((T 'MenuExit'))
[void]$menu.Items.Add($miOpen)
[void]$menu.Items.Add($miAuto)
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
[void]$menu.Items.Add($miExit)
$tray.ContextMenuStrip = $menu

$miOpen.Add_Click({ Show-Panel })
$miAuto.Add_Click({
    if (Test-Path $StartupLnk) { Remove-Item $StartupLnk -Force; $miAuto.Checked = $false }
    else { New-PanelShortcut $StartupLnk; $miAuto.Checked = $true }
})
$miExit.Add_Click({
    if ([HkcSplit]::Active) { $splitTimer.Stop(); [HkcSplit]::Stop() }
    $tray.Visible = $false
    $hotkeys.Dispose()
    [HkcDdc]::Release()
    [System.Windows.Forms.Application]::Exit()
})
$tray.Add_MouseClick({
    param($s, $e)
    if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left) { Switch-Panel }
})
$tray.Visible = $true

# ----------------------------------------------------------------- Start
$connected = [HkcDdc]::Connect($MonitorEdid)
Write-PanelLog ('Start | Connect=' + $connected + ' | ' + [HkcDdc]::Info)
$max = 0
$script:bright = Read-Vcp 0x10 ([ref]$max)
Write-PanelLog ('Start | Helligkeit gelesen: ' + $script:bright + ' | '  + [HkcDdc]::LastGet)
if ($script:bright -lt 0) {
    $tray.ShowBalloonTip(4000, 'HKC Panel', ((T 'BalloonNoResp') -f $MonitorEdid), [System.Windows.Forms.ToolTipIcon]::Warning)
}
if (-not $hkOk) {
    $tray.ShowBalloonTip(4000, 'HKC Panel', (T 'BalloonHotkeys'), [System.Windows.Forms.ToolTipIcon]::Warning)
}

[System.Windows.Forms.Application]::Run()
$mutex.ReleaseMutex()
