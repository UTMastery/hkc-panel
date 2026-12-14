# HKC Panel

A small, free Windows tray tool to control the **HKC G27M7 Pro** monitor from the PC via DDC/CI. No more fiddling with the OSD joystick for brightness, colour temperature or input.

> Unofficial community tool. Not affiliated with or endorsed by HKC. Use at your own risk.

*Deutsche Kurzanleitung weiter unten.*

## Features

- **Global hotkeys** with an on-screen indicator
  | Hotkey | Action |
  |---|---|
  | `Ctrl+Alt+F9` / `Ctrl+Alt+F10` | Brightness −10 / +10 |
  | `Ctrl+Alt+F11` / `Ctrl+Alt+F12` | Brightness 30 / 80 |
  | `Ctrl+Alt+S` | Split the monitor: pin the active and the next window left/right; press again to restore |
- **Panel** (left-click the black sun icon in the tray): brightness, contrast, scene mode, colour temperature (Standard / Warm / Cool / User), RGB gain, input (HDMI 1 / HDMI 2 / DP / USB-C)
- Reads all values live from the monitor, so changes made in the OSD are picked up
- RGB sliders automatically switch the monitor to the *User* colour temperature (the only preset in which the firmware accepts RGB values) and, if necessary, back to the *Standard* scene mode
- Autostart with Windows (can be switched off in the tray menu)
- English or German user interface, chosen automatically from the Windows display language
- Plain PowerShell 5.1 + .NET, nothing to install, no admin rights needed

## Requirements

- Windows 10 or 11
- HKC G27M7 Pro, connected via USB-C, DisplayPort or HDMI
- DDC/CI working (on the G27M7 Pro it is always on, there is no OSD switch)
- **Windows HDR off** for colour settings: in HDR mode the monitor locks most picture settings

## Installation

1. Download this repository (green **Code** button → **Download ZIP**) and unzip it to a permanent place, e.g. `C:\Tools\HKC-Panel`. The folder must stay there after installing.
2. Double-click **`Install.cmd`**. This creates a Start-menu entry and an autostart entry and starts the panel.
3. The black sun appears in the tray (possibly under `^`).

To remove it: double-click **`Uninstall.cmd`**, then delete the folder.

If Windows SmartScreen warns about the `.cmd` file: *More info → Run anyway*. You can read every line of the scripts before running them.

## What the G27M7 Pro firmware supports via DDC/CI

Found by scanning all 256 VCP registers (`Scan-Register.cmd`):

| VCP | Function | Notes |
|---|---|---|
| `10` | Brightness | stored separately per scene mode |
| `12` | Contrast | |
| `14` | Colour temperature | `05` Warm, `08` Cool, `0B` Standard, `0C` User (not MCCS-conform) |
| `16/18/1A` | RGB gain | only accepted in colour temperature *User* (`0C`) |
| `60` | Input | `05` HDMI 1, `06` HDMI 2, `07` DP, `08` USB-C |
| `DC` | Scene mode | only `00` (Standard), `03` (Movie) and `05` (a game mode not shown in the OSD list). `02` is advertised but rejected. |

**Limitation:** the OSD scene modes FPS, RPG, RCG, Eyesaver, E-Book, DCI-P3, sRGB and Adobe RGB cannot be selected via DDC/CI with the current firmware. This has been reported to HKC.

## Other HKC models

The tool may work with other HKC monitors. Change `$MonitorEdid` at the top of `HKC-Panel.ps1` to your monitor's short ID (shown in *Settings → System → Display → Advanced display*, or in Device Manager under the monitor's hardware ID, e.g. `HKC2727`).

Then use the two helper scripts:
- **`Scan-Modes.cmd`**: tests which scene-mode values the firmware accepts and lets you name them as in your OSD. The result is saved to `hkc-modes.json` and used by the panel.
- **`Scan-Register.cmd`**: read-only. You switch scene modes in the OSD, it reads all registers and writes a comparison to `register-scan.txt`.

## Troubleshooting

- The panel writes a log to `panel-log.txt` next to the script.
- "Monitor not responding": check that the monitor is connected and Windows HDR is off, then restart the panel (right-click the tray icon → *Exit*, then start *HKC Panel* from the Start menu).

---

## Deutsch – Kurzanleitung

Kostenloses Tray-Programm zur Steuerung des **HKC G27M7 Pro** über DDC/CI: Helligkeit per Hotkey, Kontrast, Szenario-Modus, Farbtemperatur, RGB und Eingang, ohne OSD-Joystick. Die Oberfläche erscheint automatisch auf Deutsch, wenn Windows auf Deutsch eingestellt ist.

1. Ordner an einen festen Ort entpacken, z. B. `C:\Tools\HKC-Panel`.
2. **`Install.cmd`** doppelklicken.
3. Schwarze Sonne im Tray anklicken.

Entfernen: **`Uninstall.cmd`** doppelklicken, dann den Ordner löschen.

Für Farbeinstellungen muss Windows-HDR aus sein (`Win+Alt+B`). Inoffizielles Community-Tool, nicht von HKC.

## License

MIT, see [LICENSE](LICENSE).
