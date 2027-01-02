"""Validate user-supplied Hero Custom RUN PNGs; never redraw or interpolate art.

Run: python sprite_import.py run.png --frames 8 [--out new-directory]
Requires Pillow. A report without --out never writes files.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import tempfile

from PIL import Image

CELL = 64
GROUND = 62  # exclusive: a grounded sole ends on row 61
COUNTS = (8, 16, 24)
MAX_SCALE = 16


class SpriteError(ValueError):
    pass


def native_sheet(source, count):
    """Return a normalized RGBA sheet and exact integer enlargement factor."""
    if count not in COUNTS:
        raise SpriteError("Expected 8, 16 or 24 frames")
    if source.format not in (None, "PNG"):
        raise SpriteError("Input must be PNG")
    if getattr(source, "n_frames", 1) != 1:
        raise SpriteError("Supply a static PNG, not an animated PNG")
    w, h = source.size
    if h % CELL or not 1 <= h // CELL <= MAX_SCALE or w != count * h:
        raise SpriteError(f"Expected {count * CELL}x{CELL} or a uniform integer enlargement up to {MAX_SCALE}x; got {w}x{h}")
    scale = h // CELL
    rgba = source.convert("RGBA")
    alpha = rgba.getchannel("A")
    if any(alpha.histogram()[1:255]):
        raise SpriteError("Partial alpha detected: no antialiasing or soft edges permitted")
    # Ignore invisible RGB values, which have no bearing on pixel registration.
    rgba.paste((0, 0, 0, 0), mask=alpha.point(lambda a: 255 if a == 0 else 0))
    if scale == 1:
        return rgba, scale
    native = rgba.resize((count * CELL, CELL), Image.Resampling.NEAREST)
    if native.resize(rgba.size, Image.Resampling.NEAREST).tobytes() != rgba.tobytes():
        raise SpriteError("Enlargement is not made of uniform logical pixel blocks")
    return native, scale


def inspect_sheet(source, count=8):
    native, scale = native_sheet(source, count)
    frames, errors, warnings = [], [], []
    seen = {}
    keys_every = count // 8
    for i in range(count):
        frame = native.crop((i * CELL, 0, (i + 1) * CELL, CELL))
        alpha = frame.getchannel("A")
        bounds = alpha.getbbox()
        prefix = f"Frame {i}"
        key = i // keys_every if i % keys_every == 0 else None
        if bounds is None:
            errors.append(f"{prefix}: empty")
        else:
            x0, y0, x1, y1 = bounds
            if y1 > GROUND:
                errors.append(f"{prefix}: opaque pixels below ground boundary {GROUND}")
            if key in (0, 1, 2, 4, 5, 6) and y1 != GROUND:
                errors.append(f"{prefix}: contact key K{key} must end at row {GROUND - 1}")
            if key in (3, 7) and y1 >= GROUND:
                errors.append(f"{prefix}: flight key K{key} must clear the ground")
            if x0 == 0 or x1 == CELL or y0 == 0:
                warnings.append(f"{prefix}: touches cell edge; inspect for clipping")
        if alpha.getextrema() == (255, 255):
            errors.append(f"{prefix}: no transparent background")
        digest = hashlib.sha256(frame.tobytes()).hexdigest()
        if digest in seen:
            warnings.append(f"{prefix}: identical pixels to frame {seen[digest]}; inspect pose continuity")
        else:
            seen[digest] = i
        frames.append({
            "index": i, "key": key, "phase": i / count,
            "boundsExclusive": list(bounds) if bounds else None,
            "pixelSha256": digest,
        })
    report = {
        "status": "fail" if errors else "pass",
        "sourceSize": list(source.size),
        "nativeSize": [count * CELL, CELL],
        "integerScale": scale,
        "groundExclusive": GROUND,
        "frameCount": count,
        "uniqueFrames": len(seen),
        "frames": frames,
        "errors": errors,
        "warnings": warnings,
        "manualChecks": [
            "Confirm true pixel-art palette and identity; native resolution alone cannot prove style.",
            "Check both feet, anatomical continuity, head bob, leg separation and loop seam.",
            "Check actual shoe contact/muzzle/clothing layers in Studio at 1x.",
        ],
    }
    return native, report


def export_frames(native, report, output):
    """Preserve original pixels and full cell origins. Never overwrite output."""
    output = Path(output)
    if report["status"] != "pass":
        raise SpriteError("Do not export failed validation")
    if output.exists() or output.is_symlink():
        raise SpriteError("Output already exists; choose a new directory")
    if not output.parent.is_dir():
        raise SpriteError("Output parent directory must exist")
    with tempfile.TemporaryDirectory(prefix=".run-import-", dir=output.parent) as tmp:
        staging = Path(tmp) / "frames"
        staging.mkdir()
        native.save(staging / "sheet.png")
        for i in range(report["frameCount"]):
            native.crop((i * CELL, 0, (i + 1) * CELL, CELL)).save(staging / f"run_{i:02}.png")
        (staging / "manifest.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
        # Reserve the output name before moving anything, including in a race.
        output.mkdir()
        for item in staging.iterdir():
            os.replace(item, output / item.name)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sheet", type=Path)
    parser.add_argument("--frames", type=int, choices=COUNTS, default=8)
    parser.add_argument("--out", type=Path, help="Optional new folder for exact native PNGs and manifest")
    args = parser.parse_args()
    try:
        with Image.open(args.sheet) as image:
            native, report = inspect_sheet(image, args.frames)
        if args.out and not report["errors"]:
            export_frames(native, report, args.out)
        print(json.dumps(report, indent=2))
        return 1 if report["errors"] else 0
    except (OSError, SpriteError, Image.DecompressionBombError) as exc:
        print(json.dumps({"status": "fail", "errors": [str(exc)]}, indent=2))
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
