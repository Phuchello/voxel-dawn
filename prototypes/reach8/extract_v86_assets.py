"""Extract & clean V8.6 pixel-art sprites from Nano Banana / image-generator JPG sheets.

Removes flat #FF00FF magenta chroma-key cleanly with despilled dark edges,
separates each sprite component by X projection gaps, aligns animation frames
consistently by bottom-center foot/base across frames so ZERO jitter occurs,
downsamples crisply to 16 px/stud pixel dimensions, and saves transparent PNGs
into prototypes/reach8/art/v86/ plus an inspection contact sheet.
"""
from __future__ import annotations

import argparse
import os
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps

ART_DIR = Path(__file__).resolve().parent / "art/v86"


def _find_latest(raw_dir: Path, prefix: str) -> Path:
    hits = sorted(list(raw_dir.glob(f"{prefix}*.jpg")) + list(raw_dir.glob(f"{prefix}*.png")))
    if not hits:
        raise SystemExit(f"ERROR: missing raw asset matching '{prefix}*' in {raw_dir}")
    return hits[-1]


def key_magenta(img: Image.Image) -> Image.Image:
    """Remove flat #FF00FF magenta background and despill magenta fringe pixels."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    # 1. Mark definite magenta background pixels
    is_bg = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            # Strong magenta dominance (JPEG compression tolerant)
            mag = min(r, b) - g
            if (mag > 78 and r > 150 and b > 140 and g < 120) or (r > 195 and b > 180 and g < 95):
                is_bg[y][x] = True
                px[x, y] = (0, 0, 0, 0)
    # 2. Clean 1-pixel fringe halos around surviving foreground pixels
    for y in range(h):
        for x in range(w):
            if is_bg[y][x]:
                continue
            adj_bg = False
            for dy in (-1, 0, 1):
                ny = y + dy
                if 0 <= ny < h:
                    for dx in (-1, 0, 1):
                        nx = x + dx
                        if 0 <= nx < w and is_bg[ny][nx]:
                            adj_bg = True
                            break
                if adj_bg:
                    break
            if adj_bg:
                r, g, b, a = px[x, y]
                mag = min(r, b) - g
                if mag > 45 and g < 110:
                    # Pure JPEG magenta bleed pixel -> drop cleanly
                    px[x, y] = (0, 0, 0, 0)
                elif mag > 16:
                    # Despill edge toward neutral dark outline
                    excess = int(mag * 0.72)
                    px[x, y] = (max(0, r - excess), g, max(0, b - excess), 255)
    # 3. Also kill isolated tiny specks of magenta-tinted leftovers in transparent gaps
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if px[x, y][3] == 0:
                continue
            n_trans = sum(
                1 for dy in (-1, 0, 1) for dx in (-1, 0, 1)
                if (dx or dy) and px[x + dx, y + dy][3] == 0
            )
            if n_trans >= 6:
                r, g, b, _ = px[x, y]
                if min(r, b) - g > 20:
                    px[x, y] = (0, 0, 0, 0)
    return rgba


def split_horizontal_objects(rgba: Image.Image, expected_count: int, min_width: int = 40) -> list[tuple[int, int, int, int]]:
    """Find contiguous foreground column spans and return bounding boxes (x0, y0, x1, y1)."""
    w, h = rgba.size
    alpha = rgba.split()[3]
    apx = alpha.load()
    col_has = [False] * w
    for x in range(w):
        cnt = 0
        for y in range(h):
            if apx[x, y] > 128:
                cnt += 1
        if cnt >= 6:
            col_has[x] = True

    spans: list[tuple[int, int]] = []
    in_span = False
    sx = 0
    for x in range(w):
        if col_has[x] and not in_span:
            sx = x
            in_span = True
        elif not col_has[x] and in_span:
            if x - sx >= min_width:
                spans.append((sx, x))
            in_span = False
    if in_span and w - sx >= min_width:
        spans.append((sx, w))

    # Merge tiny internal gaps (e.g. a spark detached slightly from blacksmith) if > expected_count
    while len(spans) > expected_count:
        best_i = 0
        best_gap = 10**9
        for i in range(len(spans) - 1):
            gap = spans[i + 1][0] - spans[i][1]
            if gap < best_gap:
                best_gap = gap
                best_i = i
        spans[best_i : best_i + 2] = [(spans[best_i][0], spans[best_i + 1][1])]

    if len(spans) != expected_count:
        raise RuntimeError(f"Expected {expected_count} objects, found {len(spans)}: {spans}")

    boxes = []
    for x0, x1 in spans:
        # Find tight vertical bounds inside [x0, x1)
        y0, y1 = h, 0
        for y in range(h):
            for x in range(x0, x1):
                if apx[x, y] > 128:
                    if y < y0:
                        y0 = y
                    if y + 1 > y1:
                        y1 = y + 1
        boxes.append((x0, y0, x1, y1))
    return boxes


def fit_bottom_center(rgba: Image.Image, boxes: list[tuple[int, int, int, int]], tw: int, th: int, pad_bottom: int = 2) -> list[Image.Image]:
    """Scale ALL frames by the exact same shared scale factor so feet/anvils stay 100% locked."""
    max_w = max(b[2] - b[0] for b in boxes)
    max_h = max(b[3] - b[1] for b in boxes)
    usable_w = tw - 4
    usable_h = th - pad_bottom - 2
    scale = min(usable_w / max_w, usable_h / max_h)

    # Shared baseline = bottommost y across all frames in source sheet
    shared_y1 = max(b[3] for b in boxes)
    out: list[Image.Image] = []
    for (x0, y0, x1, y1) in boxes:
        cw = x1 - x0
        # Include space down to shared_y1 so vertical bounce/breathing is preserved authentically!
        crop = rgba.crop((x0, y0, x1, shared_y1))
        nw = max(1, int(round(crop.width * scale)))
        nh = max(1, int(round(crop.height * scale)))
        # Box downsample then threshold alpha cleanly -> crisp pixel art silhouette
        resized = crop.resize((nw, nh), Image.Resampling.BOX)
        rpx = resized.load()
        for yy in range(nh):
            for xx in range(nw):
                r, g, b, a = rpx[xx, yy]
                if a < 120:
                    rpx[xx, yy] = (0, 0, 0, 0)
                else:
                    rpx[xx, yy] = (r, g, b, 255)
        canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
        paste_x = (tw - nw) // 2
        paste_y = th - pad_bottom - nh
        canvas.paste(resized, (paste_x, paste_y), resized)
        out.append(canvas)
    return out


def crisp_quantize(img: Image.Image, max_colors: int = 40) -> Image.Image:
    """Subtle per-sprite palette quantization preserving exact binary alpha."""
    rgba = img.convert("RGBA")
    alpha = rgba.split()[3]
    rgb = rgba.convert("RGB")
    q = rgb.quantize(colors=max_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
    q.putalpha(alpha.point(lambda v: 255 if v >= 128 else 0))
    return q


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--raw-dir", type=str, default=os.environ.get("VD_RAW_ASSET_DIR", ""))
    ap.add_argument("--preview", type=str, default="")
    args = ap.parse_args()
    if not args.raw_dir:
        raise SystemExit("ERROR: pass --raw-dir <folder> or set VD_RAW_ASSET_DIR.")
    raw_dir = Path(args.raw_dir)
    raw_traveler = _find_latest(raw_dir, "raw_traveler_sheet")
    raw_blacksmith = _find_latest(raw_dir, "raw_blacksmith_sheet")
    raw_guard = _find_latest(raw_dir, "raw_gate_guard_sheet")
    raw_ruins = _find_latest(raw_dir, "raw_ruins_cottage")

    ART_DIR.mkdir(parents=True, exist_ok=True)
    saved: list[tuple[str, Image.Image]] = []

    def process_sheet(path: Path, count: int, prefix: str, tw: int, th: int, max_colors: int = 40, mirror_second: bool = False):
        with Image.open(path) as im:
            keyed = key_magenta(im)
        boxes = split_horizontal_objects(keyed, count)
        frames = fit_bottom_center(keyed, boxes, tw, th, pad_bottom=2)
        for i, fr in enumerate(frames):
            q = crisp_quantize(fr, max_colors=max_colors)
            out_name = f"{prefix}_{i}.png" if count > 1 else f"{prefix}.png"
            q.save(ART_DIR / out_name, "PNG")
            saved.append((out_name, q))
            print(f"Saved {out_name} ({tw}x{th}) from box {boxes[i]}")
        if mirror_second and len(frames) == 1:
            mir = crisp_quantize(ImageOps.mirror(frames[0]), max_colors=max_colors)
            mir.save(ART_DIR / f"{prefix}_r.png", "PNG")
            saved.append((f"{prefix}_r.png", mir))

    # 1. Hearth Traveler (4 frames: 96x72 -> 6.0x4.5 studs)
    process_sheet(raw_traveler, 4, "v86_traveler", 96, 72, max_colors=42)
    # 2. Forge Blacksmith (4 frames: 96x80 -> 6.0x5.0 studs)
    process_sheet(raw_blacksmith, 4, "v86_blacksmith", 96, 80, max_colors=42)
    # 3. Sun Gate Sentinel (2 frames: 56x72 -> 3.5x4.5 studs)
    process_sheet(raw_guard, 2, "v86_gate_guard", 56, 72, max_colors=36)

    # 4. Ruin Arch & Distant Cottage (2 distinct objects with custom sizes!)
    with Image.open(raw_ruins) as im:
        keyed_rc = key_magenta(im)
    rc_boxes = split_horizontal_objects(keyed_rc, 2)
    arch = crisp_quantize(fit_bottom_center(keyed_rc, [rc_boxes[0]], 96, 112, pad_bottom=2)[0], max_colors=38)
    arch_r = ImageOps.mirror(arch)
    cottage = crisp_quantize(fit_bottom_center(keyed_rc, [rc_boxes[1]], 112, 96, pad_bottom=2)[0], max_colors=42)
    arch.save(ART_DIR / "v86_ruin_arch_l.png", "PNG")
    arch_r.save(ART_DIR / "v86_ruin_arch_r.png", "PNG")
    cottage.save(ART_DIR / "v86_distant_cottage.png", "PNG")
    saved.extend([
        ("v86_ruin_arch_l.png", arch),
        ("v86_ruin_arch_r.png", arch_r),
        ("v86_distant_cottage.png", cottage),
    ])
    print("Saved v86_ruin_arch_l/r.png (96x112), v86_distant_cottage.png (112x96)")

    # Optional crisp contact sheet preview on dark twilight slate background (#1C2438)
    if args.preview:
        scale = 2
        pad = 16
        rows_def = [
            [s for s in saved if s[0].startswith("v86_traveler")],
            [s for s in saved if s[0].startswith("v86_blacksmith")],
            [s for s in saved if s[0].startswith("v86_gate_guard")] + [s for s in saved if s[0].startswith("v86_ruin_arch")] + [s for s in saved if s[0].startswith("v86_distant")],
        ]
        cw = max(sum(im.width * scale + pad for _, im in row) + pad for row in rows_def)
        ch = sum(max(im.height * scale for _, im in row) + 28 + pad for row in rows_def) + pad
        sheet = Image.new("RGBA", (cw, ch), (28, 36, 56, 255))
        dw = ImageDraw.Draw(sheet)
        cy = pad
        for row in rows_def:
            cx = pad
            rh = max(im.height * scale for _, im in row)
            for name, im in row:
                up = im.resize((im.width * scale, im.height * scale), Image.Resampling.NEAREST)
                # Baseline grid box
                dw.rectangle([cx - 2, cy - 2, cx + up.width + 1, cy + up.height + 1], outline=(62, 76, 108, 255))
                sheet.paste(up, (cx, cy + (rh - up.height)), up)
                dw.text((cx, cy + rh + 4), name, fill=(232, 212, 168, 255))
                cx += up.width + pad
            cy += rh + 28 + pad
        prev = Path(args.preview)
        prev.parent.mkdir(parents=True, exist_ok=True)
        sheet.save(prev, "PNG")
        print(f"Saved preview -> {prev}")


if __name__ == "__main__":
    main()
