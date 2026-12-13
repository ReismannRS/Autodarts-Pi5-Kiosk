#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tools=$HOME/kiosk-tools
mkdir -p "$HOME/.config/autostart" "$tools/osk"
if [[ $extension == y ]]; then
    id=oolfddhehmbpdnlmoljmllcdggmkgihh
    file=/usr/share/chromium/extensions/$id.json
    if ! sudo test -e "$file"; then
        sudo install -D -m644 tools.json "$file"
    fi
fi
if [[ $keyboard == y ]]; then
    sudo apt install -y squeekboard gcc pkg-config libgtk-3-dev
    if [[ -x /usr/bin/sbtest ]]; then
        cc -shared -fPIC -O2 overlay.c -o "$tools/osk/overlay.so" $(pkg-config --cflags --libs gtk+-3.0)
        desktop=$HOME/.config/autostart/squeekboard.desktop
        if [[ -f $desktop && ! -f $desktop.before-autodarts ]]; then
            cp -p "$desktop" "$desktop.before-autodarts"
        fi
        cat > "$desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Squeekboard
Exec=/usr/bin/env "GTK_MODULES=$tools/osk/overlay.so" /usr/bin/sbtest
NoDisplay=true
EOF
    else
        echo 'sbtest fehlt. Die vorhandene Tastaturkonfiguration bleibt erhalten.' >&2
    fi
fi
if [[ $passwordless == y ]]; then
    rule=$(mktemp)
    trap 'rm -f -- "$rule"' EXIT
    printf '#%s ALL=(root) NOPASSWD: /usr/local/sbin/autodarts-mode ro, /usr/local/sbin/autodarts-mode rw\n' "$(id -u)" > "$rule"
    sudo visudo -cf "$rule"
    sudo install -m440 "$rule" /etc/sudoers.d/99-autodarts-mode
fi
