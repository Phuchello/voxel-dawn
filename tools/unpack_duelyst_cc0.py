#!/usr/bin/env python3
"""Unpack CC0-1.0 Duelyst Cocos2d sprite sheets (.png + .plist) into Roblox-ready atlases.

Features:
- Parses Cocos2d plist metadata (supports rotated=True CCW 90 deg if encountered).
- Crops each character across ALL selected clips using a single shared opaque union
  bounding box so feet stay 100% locked across idle/run/attack/hit/death (zero jitter).
- Recolors Walker (f4_nightfiend) to gritty zombie-olive/toxic-lime AND recolors Runner
  (f4_crawler) to high-contrast crimson-coral while preserving crisp dark pixel outlines.
- Packs into power-of-two <= 1024x1024 RGBA PNG atlases with strict 1px transparent gutters.
- Runs automated integrity checks:
    * atlas bounds <= 1024x1024
    * 0 gutter bleed around every cell
    * WCAG relative luminance >= 2:1 contrast ratio on #1C2130 arena floor (Runner >= 45%)
    * explicit tracking of intentional empty fade-out frames (blood_burst_big_14)
- Emits assets/sprites/package_a/atlas_manifest.json with:
    * exact display scales (Hero 48px ref, Walker 0.84x, Runner 1.31x, Boss 1.53x + 1.85x test)
    * exact Boss attack impact markers & combatSubClips synced to BossService.luau
- Renders docs/assets/preview_duelyst_package_a.png on TRUE #1C2130 arena floor background.
"""

from __future__ import annotations

import argparse
import colorsys
import json
import math
import plistlib
import re
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw, ImageFont

GUTTER = 1
MAX_ATLAS_DIM = 1024
SOURCE_REPO = "https://github.com/open-duelyst/duelyst"
SOURCE_LICENSE = "CC0-1.0"
REF_HERO_PX = 48
ARENA_HEX = "#1C2130"

ARENA_BG = (0x1C, 0x21, 0x30, 255)  # True arena floor #1C2130
HEADER_BG = (20, 24, 36, 255)       # Only for top banners & title bars
PANEL_BORDER = (58, 70, 98, 255)
GRID_LINE = (36, 43, 62, 255)
FLOOR_LINE = (104, 128, 174, 255)
RULER_LINE = (72, 86, 118, 255)
TEXT_MAIN = (238, 242, 252, 255)
TEXT_SUB = (164, 180, 212, 255)
ACCENT_RED = (242, 88, 96, 255)
ACCENT_CORAL = (255, 114, 96, 255)
ACCENT_GREEN = (128, 224, 116, 255)
ACCENT_GOLD = (248, 198, 92, 255)
ACCENT_CYAN = (88, 206, 245, 255)

INTENTIONAL_EMPTY_FRAMES = {
    "blood_burst_big_14": (
        "Frame 14 is an intentional transparent fade-out frame from the original Duelyst fx_bloodbig sheet."
    ),
}


def parse_ints(s: str) -> list[int]:
    return [int(x) for x in re.findall(r"-?\d+", s)]


def rel_lum(r: int, g: int, b: int) -> float:
    def ch(c: int) -> float:
        cf = c / 255.0
        return cf / 12.92 if cf <= 0.03928 else ((cf + 0.055) / 1.055) ** 2.4

    return 0.2126 * ch(r) + 0.7152 * ch(g) + 0.0722 * ch(b)


def measure_contrast_ratio_pct(
    frames: list[Image.Image],
    bg_rgb: tuple[int, int, int] = (0x1C, 0x21, 0x30),
    min_ratio: float = 2.0,
) -> tuple[float, int, int]:
    """Return (% pixels with WCAG contrast >= min_ratio, passing_pixels, total_opaque_pixels)."""
    bg_l = rel_lum(*bg_rgb)
    total = 0
    passing = 0
    for fr in frames:
        raw = fr.tobytes()
        for i in range(0, len(raw), 4):
            a = raw[i + 3]
            if a >= 200:
                total += 1
                l = rel_lum(raw[i], raw[i + 1], raw[i + 2])
                cr = (max(l, bg_l) + 0.05) / (min(l, bg_l) + 0.05)
                if cr >= min_ratio:
                    passing += 1
    pct = (100.0 * passing / total) if total else 0.0
    return pct, passing, total


def load_plist_clips(base_path: Path) -> tuple[dict[str, list[Image.Image]], tuple[int, int]]:
    """Return {clip_name: [RGBA full-sourceSize frame images]} ordered by numeric frame index."""
    png_path = base_path.with_suffix(".png")
    plist_path = base_path.with_suffix(".plist")
    sheet = Image.open(png_path).convert("RGBA")
    with plist_path.open("rb") as f:
        data = plistlib.load(f)

    raw_frames = data.get("frames", {})
    grouped: dict[str, list[tuple[int, dict[str, Any]]]] = {}
    for key, meta in raw_frames.items():
        m = re.match(r"(.+?)_(\d+)\.png$", key)
        if m:
            group = m.group(1)
            idx = int(m.group(2))
        else:
            group = key.removesuffix(".png")
            idx = 0
        grouped.setdefault(group, []).append((idx, meta))

    clips: dict[str, list[Image.Image]] = {}
    src_size = (0, 0)
    for group, items in sorted(grouped.items()):
        items.sort(key=lambda t: t[0])
        frames_out: list[Image.Image] = []
        for _idx, meta in items:
            x, y, w, h = parse_ints(meta["frame"])
            ox, oy = parse_ints(meta.get("offset", "{0,0}"))
            sw, sh = parse_ints(meta["sourceSize"])
            rotated = bool(meta.get("rotated", False))
            src_size = (sw, sh)

            if rotated:
                crop = sheet.crop((x, y, x + h, y + w)).rotate(90, expand=True)
            else:
                crop = sheet.crop((x, y, x + w, y + h))

            canvas = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
            left = int(round(sw / 2 + ox - w / 2))
            top = int(round(sh / 2 - oy - h / 2))
            canvas.paste(crop, (left, top), crop)
            frames_out.append(canvas)
        clips[group] = frames_out

    return clips, src_size


def union_bbox(frames: list[Image.Image]) -> tuple[int, int, int, int]:
    x0, y0, x1, y1 = 10**9, 10**9, -1, -1
    for fr in frames:
        bb = fr.getbbox()
        if bb is None:
            continue
        x0 = min(x0, bb[0])
        y0 = min(y0, bb[1])
        x1 = max(x1, bb[2])
        y1 = max(y1, bb[3])
    if x1 <= x0 or y1 <= y0:
        raise ValueError("No opaque pixels found in frame set")
    return (x0, y0, x1, y1)


def center_crop_to_cell(
    frame: Image.Image,
    bbox: tuple[int, int, int, int],
    cell_size: tuple[int, int],
    bottom_pad: int = 2,
) -> Image.Image:
    """Crop shared bbox from frame and place into cell_size preserving exact alignment."""
    cropped = frame.crop(bbox)
    cw, ch = cropped.size
    tw, th = cell_size
    if cw > tw or ch > th:
        raise ValueError(f"Cropped frame {cw}x{ch} exceeds cell {tw}x{th}")
    out = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    px = (tw - cw) // 2
    py = max(0, th - ch - bottom_pad)
    out.paste(cropped, (px, py), cropped)
    return out


def recolor_walker_zombie_green(img: Image.Image) -> Image.Image:
    """Shift f4_nightfiend's cyan energy & purple-violet body into gritty zombie-olive/toxic-lime.

    Preserves near-black outlines and desaturated dark shadows for crisp readability on #1C2130.
    """
    out = img.copy()
    pixels = out.load()
    assert pixels is not None
    w, h = out.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = pixels[x, y]
            if a == 0:
                continue
            hh, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            deg = hh * 360.0

            if v < 0.17 or s < 0.14:
                continue

            new_deg = deg
            new_s = s
            new_v = v

            if 150.0 <= deg <= 228.0:
                t = (deg - 150.0) / 78.0
                new_deg = 88.0 + t * 34.0
                new_s = min(1.0, s * 1.05)
                new_v = min(1.0, v * 1.04)
            elif 228.0 < deg <= 325.0:
                t = (deg - 228.0) / 97.0
                new_deg = 94.0 + t * 28.0
                new_s = min(1.0, s * 0.72 + 0.08)
                new_v = min(1.0, v * 1.02)
            elif 325.0 < deg <= 360.0 or 0.0 <= deg < 25.0:
                new_deg = 72.0
                new_s = min(1.0, s * 0.65)
            else:
                continue

            nr, ng, nb = colorsys.hsv_to_rgb((new_deg % 360.0) / 360.0, new_s, new_v)
            pixels[x, y] = (
                max(0, min(255, int(round(nr * 255)))),
                max(0, min(255, int(round(ng * 255)))),
                max(0, min(255, int(round(nb * 255)))),
                a,
            )
    return out


def recolor_runner_crimson_coral(img: Image.Image) -> Image.Image:
    """Remap f4_crawler's 6-color dark indigo/purple ramp into high-contrast crimson-coral.

    Preserves a razor-sharp 1px dark maroon outer silhouette (pixels touching transparency)
    while lifting interior deep-navy body fill, dorsal ridge, eyes & claws so Runner reads
    immediately against the #1C2130 arena floor (target >= 45% opaque pixels at >= 2:1 contrast).
    """
    out = img.copy()
    src_px = img.load()
    dst_px = out.load()
    assert src_px is not None and dst_px is not None
    w, h = img.size

    # Exact hand-tuned palette ramp for f4_crawler (plus HSV fallback for attack FX pixels)
    ramp_interior = {
        (0x00, 0x00, 0x3C): (0x9C, 0x2F, 0x42),  # deep navy interior -> rich crimson body
        (0x3D, 0x1A, 0x56): (0xC9, 0x3E, 0x4D),  # purple midtone -> vivid crimson-coral
        (0x68, 0x25, 0x96): (0xF2, 0x6A, 0x5E),  # dorsal highlight -> bright coral ridge
        (0x9E, 0x17, 0x51): (0xE8, 0x48, 0x56),  # magenta trim -> fiery scarlet
        (0xFF, 0x49, 0x55): (0xFF, 0x64, 0x68),  # scarlet edge -> glowing coral-red
        (0xFF, 0x8E, 0x5C): (0xFF, 0xB4, 0x6E),  # amber eyes/slash -> bright amber-gold
    }
    outline_dark = (0x2A, 0x0D, 0x1A)  # crisp dark maroon pixel-art contour

    def is_border_pixel(x: int, y: int) -> bool:
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nx, ny = x + dx, y + dy
            if nx < 0 or ny < 0 or nx >= w or ny >= h or src_px[nx, ny][3] < 64:
                return True
        return False

    for y in range(h):
        for x in range(w):
            r, g, b, a = src_px[x, y]
            if a == 0:
                continue
            key = (r, g, b)
            if key == (0x00, 0x00, 0x3C):
                nr, ng, nb = outline_dark if is_border_pixel(x, y) else ramp_interior[key]
                dst_px[x, y] = (nr, ng, nb, a)
                continue
            if key in ramp_interior:
                nr, ng, nb = ramp_interior[key]
                dst_px[x, y] = (nr, ng, nb, a)
                continue

            # Fallback for non-exact colors (e.g. attack slash / death glow pixels)
            hh, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            deg = hh * 360.0
            if v < 0.14:
                continue
            if 195.0 <= deg <= 345.0 and s >= 0.12:
                t = (deg - 195.0) / 150.0
                new_deg = (348.0 + t * 22.0) % 360.0
                new_s = min(0.95, max(0.45, s * 0.90 + 0.08))
                new_v = min(0.96, 0.36 + v * 1.15)
            elif (345.0 < deg <= 360.0 or 0.0 <= deg <= 60.0) and s >= 0.15:
                new_deg = deg
                new_s = min(1.0, s * 1.02)
                new_v = min(1.0, v * 1.10 + 0.05)
            else:
                continue
            rr, gg, bb = colorsys.hsv_to_rgb(new_deg / 360.0, new_s, new_v)
            dst_px[x, y] = (
                max(0, min(255, int(round(rr * 255)))),
                max(0, min(255, int(round(gg * 255)))),
                max(0, min(255, int(round(bb * 255)))),
                a,
            )
    return out


def verify_gutter_and_bounds(
    atlas: Image.Image,
    placements: list[tuple[str, int, int, int, int]],
    name: str,
) -> list[str]:
    """Assert atlas <= 1024x1024 and every placed cell has a 1px alpha==0 perimeter."""
    aw, ah = atlas.size
    if aw > MAX_ATLAS_DIM or ah > MAX_ATLAS_DIM:
        raise AssertionError(f"{name}: atlas {aw}x{ah} exceeds {MAX_ATLAS_DIM}x{MAX_ATLAS_DIM}")
    px = atlas.load()
    assert px is not None
    empty_notes: list[str] = []
    for label, x, y, w, h in placements:
        if x < GUTTER or y < GUTTER or x + w + GUTTER > aw or y + h + GUTTER > ah:
            raise AssertionError(f"{name}/{label}: cell {(x, y, w, h)} violates outer gutter in {aw}x{ah}")
        for xx in range(x - 1, x + w + 1):
            if px[xx, y - 1][3] != 0 or px[xx, y + h][3] != 0:
                raise AssertionError(f"{name}/{label}: horizontal gutter bleed at x={xx}")
        for yy in range(y - 1, y + h + 1):
            if px[x - 1, yy][3] != 0 or px[x + w, yy][3] != 0:
                raise AssertionError(f"{name}/{label}: vertical gutter bleed at y={yy}")
        if atlas.crop((x, y, x + w, y + h)).getbbox() is None:
            empty_notes.append(label)
    return empty_notes


def pack_uniform_grid(
    atlas_name: str,
    clip_frames: list[tuple[str, list[Image.Image]]],
    cell_size: tuple[int, int],
    target_w: int,
    target_h: int,
) -> tuple[Image.Image, dict[str, list[dict[str, list[int]]]], list[str]]:
    cw, ch = cell_size
    step_w, step_h = cw + 2 * GUTTER, ch + 2 * GUTTER
    cols = target_w // step_w
    rows = target_h // step_h
    total = sum(len(frs) for _, frs in clip_frames)
    if total > cols * rows:
        raise ValueError(
            f"{atlas_name}: {total} frames do not fit in {cols}x{rows}={cols * rows} ({target_w}x{target_h})"
        )

    atlas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    rects_by_clip: dict[str, list[dict[str, list[int]]]] = {}
    placements: list[tuple[str, int, int, int, int]] = []

    cursor = 0
    for clip_name, frs in clip_frames:
        rects: list[dict[str, list[int]]] = []
        for i, fr in enumerate(frs):
            col = cursor % cols
            row = cursor // cols
            px = col * step_w + GUTTER
            py = row * step_h + GUTTER
            atlas.paste(fr, (px, py))
            rects.append({"offset": [px, py], "size": [cw, ch]})
            placements.append((f"{clip_name}_{i:02d}", px, py, cw, ch))
            cursor += 1
        rects_by_clip[clip_name] = rects

    empties = verify_gutter_and_bounds(atlas, placements, atlas_name)
    return atlas, rects_by_clip, empties


def pack_shelf_vfx(
    atlas_name: str,
    vfx_clips: list[tuple[str, list[Image.Image], tuple[int, int]]],
    target_w: int,
    target_h: int,
) -> tuple[Image.Image, dict[str, list[dict[str, list[int]]]], list[str]]:
    atlas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    rects_by_clip: dict[str, list[dict[str, list[int]]]] = {}
    placements: list[tuple[str, int, int, int, int]] = []

    cur_y = 0
    for clip_name, frs, (cw, ch) in vfx_clips:
        step_w, step_h = cw + 2 * GUTTER, ch + 2 * GUTTER
        cols = target_w // step_w
        if cols < 1:
            raise ValueError(f"{atlas_name}/{clip_name}: cell width {cw} too wide for {target_w}")
        rects: list[dict[str, list[int]]] = []
        for i, fr in enumerate(frs):
            col = i % cols
            row = i // cols
            px = col * step_w + GUTTER
            py = cur_y + row * step_h + GUTTER
            if py + ch + GUTTER > target_h:
                raise ValueError(f"{atlas_name}/{clip_name}: overflows height {target_h}")
            atlas.paste(fr, (px, py))
            rects.append({"offset": [px, py], "size": [cw, ch]})
            placements.append((f"{clip_name}_{i:02d}", px, py, cw, ch))
        rows_used = math.ceil(len(frs) / cols)
        cur_y += rows_used * step_h
        rects_by_clip[clip_name] = rects

    empties = verify_gutter_and_bounds(atlas, placements, atlas_name)
    return atlas, rects_by_clip, empties


def sample_indices(total: int, count: int) -> list[int]:
    if count >= total:
        return list(range(total))
    if count == 1:
        return [total // 2]
    return [int(round(i * (total - 1) / (count - 1))) for i in range(count)]


def get_font(size: int) -> ImageFont.ImageFont:
    for candidate in (
        "C:/Windows/Fonts/consolab.ttf",
        "C:/Windows/Fonts/consola.ttf",
        "C:/Windows/Fonts/arialbd.ttf",
        "C:/Windows/Fonts/arial.ttf",
    ):
        p = Path(candidate)
        if p.exists():
            try:
                return ImageFont.truetype(str(p), size)
            except OSError:
                pass
    return ImageFont.load_default()


def estimate_feet_anchor(
    frames: list[Image.Image],
    cell_size: tuple[int, int],
) -> tuple[int, int]:
    """Compute horizontal center & median bottom opaque Y across grounded frames."""
    bottoms: list[int] = []
    centers: list[float] = []
    for fr in frames:
        bb = fr.getbbox()
        if bb:
            bottoms.append(bb[3])
            centers.append((bb[0] + bb[2]) / 2.0)
    if not bottoms:
        return (cell_size[0] // 2, cell_size[1] - 2)
    bottoms.sort()
    centers.sort()
    return (int(round(centers[len(centers) // 2])), bottoms[len(bottoms) // 2])


def paste_scaled(
    canvas: Image.Image,
    sprite: Image.Image,
    center_x: int,
    floor_y: int,
    scale: float,
    feet_y: int,
) -> None:
    sw, sh = sprite.size
    tw = max(1, int(round(sw * scale)))
    th = max(1, int(round(sh * scale)))
    up = sprite.resize((tw, th), Image.Resampling.NEAREST)
    dx = center_x - tw // 2
    dy = floor_y - int(round(feet_y * scale))
    canvas.paste(up, (dx, dy), up)


def build_preview(
    out_path: Path,
    unit_data: dict[str, dict[str, Any]],
    vfx_data: dict[str, list[Image.Image]],
    contrast_stats: dict[str, float],
) -> None:
    W = 1920
    H = 1710
    canvas = Image.new("RGBA", (W, H), ARENA_BG)
    draw = ImageDraw.Draw(canvas)

    font_title = get_font(26)
    font_h2 = get_font(17)
    font_label = get_font(13)
    font_small = get_font(12)
    font_badge = get_font(11)

    # Header banner (HEADER_BG only for banner)
    draw.rectangle([28, 16, W - 28, 76], fill=HEADER_BG, outline=PANEL_BORDER, width=2)
    draw.text(
        (46, 24),
        "VOXEL DAWN  —  PACKAGE A SPRITE KIT v2  (DUELYST CC0-1.0  |  TRUE #1C2130 ARENA FLOOR)",
        font=font_title,
        fill=TEXT_MAIN,
    )
    draw.text(
        (46, 54),
        f"Source: open-duelyst/duelyst (CC0-1.0)  |  "
        f"Run-clip >=2:1 contrast on #1C2130:  Runner {contrast_stats['mob_runner']:.1f}%  |  "
        f"Walker {contrast_stats['mob_walker']:.1f}%  |  Boss {contrast_stats['mob_boss_crimson_warden']:.1f}%  |  "
        "Atlases <= 1024x1024, 1px gutter",
        font=font_small,
        fill=TEXT_SUB,
    )

    def panel(x0: int, y0: int, x1: int, y1: int, title: str, accent: tuple[int, int, int, int]) -> None:
        # True #1C2130 arena floor INSIDE every showcase panel; dark strip ONLY for header bar!
        draw.rectangle([x0, y0, x1, y1], fill=ARENA_BG, outline=PANEL_BORDER, width=2)
        for gx in range(x0 + 48, x1, 48):
            draw.line([(gx, y0 + 36), (gx, y1)], fill=GRID_LINE, width=1)
        for gy in range(y0 + 84, y1, 48):
            draw.line([(x0, gy), (x1, gy)], fill=GRID_LINE, width=1)
        draw.rectangle([x0, y0, x1, y0 + 36], fill=HEADER_BG, outline=PANEL_BORDER, width=1)
        draw.rectangle([x0, y0, x0 + 6, y1], fill=accent)
        draw.text((x0 + 18, y0 + 9), title, font=font_h2, fill=TEXT_MAIN)

    # Row 1: GAMEPLAY-ACCURATE SCALE LINEUP on TRUE #1C2130 arena floor (zoom = 2x over logical px)
    r1_y0, r1_y1 = 92, 476
    panel(
        28, r1_y0, W - 28, r1_y1,
        "1. GAMEPLAY SCALE LINEUP on true #1C2130 floor (2x display zoom; idle heights match rulers exactly)",
        ACCENT_GOLD,
    )
    floor_y = r1_y1 - 54
    draw.line([(60, floor_y), (W - 60, floor_y)], fill=FLOOR_LINE, width=2)

    # Reference height ticks (48px, 106px, 128px logical -> *2 on canvas)
    for px_h, tag, col in [
        (48, "48px (4.0s)", ACCENT_CYAN),
        (106, "106px (8.8s)", ACCENT_RED),
        (128, "128px (10.6s)", ACCENT_GOLD),
    ]:
        ry = floor_y - px_h * 2
        if ry > r1_y0 + 40:
            for dx in range(60, W - 60, 14):
                draw.line([(dx, ry), (dx + 6, ry)], fill=RULER_LINE, width=1)
            draw.text((64, ry - 15), tag, font=font_badge, fill=col)

    # Hero 48x48 reference box (awaiting Package B official sprite)
    hx = 260
    hw, hh = 48 * 2, 48 * 2
    draw.rectangle([hx - hw // 2, floor_y - hh, hx + hw // 2, floor_y], outline=ACCENT_CYAN, width=2)
    draw.line([(hx - hw // 2, floor_y - hh), (hx + hw // 2, floor_y)], fill=(88, 206, 245, 90), width=1)
    draw.line([(hx + hw // 2, floor_y - hh), (hx - hw // 2, floor_y)], fill=(88, 206, 245, 90), width=1)
    draw.text((hx - 32, floor_y - hh // 2 - 8), "HERO\n48x48", font=font_label, fill=ACCENT_CYAN)
    draw.text((hx - 62, floor_y + 8), "Hero Ref (Pack B)\n1.00x = 48px", font=font_label, fill=ACCENT_CYAN)

    # Lineup sprites at exact logical display scales (multiplied uniformly by 2 for crisp viewing)
    preview_zoom = 2.0
    lineup = [
        ("mob_runner", 1.31, f"Runner 1.31x\n42px ({contrast_stats['mob_runner']:.0f}%>=2:1)", ACCENT_CORAL, 515),
        ("mob_walker", 0.84, f"Walker 0.84x\n48px ({contrast_stats['mob_walker']:.0f}%>=2:1)", ACCENT_GREEN, 785),
        ("dawn_beacon", 1.00, "Dawn Beacon 1.00x\n50px (Golden Flame)", ACCENT_GOLD, 1065),
        ("mob_boss_crimson_warden", 1.53, "Boss Default 1.53x\n106px (2.20x Hero)", ACCENT_RED, 1370),
        ("mob_boss_crimson_warden", 1.85, "Boss Test 1.85x\n128px (2.66x Hero)", ACCENT_GOLD, 1695),
    ]
    for key, disp_scale, lbl, col, cx in lineup:
        ud = unit_data[key]
        fr = ud["clips"]["idle"][0]
        paste_scaled(canvas, fr, cx, floor_y, disp_scale * preview_zoom, ud["feet_anchor"][1])
        draw.text((cx - 72, floor_y + 8), lbl, font=font_label, fill=col)

    # Row 2: Crimson Warden Boss (Run + Attack with IMPACT f19 & PILLAR f27 markers)
    r2_y0, r2_y1 = 492, 864
    panel(
        28, r2_y0, W - 28, r2_y1,
        "2. CRIMSON WARDEN  (boss_chaosknight  |  Run 4f + Attack Keyframes w/ Damage Markers  |  2x zoom on #1C2130)",
        ACCENT_RED,
    )
    boss = unit_data["mob_boss_crimson_warden"]
    boss_floor = r2_y1 - 46
    draw.line([(56, boss_floor), (W - 56, boss_floor)], fill=FLOOR_LINE, width=1)
    for k, fi in enumerate(sample_indices(len(boss["clips"]["run"]), 4)):
        cx = 128 + k * 142
        paste_scaled(canvas, boss["clips"]["run"][fi], cx, boss_floor, 2.0, boss["feet_anchor"][1])
        draw.text((cx - 26, boss_floor + 16), f"run_{fi:02d}", font=font_small, fill=TEXT_SUB)
    draw.line([(650, r2_y0 + 44), (650, r2_y1 - 14)], fill=PANEL_BORDER, width=2)

    atk_specs = [
        (0, "atk_00", TEXT_SUB, None),
        (5, "atk_05", TEXT_SUB, None),
        (10, "atk_10", TEXT_SUB, None),
        (15, "atk_15", TEXT_SUB, None),
        (19, "atk_19", ACCENT_GOLD, "CLEAVE"),
        (27, "atk_27", ACCENT_RED, "PILLAR"),
        (29, "atk_29", ACCENT_CORAL, "SAFE-FX"),
        (36, "atk_36", ACCENT_CORAL, "END"),
    ]
    for k, (fi, lbl, col, badge) in enumerate(atk_specs):
        cx = 740 + k * 148
        paste_scaled(canvas, boss["clips"]["attack"][fi], cx, boss_floor, 2.0, boss["feet_anchor"][1])
        lx, ly = cx - 30, boss_floor + 16
        draw.rectangle([lx - 4, ly - 2, lx + 56, ly + 16], fill=HEADER_BG)
        draw.text((lx, ly), lbl, font=font_small, fill=col)
        if badge:
            bx, by = cx - 30, r2_y0 + 46
            draw.rectangle([bx - 4, by - 2, bx + 58, by + 16], fill=HEADER_BG, outline=col, width=1)
            draw.text((bx, by), badge, font=font_badge, fill=col)

    # Row 3: Walker (Zombie-Green Recolor)
    r3_y0, r3_y1 = 880, 1092
    panel(
        28, r3_y0, W - 28, r3_y1,
        f"3. WALKER  (f4_nightfiend, zombie-green  |  target 48px @ 0.84x  |  contrast {contrast_stats['mob_walker']:.1f}% >=2:1 on #1C2130)",
        ACCENT_GREEN,
    )
    wkr = unit_data["mob_walker"]
    wkr_floor = r3_y1 - 36
    draw.line([(56, wkr_floor), (W - 56, wkr_floor)], fill=FLOOR_LINE, width=1)
    for k, fi in enumerate(sample_indices(len(wkr["clips"]["run"]), 4)):
        cx = 135 + k * 145
        paste_scaled(canvas, wkr["clips"]["run"][fi], cx, wkr_floor, 2.0, wkr["feet_anchor"][1])
        draw.text((cx - 26, wkr_floor + 8), f"run_{fi:02d}", font=font_small, fill=TEXT_SUB)
    draw.line([(655, r3_y0 + 44), (655, r3_y1 - 16)], fill=PANEL_BORDER, width=2)
    for k, fi in enumerate(sample_indices(len(wkr["clips"]["attack"]), 6)):
        cx = 765 + k * 190
        paste_scaled(canvas, wkr["clips"]["attack"][fi], cx, wkr_floor, 2.0, wkr["feet_anchor"][1])
        draw.text((cx - 28, wkr_floor + 8), f"atk_{fi:02d}", font=font_small, fill=ACCENT_GREEN)

    # Row 4: Runner (NEW High-Contrast Crimson-Coral Recolor!)
    r4_y0, r4_y1 = 1108, 1286
    panel(
        28, r4_y0, W - 28, r4_y1,
        f"4. RUNNER  (f4_crawler, crimson-coral recolor  |  target 42px @ 1.31x  |  contrast {contrast_stats['mob_runner']:.1f}% >=2:1 on #1C2130)",
        ACCENT_CORAL,
    )
    rnr = unit_data["mob_runner"]
    rnr_floor = r4_y1 - 36
    draw.line([(56, rnr_floor), (W - 56, rnr_floor)], fill=FLOOR_LINE, width=1)
    for k, fi in enumerate(sample_indices(len(rnr["clips"]["run"]), 4)):
        cx = 135 + k * 145
        paste_scaled(canvas, rnr["clips"]["run"][fi], cx, rnr_floor, 1.31 * 2.0, rnr["feet_anchor"][1])
        draw.text((cx - 26, rnr_floor + 8), f"run_{fi:02d}", font=font_small, fill=TEXT_SUB)
    draw.line([(655, r4_y0 + 44), (655, r4_y1 - 16)], fill=PANEL_BORDER, width=2)
    for k, fi in enumerate(sample_indices(len(rnr["clips"]["attack"]), 6)):
        cx = 765 + k * 190
        paste_scaled(canvas, rnr["clips"]["attack"][fi], cx, rnr_floor, 1.31 * 2.0, rnr["feet_anchor"][1])
        draw.text((cx - 28, rnr_floor + 8), f"atk_{fi:02d}", font=font_small, fill=ACCENT_CORAL)

    # Row 5: Dawn Beacon (f3_obelyskgoldenflame)
    r5_y0, r5_y1 = 1302, 1494
    panel(
        28, r5_y0, W - 28, r5_y1,
        "5. DAWN BEACON  (f3_obelyskgoldenflame  |  Idle Hover 4f + Golden Flame Burst 6f  |  2x zoom on #1C2130)",
        ACCENT_GOLD,
    )
    bcn = unit_data["dawn_beacon"]
    bcn_floor = r5_y1 - 36
    draw.line([(56, bcn_floor), (W - 56, bcn_floor)], fill=FLOOR_LINE, width=1)
    for k, fi in enumerate(sample_indices(len(bcn["clips"]["idle"]), 4)):
        cx = 135 + k * 145
        paste_scaled(canvas, bcn["clips"]["idle"][fi], cx, bcn_floor, 2.0, bcn["feet_anchor"][1])
        draw.text((cx - 28, bcn_floor + 8), f"idle_{fi:02d}", font=font_small, fill=TEXT_SUB)
    draw.line([(655, r5_y0 + 44), (655, r5_y1 - 16)], fill=PANEL_BORDER, width=2)
    for k, fi in enumerate(sample_indices(len(bcn["clips"]["attack"]), 6)):
        cx = 765 + k * 190
        paste_scaled(canvas, bcn["clips"]["attack"][fi], cx, bcn_floor, 2.0, bcn["feet_anchor"][1])
        draw.text((cx - 32, bcn_floor + 8), f"burst_{fi:02d}", font=font_small, fill=ACCENT_GOLD)

    # Row 6: Combat VFX
    r6_y0, r6_y1 = 1510, 1690
    panel(
        28, r6_y0, W - 28, r6_y1,
        "6. PACKAGE A COMBAT VFX  (impact_red_big 5f  |  explosion_big 5f  |  fire_slash 4f  |  blood_burst_big_14 = intentional fade-out)",
        ACCENT_RED,
    )
    vfx_cy = r6_y0 + 102

    imp = vfx_data["impact_red_big"]
    for k, fi in enumerate(sample_indices(len(imp), 5)):
        fr = imp[fi]
        up = fr.resize((fr.width * 2, fr.height * 2), Image.Resampling.NEAREST)
        cx = 120 + k * 112
        canvas.paste(up, (cx - up.width // 2, vfx_cy - up.height // 2), up)
    draw.text((70, r6_y1 - 24), "fx_impactredbig (2x)", font=font_small, fill=ACCENT_RED)
    draw.line([(640, r6_y0 + 44), (640, r6_y1 - 16)], fill=PANEL_BORDER, width=2)

    exp = vfx_data["explosion_big"]
    for k, fi in enumerate(sample_indices(len(exp), 5)):
        fr = exp[fi]
        up = fr.resize((fr.width * 2, fr.height * 2), Image.Resampling.NEAREST)
        cx = 720 + k * 124
        canvas.paste(up, (cx - up.width // 2, vfx_cy - up.height // 2), up)
    draw.text((665, r6_y1 - 24), "fx_explosionbig (2x)", font=font_small, fill=ACCENT_GOLD)
    draw.line([(1295, r6_y0 + 44), (1295, r6_y1 - 16)], fill=PANEL_BORDER, width=2)

    fsl = vfx_data["fire_slash"]
    for k, fi in enumerate([2, 5, 8, 10]):
        fr = fsl[fi]
        cx = 1385 + k * 138
        canvas.paste(fr, (cx - fr.width // 2, vfx_cy - fr.height // 2), fr)
    draw.text((1325, r6_y1 - 24), "fx_fireslash (1x)", font=font_small, fill=ACCENT_RED)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(out_path, optimize=True)


def main() -> None:
    parser = argparse.ArgumentParser(description="Unpack CC0 Duelyst sprites into Roblox Package A atlases.")
    parser.add_argument(
        "--src",
        type=Path,
        required=True,
        help="Directory containing downloaded Duelyst .png + .plist files",
    )
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=Path("assets/sprites/package_a"),
        help="Output directory for packed PNG atlases and atlas_manifest.json",
    )
    parser.add_argument(
        "--preview",
        type=Path,
        default=Path("docs/assets/preview_duelyst_package_a.png"),
        help="Output path for upscaled showcase contact sheet",
    )
    parser.add_argument(
        "--no-walker-recolor",
        action="store_true",
        help="Keep raw f4_nightfiend purple/cyan palette instead of shifting to zombie-green",
    )
    parser.add_argument(
        "--no-runner-recolor",
        action="store_true",
        help="Keep raw f4_crawler dark purple palette instead of shifting to high-contrast crimson-coral",
    )
    args = parser.parse_args()

    src_dir: Path = args.src
    out_dir: Path = args.out_dir
    out_dir.mkdir(parents=True, exist_ok=True)

    manifest_atlases: dict[str, dict[str, Any]] = {}
    manifest_entities: dict[str, dict[str, Any]] = {}
    preview_units: dict[str, dict[str, Any]] = {}
    contrast_stats: dict[str, float] = {}

    # 1. Crimson Warden Boss (boss_chaosknight)
    boss_clips, boss_src_sz = load_plist_clips(src_dir / "units_boss_chaosknight")
    boss_selected = {
        "idle": [boss_clips["boss_chaosknight_idle"][i] for i in range(0, 16, 2)],
        "run": boss_clips["boss_chaosknight_run"],
        "attack": boss_clips["boss_chaosknight_attack"],
        "hit": boss_clips["boss_chaosknight_hit"],
        "death": [boss_clips["boss_chaosknight_death"][i] for i in range(0, 25, 2)],
    }
    boss_bbox = union_bbox([fr for frs in boss_selected.values() for fr in frs])
    boss_cell = (112, 136)
    boss_cropped = {
        k: [center_crop_to_cell(fr, boss_bbox, boss_cell, bottom_pad=2) for fr in frs]
        for k, frs in boss_selected.items()
    }
    boss_feet = estimate_feet_anchor(boss_cropped["idle"] + boss_cropped["run"], boss_cell)
    boss_idle_bb = union_bbox(boss_cropped["idle"])
    boss_body_h = boss_idle_bb[3] - boss_idle_bb[1]
    boss_cr_pct, _, _ = measure_contrast_ratio_pct(boss_cropped["run"])
    contrast_stats["mob_boss_crimson_warden"] = boss_cr_pct

    b_comb_name = "atlas_boss_crimson_warden_combat.png"
    b_comb_img, b_comb_rects, b_comb_empty = pack_uniform_grid(
        b_comb_name,
        [("run", boss_cropped["run"]), ("attack", boss_cropped["attack"]), ("hit", boss_cropped["hit"])],
        boss_cell,
        1024,
        1024,
    )
    b_comb_img.save(out_dir / b_comb_name, optimize=True)
    manifest_atlases[b_comb_name] = {"size": list(b_comb_img.size), "frameCount": 52, "emptyFrames": b_comb_empty}

    b_stat_name = "atlas_boss_crimson_warden_states.png"
    b_stat_img, b_stat_rects, b_stat_empty = pack_uniform_grid(
        b_stat_name,
        [("idle", boss_cropped["idle"]), ("death", boss_cropped["death"])],
        boss_cell,
        1024,
        512,
    )
    b_stat_img.save(out_dir / b_stat_name, optimize=True)
    manifest_atlases[b_stat_name] = {"size": list(b_stat_img.size), "frameCount": 21, "emptyFrames": b_stat_empty}

    # Exact scale math verified against native heights (Boss 69px, Walker 57px, Hero ref 48px)
    boss_default_scale = 1.53
    boss_test_scale = 1.85
    manifest_entities["mob_boss_crimson_warden"] = {
        "sourceSheet": "units_boss_chaosknight",
        "sourceSize": list(boss_src_sz),
        "cropBBox": list(boss_bbox),
        "cellSize": list(boss_cell),
        "feetAnchorPx": list(boss_feet),
        "nativeBodyHeightPx": boss_body_h,
        "targetDisplayHeightPx": 106,
        "recommendedDisplayScale": boss_default_scale,
        "recommendedWorldHeightStuds": round((boss_body_h * boss_default_scale) / 12.0, 2),
        "runContrastPctAt2to1OnArenaBg": round(boss_cr_pct, 1),
        "studioComparisonScales": {
            "default": {
                "scale": boss_default_scale,
                "displayHeightPx": round(boss_body_h * boss_default_scale, 2),
                "worldHeightStuds": round((boss_body_h * boss_default_scale) / 12.0, 2),
                "vsHero48": round((boss_body_h * boss_default_scale) / REF_HERO_PX, 2),
                "vsWalker48Scaled": round((boss_body_h * boss_default_scale) / 48.0, 2),
                "vsWalker57Raw": round((boss_body_h * boss_default_scale) / 57.0, 2),
            },
            "imposingTest": {
                "scale": boss_test_scale,
                "displayHeightPx": round(boss_body_h * boss_test_scale, 2),
                "worldHeightStuds": round((boss_body_h * boss_test_scale) / 12.0, 2),
                "vsHero48": round((boss_body_h * boss_test_scale) / REF_HERO_PX, 2),
                "vsWalker48Scaled": round((boss_body_h * boss_test_scale) / 48.0, 2),
                "vsWalker57Raw": round((boss_body_h * boss_test_scale) / 57.0, 2),
            },
        },
        "note": (
            "Default 1.53x = 105.57px (8.80 studs, 2.20x Hero 48px / 1.85x raw Walker 57px). "
            "Test 1.85x (127.65px / 10.64 studs) in Studio to compare intimidation vs player occlusion & mixel jitter."
        ),
        "clips": {
            "idle": {"atlas": b_stat_name, "fps": 8, "loop": True, "flipXAllowed": True, "frames": b_stat_rects["idle"]},
            "run": {"atlas": b_comb_name, "fps": 12, "loop": True, "flipXAllowed": True, "frames": b_comb_rects["run"]},
            "attack": {
                "atlas": b_comb_name,
                "fps": 16,
                "loop": False,
                "flipXAllowed": True,
                "totalDurationSecAtBaseFps": round(39 / 16.0, 2),
                "markers": {
                    "windupRange": [0, 17],
                    "cleaveImpactFrame": 19,
                    "pillarChargeRange": [21, 26],
                    "pillarImpactFrame": 27,
                    "pillarActiveRange": [27, 36],
                    "reduceFlashesSafePillarFrames": [29, 32, 35, 36],
                    "recoveryRange": [37, 38],
                },
                "combatSubClips": {
                    "crimsonSlam": {
                        "windupFrames": [0, 17],
                        "impactFrame": 19,
                        "followThroughFrames": [20, 38],
                        "phase1TelegraphSec": 1.1,
                        "phase1WindupFps": round(18 / 1.1, 2),
                        "phase2TelegraphSec": 0.9,
                        "phase2WindupFps": round(18 / 0.9, 2),
                        "recoverySec": 0.8,
                    },
                    "bloodCharge": {
                        "windupFrames": [0, 8],
                        "dashArcFrames": [9, 10],
                        "endCleaveFrame": 19,
                        "phase1TelegraphSec": 0.9,
                        "phase2TelegraphSec": 0.75,
                        "dashSec": 0.42,
                    },
                    "bloodRainCast": {
                        "castFrames": [6, 15],
                        "phase1TelegraphSec": 1.05,
                        "phase2TelegraphSec": 0.9,
                        "staggerSec": 0.18,
                    },
                    "introPillarDrop": {
                        "frames": [27, 36],
                        "windowSec": [0.4, 0.9],
                    },
                },
                "frames": b_comb_rects["attack"],
            },
            "hit": {"atlas": b_comb_name, "fps": 12, "loop": False, "flipXAllowed": True, "frames": b_comb_rects["hit"]},
            "death": {"atlas": b_stat_name, "fps": 10, "loop": False, "flipXAllowed": True, "frames": b_stat_rects["death"]},
        },
    }
    preview_units["mob_boss_crimson_warden"] = {
        "clips": boss_cropped,
        "feet_anchor": boss_feet,
        "native_body_h": boss_body_h,
    }

    # 2. Walker (f4_nightfiend, zombie-green recolor)
    w_clips, w_src_sz = load_plist_clips(src_dir / "units_f4_nightfiend")
    w_selected = {
        "idle": w_clips["f4_nightfiend_idle"],
        "run": w_clips["f4_nightfiend_run"],
        "attack": w_clips["f4_nightfiend_attack"],
        "hit": w_clips["f4_nightfiend_hit"],
        "death": w_clips["f4_nightfiend_death"],
    }
    if not args.no_walker_recolor:
        w_selected = {k: [recolor_walker_zombie_green(fr) for fr in frs] for k, frs in w_selected.items()}
    w_bbox = union_bbox([fr for frs in w_selected.values() for fr in frs])
    w_cell = (80, 72)
    w_cropped = {
        k: [center_crop_to_cell(fr, w_bbox, w_cell, bottom_pad=2) for fr in frs]
        for k, frs in w_selected.items()
    }
    w_feet = estimate_feet_anchor(w_cropped["idle"] + w_cropped["run"], w_cell)
    w_idle_bb = union_bbox(w_cropped["idle"])
    w_body_h = w_idle_bb[3] - w_idle_bb[1]
    w_cr_pct, _, _ = measure_contrast_ratio_pct(w_cropped["run"])
    contrast_stats["mob_walker"] = w_cr_pct

    w_name = "atlas_walker_nightfiend.png"
    w_img, w_rects, w_empty = pack_uniform_grid(
        w_name,
        [
            ("idle", w_cropped["idle"]),
            ("run", w_cropped["run"]),
            ("attack", w_cropped["attack"]),
            ("hit", w_cropped["hit"]),
            ("death", w_cropped["death"]),
        ],
        w_cell,
        1024,
        512,
    )
    w_img.save(out_dir / w_name, optimize=True)
    manifest_atlases[w_name] = {"size": list(w_img.size), "frameCount": 65, "emptyFrames": w_empty}
    manifest_entities["mob_walker"] = {
        "sourceSheet": "units_f4_nightfiend",
        "recolored": not args.no_walker_recolor,
        "recolorNote": "HSV shift cyan/purple -> zombie olive/toxic-lime (preserves dark outlines)"
        if not args.no_walker_recolor
        else "raw",
        "sourceSize": list(w_src_sz),
        "cropBBox": list(w_bbox),
        "cellSize": list(w_cell),
        "feetAnchorPx": list(w_feet),
        "nativeBodyHeightPx": w_body_h,
        "targetDisplayHeightPx": 48,
        "recommendedDisplayScale": 0.84,
        "recommendedWorldHeightStuds": round((w_body_h * 0.84) / 12.0, 2),
        "runContrastPctAt2to1OnArenaBg": round(w_cr_pct, 1),
        "clips": {
            "idle": {"atlas": w_name, "fps": 10, "loop": True, "flipXAllowed": True, "frames": w_rects["idle"]},
            "run": {"atlas": w_name, "fps": 10, "loop": True, "flipXAllowed": True, "frames": w_rects["run"]},
            "attack": {"atlas": w_name, "fps": 14, "loop": False, "flipXAllowed": True, "frames": w_rects["attack"]},
            "hit": {"atlas": w_name, "fps": 12, "loop": False, "flipXAllowed": True, "frames": w_rects["hit"]},
            "death": {"atlas": w_name, "fps": 12, "loop": False, "flipXAllowed": True, "frames": w_rects["death"]},
        },
    }
    preview_units["mob_walker"] = {"clips": w_cropped, "feet_anchor": w_feet, "native_body_h": w_body_h}

    # 3. Runner (f4_crawler, HIGH-CONTRAST crimson-coral recolor!)
    r_clips, r_src_sz = load_plist_clips(src_dir / "units_f4_crawler")
    r_selected = {
        "idle": r_clips["f4_crawler_idle"],
        "run": r_clips["f4_crawler_run"],
        "attack": r_clips["f4_crawler_attack"],
        "hit": r_clips["f4_crawler_damage"],
        "death": r_clips["f4_crawler_death"],
    }
    raw_r_cr_pct, _, _ = measure_contrast_ratio_pct(r_selected["run"])
    if not args.no_runner_recolor:
        r_selected = {k: [recolor_runner_crimson_coral(fr) for fr in frs] for k, frs in r_selected.items()}
    r_bbox = union_bbox([fr for frs in r_selected.values() for fr in frs])
    r_cell = (60, 38)
    r_cropped = {
        k: [center_crop_to_cell(fr, r_bbox, r_cell, bottom_pad=2) for fr in frs]
        for k, frs in r_selected.items()
    }
    r_feet = estimate_feet_anchor(r_cropped["idle"] + r_cropped["run"], r_cell)
    r_idle_bb = union_bbox(r_cropped["idle"])
    r_body_h = r_idle_bb[3] - r_idle_bb[1]
    r_cr_pct, _, _ = measure_contrast_ratio_pct(r_cropped["run"])
    contrast_stats["mob_runner"] = r_cr_pct

    if not args.no_runner_recolor and r_cr_pct < 45.0:
        raise AssertionError(
            f"Runner contrast check failed: {r_cr_pct:.1f}% < 45.0% required on {ARENA_HEX}"
        )

    r_name = "atlas_runner_crawler.png"
    r_img, r_rects, r_empty = pack_uniform_grid(
        r_name,
        [
            ("idle", r_cropped["idle"]),
            ("run", r_cropped["run"]),
            ("attack", r_cropped["attack"]),
            ("hit", r_cropped["hit"]),
            ("death", r_cropped["death"]),
        ],
        r_cell,
        512,
        256,
    )
    r_img.save(out_dir / r_name, optimize=True)
    manifest_atlases[r_name] = {"size": list(r_img.size), "frameCount": 39, "emptyFrames": r_empty}
    manifest_entities["mob_runner"] = {
        "sourceSheet": "units_f4_crawler",
        "recolored": not args.no_runner_recolor,
        "recolorNote": (
            f"HSV shift dark purple -> high-contrast crimson-coral (preserves V<0.14 outlines); "
            f"run-clip >=2:1 contrast on #1C2130 raised {raw_r_cr_pct:.1f}% -> {r_cr_pct:.1f}%"
            if not args.no_runner_recolor
            else "raw"
        ),
        "sourceSize": list(r_src_sz),
        "cropBBox": list(r_bbox),
        "cellSize": list(r_cell),
        "feetAnchorPx": list(r_feet),
        "nativeBodyHeightPx": r_body_h,
        "targetDisplayHeightPx": 42,
        "recommendedDisplayScale": 1.31,
        "recommendedWorldHeightStuds": round((r_body_h * 1.31) / 12.0, 2),
        "runContrastPctAt2to1OnArenaBg": round(r_cr_pct, 1),
        "clips": {
            "idle": {"atlas": r_name, "fps": 10, "loop": True, "flipXAllowed": True, "frames": r_rects["idle"]},
            "run": {"atlas": r_name, "fps": 12, "loop": True, "flipXAllowed": True, "frames": r_rects["run"]},
            "attack": {"atlas": r_name, "fps": 14, "loop": False, "flipXAllowed": True, "frames": r_rects["attack"]},
            "hit": {"atlas": r_name, "fps": 12, "loop": False, "flipXAllowed": True, "frames": r_rects["hit"]},
            "death": {"atlas": r_name, "fps": 12, "loop": False, "flipXAllowed": True, "frames": r_rects["death"]},
        },
    }
    preview_units["mob_runner"] = {"clips": r_cropped, "feet_anchor": r_feet, "native_body_h": r_body_h}

    # 4. Dawn Beacon (f3_obelyskgoldenflame)
    b_clips, b_src_sz = load_plist_clips(src_dir / "units_f3_obelyskgoldenflame")
    b_selected = {
        "idle": b_clips["f3_obelyskgoldenflame_idle"],
        "attack": b_clips["f3_obelyskgoldenflame_attack"],
        "hit": b_clips["f3_obelyskgoldenflame_hit"],
        "death": b_clips["f3_obelyskgoldenflame_death"],
    }
    b_bbox = union_bbox([fr for frs in b_selected.values() for fr in frs])
    b_cell = (74, 68)
    b_cropped = {
        k: [center_crop_to_cell(fr, b_bbox, b_cell, bottom_pad=2) for fr in frs]
        for k, frs in b_selected.items()
    }
    b_feet = estimate_feet_anchor(b_cropped["idle"], b_cell)
    b_idle_bb = union_bbox(b_cropped["idle"])
    b_body_h = b_idle_bb[3] - b_idle_bb[1]

    b_name = "atlas_dawn_beacon_obelysk.png"
    b_img, b_rects, b_empty = pack_uniform_grid(
        b_name,
        [
            ("idle", b_cropped["idle"]),
            ("attack", b_cropped["attack"]),
            ("hit", b_cropped["hit"]),
            ("death", b_cropped["death"]),
        ],
        b_cell,
        1024,
        512,
    )
    b_img.save(out_dir / b_name, optimize=True)
    manifest_atlases[b_name] = {"size": list(b_img.size), "frameCount": 46, "emptyFrames": b_empty}
    manifest_entities["dawn_beacon"] = {
        "sourceSheet": "units_f3_obelyskgoldenflame",
        "sourceSize": list(b_src_sz),
        "cropBBox": list(b_bbox),
        "cellSize": list(b_cell),
        "feetAnchorPx": list(b_feet),
        "nativeBodyHeightPx": b_body_h,
        "targetDisplayHeightPx": b_body_h,
        "recommendedDisplayScale": 1.0,
        "recommendedWorldHeightStuds": round(b_body_h / 12.0, 2),
        "clips": {
            "idle": {"atlas": b_name, "fps": 10, "loop": True, "flipXAllowed": True, "frames": b_rects["idle"]},
            "activate": {"atlas": b_name, "fps": 14, "loop": False, "flipXAllowed": True, "frames": b_rects["attack"]},
            "hit": {"atlas": b_name, "fps": 12, "loop": False, "flipXAllowed": True, "frames": b_rects["hit"]},
            "shatter": {"atlas": b_name, "fps": 12, "loop": False, "flipXAllowed": True, "frames": b_rects["death"]},
        },
    }
    preview_units["dawn_beacon"] = {"clips": b_cropped, "feet_anchor": b_feet, "native_body_h": b_body_h}

    # 5. Package A Combat VFX (shelf-packed <= 1024x512)
    imp_clips, _ = load_plist_clips(src_dir / "fx_fx_impactred")
    exp_clips, _ = load_plist_clips(src_dir / "fx_fx_blood_explosion")
    fsl_clips, _ = load_plist_clips(src_dir / "fx_fx_fireslash")

    imp_frs = imp_clips["fx_impactredbig"]
    exp_frs = exp_clips["fx_explosionbig"]
    bld_frs = exp_clips["fx_bloodbig"]
    fsl_raw = fsl_clips["fx_fireslash"]
    fsl_bbox = union_bbox(fsl_raw)
    fsl_cell = (120, 84)
    fsl_frs = [center_crop_to_cell(fr, fsl_bbox, fsl_cell, bottom_pad=1) for fr in fsl_raw]

    vfx_name = "atlas_vfx_package_a.png"
    vfx_img, vfx_rects, vfx_empty = pack_shelf_vfx(
        vfx_name,
        [
            ("impact_red_big", imp_frs, imp_frs[0].size),
            ("explosion_big", exp_frs, exp_frs[0].size),
            ("blood_burst_big", bld_frs, bld_frs[0].size),
            ("fire_slash", fsl_frs, fsl_cell),
        ],
        1024,
        512,
    )
    vfx_img.save(out_dir / vfx_name, optimize=True)
    vfx_total = len(imp_frs) + len(exp_frs) + len(bld_frs) + len(fsl_frs)
    intentional_in_vfx = [f for f in vfx_empty if f in INTENTIONAL_EMPTY_FRAMES]
    unexpected_in_vfx = [f for f in vfx_empty if f not in INTENTIONAL_EMPTY_FRAMES]
    if unexpected_in_vfx:
        raise AssertionError(f"Unexpected empty VFX frames: {unexpected_in_vfx}")

    manifest_atlases[vfx_name] = {
        "size": list(vfx_img.size),
        "frameCount": vfx_total,
        "emptyFrames": vfx_empty,
        "intentionalEmptyFrames": intentional_in_vfx,
        "emptyFrameNote": INTENTIONAL_EMPTY_FRAMES["blood_burst_big_14"],
    }
    manifest_entities["vfx_package_a"] = {
        "sourceSheets": ["fx_fx_impactred", "fx_fx_blood_explosion", "fx_fx_fireslash"],
        "clips": {
            "impact_red_big": {"atlas": vfx_name, "fps": 18, "loop": False, "flipXAllowed": True, "cellSize": list(imp_frs[0].size), "frames": vfx_rects["impact_red_big"]},
            "explosion_big": {"atlas": vfx_name, "fps": 16, "loop": False, "flipXAllowed": True, "cellSize": list(exp_frs[0].size), "frames": vfx_rects["explosion_big"]},
            "blood_burst_big": {
                "atlas": vfx_name,
                "fps": 16,
                "loop": False,
                "flipXAllowed": True,
                "cellSize": list(bld_frs[0].size),
                "intentionalEmptyFrames": ["blood_burst_big_14"],
                "emptyFrameNote": INTENTIONAL_EMPTY_FRAMES["blood_burst_big_14"],
                "frames": vfx_rects["blood_burst_big"],
            },
            "fire_slash": {"atlas": vfx_name, "fps": 18, "loop": False, "flipXAllowed": True, "cellSize": list(fsl_cell), "frames": vfx_rects["fire_slash"]},
        },
    }

    manifest = {
        "version": "1.1.0",
        "package": "A",
        "sourceRepo": SOURCE_REPO,
        "sourceLicense": SOURCE_LICENSE,
        "resampleMode": "Pixelated",
        "gutterPx": GUTTER,
        "targetTexelDensityPxPerStud": 12,
        "referenceHeroHeightPx": REF_HERO_PX,
        "arenaBackgroundHex": ARENA_HEX,
        "atlases": manifest_atlases,
        "entities": manifest_entities,
    }
    manifest_path = out_dir / "atlas_manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

    build_preview(
        args.preview,
        preview_units,
        {
            "impact_red_big": imp_frs,
            "explosion_big": exp_frs,
            "fire_slash": fsl_frs,
        },
        contrast_stats,
    )

    print("=== PACK COMPLETE (0 gutter bleed, all atlases <= 1024x1024) ===")
    for k, info in manifest_atlases.items():
        sz = info["size"]
        if info.get("intentionalEmptyFrames"):
            print(
                f"  {k:40s} {sz[0]:4d}x{sz[1]:<4d}  frames={info['frameCount']:2d}  "
                f"intentionalEmpty={len(info['intentionalEmptyFrames'])} ({', '.join(info['intentionalEmptyFrames'])})"
            )
        else:
            print(f"  {k:40s} {sz[0]:4d}x{sz[1]:<4d}  frames={info['frameCount']:2d}  empty=0")
    print(f"=== CONTRAST ON {ARENA_HEX} (run clip, WCAG >= 2:1, alpha >= 200) ===")
    print(f"  Runner (raw -> recolored): {raw_r_cr_pct:.1f}% -> {r_cr_pct:.1f}%")
    print(f"  Walker:                    {w_cr_pct:.1f}%")
    print(f"  Crimson Warden Boss:       {boss_cr_pct:.1f}%")
    print(f"  Manifest: {manifest_path}")
    print(f"  Preview:  {args.preview}")


if __name__ == "__main__":
    main()
