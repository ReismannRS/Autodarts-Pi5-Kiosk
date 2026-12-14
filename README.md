# Autodarts Pi5 Kiosk

Autodarts läuft auf dem Raspberry Pi 5 als Headless-Boardsoftware. Das Winmau-Motiv erscheint beim Systemstart, auf dem Desktop und im Chromium-Vollbild. Ein Ladebalken zeigt die zehn Sekunden bis zur Weiterleitung zu Autodarts Play. Mit **F11** kannst du jederzeit zwischen Fenster und Vollbild wechseln.

## Neuinstallation

Voraussetzungen sind Raspberry Pi OS 64 Bit mit Desktop (Bookworm oder Trixie, Pi-5-Kernel 2712, Wayland/labwc, PCManFM und wlr-randr), eine Internetverbindung und ein Benutzer mit sudo-Rechten. Der Desktop muss für einen automatischen Start nach dem Einschalten auf **Desktop-Autologin** eingestellt sein. Die Installation und die erste Einrichtung erfolgen im Schreibmodus.

Aktiviere den grafischen Boot-Splash in `sudo raspi-config`. Melde dich auf dem Desktop mit genau einem aktiven HDMI-Monitor an. Führe die folgenden Befehle als **Desktop-Benutzer** lokal oder über SSH aus.

```bash
git clone https://github.com/ReismannRS/Autodarts-Pi5-Kiosk.git
cd Autodarts-Pi5-Kiosk
bash kiosk-setup.sh
```

### Bildschirmorientierung bei der Installation wählen

Nach den drei Ja/Nein-Fragen fragt der Installer bei Neuinstallation und Update nach der Drehung.

```text
Drehung [0/90/180/270, Enter = aktuelle übernehmen]:
```

**Ist der Desktop bereits richtig herum zu sehen?** Drücke einfach **Enter**. Der Installer übernimmt die aktuelle Drehung des angeschlossenen Monitors.

Andernfalls gib die Zahl ohne Gradzeichen ein und bestätige mit **Enter**. Die Zahl bezeichnet die gewünschte Gesamtdrehung. Schau von vorne auf den Monitor und orientiere dich an der Kante, die im normalen Querformat oben wäre.

| Wo liegt die ursprüngliche Oberkante? | Eingabe | Ergebnis |
| --- | --- | --- |
| Oben | `0` | Querformat |
| Rechts | `90` | Hochformat |
| Unten | `180` | Umgedrehtes Querformat |
| Links | `270` | Hochformat in der Gegenrichtung |

Prüfe nach dem Neustart, ob das Logo aufrecht steht und die Touch-Ecken stimmen. Steht das Hochformat auf dem Kopf, wechsle von `90` auf `270` oder umgekehrt. Das geht [ohne Neuinstallation](#drehung-später-ändern).

### Board einrichten

Der Installer installiert Chromium und ruft den [offiziellen Autodarts-Installer](https://autodarts.com/downloads) mit `--headless` für den angemeldeten Benutzer auf. Damit wird bei jeder Neuinstallation die aktuell angebotene stabile Version bezogen.

1. Starte die Board-Einrichtung mit `~/.local/bin/autodarts`. Melde dich an, ordne dein Board zu und richte die Kameras ein.
2. Aktiviere im Abschnitt **Service** die Option **Run as a service**. Falls Autodarts einen zusätzlichen Befehl für den Systemstart anzeigt, führe ihn aus. [Headless-Anleitung](https://docs.autodarts.com/getting-started/detection/headless-installation/)
3. Starte den Pi mit `sudo reboot` neu. Melde dich im Chromium-Fenster bei Autodarts Play an. Wenn du die Zugangsdaten per Touch ausfüllen möchtest, bestätige **Passwort speichern** im Schreibmodus. Chromium verwendet für das Profil `~/.config/autodarts-kiosk` die Option `--password-store=basic`. Damit entfällt die Schlüsselbund-Abfrage beim Browserstart. Wer das Profil lesen kann, kann gespeicherte Passwörter auslesen.
4. Starte im Schreibmodus erneut und prüfe die Anmeldung per Touch. Prüfe das Board, die Anzeige und die Touch-Ecken, bevor du den Nur-Lesen-Modus aktivierst.

Bei einem bestehenden System mit Autodarts 0.x zuerst die Migration in der Headless-Anleitung beachten. Zwei gleichzeitig laufende Board-Dienste können dieselben Kameras beanspruchen.

## Bestehenden Kiosk aktualisieren

Mit einer aktuellen Kopie dieses Repositorys im Schreibmodus ausführen. Das Update überspringt den Headless-Installer. Es ersetzt die Kiosk-Skripte, den Hintergrund und das Startdesign. Sichere eigene Anpassungen vorher.

```bash
bash kiosk-setup.sh --update
```

## Optionen bei Installation und Update

- **[Tools for Autodarts](https://chromewebstore.google.com/detail/tools-for-autodarts/oolfddhehmbpdnlmoljmllcdggmkgihh)** ist optional. Bei Ja legt der Installer eine [externe Erweiterungsdatei](https://developer.chrome.com/docs/extensions/how-to/distribute/install-extensions) unter `/usr/share/chromium/extensions/` an. Das gilt für alle Chromium-Profile des Pi. Chromium lädt die Erweiterung beim Start aus dem Web Store. Es werden keine Profile oder Anmeldedaten mitgeliefert. Im Schreibmodus unter `chrome://extensions` prüfen, bei Bedarf über den Store aktivieren und Autodarts neu laden. Die zehn Sekunden sind ein Zeitpuffer. Der erste Download kann länger dauern.
- **Bildschirmtastatur** baut ein GTK-3-Modul für Squeekboard mit sbtest. Tippe nach dem Neustart im Vollbild in ein Eingabefeld. Zum Rückbau den persönlichen Autostart für Squeekboard entfernen und eine vorhandene Sicherung wiederherstellen.
- **Passwortfreie Schalter** erlauben dem installierenden Benutzer per sudo nur die zwei zusätzlichen Aufrufe `autodarts-mode ro` und `autodarts-mode rw` mit sofortigem Neustart. Auf gemeinsam genutzten Geräten bei Nein bleiben. Die Regel liegt unter `/etc/sudoers.d/99-autodarts-mode`.
- Enter überspringt die drei optionalen Installationen. Bereits aktivierte Optionen bleiben beim Überspringen erhalten.

## Drehung später ändern

Im Schreibmodus bei laufendem Desktop zum Beispiel für das gedrehte Hochformat ausführen und danach neu starten.

```bash
bash ~/kiosk-tools/display-setup.sh 270
sudo reboot
```

| Eingabe | Anzeige bei nativem Querformat | Drehung des Bootbildes |
| --- | --- | --- |
| 0 | Querformat | unverändert |
| 90 | Hochformat | 90° gegen den Uhrzeigersinn |
| 180 | Querformat umgedreht | 180° |
| 270 | Hochformat, andere Seite | 90° im Uhrzeigersinn |

Ohne Argument fragt das Skript die Drehung ab. Enter übernimmt die aktuelle Wayland-Drehung. Anschließend gilt die Wahl für alle Starts. Der Wächter prüft den aktiven HDMI-Ausgang alle zwei Sekunden und korrigiert auch manuelle Abweichungen. Bei ausgeschaltetem Monitor oder mehreren aktiven Ausgängen greift er nicht ein.

Das Skript erzeugt die Motive aus `winmau.jpg` passend zur Auflösung. Im Querformat beschneidet es den Hintergrund oben und unten. Das Logo bleibt mittig. Das Bootbild wird für den ungedrehten Bildpuffer vorbereitet. Die Firmware kann vor Plymouth kurz eine eigene Anzeige zeigen. Sicherungen liegen in `/var/backups/autodarts-boot.*`. Bei einem Fehler beim Erstellen des Startabbilds werden die gesicherten Bootdateien zurückkopiert. Vor dem Neustart Fehlermeldungen prüfen.

## Bildschirm, Touch und Ton

Schließe Monitor und USB-Touch vor der Desktop-Anmeldung an. Unter labwc ordnet der Starter einen **ELAN Touchscreen** dem einzigen verbundenen HDMI-Ausgang zu, auch am zweiten Micro-HDMI-Port. Bei mehreren HDMI-Monitoren bleibt die manuelle Zuordnung erhalten. Die erste Änderung einer vorhandenen Benutzerkonfiguration erzeugt daneben die Sicherung `rc.xml.before-autodarts`. Nach einem Portwechsel erneut am Desktop anmelden.

Beim Start liest der Starter unter Wayland mit `wlr-randr` die aktuelle Auflösung, Drehung und Skalierung aus. Bei einem aktiven Bildschirm startet Chromium an Position 0,0 mit der passenden Fenstergröße. Bei 1920 × 1080, 270° und Skalierung 1 ergibt das **1080 × 1920**. Bei mehreren aktiven Bildschirmen oder fehlenden Angaben bestimmt Chromium die Größe selbst. Bei einer neuen Auflösung das Anzeigeskript erneut ausführen und neu starten.

Die native Auflösung kommt vom Monitor. Beim getesteten 16-Zoll-Monitor sind das **1920 × 1200 bei 60 Hz**. Für Hochformat im Anzeigeskript **90° oder 270°** wählen. Bei 1024 × 768 und „Schein-Ausgabe“ den eingeschalteten Monitor, das HDMI-Kabel und den zweiten HDMI-Port prüfen. Über SSH zeigt dieser Befehl im beschriebenen Setup Auflösung und Drehung:

```bash
XDG_RUNTIME_DIR="/run/user/$(id -u)" WAYLAND_DISPLAY=wayland-0 wlr-randr
```

## Schreibschutz und Updates

Die Desktop-Schalter **In Schreibmodus wechseln** und **In Nur-Lesen-Modus wechseln** starten den Pi jeweils neu. Im Nur-Lesen-Modus gehen Änderungen beim Neustart verloren. Für Kalibrierung, Anmeldungen und dauerhafte Updates zuerst in den Schreibmodus wechseln. Die Boardsoftware lässt sich dort mit `~/.local/bin/autodarts update` aktualisieren.

## Tests

`python3 -m unittest -v` benötigt Pillow. Die Tests prüfen die Bildgrößen, die Position des Logos, die Fenstergröße und die Korrektur nach einem Orientierungswechsel. Am Gerät zusätzlich Bootbild, Touch-Ecken, Tastatur und Erweiterung nach einem Neustart im Nur-Lesen-Modus prüfen.

## Lizenz

MIT License für den Code. Die Rechte an den Logos und Marken verbleiben bei den jeweiligen Inhabern.
