#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
kernel=$(uname -r)
[[ $kernel == *-2712 ]] || { echo "Pi-5-Kernel 2712 erforderlich."; exit 1; }
fw=/boot/firmware
mountpoint -q "$fw"
themes=/usr/share/plymouth/themes
dest=$themes/winmau
backup=$(mktemp -d /var/backups/autodarts-boot.XXXXXXXX)
echo "Sicherung: $backup"
cp -p /etc/plymouth/plymouthd.conf "$fw/config.txt" "$fw/initramfs_2712" "/boot/initrd.img-$kernel" "$backup/"
if [[ -d $dest ]]; then cp -a "$dest" "$backup/"; fi
rollback() {
    echo 'Fehler beim Einrichten des Bootbildes. Stelle Sicherung wieder her.' >&2
    cp "$backup/plymouthd.conf" /etc/plymouth/
    cp "$backup/initrd.img-$kernel" /boot/
    cp "$backup/"{initramfs_2712,config.txt} "$fw/"
    if [[ -d $backup/winmau ]]; then cp -a "$backup/winmau/." "$dest/"; fi
    sync
}
trap rollback ERR
install -d "$dest"
install -m644 splash.png "$dest/splash.png"
cat > "$dest/winmau.plymouth" <<EOF
[Plymouth Theme]
Name=Winmau Autodarts
ModuleName=script
[script]
ImageDir=$dest
ScriptFile=$dest/winmau.script
EOF
cat > "$dest/winmau.script" <<'EOF'
if (Plymouth.GetMode() != "shutdown") {
    image = Image("splash.png");
    sprite = Sprite(image.Scale(Window.GetWidth(), Window.GetHeight()));
    sprite.SetPosition(0, 0, -100);
}
EOF
plymouth-set-default-theme winmau
update-initramfs -u -k "$kernel"
cmp "/boot/initrd.img-$kernel" "$fw/initramfs_2712"
lsinitramfs "$fw/initramfs_2712" > "$backup/contents"
for file in splash.png winmau.script winmau.plymouth; do
    grep -Fx "usr/share/plymouth/themes/winmau/$file" "$backup/contents"
done
if ! grep -qx 'disable_splash=1' "$fw/config.txt"; then
    printf '\n[all]\ndisable_splash=1\n' >> "$fw/config.txt"
fi
sync
