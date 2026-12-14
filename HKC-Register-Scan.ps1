# =============================================================================
#  HKC-Register-Scan.ps1  -  NUR LESEN. Findet heraus, in welchem DDC-Register
#  der HKC G27M7 Pro den Szenario-Modus speichert.
#
#  Ablauf: Du stellst im OSD nacheinander einige Szenario-Modi ein, das Skript
#  liest jedes Mal alle Register aus und vergleicht. Es wird NICHTS geschrieben.
#
#  Ausfuehren (Windows-HDR vorher AUS, Win+Alt+B):
#    Scan-Register.cmd doppelklicken
#
#  Ergebnis: register-scan.txt neben dem Skript
# =============================================================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$MonitorEdid = 'HKC2727'
$ReportPath  = Join-Path $PSScriptRoot 'register-scan.txt'
$Steps       = @('Standard', 'sRGB', 'Adobe RGB', 'FPS', 'Movie')

# ----------------------------------------------------------------- Sprache: Deutsch oder Englisch, nach Windows-Anzeigesprache
$Lang = if ((Get-UICulture).TwoLetterISOLanguageName -eq 'de') { 'de' } else { 'en' }
function T([string]$Key) { return $Texts[$Lang][$Key] }
$Texts = @{
    de = @{
        Title     = 'HKC Register-Scan (nur lesen)'
        StepLabel = "Schritt {0} von {1}`r`n`r`n1. Am Monitor im OSD unter «Szenario-Modus» auf  {2}  stellen.`r`n2. OSD ganz schliessen.`r`n3. Auf «Weiter» klicken und warten, bis das nächste Fenster kommt."
        Next      = 'Weiter'
        Abort     = 'Abbrechen'
        NotFound  = 'Der HKC-Monitor wurde nicht gefunden oder antwortet nicht über DDC/CI.'
        Intro     = "Dieses Skript liest nur – es verändert am Monitor nichts.`r`n`r`nDu stellst gleich im OSD nacheinander {0} Szenario-Modi ein. Nach jedem Modus liest das Skript alle Register aus.`r`n`r`nDer erste Durchgang dauert ca. 30–60 Sekunden, die weiteren nur wenige Sekunden.`r`n`r`nWindows-HDR muss aus sein (Win+Alt+B)."
        Aborted   = 'Abgebrochen.'
        ReadAll   = 'Lese alle Register für {0} ...'
        Answering = '{0} Register antworten.'
        ReadSome  = 'Lese {0} Register für {1} ...'
        Done      = "Fertig. {0} Register antworten, {1} davon unterscheiden sich zwischen den Modi.`r`n`r`nBericht: {2}"
    }
    en = @{
        Title     = 'HKC register scan (read-only)'
        StepLabel = "Step {0} of {1}`r`n`r`n1. In the monitor OSD, set 'Scene mode' to  {2}.`r`n2. Close the OSD completely.`r`n3. Click 'Next' and wait for the next window."
        Next      = 'Next'
        Abort     = 'Cancel'
        NotFound  = 'The HKC monitor was not found or does not respond via DDC/CI.'
        Intro     = "This script only reads – it does not change anything on the monitor.`r`n`r`nYou will now set {0} scene modes in the OSD, one after another. After each mode the script reads all registers.`r`n`r`nThe first pass takes about 30–60 seconds, the others only a few seconds.`r`n`r`nWindows HDR must be off (Win+Alt+B)."
        Aborted   = 'Cancelled.'
        ReadAll   = 'Reading all registers for {0} ...'
        Answering = '{0} registers respond.'
        ReadSome  = 'Reading {0} registers for {1} ...'
        Done      = "Done. {0} registers respond, {1} of them differ between the modes.`r`n`r`nReport: {2}"
    }
}

$cs = @'
using System;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public static class HkcRead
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
    [DllImport("dxva2.dll", SetLastError = true)] private static extern bool GetCapabilitiesStringLength(IntPtr hMonitor, out uint length);
    [DllImport("dxva2.dll", SetLastError = true)] private static extern bool CapabilitiesRequestAndCapabilitiesReply(IntPtr hMonitor, StringBuilder caps, uint length);

    private static IntPtr _handle = IntPtr.Zero;
    private static bool _connected = false;
    private static PHYSICAL_MONITOR[] _all = null;

    private static IntPtr FindMonitor(string edidId)
    {
        IntPtr found = IntPtr.Zero;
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
                    return false;
                }
                dd = new DISPLAY_DEVICE();
                dd.cb = Marshal.SizeOf(typeof(DISPLAY_DEVICE));
            }
            return true;
        };
        EnumDisplayMonitors(IntPtr.Zero, IntPtr.Zero, cb, IntPtr.Zero);
        GC.KeepAlive(cb);
        return found;
    }

    public static bool Connect(string edidId)
    {
        Release();
        IntPtr found = FindMonitor(edidId);
        if (found == IntPtr.Zero) return false;
        uint n;
        if (!GetNumberOfPhysicalMonitorsFromHMONITOR(found, out n) || n == 0) return false;
        _all = new PHYSICAL_MONITOR[n];
        if (!GetPhysicalMonitorsFromHMONITOR(found, n, _all)) { _all = null; return false; }
        _handle = _all[0].hPhysicalMonitor;
        _connected = true;
        return true;
    }

    public static void Release()
    {
        if (_all != null) { DestroyPhysicalMonitors((uint)_all.Length, _all); _all = null; }
        _handle = IntPtr.Zero;
        _connected = false;
    }

    // Ein Leseversuch. Rueckgabe "cur/max" oder null, wenn das Register nicht antwortet
    public static string Read(byte code, int attempts)
    {
        if (!_connected) return null;
        for (int a = 0; a < attempts; a++)
        {
            uint typ, cur, mx;
            bool ok = GetVCPFeatureAndVCPFeatureReply(_handle, code, out typ, out cur, out mx);
            Thread.Sleep(50);
            if (ok) return cur.ToString() + "/" + mx.ToString();
        }
        return null;
    }

    public static string Capabilities()
    {
        if (!_connected) return "";
        uint len;
        if (!GetCapabilitiesStringLength(_handle, out len) || len == 0) return "(keine Capabilities)";
        StringBuilder sb = new StringBuilder((int)len);
        if (!CapabilitiesRequestAndCapabilitiesReply(_handle, sb, len)) return "(Capabilities nicht lesbar)";
        return sb.ToString();
    }
}
'@
Add-Type -TypeDefinition $cs

function Show-Info([string]$Text) {
    [void][System.Windows.Forms.MessageBox]::Show($Text, (T 'Title'), 'OK', 'Information')
}

# Fenster: "Stell im OSD X ein" mit Weiter / Abbrechen
function Ask-Step([string]$Mode, [int]$Index, [int]$Total) {
    $f = New-Object System.Windows.Forms.Form
    $f.Text = (T 'Title')
    $f.TopMost = $true
    $f.FormBorderStyle = 'FixedDialog'
    $f.MaximizeBox = $false
    $f.MinimizeBox = $false
    $f.StartPosition = 'CenterScreen'
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    $f.ClientSize = New-Object System.Drawing.Size(520, 200)

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = (T 'StepLabel') -f $Index, $Total, $Mode
    $lbl.Location = New-Object System.Drawing.Point(14, 12)
    $lbl.Size = New-Object System.Drawing.Size(492, 120)
    $f.Controls.Add($lbl)

    $ok = New-Object System.Windows.Forms.Button
    $ok.Text = (T 'Next')
    $ok.Size = New-Object System.Drawing.Size(120, 36)
    $ok.Location = New-Object System.Drawing.Point(254, 146)
    $ok.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $f.Controls.Add($ok)
    $f.AcceptButton = $ok

    $cancel = New-Object System.Windows.Forms.Button
    $cancel.Text = (T 'Abort')
    $cancel.Size = New-Object System.Drawing.Size(120, 36)
    $cancel.Location = New-Object System.Drawing.Point(386, 146)
    $cancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $f.Controls.Add($cancel)
    $f.CancelButton = $cancel

    $r = $f.ShowDialog()
    $f.Dispose()
    return ($r -eq [System.Windows.Forms.DialogResult]::OK)
}

# ----------------------------------------------------------------- Start
if (-not [HkcRead]::Connect($MonitorEdid)) {
    Show-Info (T 'NotFound')
    exit 1
}

Show-Info ((T 'Intro') -f $Steps.Count)

$snapshots = [ordered]@{}
$supported = $null

for ($i = 0; $i -lt $Steps.Count; $i++) {
    $mode = $Steps[$i]
    if (-not (Ask-Step $mode ($i + 1) $Steps.Count)) {
        [HkcRead]::Release()
        Show-Info (T 'Aborted')
        exit 0
    }
    Start-Sleep -Milliseconds 500
    $snap = @{}
    if ($null -eq $supported) {
        # Erster Durchgang: alle 256 Register, je 2 Versuche
        Write-Host ((T 'ReadAll') -f $mode)
        $supported = New-Object System.Collections.Generic.List[int]
        for ($c = 0; $c -le 255; $c++) {
            $v = [HkcRead]::Read([byte]$c, 2)
            if ($null -ne $v) { $supported.Add($c); $snap[$c] = $v }
        }
        Write-Host ((T 'Answering') -f $supported.Count)
    } else {
        Write-Host ((T 'ReadSome') -f $supported.Count, $mode)
        foreach ($c in $supported) {
            $v = [HkcRead]::Read([byte]$c, 3)
            if ($null -eq $v) { $v = '-' }
            $snap[$c] = $v
        }
    }
    $snapshots[$mode] = $snap
}

$caps = [HkcRead]::Capabilities()
[HkcRead]::Release()

# ----------------------------------------------------------------- Bericht
$out = New-Object System.Collections.Generic.List[string]
$out.Add('HKC Register-Scan  ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$out.Add('')
$out.Add('Capabilities:')
$out.Add($caps)
$out.Add('')
$header = 'Code  ' + (($Steps | ForEach-Object { $_.PadRight(14) }) -join '')
$out.Add('=== Register, die sich zwischen den Modi unterscheiden (Wert/Maximum) ===')
$out.Add($header)
$changed = 0
foreach ($c in $supported) {
    $vals = @($Steps | ForEach-Object { [string]$snapshots[$_][$c] })
    $distinct = @($vals | Select-Object -Unique)
    if ($distinct.Count -gt 1) {
        $changed++
        $out.Add(('{0:X2}    ' -f $c) + (($vals | ForEach-Object { $_.PadRight(14) }) -join ''))
    }
}
if ($changed -eq 0) { $out.Add('(keine)') }
$out.Add('')
$out.Add('=== Alle antwortenden Register ===')
$out.Add($header)
foreach ($c in $supported) {
    $vals = @($Steps | ForEach-Object { [string]$snapshots[$_][$c] })
    $out.Add(('{0:X2}    ' -f $c) + (($vals | ForEach-Object { $_.PadRight(14) }) -join ''))
}
Set-Content -Path $ReportPath -Value $out -Encoding UTF8

Show-Info ((T 'Done') -f $supported.Count, $changed, $ReportPath)
