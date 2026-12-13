#!/bin/bash
set -euo pipefail

if (( EUID == 0 )); then
    echo 'Bitte als Desktop-Benutzer ohne sudo starten.' >&2
    exit 1
fi
if [[ $(findmnt -n -o FSTYPE /) == overlay ]]; then
    echo 'Zuerst in den Schreibmodus wechseln und neu starten.' >&2
    exit 1
fi
script_dir=$(cd -- "$(dirname -- "$0")" && pwd)

case ${1:-} in
    ""|--update) ;;
    *) echo "Aufruf: bash kiosk-setup.sh [--update]"; exit 2 ;;
esac
if [[ $(uname -r) != *-2712 ]] || ! grep -qw splash /boot/firmware/cmdline.txt; then
    echo 'Pi-5-Kernel 2712 und aktiver Boot-Splash erforderlich. Prüfe raspi-config.' >&2
    exit 1
fi
read -rp 'Tools for Autodarts für alle Chromium-Profile installieren? [j/N] ' ext
read -rp 'Squeekboard über Vollbildfenstern anzeigen? [j/N] ' osk
read -rp 'Diesem Benutzer beide Moduswechsel mit Neustart ohne Passwort erlauben? [j/N] ' pw
read -rp 'Drehung [0/90/180/270, Enter = aktuelle übernehmen]: ' rotation
case $rotation in ""|0|90|180|270) ;; *) echo "Ungültige Drehung"; exit 2 ;; esac

sudo apt update
sudo apt install -y chromium overlayroot curl python3 python3-pil wlr-randr wlopm pcmanfm plymouth plymouth-themes
if [[ ${1:-} != --update ]]; then
    installer=$(mktemp)
    trap 'rm -f -- "$installer"' EXIT
    curl -fsSL https://autodarts.sh -o "$installer"
    bash "$installer" --headless
fi
tools=$HOME/kiosk-tools
mkdir -p "$tools" "$HOME/Desktop"
sudo install -m755 "$script_dir/autodarts-mode" /usr/local/sbin/autodarts-mode
for mode in rw ro; do
    cat > "$tools/set-$mode.sh" <<EOF
#!/bin/sh
exec /usr/bin/sudo /usr/local/sbin/autodarts-mode $mode
EOF
    chmod +x "$tools/set-$mode.sh"
done

echo "🖥️ Writing desktop shortcuts..."
cat > ~/Desktop/Wechsle-in-Schreibmodus.desktop <<EOF
[Desktop Entry]
Type=Application
Name=📝 In Schreibmodus wechseln
Exec="$HOME/kiosk-tools/set-rw.sh"
Icon=system-run
Terminal=true
EOF

cat > ~/Desktop/Wechsle-in-ReadOnly.desktop <<EOF
[Desktop Entry]
Type=Application
Name=🔒 In Nur-Lesen-Modus wechseln
Exec="$HOME/kiosk-tools/set-ro.sh"
Icon=system-lock-screen
Terminal=true
EOF

chmod +x ~/Desktop/Wechsle-in-*.desktop

echo "Configuring Chromium autostart..."
install -m 755 "$script_dir/start-autodarts.py" "$HOME/kiosk-tools/start-autodarts.py"
mkdir -p "$HOME/.config/autostart"
cat > "$HOME/.config/autostart/autodarts.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Autodarts
Exec="$HOME/kiosk-tools/start-autodarts.py"
X-GNOME-Autostart-enabled=true
EOF

for file in display.py display-setup.sh boot.sh winmau.jpg; do
    install -m644 "$script_dir/$file" "$tools/$file"
done
install -m644 "$script_dir/warten.html" "$tools/autodarts-warten.html"
yesno() { case "$1" in j|J|y|Y) echo y ;; *) echo n ;; esac; }
extension=$(yesno "$ext") keyboard=$(yesno "$osk") passwordless=$(yesno "$pw") bash "$script_dir/extras.sh"
bash "$tools/display-setup.sh" "${rotation:-auto}"
echo 'Board einrichten: ~/.local/bin/autodarts'
echo 'Im Abschnitt Service den automatischen Start aktivieren, dann neu starten.'
