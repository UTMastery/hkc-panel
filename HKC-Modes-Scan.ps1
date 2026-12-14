# =============================================================================
#  HKC-Modes-Scan.ps1  -  Findet die per DDC/CI waehlbaren Szenario-Modi des
#  HKC G27M7 Pro und ordnet sie den Namen im OSD zu.
#
#  Ausfuehren (Windows-HDR vorher AUS, Win+Alt+B):
#    Scan-Modes.cmd doppelklicken
#
#  Ergebnis: hkc-modes.json neben dem Skript. Das HKC Panel liest die Datei beim
#  Start und zeigt danach alle gefundenen Modi mit ihren OSD-Namen.
# =============================================================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$MonitorEdid = 'HKC2727'
$Dir         = $PSScriptRoot
$JsonPath    = Join-Path $Dir 'hkc-modes.json'
$LogPath     = Join-Path $Dir 'modes-scan-log.txt'
$PanelPath   = Join-Path $Dir 'HKC-Panel.ps1'
$OsdNames    = @('Standard', 'FPS', 'RPG', 'RCG', 'Movie', 'Eyesaver', 'E-Book', 'DCI-P3', 'sRGB', 'Adobe RGB')

# ----------------------------------------------------------------- Sprache: Deutsch oder Englisch, nach Windows-Anzeigesprache
$Lang = if ((Get-UICulture).TwoLetterISOLanguageName -eq 'de') { 'de' } else { 'en' }
function T([string]$Key) { return $Texts[$Lang][$Key] }
$Texts = @{
    de = @{
        Title      = 'HKC Szenario-Modi'
        FormTitle  = 'HKC Szenario-Modi zuordnen'
        AskLabel   = "Modus {0} von {1} ist jetzt aktiv (Testwert {2}).`r`n`r`n1. Am Monitor das OSD öffnen und unter «Szenario-Modus» nachschauen, welcher Modus ausgewählt ist.`r`n2. OSD wieder schliessen.`r`n3. Hier denselben Namen anklicken."
        Skip       = 'Nicht sicher – überspringen'
        Abort      = 'Abbrechen'
        NotFound   = 'Der HKC-Monitor wurde nicht gefunden oder antwortet nicht über DDC/CI.'
        NoMode     = 'Der Monitor liefert keinen Bildmodus-Wert. Ist Windows-HDR aus (Win+Alt+B)?'
        Intro      = "Gleich werden nacheinander mögliche Szenario-Modi getestet. Der Bildschirm wechselt dabei ein paar Mal kurz das Aussehen, das ist normal.`r`n`r`nWindows-HDR muss aus sein (Win+Alt+B).`r`n`r`nDauer: ca. 30 Sekunden, danach ordnest du die gefundenen Modi zu."
        NoneAccept = 'Die Firmware hat keinen Modus-Wert angenommen. Nichts geändert.'
        Aborted    = 'Abgebrochen. Am Panel wurde nichts geändert.'
        Done       = "Fertig. {0} Modi zugeordnet:`r`n{1}`r`n`r`nDas HKC Panel wurde neu gestartet und zeigt sie jetzt an."
    }
    en = @{
        Title      = 'HKC scene modes'
        FormTitle  = 'Assign HKC scene modes'
        AskLabel   = "Mode {0} of {1} is now active (test value {2}).`r`n`r`n1. Open the OSD on the monitor and check which mode is selected under 'Scene mode'.`r`n2. Close the OSD again.`r`n3. Click the same name here."
        Skip       = 'Not sure – skip'
        Abort      = 'Cancel'
        NotFound   = 'The HKC monitor was not found or does not respond via DDC/CI.'
        NoMode     = 'The monitor does not report a picture mode value. Is Windows HDR off (Win+Alt+B)?'
        Intro      = "Possible scene modes will now be tested one after another. The screen will change its look a few times, this is normal.`r`n`r`nWindows HDR must be off (Win+Alt+B).`r`n`r`nDuration: about 30 seconds, then you assign the modes that were found."
        NoneAccept = 'The firmware did not accept any mode value. Nothing was changed.'
        Aborted    = 'Cancelled. Nothing was changed in the panel.'
        Done       = "Done. {0} modes assigned:`r`n{1}`r`n`r`nHKC Panel has been restarted and now shows them."
    }
}

$cs = @'
using System;
using System.Runtime.InteropServices;
using System.Threading;

public static class HkcScan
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

    public static int Get(byte code)
    {
        if (!_connected) return -1;
        for (int attempt = 0; attempt < 3; attempt++)
        {
            uint typ, cur, mx;
            if (GetVCPFeatureAndVCPFeatureReply(_handle, code, out typ, out cur, out mx) && mx > 0) return (int)cur;
            Thread.Sleep(60);
        }
        return -1;
    }

    public static bool Set(byte code, int value)
    {
        if (!_connected) return false;
        for (int attempt = 0; attempt < 3; attempt++)
        {
            if (SetVCPFeature(_handle, code, (uint)value)) return true;
            Thread.Sleep(60);
        }
        return false;
    }
}
'@
Add-Type -TypeDefinition $cs

function Write-ScanLog([string]$Text) {
    $line = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '  ' + $Text
    Write-Host $line
    try { Add-Content -Path $LogPath -Value $line } catch { }
}

function Show-Info([string]$Text) {
    [void][System.Windows.Forms.MessageBox]::Show($Text, (T 'Title'), 'OK', 'Information')
}

# Fragt, welcher OSD-Modus gerade aktiv ist. Rueckgabe: Name, '' (ueberspringen) oder $null (abbrechen)
function Ask-Mode([int]$Value, [int]$Index, [int]$Total, $Taken) {
    $script:choice = $null
    $f = New-Object System.Windows.Forms.Form
    $f.Text = (T 'FormTitle')
    $f.TopMost = $true
    $f.FormBorderStyle = 'FixedDialog'
    $f.MaximizeBox = $false
    $f.MinimizeBox = $false
    $f.StartPosition = 'CenterScreen'
    $f.AutoScaleMode = 'Dpi'
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    $f.ClientSize = New-Object System.Drawing.Size(600, 300)

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = (T 'AskLabel') -f $Index, $Total, $Value
    $lbl.Location = New-Object System.Drawing.Point(14, 12)
    $lbl.Size = New-Object System.Drawing.Size(572, 110)
    $f.Controls.Add($lbl)

    for ($i = 0; $i -lt $OsdNames.Count; $i++) {
        $name = $OsdNames[$i]
        $b = New-Object System.Windows.Forms.Button
        $b.Text = $name
        $b.Tag = $name
        $b.Size = New-Object System.Drawing.Size(108, 36)
        $b.Location = New-Object System.Drawing.Point([int](14 + ($i % 5) * 116), [int](130 + [Math]::Floor($i / 5) * 44))
        $b.Enabled = -not ($Taken -contains $name)
        $b.Add_Click({
            param($s, $e)
            $script:choice = [string]$s.Tag
            $s.FindForm().Close()
        })
        $f.Controls.Add($b)
    }

    $skip = New-Object System.Windows.Forms.Button
    $skip.Text = (T 'Skip')
    $skip.Size = New-Object System.Drawing.Size(230, 36)
    $skip.Location = New-Object System.Drawing.Point(14, 244)
    $skip.Add_Click({ param($s, $e); $script:choice = ''; $s.FindForm().Close() })
    $f.Controls.Add($skip)

    $abort = New-Object System.Windows.Forms.Button
    $abort.Text = (T 'Abort')
    $abort.Size = New-Object System.Drawing.Size(120, 36)
    $abort.Location = New-Object System.Drawing.Point(466, 244)
    $abort.Add_Click({ param($s, $e); $script:choice = $null; $s.FindForm().Close() })
    $f.Controls.Add($abort)

    [void]$f.ShowDialog()
    $f.Dispose()
    return $script:choice
}

# ----------------------------------------------------------------- Start
Write-ScanLog '=== Scan gestartet ==='
if (-not [HkcScan]::Connect($MonitorEdid)) {
    Show-Info (T 'NotFound')
    exit 1
}
$orig = [HkcScan]::Get(0xDC)
Write-ScanLog ('Aktueller Modus-Wert: ' + $orig)
if ($orig -lt 0) {
    Show-Info (T 'NoMode')
    [HkcScan]::Release()
    exit 1
}

Show-Info (T 'Intro')

# Phase 1: welche Werte nimmt die Firmware an?
$candidates = @(0..15) + @(0xF0..0xFF)
$accepted = New-Object System.Collections.Generic.List[int]
foreach ($v in $candidates) {
    [void][HkcScan]::Set(0xDC, $v)
    Start-Sleep -Milliseconds 700
    $r = [HkcScan]::Get(0xDC)
    $ok = ($r -eq $v)
    Write-ScanLog ('Test {0,3}: gelesen {1,3}  {2}' -f $v, $r, $(if ($ok) { 'ANGENOMMEN' } else { '-' }))
    if ($ok) { $accepted.Add($v) }
}
Write-ScanLog ('Angenommene Werte: ' + ($accepted -join ', '))

if ($accepted.Count -eq 0) {
    [void][HkcScan]::Set(0xDC, $orig)
    [HkcScan]::Release()
    Show-Info (T 'NoneAccept')
    exit 1
}

# Phase 2: Zuordnung zu den OSD-Namen
$map = @{}
$taken = New-Object System.Collections.Generic.List[string]
$aborted = $false
for ($i = 0; $i -lt $accepted.Count; $i++) {
    $v = $accepted[$i]
    [void][HkcScan]::Set(0xDC, $v)
    Start-Sleep -Milliseconds 800
    $name = Ask-Mode $v ($i + 1) $accepted.Count $taken
    if ($null -eq $name) { $aborted = $true; break }
    if ($name -ne '') {
        $map[$name] = $v
        $taken.Add($name)
        Write-ScanLog ('Wert {0} = {1}' -f $v, $name)
    } else {
        Write-ScanLog ('Wert {0} übersprungen' -f $v)
    }
}

# Ursprünglichen Modus wiederherstellen
[void][HkcScan]::Set(0xDC, $orig)
Start-Sleep -Milliseconds 500
[HkcScan]::Release()
Write-ScanLog ('Ursprünglicher Modus wiederhergestellt: ' + $orig)

if ($aborted -or $map.Count -eq 0) {
    Write-ScanLog 'Abgebrochen oder nichts zugeordnet - hkc-modes.json nicht geschrieben.'
    Show-Info (T 'Aborted')
    exit 0
}

# In OSD-Reihenfolge speichern
$list = New-Object System.Collections.Generic.List[object]
foreach ($n in $OsdNames) {
    if ($map.ContainsKey($n)) { $list.Add([pscustomobject]@{ Text = $n; Value = [int]$map[$n] }) }
}
$json = ConvertTo-Json -InputObject @($list.ToArray())
Set-Content -Path $JsonPath -Value $json -Encoding UTF8
Write-ScanLog ('Gespeichert: ' + $JsonPath)

# HKC Panel neu starten, damit es die Modi übernimmt
$panelProcs = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*HKC-Panel.ps1*' })
foreach ($p in $panelProcs) { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 1
Start-Process -FilePath (Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe') `
    -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $PanelPath + '"') -WindowStyle Hidden
Write-ScanLog 'HKC Panel neu gestartet.'

$names = ($list | ForEach-Object { $_.Text }) -join ', '
Show-Info ((T 'Done') -f $list.Count, $names)
