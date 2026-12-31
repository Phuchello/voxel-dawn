"""Structural tests only: in-memory rectangles, not game art."""
import tempfile
import unittest
from pathlib import Path

from PIL import Image

from sprite_import import CELL, SpriteError, inspect_sheet, export_frames


def fixture(count=8):
    image = Image.new("RGBA", (CELL * count, CELL))
    for i in range(count):
        key = i * 8 / count
        bottom = 60 if key in (3, 7) else 62
        # Unique opaque pixels in each test cell to spot registration mistakes.
        image.paste((91, 120, i + 1, 255), (i * CELL + 20, 12, i * CELL + 44, bottom))
    return image


class ImportTests(unittest.TestCase):
    def test_counts_and_registration(self):
        for count in (8, 16, 24):
            native, report = inspect_sheet(fixture(count), count)
            self.assertEqual(report["status"], "pass")
            self.assertEqual(report["uniqueFrames"], count)
            self.assertEqual(report["frames"][3 * count // 8]["boundsExclusive"], [20, 12, 44, 60])
            self.assertEqual(native.size, (CELL * count, CELL))

    def test_integer_scale_exact(self):
        im = fixture()
        large = im.resize((im.width * 3, im.height * 3), Image.Resampling.NEAREST)
        native, report = inspect_sheet(large)
        self.assertEqual(report["integerScale"], 3)
        self.assertEqual(native.tobytes(), im.tobytes())

    def test_nonuniform_pixel_block(self):
        im = fixture()
        large = im.resize((im.width * 2, im.height * 2), Image.Resampling.NEAREST)
        large.putpixel((41, 25), (255, 0, 0, 255))
        with self.assertRaisesRegex(SpriteError, "uniform"):
            inspect_sheet(large)

    def test_invalid_size_and_count(self):
        for size in ((513, 64), (512, 65), (512, 128), (640, 80)):
            with self.assertRaises(SpriteError):
                inspect_sheet(Image.new("RGBA", size))
        with self.assertRaises(SpriteError):
            inspect_sheet(fixture(), 12)

    def test_partial_alpha(self):
        im = fixture()
        im.putpixel((25, 25), (255, 255, 255, 128))
        with self.assertRaisesRegex(SpriteError, "Partial alpha"):
            inspect_sheet(im)

    def test_empty(self):
        im = fixture()
        im.paste((0, 0, 0, 0), (64, 0, 128, 64))
        self.assertIn("Frame 1: empty", inspect_sheet(im)[1]["errors"])

    def test_below_ground(self):
        im = fixture()
        im.putpixel((25, 62), (255, 255, 255, 255))
        self.assertTrue(any("below ground" in e for e in inspect_sheet(im)[1]["errors"]))

    def test_missing_contact_and_flight(self):
        im = fixture()
        im.paste((0, 0, 0, 0), (0, 61, 64, 62))
        im.putpixel((3 * 64 + 25, 61), (255, 255, 255, 255))
        errors = inspect_sheet(im)[1]["errors"]
        self.assertTrue(any("contact key K0" in e for e in errors))
        self.assertTrue(any("flight key K3" in e for e in errors))

    def test_opaque_background(self):
        im = Image.new("RGB", (512, 64))
        _, report = inspect_sheet(im)
        self.assertTrue(any("no transparent background" in e for e in report["errors"]))

    def test_duplicate_warning(self):
        im = fixture()
        im.paste(im.crop((0, 0, 64, 64)), (64, 0))
        self.assertTrue(any("identical" in w for w in inspect_sheet(im)[1]["warnings"]))

    def test_export_native_without_overwrite(self):
        im, report = inspect_sheet(fixture())
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "result"
            export_frames(im, report, out)
            self.assertEqual(len(list(out.glob("run_*.png"))), 8)
            with Image.open(out / "run_03.png") as frame:
                self.assertEqual(frame.tobytes(), im.crop((192, 0, 256, 64)).tobytes())
            with self.assertRaisesRegex(SpriteError, "already exists"):
                export_frames(im, report, out)

    def test_failed_export(self):
        im, report = inspect_sheet(Image.new("RGBA", (512, 64)))
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "result"
            with self.assertRaises(SpriteError):
                export_frames(im, report, out)
            self.assertFalse(out.exists())


if __name__ == "__main__":
    unittest.main()
