"""One rotation for the physical boot buffer and the Wayland desktop."""
import argparse
import json
import os
import subprocess
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
TRANSFORMS = {"0": "normal", "90": "90", "180": "180", "270": "270"}


def single_output(outputs):
    active = [o for o in outputs if o["enabled"]]
    if len(active) != 1 or not active[0]["name"].startswith("HDMI-A-"):
        return None
    return active[0]


def outputs():
    return json.loads(subprocess.check_output(["wlr-randr", "--json"], timeout=4))


def restore(angle):
    target = TRANSFORMS[angle]
    output = single_output(outputs())
    if not output or output["transform"] == target:
        return
    name = output["name"]
    power = subprocess.check_output(["wlopm"], text=True, timeout=3)
    if name + " on" in power.splitlines():
        subprocess.run(["wlr-randr", "--output", name, "--transform", target],
                       check=True, timeout=5)


def watch():
    socket = Path(os.environ["XDG_RUNTIME_DIR"]) / os.environ["WAYLAND_DISPLAY"]
    while socket.is_socket():
        try:
            restore((HERE / "rotation").read_text().strip())
        except (OSError, KeyError, ValueError, subprocess.SubprocessError):
            # HDMI and Wayland may be temporarily unavailable after sleep.
            time.sleep(3)
        time.sleep(2)


def images(source, size, angle):
    from PIL import Image

    logical = size[::-1] if angle in ("90", "270") else size
    # Keep the central logo inside the frame even on very wide monitors.
    width, height = logical
    scale = min(width / source.width, height * 2 / source.width)
    resized = source.resize((round(source.width * scale), round(source.height * scale)),
                            Image.Resampling.LANCZOS)
    desktop = Image.new("RGB", logical, "#01091b")
    desktop.paste(resized, ((width - resized.width) // 2, (height - resized.height) // 2))
    return desktop, desktop.rotate(int(angle), expand=True)


def prepare(angle):
    from PIL import Image

    output = single_output(outputs())
    if not output:
        raise SystemExit("Zur Einrichtung bitte genau einen HDMI-Bildschirm aktivieren.")
    mode = next((m for m in output["modes"] if m.get("current")), None)
    if not mode:
        raise SystemExit("Keine aktive Auflösung gefunden.")
    if angle == "auto":
        angle = {"normal": "0"}.get(output["transform"], output["transform"])
    if angle not in TRANSFORMS:
        raise SystemExit("Bitte 0, 90, 180 oder 270 wählen.")
    with Image.open(HERE / "winmau.jpg") as source:
        desktop, boot = images(source.convert("RGB"), (mode["width"], mode["height"]), angle)
    desktop.save(HERE / "winmau.png")
    boot.save(HERE / "splash.png")
    (HERE / "rotation").write_text(angle + "\n")
    print(f'{output["name"]}: {angle}°, Desktop {desktop.size}, Boot {boot.size}')


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=["watch", "auto", *TRANSFORMS])
    action = parser.parse_args().action
    if action == "watch":
        watch()
    else:
        prepare(action)
