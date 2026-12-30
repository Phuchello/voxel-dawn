#!/usr/bin/env python3
"""Reusable chroma-key slicer & 1px-gutter packer for Nano Banana 3 PNG sprite sheets.

Accepts a horizontal row (e.g. 6x1) or grid (e.g. 4x2) PNG sprite sheet with either
a flat #FF00FF magenta background OR real transparency, extracts each frame cleanly,
scales to target body height (12 px/stud), aligns every frame onto a unified shared
union canvas & feet pivot (FeetAnchorPx), writes individual PNGs for Pixelorama editing,
and optionally packs a <= 1024x1024 1px-gutter PNG atlas + JSON manifest.

Usage:
  python tools/slice_animation_sheet.py --input sheet.png --cols 6 --rows 1 \
      --target-height 48 --entity mob_walker --clip run --out assets/sprites/package_a/v01_slice

  python tools/slice_animation_sheet.py --self-test assets/sprites/package_a/v01_concepts/eclipse_pilgrim_concept_48px.png
"""

from __future__ import annotations

import argparse
import json
from collections import deque
from pathlib import Path

from PIL import Image


def is_magenta(r: int, g: int, b: int, a: int) -> bool:
    if a < 16:
        return True
    return r >= 170 and b >= 170 and g <= 95 and (r - g) >= 90 and (b - g) >= 90


def chroma_key_floodfill(img: Image.Image) -> Image.Image:
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    visited = [[False] * w for _ in range(h)]
    q: deque[tuple[int, int]] = deque()

    # Seed from all 4 borders so enclosed bright magentas inside FX aren't eaten
    for x in range(w):
        for y in (0, h - 1):
            if is_magenta(*px[x, y]):
                visited[y][x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not visited[y][x] and is_magenta(*px[x, y]):
                visited[y][x] = True
                q.append((x, y))

    while q:
        cx, cy = q.popleft()
        px[cx, cy] = (0, 0, 0, 0)
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                if is_magenta(*px[nx, ny]):
                    visited[ny][nx] = True
                    q.append((nx, ny))

    # Light fringe despill on pixels touching cleared background
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            touches_bg = any(px[nx, ny][3] == 0 for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)))
            if touches_bg and r > g + 45 and b > g + 45:
                cap = min(r, b) - 35
                px[x, y] = (min(r, max(g, cap)), g, min(b, max(g, cap)), a)
    return rgba


def slice_and_align(
    sheet: Image.Image,
    cols: int,
    rows: int,
    target_height: int,
    max_colors: int = 40,
) -> tuple[list[Image.Image], tuple[int, int], tuple[int, int]]:
    cleaned = chroma_key_floodfill(sheet)
    sw, sh = cleaned.size
    cw_src = sw / cols
    ch_src = sh / rows

    raw_frames: list[Image.Image] = []
    for r in range(rows):
        for c in range(cols):
            box = (round(c * cw_src), round(r * ch_src), round((c + 1) * cw_src), round((r + 1) * ch_src))
            cell = cleaned.crop(box)
            bb = cell.getbbox()
            raw_frames.append(cell.crop(bb) if bb else Image.new("RGBA", (1, 1), (0, 0, 0, 0)))

    # Normalize uniformly using max frame height so overhead wind-ups don't shrink body
    max_src_h = max(1, max(f.height for f in raw_frames))
    scale = target_height / max_src_h
    scaled: list[Image.Image] = []
    for f in raw_frames:
        nw = max(1, round(f.width * scale))
        nh = max(1, round(f.height * scale))
        rs = f.resize((nw, nh), Image.Resampling.LANCZOS)
        # Hard alpha + pixel quantization
        data = [(r, g, b, 255) if a >= 110 else (0, 0, 0, 0) for r, g, b, a in rs.getdata()]
        hard = Image.new("RGBA", (nw, nh), (0, 0, 0, 0))
        hard.putdata(data)
        q_rgb = hard.convert("RGB").quantize(colors=max_colors, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).convert("RGB")
        hard.putdata([(r, g, b, a) for (r, g, b), (_, _, _, a) in zip(q_rgb.getdata(), data)])
        scaled.append(hard)

    # Align all frames onto shared union canvas anchored at bottom-center feet pivot
    pad = 2
    cell_w = max(f.width for f in scaled) + pad * 2
    cell_h = max(f.height for f in scaled) + pad * 2
    feet_x = cell_w // 2
    feet_y = cell_h - pad

    aligned: list[Image.Image] = []
    for f in scaled:
        canvas = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
        canvas.alpha_composite(f, (feet_x - f.width // 2, feet_y - f.height))
        aligned.append(canvas)

    return aligned, (cell_w, cell_h), (feet_x, feet_y)


def pack_frames(frames: list[Image.Image], cell_size: tuple[int, int], gutter: int = 1) -> tuple[Image.Image, list[list[int]]]:
    cw, ch = cell_size
    cols = max(1, (1024 - gutter) // (cw + gutter))
    rows = (len(frames) + cols - 1) // cols
    aw = 1
    while aw < min(1024, cols * (cw + gutter) + gutter):
        aw *= 2
    ah = 1
    while ah < rows * (ch + gutter) + gutter:
        ah *= 2
    if aw > 1024 or ah > 1024:
        raise RuntimeError(f"Packed atlas exceeds 1024x1024: {aw}x{ah}")

    atlas = Image.new("RGBA", (aw, ah), (0, 0, 0, 0))
    rects: list[list[int]] = []
    for i, f in enumerate(frames):
        rx = gutter + (i % cols) * (cw + gutter)
        ry = gutter + (i // cols) * (ch + gutter)
        atlas.alpha_composite(f, (rx, ry))
        rects.append([rx, ry, cw, ch])
    return atlas, rects


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path)
    parser.add_argument("--cols", type=int, default=6)
    parser.add_argument("--rows", type=int, default=1)
    parser.add_argument("--target-height", type=int, default=48)
    parser.add_argument("--entity", type=str, default="mob_walker")
    parser.add_argument("--clip", type=str, default="run")
    parser.add_argument("--out", type=Path, default=Path("assets/sprites/package_a/v01_slice"))
    parser.add_argument("--self-test", type=Path)
    args = parser.parse_args()

    if args.self_test:
        im = Image.open(args.self_test)
        frames, csz, feet = slice_and_align(im, 1, 1, args.target_height)
        atlas, rects = pack_frames(frames, csz)
        print(f"SELF_TEST OK frames={len(frames)} cell={csz} feet={feet} atlas={atlas.size} rects={rects}")
        return

    if not args.input or not args.input.exists():
        raise SystemExit("--input PNG path is required")

    frames, csz, feet = slice_and_align(Image.open(args.input), args.cols, args.rows, args.target_height)
    fdir = args.out / "frames" / args.entity
    fdir.mkdir(parents=True, exist_ok=True)
    for i, f in enumerate(frames, 1):
        f.save(fdir / f"{args.clip}_{i:02d}.png")

    atlas, rects = pack_frames(frames, csz)
    atlas_name = f"atlas_{args.entity}_{args.clip}.png"
    atlas.save(args.out / atlas_name)

    meta_path = args.out / "v01_slice_manifest.json"
    meta = json.loads(meta_path.read_text(encoding="utf-8")) if meta_path.exists() else {"entities": {}}
    ent = meta["entities"].setdefault(args.entity, {"cellSize": list(csz), "feetAnchorPx": list(feet), "clips": {}})
    ent["clips"][args.clip] = {"atlas": atlas_name, "atlasSize": list(atlas.size), "frames": rects}
    meta_path.write_text(json.dumps(meta, indent=2), encoding="utf-8")
    print(f"OK {args.entity}/{args.clip}: {len(frames)} frames -> {args.out / atlas_name} ({atlas.size})")


if __name__ == "__main__":
    main()
