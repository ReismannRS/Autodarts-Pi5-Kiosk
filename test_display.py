import importlib.util
import unittest
from unittest.mock import patch

from PIL import Image, ImageChops

import display

spec = importlib.util.spec_from_file_location("starter", "start-autodarts.py")
starter = importlib.util.module_from_spec(spec)
spec.loader.exec_module(starter)


class DisplayTest(unittest.TestCase):
    def test_artwork_and_window(self):
        with Image.open("winmau.jpg") as source:
            for w, h in [(1920, 1080), (1920, 1200), (1024, 768)]:
                for angle, transform in display.TRANSFORMS.items():
                    with self.subTest(angle=angle, size=(w, h)):
                        desktop, boot = display.images(source, (w, h), angle)
                        expected = (h, w) if angle in ("90", "270") else (w, h)
                        self.assertEqual(desktop.size, expected)
                        self.assertEqual(boot.size, (w, h))
                        restored = boot.rotate(-int(angle), expand=True)
                        self.assertIsNone(ImageChops.difference(desktop, restored).getbbox())
                        box = desktop.convert("L").point(lambda x: 255 if x > 220 else 0).getbbox()
                        self.assertTrue(box and box[0] > 0 and box[2] < expected[0])
                        self.assertLess(box[3], expected[1] / 2 + min(.15*expected[0], .30*expected[1]))
                        report = (f"HDMI-A-1\n  Enabled: yes\n  {w}x{h} px, 60 Hz (current)\n"
                                  f"  Transform: {transform}\n  Scale: 1.0\n")
                        screen = display.single_output(display.parse_outputs(report))
                        self.assertEqual(screen["transform"], transform)
                        self.assertEqual(screen["modes"][0]["height"], h)
                        self.assertEqual(screen["modes"][0]["width"], w)
                        self.assertIn("--window-size=%d,%d" % expected, starter.window_options(report))

    @patch("display.subprocess.run")
    @patch("display.subprocess.check_output")
    @patch("display.outputs")
    def test_restore(self, outputs, power, run):
        screen = dict(name="HDMI-A-2", enabled=True, transform="normal")
        outputs.return_value = [screen]
        display.restore("0")
        power.assert_not_called()
        power.return_value = "HDMI-A-2 off\n"
        display.restore("90")
        run.assert_not_called()
        power.return_value = "HDMI-A-2 on\n"
        for angle in ("90", "180", "270", "0"):
            screen["transform"] = "180" if angle == "0" else "normal"
            display.restore(angle)
            run.assert_called_with(["wlr-randr", "--output", "HDMI-A-2", "--transform",
                                    display.TRANSFORMS[angle]], check=True, timeout=5)
        run.reset_mock()
        outputs.return_value = [screen, dict(screen, name="HDMI-A-1")]
        display.restore("90")
        run.assert_not_called()
