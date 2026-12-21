# AOC Light Sync

Makes the RGB lights on the back of an **AOC AGON PRO AG276QZD2** follow what's on the screen, on Linux.

Each of the monitor's 47 lights takes the colour of the part of the screen nearest to it. Black on screen turns the lights off. When you stop, the monitor's own light effect comes back.

## How it works

The monitor's Light FX controller (USB `05f6:ac37`, an ENE chip) supports the standard **HID LampArray** protocol, the one behind Windows "Dynamic Lighting". It reports 47 full-RGB lamps with their positions and accepts updates every 20 ms. The app:

1. records the screen through the desktop's screen-sharing portal (GNOME Wayland, via PipeWire and GStreamer),
2. scales each frame down and gives every lamp a soft-weighted average of the screen area around its position, favouring vivid colours,
3. turns the monitor's own effects off (LampArray autonomous mode 0) and sends the colours with LampMultiUpdate reports over USB.

The ENE vendor registers (the Lian Li Uni Hub layout OpenRGB uses) only hold the on-screen menu's effect and a preset colour number, so they can't show arbitrary colours.

## Hardware specification

| | Required | Tested with |
|---|---|---|
| Monitor | AOC AGON PRO AG276QZD2 with Light FX | AG276QZD2 |
| Light controller | USB `05f6:ac37` "AGON3 AG276QZD2 Light FX Device" (ENE), HID LampArray on interface 1 | firmware `bcdDevice` 2.00 |
| Lamps | read from the device at start | 47 full-RGB lamps, minimum update interval 20 ms (max 50 updates/s) |
| USB connection | the monitor's **USB-B upstream cable** plugged into the PC (recommended: a SuperSpeed USB 3 port on the motherboard, see below) | rear USB 3 port on a Gigabyte B650 EAGLE (AMD xHCI), monitor hub linked at 5 Gb/s |
| PC | x86-64 Linux PC | AMD AM5 desktop |

> **Tested configuration only:** this has only been tested with the monitor plugged straight into a **SuperSpeed (USB 3) port on the motherboard's rear panel**. Other ports (front-panel, USB 2, an external hub) haven't been tested. They may well work too, but if the lights don't respond, try a rear SuperSpeed motherboard port first. The upstream cable itself is required: the Light FX controller sits behind the monitor's built-in USB hub, so without it the PC can't see the lights at all.

You can check the connection with `lsusb | grep 05f6` (should list the Light FX device) and `lsusb -t` (on a SuperSpeed port the monitor's hub shows `5000M` or higher).

## Software specification

| Component | Required | Tested with |
|---|---|---|
| OS | Linux with systemd-logind and udev | Bazzite (Fedora 45 base), kernel 7.3.9 |
| Desktop | Wayland session with xdg-desktop-portal ScreenCast (version 4+ for remembered screen choice) | GNOME Shell 51.2, xdg-desktop-portal 1.22.1, xdg-desktop-portal-gnome 51.0, ScreenCast portal v5 |
| Media | PipeWire and GStreamer 1.x with `pipewiresrc`, `videoconvert`, `videoscale`, `videorate`, `appsink` | PipeWire 1.6.12, GStreamer 1.28.9 |
| Python | Python 3.10+ | Python 3.15.3 |
| Python packages | `pyusb` (with libusb 1.0), `numpy`, PyGObject | pyusb 1.3.1, libusb 1.0.30, numpy 2.5.5, PyGObject 3.58.1 |
| Window toolkit | GTK 4.12+ and libadwaita 1.4+ (only for the window; `--no-window` doesn't need them) | GTK 4.24.2, libadwaita 1.10.0 |

On Bazzite and Fedora all of these come with the system. No internet connection is needed or used.

## Permission specification

| What | Why | How it's granted | Scope |
|---|---|---|---|
| **USB access to the light controller** | to send the colours | udev rule `/etc/udev/rules.d/60-aoc-lightfx.rules` tags USB device `05f6:ac37` with `uaccess`, so systemd-logind gives the user at the seat read/write access to it | only that one USB device, only for the logged-in user at the PC; installing the rule needs `sudo` once |
| **Taking the HID interface from the kernel** | the lamps are controlled through USB interface 1, which the kernel's `usbhid` driver normally holds | the app detaches `usbhid` from interface 1 while syncing and gives it back when it stops (its `/dev/hidrawN` node disappears meanwhile) | only interface 1 of the Light FX device; no other device is touched |
| **Screen capture** | to see the colours on screen | xdg-desktop-portal ScreenCast: GNOME asks which screen to share and shows the screen-sharing icon in the top bar while it runs | one screen, cursor hidden; frames stay in memory, scaled to 96×54, and are never saved or sent anywhere |
| **Remembered screen choice** | so it doesn't ask every time | a portal restore token in `~/.config/aoc-lightsync/restore-token` | delete it, or run `aoc-lightsync --forget-screen`, to be asked again |

The app runs as your normal user and never needs root while running. It doesn't write to the monitor's firmware or settings: when it stops, it hands control back (LampArray autonomous mode), and the monitor's own light effect comes back.

Files it installs or writes:

- `/etc/udev/rules.d/60-aoc-lightfx.rules` (the only system file)
- `~/.local/bin/aoc-lightsync`
- `~/.local/share/applications/io.github.aoc_lightsync.desktop`
- `~/.local/share/icons/hicolor/scalable/apps/aoc-lightsync.svg`
- `~/.config/aoc-lightsync/` (`lock`, `restore-token`)
- `~/.config/autostart/io.github.aoc_lightsync.desktop` (only with `--autostart`)

## Install

```sh
sh install.sh
```

This installs a USB permission rule (asks for your password once), puts `aoc-lightsync` in `~/.local/bin`, and adds **AOC Light Sync** with its icon to the app menu. Add `--autostart` to also start syncing at login.

## Use

Open **AOC Light Sync** from the app menu and press **Start**. The first time, GNOME asks which screen to share; pick the AOC monitor. The choice is remembered.

Stop with the **Stop** button, by closing the window, or from the screen-sharing icon in the top bar.

Command-line options:

| Option | What it does |
|---|---|
| `--no-window` | start syncing straight away, no window |
| `--single` | all lights one colour (screen average) |
| `--smooth 0.3` | 0.05 = very smooth, 1 = instant |
| `--saturation 1.4` | colour boost |
| `--brightness 1` | 0 to 1 |
| `--fps 30` | updates per second, max 50 |
| `--color ff8000` | one fixed colour until Ctrl+C |
| `--forget-screen` | ask again which screen to share |
| `--debug` | print the frame rate |

`lamparray_info.py` lists the lamps the controller reports, with their positions.

## License

MIT, see [LICENSE](LICENSE).
