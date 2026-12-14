#!/usr/bin/env python3
"""Start Autodarts in the desktop session and map ELAN touch to its display."""
import os
import re
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path


def connected_output(drm):
    outputs = []
    for status in drm.glob("card*-HDMI-A-*/status"):
        if status.read_text().strip() == "connected":
            outputs.append(status.parent.name.split("-", 1)[1])
    return outputs[0] if len(outputs) == 1 else None


def map_touch(config, output, defaults):
    source = config if config.exists() else next((p for p in defaults if p.is_file()), None)
    if source:
        parser = ET.XMLParser(target=ET.TreeBuilder(insert_comments=True))
        root = ET.parse(source, parser).getroot()
    else:
        root = ET.Element("labwc_config")
    namespace = root.tag.split("}")[0] + "}" if "}" in root.tag else ""
    if namespace:
        ET.register_namespace("", namespace[1:-1])
    touch = root.find(f"./{namespace}touch[@deviceName='ELAN Touchscreen']")
    if touch is None:
        touch = ET.SubElement(root, namespace + "touch", deviceName="ELAN Touchscreen", mouseEmulation="yes")
    elif touch.get("mapToOutput") == output:
        return False
    touch.set("mapToOutput", output)
    config.parent.mkdir(parents=True, exist_ok=True)
    backup = config.with_name("rc.xml.before-autodarts")
    if config.exists() and not backup.exists():
        shutil.copy2(config, backup)
    with tempfile.NamedTemporaryFile(dir=config.parent, delete=False) as tmp:
        temp = Path(tmp.name)
    try:
        ET.ElementTree(root).write(temp, encoding="utf-8", xml_declaration=True)
        temp.replace(config)
    finally:
        temp.unlink(missing_ok=True)
    return True


def window_options(report):
    """Use the logical desktop size only when one output is active."""
    blocks = re.split(r"(?m)^(?=\S)", report)
    active = [block for block in blocks if re.search(r"(?m)^\s*Enabled:\s+yes\b", block)]
    if len(active) != 1:
        return []

    block = active[0]
    mode = re.search(r"(?m)^\s*(\d+)x(\d+)\s+px,.*\bcurrent\b", block)
    transform = re.search(r"(?m)^\s*Transform:\s+(\S+)", block)
    scale = re.search(r"(?m)^\s*Scale:\s+(\d+(?:\.\d+)?)\s*$", block)
    if not (mode and transform and scale):
        return []

    width, height = map(int, mode.groups())
    rotation = transform.group(1).removeprefix("flipped-")
    if rotation in ("90", "270"):
        width, height = height, width
    elif rotation not in ("normal", "0", "180", "flipped"):
        return []

    factor = float(scale.group(1))
    if factor <= 0 or min(width, height) < factor:
        return []
    size = f"{round(width / factor)},{round(height / factor)}"
    return [f"--window-size={size}", "--window-position=0,0"]


def main():
    home = Path.home()
    config_dir = Path(os.environ.get("XDG_CONFIG_HOME") or home / ".config")
    wayland = bool(os.environ.get("WAYLAND_DISPLAY"))
    if wayland and "LABWC_PID" in os.environ:
        try:
            output = connected_output(Path("/sys/class/drm"))
            names = Path("/sys/class/input").glob("event*/device/name")
            if output and any(p.read_text().strip() == "ELAN Touchscreen" for p in names):
                dirs = (os.environ.get("XDG_CONFIG_DIRS") or "/etc/xdg").split(":")
                defaults = [Path(d) / "labwc/rc.xml" for d in dirs if d]
                if map_touch(config_dir / "labwc/rc.xml", output, defaults):
                    subprocess.run(["labwc", "--reconfigure"], check=True, timeout=5)
        except (OSError, ET.ParseError, subprocess.SubprocessError) as error:
            print(f"Touch-Zuordnung: {error}", file=sys.stderr, flush=True)
    local = Path(__file__).resolve().parent
    if wayland and (local / "rotation").is_file():
        try:
            from display import restore
            restore((local / "rotation").read_text().strip())
        except (ImportError, OSError, KeyError, ValueError, subprocess.SubprocessError) as error:
            print(f"Drehung: {error}", file=sys.stderr, flush=True)
    args = ["/usr/bin/chromium", "--start-fullscreen", "--no-first-run", "--password-store=basic",
            f"--user-data-dir={config_dir / 'autodarts-kiosk'}"]
    if wayland:
        args.append("--ozone-platform=wayland")
        try:
            display = subprocess.run(
                ["wlr-randr"], check=True, stdout=subprocess.PIPE, text=True,
                errors="replace", timeout=3, env={**os.environ, "LC_ALL": "C"},
            )
            args.extend(window_options(display.stdout))
        except (OSError, subprocess.SubprocessError) as error:
            print(f"Bildschirmabfrage: {error}", file=sys.stderr, flush=True)
    page = local / "autodarts-warten.html"
    url = page.as_uri() if page.is_file() else "https://play.autodarts.com/login?redirect=%2F"
    os.execv(args[0], args + [url])


if __name__ == "__main__":
    main()
