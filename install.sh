#!/bin/sh
# Install AOC Light Sync for this user: command in ~/.local/bin, icon, and an entry in the app menu.
#   sh install.sh             install
#   sh install.sh --autostart also start syncing when you log in (no window)
set -e
HERE=$(cd "$(dirname "$0")" && pwd)

# USB permission rule, so the app can reach the light controller without root (asks for your password once)
RULE=/etc/udev/rules.d/60-aoc-lightfx.rules
if ! cmp -s "$HERE/60-aoc-lightfx.rules" "$RULE"; then
    echo "Installing the USB permission rule (needs sudo)..."
    sudo install -m 644 "$HERE/60-aoc-lightfx.rules" "$RULE"
    sudo udevadm control --reload
    sudo udevadm trigger --subsystem-match=usb --attr-match=idVendor=05f6
fi
BIN="$HOME/.local/bin"
APPS="$HOME/.local/share/applications"
ICONS="$HOME/.local/share/icons/hicolor/scalable/apps"
mkdir -p "$BIN" "$APPS" "$ICONS"
install -m 755 "$HERE/aoc-lightsync" "$BIN/aoc-lightsync"
install -m 644 "$HERE/aoc-lightsync.svg" "$ICONS/aoc-lightsync.svg"
rm -f "$APPS/aoc-lightsync.desktop"   # older name

# the file name matches the app id, so GNOME shows this icon for the window too
cat > "$APPS/io.github.aoc_lightsync.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=AOC Light Sync
Comment=Make the monitor's back lights follow the screen
Exec=$BIN/aoc-lightsync
Icon=aoc-lightsync
Terminal=false
Categories=Utility;
StartupNotify=true
DESK
touch "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
update-desktop-database "$APPS" 2>/dev/null || true

if [ "$1" = "--autostart" ]; then
    mkdir -p "$HOME/.config/autostart"
    sed "s|^Exec=.*|Exec=$BIN/aoc-lightsync --no-window|" "$APPS/io.github.aoc_lightsync.desktop" \
        > "$HOME/.config/autostart/io.github.aoc_lightsync.desktop"
    echo "Will also start syncing when you log in."
fi
echo "Installed. Open 'AOC Light Sync' from the app menu."
