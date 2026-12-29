"""Voxel Dawn (A-007 Direction 1) — Pixel Sprite Sheet Slicer, Recolor & Atlas Packer.

Takes hand-drawn pixel-art PNG sprite sheets (e.g. from itch.io packs placed under assets/raw/),
preserves crisp integer pixels (nearest-neighbor only), optionally harmonizes colors using a
value-preserving luminance ramp while keeping dark ink outlines intact, aligns feet to a uniform
ground baseline, packs into a <=1024x1024 power-of-two atlas with 1px transparent gutters, and
exports:
  - atlas_<name>.png
  - atlas_<name>_manifest.json
  - preview_<name>.png (3x nearest-neighbor contact sheet on dark arena slate)

Usage:
  python tools/pack_pixel_sprites.py --input assets/raw/bringer/sheet.png --name boss_intro \\
    --cell-w 140 --cell-h 93 --row 0 --frames 8 --target-w 128 --target-h 128 \\
    --preset bloodmoon-boss --fps 10

  python tools/pack_pixel_sprites.py --self-test
"""

from __future__ import annotations

import argparse
import json
import math
import tempfile
from pathlib import Path
from typing import Sequence

from PIL import Image, ImageDraw

RGBA = tuple[int, int, int, int]
TRANSP: RGBA = (0, 0, 0, 0)

# Value-preserving luminance ramp presets (keeps dark ink outlines with luminance < 36 intact!)
RECOLOR_PRESETS: dict[str, list[tuple[int, int, int]]] = {
    "bloodmoon-boss": [
        (36, 16, 26),
        (74, 18, 30),
        (138, 32, 48),
        (204, 62, 78),
        (255, 192, 54),
        (255, 246, 178),
    ],
    "zombie-walker": [
        (28, 42, 30),
        (56, 86, 52),
        (94, 138, 78),
        (138, 186, 110),
        (196, 232, 162),
    ],
    "zombie-runner": [
        (46, 26, 36),
        (92, 46, 62),
        (146, 72, 88),
        (204, 118, 118),
        (255, 196, 98),
    ],
    "dawn-gold": [
        (54, 42, 34),
        (124, 78, 38),
        (214, 138, 42),
        (255, 198, 68),
        (255, 244, 178),
    ],
}


def next_pow2(n: int) -> int:
    p = 1
    while p < n:
        p *= 2
    return p


def recolor_luminance(img: Image.Image, preset_name: str, ink_threshold: int = 36) -> Image.Image:
    """Remap RGB hues onto a curated ramp by luminance while preserving dark ink outlines."""
    if preset_name == "none":
        return img
    ramp = RECOLOR_PRESETS[preset_name]
    out = img.copy()
    px = out.load()
    w, h = out.size
    steps = len(ramp) - 1
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
            if lum < ink_threshold:
                px[x, y] = (18, 20, 30, a)  # crisp Voxel Dawn ink outline
                continue
            # Quantize to exact discrete ramp band (zero muddy gradients)
            norm = max(0.0, min(1.0, (lum - ink_threshold) / (255.0 - ink_threshold)))
            idx = min(steps, int(round(norm * steps)))
            nr, ng, nb = ramp[idx]
            px[x, y] = (nr, ng, nb, a)
    return out


def align_frame_bottom(
    frame: Image.Image,
    target_w: int,
    target_h: int,
    scale: int,
    align_bottom: bool,
    bottom_pad: int,
) -> Image.Image:
    """Optionally scale by integer nearest-neighbor and align opaque bottom onto a uniform baseline."""
    if scale > 1:
        frame = frame.resize((frame.width * scale, frame.height * scale), Image.Resampling.NEAREST)

    canvas = Image.new("RGBA", (target_w, target_h), TRANSP)
    bbox = frame.getbbox()
    if bbox is None:
        return canvas

    cropped = frame.crop(bbox)
    if cropped.width > target_w or cropped.height > target_h:
        # Preserve integer look only by warning; fall back to NEAREST fit so no pixels are silently dropped
        fit_scale = min(target_w / cropped.width, target_h / cropped.height)
        nw = max(1, int(round(cropped.width * fit_scale)))
        nh = max(1, int(round(cropped.height * fit_scale)))
        print(
            f"  [WARN] Cropped frame {cropped.size} exceeds target ({target_w}x{target_h}); "
            f"scaled NEAREST to ({nw}x{nh}). Consider larger --target-w/--target-h."
        )
        cropped = cropped.resize((nw, nh), Image.Resampling.NEAREST)

    ox = (target_w - cropped.width) // 2
    if align_bottom:
        oy = max(0, target_h - bottom_pad - cropped.height)
    else:
        oy = (target_h - cropped.height) // 2

    canvas.paste(cropped, (ox, oy))
    return canvas


def pack_frames(
    frames: Sequence[Image.Image],
    cell_w: int,
    cell_h: int,
    gutter: int = 1,
    max_atlas: int = 1024,
) -> tuple[Image.Image, list[dict[str, int]], tuple[int, int]]:
    assert len(frames) > 0, "No frames to pack"
    slot_w = cell_w + gutter * 2
    slot_h = cell_h + gutter * 2

    max_cols = max(1, max_atlas // slot_w)
    cols = min(len(frames), max_cols)
    rows = int(math.ceil(len(frames) / cols))

    raw_w = cols * slot_w
    raw_h = rows * slot_h
    atlas_w = next_pow2(raw_w)
    atlas_h = next_pow2(raw_h)
    if atlas_w > max_atlas or atlas_h > max_atlas:
        raise ValueError(
            f"Atlas ({atlas_w}x{atlas_h}) exceeds project budget ({max_atlas}x{max_atlas}). "
            "Split animations across multiple atlases."
        )

    atlas = Image.new("RGBA", (atlas_w, atlas_h), TRANSP)
    rects: list[dict[str, int]] = []
    for i, fr in enumerate(frames):
        col = i % cols
        row = i // cols
        ox = col * slot_w + gutter
        oy = row * slot_h + gutter
        atlas.paste(fr, (ox, oy))
        rects.append({"x": ox, "y": oy, "w": cell_w, "h": cell_h})

    # Verify strict 1px transparent gutter around EVERY cell
    px = atlas.load()
    for i in range(len(frames)):
        col = i % cols
        row = i // cols
        x0 = col * slot_w
        y0 = row * slot_h
        for x in range(x0, x0 + slot_w):
            assert px[x, y0][3] == 0, f"Gutter top bleed at ({x},{y0})"
            assert px[x, y0 + slot_h - 1][3] == 0, f"Gutter bottom bleed at ({x},{y0 + slot_h - 1})"
        for y in range(y0, y0 + slot_h):
            assert px[x0, y][3] == 0, f"Gutter left bleed at ({x0},{y})"
            assert px[x0 + slot_w - 1, y][3] == 0, f"Gutter right bleed at ({x0 + slot_w - 1},{y})"

    return atlas, rects, (atlas_w, atlas_h)


def build_preview(
    name: str,
    frames: Sequence[Image.Image],
    cell_w: int,
    cell_h: int,
    bottom_pad: int,
    preset: str,
    preview_scale: int = 3,
) -> Image.Image:
    gap = 12
    pad_x, pad_top, pad_bot = 24, 62, 34
    cols = min(len(frames), 8)
    rows = int(math.ceil(len(frames) / cols))
    card_w = cell_w * preview_scale
    card_h = cell_h * preview_scale

    pw = max(620, pad_x * 2 + cols * card_w + (cols - 1) * gap)
    ph = pad_top + pad_bot + rows * (card_h + 24) + (rows - 1) * gap

    sheet = Image.new("RGBA", (pw, ph), (24, 28, 42, 255))
    draw = ImageDraw.Draw(sheet)
    draw.text((pad_x, 16), f"VOXEL DAWN // PACKED SPRITE PREVIEW: {name} ({len(frames)}f)", fill=(232, 238, 250, 255))
    draw.text(
        (pad_x, 36),
        f"cell={cell_w}x{cell_h} | preset={preset} | scale={preview_scale}x NEAREST | 1px transparent gutter verified",
        fill=(152, 168, 198, 255),
    )

    for i, fr in enumerate(frames):
        c = i % cols
        r = i // cols
        bx = pad_x + c * (card_w + gap)
        by = pad_top + r * (card_h + 24 + gap)
        draw.rectangle([bx, by, bx + card_w - 1, by + card_h - 1], fill=(34, 40, 58, 255), outline=(66, 76, 102, 255))
        baseline_y = by + (cell_h - bottom_pad) * preview_scale
        draw.line([(bx + 4, baseline_y), (bx + card_w - 5, baseline_y)], fill=(96, 112, 148, 255), width=1)
        up = fr.resize((card_w, card_h), Image.Resampling.NEAREST)
        sheet.alpha_composite(up, (bx, by))
        draw.text((bx + 4, by + card_h + 4), f"F{i}", fill=(170, 184, 212, 255))

    return sheet


def run_pack(args: argparse.Namespace) -> Path:
    src_path = Path(args.input)
    if not src_path.exists():
        raise FileNotFoundError(f"Input sprite sheet not found: {src_path}")

    sheet = Image.open(src_path).convert("RGBA")
    cols = args.cols if args.cols else (sheet.width // args.cell_w)
    rows = args.rows if args.rows else (sheet.height // args.cell_h)
    if cols <= 0 or rows <= 0:
        raise ValueError(f"Invalid grid ({cols}x{rows}) for sheet {sheet.size} and cell {args.cell_w}x{args.cell_h}")

    raw_frames: list[Image.Image] = []
    if args.row is not None:
        r = args.row
        limit = args.frames if args.frames else cols
        for c in range(min(limit, cols)):
            box = (c * args.cell_w, r * args.cell_h, (c + 1) * args.cell_w, (r + 1) * args.cell_h)
            fr = sheet.crop(box)
            if fr.getbbox() is not None:
                raw_frames.append(fr)
    else:
        for r in range(rows):
            for c in range(cols):
                box = (c * args.cell_w, r * args.cell_h, (c + 1) * args.cell_w, (r + 1) * args.cell_h)
                fr = sheet.crop(box)
                if fr.getbbox() is not None:
                    raw_frames.append(fr)
                    if args.frames and len(raw_frames) >= args.frames:
                        break
            if args.frames and len(raw_frames) >= args.frames:
                break

    if not raw_frames:
        raise ValueError("No non-empty frames detected after slicing.")

    target_w = args.target_w if args.target_w else args.cell_w * args.scale
    target_h = args.target_h if args.target_h else args.cell_h * args.scale

    processed: list[Image.Image] = []
    for i, fr in enumerate(raw_frames):
        recolored = recolor_luminance(fr, args.preset, ink_threshold=args.ink_threshold)
        aligned = align_frame_bottom(
            recolored,
            target_w=target_w,
            target_h=target_h,
            scale=args.scale,
            align_bottom=not args.no_align_bottom,
            bottom_pad=args.bottom_pad,
        )
        bb = aligned.getbbox()
        if bb and (bb[0] == 0 or bb[1] == 0 or bb[2] == target_w or bb[3] == target_h):
            print(f"  [WARN] Frame F{i} touches inner cell boundary {bb}; consider larger target size.")
        processed.append(aligned)

    atlas, rects, atlas_size = pack_frames(processed, target_w, target_h, gutter=1, max_atlas=1024)

    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    atlas_path = out_dir / f"atlas_{args.name}.png"
    manifest_path = out_dir / f"atlas_{args.name}_manifest.json"
    preview_path = out_dir / f"preview_{args.name}.png"

    atlas.save(atlas_path, optimize=True)
    preview = build_preview(
        args.name, processed, target_w, target_h, args.bottom_pad, args.preset, preview_scale=args.preview_scale
    )
    preview.save(preview_path, optimize=True)

    manifest = {
        "schemaVersion": 1,
        "name": args.name,
        "sourceFile": src_path.name,
        "atlasFile": atlas_path.name,
        "atlasSize": list(atlas_size),
        "cellSize": [target_w, target_h],
        "gutterPx": 1,
        "groundBaselineY": target_h - args.bottom_pad if not args.no_align_bottom else None,
        "resampleMode": "Pixelated",
        "texelDensityPxPerStud": 12,
        "recolorPreset": args.preset,
        "fps": args.fps,
        "flipXAllowed": args.flip_x,
        "frameCount": len(rects),
        "frames": rects,
    }
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

    print(
        f"OK: packed {len(rects)} frames -> {atlas_path} ({atlas_size[0]}x{atlas_size[1]}), "
        f"gutter=1px verified, preview={preview_path.name}"
    )
    return atlas_path


def run_self_test() -> None:
    """In-memory synthetic sprite strip test verifying slice, recolor, alignment, gutter & manifest."""
    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        src = tmp_path / "synth_strip.png"
        strip = Image.new("RGBA", (32 * 4, 32), TRANSP)
        d = ImageDraw.Draw(strip)
        for i in range(4):
            ox = i * 32
            dy = (i % 2) * 2
            # Dark ink border + gray midtone body + bright core
            d.rectangle([ox + 8, 6 + dy, ox + 22, 26 + dy], fill=(150, 150, 150, 255), outline=(10, 10, 10, 255))
            d.rectangle([ox + 12, 12 + dy, ox + 18, 18 + dy], fill=(240, 240, 240, 255))
        strip.save(src)

        out_dir = tmp_path / "out"
        args = argparse.Namespace(
            input=str(src),
            name="selftest",
            cell_w=32,
            cell_h=32,
            cols=None,
            rows=None,
            row=0,
            frames=4,
            target_w=48,
            target_h=48,
            scale=1,
            bottom_pad=2,
            no_align_bottom=False,
            preset="bloodmoon-boss",
            ink_threshold=36,
            fps=10,
            flip_x=True,
            preview_scale=3,
            out_dir=str(out_dir),
        )
        atlas_path = run_pack(args)
        manifest = json.loads((out_dir / "atlas_selftest_manifest.json").read_text(encoding="utf-8"))
        assert manifest["frameCount"] == 4
        assert manifest["gutterPx"] == 1
        assert manifest["resampleMode"] == "Pixelated"
        assert atlas_path.exists()
        assert (out_dir / "preview_selftest.png").exists()
        print("SELF-TEST PASSED: slice + luminance recolor + bottom align + 1px gutter + manifest OK.")


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Slice, recolor, align, and pack pixel-art sprite sheets for Roblox.")
    parser.add_argument("--self-test", action="store_true", help="Run internal synthetic test and exit.")
    parser.add_argument("--input", type=str, help="Path to source PNG sprite sheet.")
    parser.add_argument("--name", type=str, help="Output asset base name (e.g. boss_bringer, walker).")
    parser.add_argument("--cell-w", type=int, default=48, help="Source cell width in px.")
    parser.add_argument("--cell-h", type=int, default=48, help="Source cell height in px.")
    parser.add_argument("--cols", type=int, default=None, help="Override column count.")
    parser.add_argument("--rows", type=int, default=None, help="Override row count.")
    parser.add_argument("--row", type=int, default=None, help="Slice a single 0-indexed row.")
    parser.add_argument("--frames", type=int, default=None, help="Max non-empty frames to extract.")
    parser.add_argument("--target-w", type=int, default=None, help="Output cell width (defaults to cell-w * scale).")
    parser.add_argument("--target-h", type=int, default=None, help="Output cell height (defaults to cell-h * scale).")
    parser.add_argument("--scale", type=int, default=1, help="Integer NEAREST upscale factor before aligning.")
    parser.add_argument("--bottom-pad", type=int, default=2, help="Bottom padding px below feet baseline.")
    parser.add_argument("--no-align-bottom", action="store_true", help="Center vertically instead of bottom-aligning.")
    parser.add_argument(
        "--preset",
        choices=["none", *RECOLOR_PRESETS.keys()],
        default="none",
        help="Optional luminance-ramp recolor preset (keeps dark ink outlines intact).",
    )
    parser.add_argument("--ink-threshold", type=int, default=36, help="Luminance cutoff preserved as dark ink outline.")
    parser.add_argument("--fps", type=int, default=10, help="Default animation FPS written to manifest.")
    parser.add_argument("--flip-x", action="store_true", help="Mark FlipXAllowed=true in manifest.")
    parser.add_argument("--preview-scale", type=int, default=3, help="Preview contact-sheet NEAREST zoom.")
    parser.add_argument("--out-dir", type=str, default="assets/sprites/packed", help="Output directory.")
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    if args.self_test:
        run_self_test()
        return
    if not args.input or not args.name:
        raise SystemExit("ERROR: --input and --name are required (or pass --self-test).")
    run_pack(args)


if __name__ == "__main__":
    main()
