#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if (( EUID == 0 )) || [[ $(findmnt -no FSTYPE /) == overlay ]]; then
    echo "Als Desktop-Benutzer im Schreibmodus starten." >&2
    exit 1
fi
export XDG_RUNTIME_DIR="/run/user/$(id -u)"
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}"
export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
export DISPLAY="${DISPLAY:-:0}"
if [[ $# == 0 ]]; then
    read -rp 'Drehung [0/90/180/270, Enter = aktuelle übernehmen]: ' rotation
else
    rotation=$1
fi
case $rotation in ""|auto|0|90|180|270) ;; *) echo "Ungültige Drehung"; exit 2 ;; esac
python3 display.py "${rotation:-auto}"
pcmanfm --set-wallpaper="$PWD/winmau.png" --wallpaper-mode=fit
auto="$HOME/.config/autostart"
mkdir -p "$auto"
# Replace the older fixed 270-degree watcher if present.
if [[ -f $auto/autodarts-portrait.desktop ]]; then
    mv "$auto/autodarts-portrait.desktop" "$auto/autodarts-portrait.desktop.bak-$(date +%s)"
fi
cat > "$auto/autodarts-display.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Autodarts Display
Exec=/usr/bin/python3 "$PWD/display.py" watch
EOF
sudo bash ./boot.sh
echo 'Nach dem Neustart werden Bootbild und Ausrichtung gemeinsam aktiv.'
