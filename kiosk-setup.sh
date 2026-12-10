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

echo "🔧 Installing required packages..."
sudo apt update
sudo apt install -y chromium overlayroot curl python3 wlr-randr

echo "Installing stable Autodarts headless..."
installer=$(mktemp)
trap 'rm -f -- "$installer"' EXIT
curl -fsSL https://autodarts.sh -o "$installer"
bash "$installer" --headless

echo "📁 Creating directories..."
mkdir -p ~/kiosk-tools
mkdir -p ~/Desktop

echo "💾 Writing scripts..."
cat > ~/kiosk-tools/set-rw.sh << 'EOF'
#!/bin/bash
REAL_CMDLINE="/boot/firmware/cmdline.txt"
sudo mount -o remount,rw /boot/firmware
line=$(grep -v '^$' "$REAL_CMDLINE" | tr -d '\n' | sed 's/overlayroot=[^ ]*//g' | sed 's/  */ /g' | sed 's/ *$//')
line="${line} overlayroot=disabled"
echo "$line" | sudo tee "$REAL_CMDLINE" > /dev/null
sudo reboot
EOF

cat > ~/kiosk-tools/set-ro.sh << 'EOF'
#!/bin/bash
REAL_CMDLINE="/boot/firmware/cmdline.txt"
sudo mount -o remount,rw /boot/firmware
line=$(grep -v '^$' "$REAL_CMDLINE" | tr -d '\n' | sed 's/overlayroot=[^ ]*//g' | sed 's/  */ /g' | sed 's/ *$//')
line="${line} overlayroot=tmpfs"
echo "$line" | sudo tee "$REAL_CMDLINE" > /dev/null
sudo reboot
EOF

chmod +x ~/kiosk-tools/set-*.sh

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

echo 'Board einrichten: ~/.local/bin/autodarts'
echo 'Im Abschnitt Service den automatischen Start aktivieren, dann neu starten.'
