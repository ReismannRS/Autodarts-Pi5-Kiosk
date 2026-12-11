# Autodarts Pi5 Kiosk

Autodarts läuft auf dem Raspberry Pi 5 als Headless-Boardsoftware. Beim Desktop-Login öffnet Chromium die Loginseite von Autodarts Play im normalen Vollbild. Mit **F11** kannst du jederzeit zwischen Fenster und Vollbild wechseln.

## Neuinstallation

Voraussetzungen sind Raspberry Pi OS 64 Bit mit Desktop (Bookworm mit Wayland/labwc), eine Internetverbindung und ein Benutzer mit sudo-Rechten. Der Desktop muss für einen automatischen Start nach dem Einschalten auf **Desktop-Autologin** eingestellt sein. Die Installation und die erste Einrichtung erfolgen im Schreibmodus.

Als **Desktop-Benutzer** lokal oder per SSH:

```bash
git clone https://github.com/ReismannRS/Autodarts-Pi5-Kiosk.git
cd Autodarts-Pi5-Kiosk
bash kiosk-setup.sh
```

Der Installer installiert Chromium und ruft den [offiziellen Autodarts-Installer](https://autodarts.com/downloads) mit `--headless` für den angemeldeten Benutzer auf. Damit wird bei jeder Neuinstallation die aktuell angebotene stabile Version bezogen.

1. Starte die Board-Einrichtung mit `~/.local/bin/autodarts`. Melde dich an, ordne dein Board zu und richte die Kameras ein.
2. Aktiviere im Abschnitt **Service** die Option **Run as a service**. Falls Autodarts einen zusätzlichen Befehl für den Systemstart anzeigt, führe ihn aus. [Headless-Anleitung](https://docs.autodarts.com/getting-started/detection/headless-installation/)
3. Starte den Pi mit `sudo reboot` neu. Melde dich im Chromium-Fenster bei Autodarts Play an. Wenn du die Zugangsdaten per Touch ausfüllen möchtest, bestätige **Passwort speichern** im Schreibmodus. Chromium verwendet für das Profil `~/.config/autodarts-kiosk` die Option `--password-store=basic`. Damit entfällt die Schlüsselbund-Abfrage beim Browserstart. Wer das Profil lesen kann, kann gespeicherte Passwörter auslesen.
4. Starte im Schreibmodus erneut und prüfe die Anmeldung per Touch. Prüfe das Board, die Anzeige und die Touch-Ecken, bevor du den Nur-Lesen-Modus aktivierst.

Bei einem bestehenden System mit Autodarts 0.x zuerst die Migration in der Headless-Anleitung beachten. Zwei gleichzeitig laufende Board-Dienste können dieselben Kameras beanspruchen.

## Bildschirm, Touch und Ton

Schließe Monitor und USB-Touch vor der Desktop-Anmeldung an. Unter labwc ordnet der Starter einen **ELAN Touchscreen** dem einzigen verbundenen HDMI-Ausgang zu, auch am zweiten Micro-HDMI-Port. Bei mehreren HDMI-Monitoren bleibt die manuelle Zuordnung erhalten. Die erste Änderung einer vorhandenen Benutzerkonfiguration erzeugt daneben die Sicherung `rc.xml.before-autodarts`. Nach einem Portwechsel erneut am Desktop anmelden.

Beim Start liest der Starter unter Wayland mit `wlr-randr` die aktuelle Auflösung, Drehung und Skalierung aus. Bei einem aktiven Bildschirm startet Chromium an Position 0,0 mit der passenden Fenstergröße. Bei 1920 × 1080, 270° und Skalierung 1 ergibt das **1080 × 1920**. Bei mehreren aktiven Bildschirmen oder fehlenden Angaben bestimmt Chromium die Größe selbst. Nach einer Änderung der Drehung Chromium neu starten.

Die native Auflösung kommt vom Monitor. Beim getesteten 16-Zoll-Monitor sind das **1920 × 1200 bei 60 Hz**. Für Hochformat in den Desktop-Bildschirmeinstellungen je nach Montage **90° oder 270°** wählen. Bei 1024 × 768 und „Schein-Ausgabe“ den eingeschalteten Monitor, das HDMI-Kabel und den zweiten HDMI-Port prüfen. Über SSH zeigt dieser Befehl im beschriebenen Setup Auflösung und Drehung:

```bash
XDG_RUNTIME_DIR="/run/user/$(id -u)" WAYLAND_DISPLAY=wayland-0 wlr-randr
```

## Schreibschutz und Updates

Die Desktop-Schalter **In Schreibmodus wechseln** und **In Nur-Lesen-Modus wechseln** starten den Pi jeweils neu. Im Nur-Lesen-Modus gehen Änderungen beim Neustart verloren. Für Kalibrierung, Anmeldungen und dauerhafte Updates zuerst in den Schreibmodus wechseln. Die Boardsoftware lässt sich dort mit `~/.local/bin/autodarts update` aktualisieren.

## Lizenz

MIT License
