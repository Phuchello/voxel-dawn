#!/usr/bin/env python3
"""Unpack CC0-1.0 Duelyst Cocos2d sprite sheets (.png + .plist) into Roblox-ready atlases.

Features:
- Parses Cocos2d plist metadata (supports rotated=True CCW 90 deg if encountered).
- Crops each character across ALL selected clips using a single shared opaque union
  bounding box so feet stay 100% locked across idle/run/attack/hit/death (zero jitter).
- Applies an optional zombie-green HSV palette shift to Walker (f4_nightfiend) while
  preserving dark outlines and shadow contrast.
- Packs into power-of-two <= 1024x1024 RGBA PNG atlases with strict 1px transparent gutters.
- Runs automated integrity checks (atlas bounds, 0 gutter bleed, non-empty frame audit).
- Emits assets/sprites/package_a/atlas_manifest.json for Roblox ImageRectOffset/Size.
- Renders a 2x nearest-neighbor showcase sheet docs/assets/preview_duelyst_package_a.png.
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

ARENA_BG = (28, 33, 48, 255)  # #1C2130 dark slate
PANEL_BG = (22, 26, 39, 255)
PANEL_BORDER = (56, 68, 96, 255)
GRID_LINE = (38, 46, 66, 255)
FLOOR_LINE = (96, 118, 160, 255)
TEXT_MAIN = (236, 240, 250, 255)
TEXT_SUB = (158, 174, 206, 255)
ACCENT_RED = (235, 76, 86, 255)
ACCENT_GREEN = (128, 224, 116, 255)
ACCENT_GOLD = (248, 198, 92, 255)


def parse_ints(s: str) -> list[int]:
    return [int(x) for x in re.findall(r"-?\d+", s)]


def next_pow2(n: int) -> int:
    p = 1
    while p < n:
        p *= 2
    return p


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
                # Cocos2d rotated frames are stored CW 90 deg with swapped w,h in sheet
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
            rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
            hh, s, v = colorsys.rgb_to_hsv(rf, gf, bf)
            deg = hh * 360.0

            # Preserve crisp near-black outlines & very desaturated greys
            if v < 0.17 or s < 0.14:
                continue

            new_deg = deg
            new_s = s
            new_v = v

            if 150.0 <= deg <= 228.0:
                # Cyan / teal energy highlights -> toxic zombie lime-green
                t = (deg - 150.0) / 78.0
                new_deg = 88.0 + t * 34.0  # 88..122 (chartreuse to lime)
                new_s = min(1.0, s * 1.05)
                new_v = min(1.0, v * 1.04)
            elif 228.0 < deg <= 325.0:
                # Purple / indigo / magenta flesh & armor -> rotting olive/moss green
                t = (deg - 228.0) / 97.0
                new_deg = 94.0 + t * 28.0  # 94..122
                new_s = min(1.0, s * 0.72 + 0.08)
                new_v = min(1.0, v * 1.02)
            elif 325.0 < deg <= 360.0 or 0.0 <= deg < 25.0:
                # Slight warm magenta/crimson accents -> subdued sickly yellow-olive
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
        # Check 1px outer ring around [x..x+w-1, y..y+h-1]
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
    scale: int,
    feet_y: int,
) -> None:
    sw, sh = sprite.size
    up = sprite.resize((sw * scale, sh * scale), Image.Resampling.NEAREST)
    dx = center_x - (sw * scale) // 2
    dy = floor_y - feet_y * scale
    canvas.paste(up, (dx, dy), up)


def build_preview(
    out_path: Path,
    unit_data: dict[str, dict[str, Any]],
    vfx_data: dict[str, list[Image.Image]],
) -> None:
    W = 1920
    H = 1560
    canvas = Image.new("RGBA", (W, H), ARENA_BG)
    draw = ImageDraw.Draw(canvas)

    # Subtle arena tile grid background
    for gx in range(0, W, 48):
        draw.line([(gx, 0), (gx, H)], fill=GRID_LINE, width=1)
    for gy in range(0, H, 48):
        draw.line([(0, gy), (W, gy)], fill=GRID_LINE, width=1)

    font_title = get_font(28)
    font_h2 = get_font(18)
    font_label = get_font(14)
    font_small = get_font(12)

    # Header banner
    draw.rectangle([28, 18, W - 28, 76], fill=PANEL_BG, outline=PANEL_BORDER, width=2)
    draw.text(
        (46, 26),
        "VOXEL DAWN  —  PACKAGE A SPRITE KIT  (DUELYST CC0-1.0, HAND-DRAWN 2D PIXEL ART)",
        font=font_title,
        fill=TEXT_MAIN,
    )
    draw.text(
        (46, 55),
        "Source: open-duelyst/duelyst (Counterplay Games, Public Domain CC0-1.0)  |  "
        "Nearest-neighbor 2x preview on #1C2130 arena floor  |  Atlases <= 1024x1024, 1px gutter",
        font=font_small,
        fill=TEXT_SUB,
    )

    def panel(x0: int, y0: int, x1: int, y1: int, title: str, accent: tuple[int, int, int, int]) -> None:
        draw.rectangle([x0, y0, x1, y1], fill=PANEL_BG, outline=PANEL_BORDER, width=2)
        draw.rectangle([x0, y0, x0 + 6, y1], fill=accent)
        draw.text((x0 + 18, y0 + 10), title, font=font_h2, fill=TEXT_MAIN)

    # Row 1: 1:1 Scale Lineup on Shared Floor (2x pixel zoom so all units share exact texel density!)
    r1_y0, r1_y1 = 92, 336
    panel(
        28, r1_y0, W - 28, r1_y1,
        "1. 1:1 SCALE LINEUP (shared 2x nearest zoom on common floor — zero texel mismatch)",
        ACCENT_GOLD,
    )
    floor_y = r1_y1 - 44
    draw.line([(56, floor_y), (W - 56, floor_y)], fill=FLOOR_LINE, width=2)
    lineup = [
        ("mob_runner", "Runner\n(f4_crawler)", ACCENT_RED, 300),
        ("mob_walker", "Walker [Zombie-Green Recolor]\n(f4_nightfiend)", ACCENT_GREEN, 690),
        ("dawn_beacon", "Dawn Beacon\n(f3_obelyskgoldenflame)", ACCENT_GOLD, 1110),
        ("mob_boss_crimson_warden", "Crimson Warden Boss\n(boss_chaosknight)", ACCENT_RED, 1550),
    ]
    for key, lbl, col, cx in lineup:
        ud = unit_data[key]
        fr = ud["clips"]["idle"][0]
        feet_y = ud["feet_anchor"][1]
        paste_scaled(canvas, fr, cx, floor_y, 2, feet_y)
        body_h = ud["native_body_h"]
        draw.text((cx - 86, floor_y + 8), lbl, font=font_label, fill=col)
        extra = " (in-game 1.85x)" if key == "mob_boss_crimson_warden" else ""
        draw.text((cx + 76, floor_y - 26), f"~{body_h}px{extra}", font=font_small, fill=TEXT_SUB)

    # Row 2: Crimson Warden Boss (Run + Dramatic Attack/Sky-Pillar Slam keyframes)
    r2_y0, r2_y1 = 352, 728
    panel(
        28, r2_y0, W - 28, r2_y1,
        "2. CRIMSON WARDEN BOSS  (boss_chaosknight  |  Run 4f + Attack / Scythe Smear & Sky-Pillar Slam 8f  |  2x zoom)",
        ACCENT_RED,
    )
    boss = unit_data["mob_boss_crimson_warden"]
    boss_floor = r2_y1 - 46
    draw.line([(56, boss_floor), (W - 56, boss_floor)], fill=FLOOR_LINE, width=1)
    # 4 run frames
    run_idxs = sample_indices(len(boss["clips"]["run"]), 4)
    for k, fi in enumerate(run_idxs):
        cx = 128 + k * 142
        fr = boss["clips"]["run"][fi]
        paste_scaled(canvas, fr, cx, boss_floor, 2, boss["feet_anchor"][1])
        draw.text((cx - 26, boss_floor + 18), f"run_{fi:02d}", font=font_small, fill=TEXT_SUB)
    # Divider
    draw.line([(650, r2_y0 + 44), (650, r2_y1 - 14)], fill=PANEL_BORDER, width=2)
    # 8 dramatic attack keyframes across the 39-frame animation (including crimson sky-pillar beam!)
    atk_total = len(boss["clips"]["attack"])
    atk_picks = [0, 5, 10, 15, 19, 24, 28, 32]
    atk_picks = [min(i, atk_total - 1) for i in atk_picks]
    for k, fi in enumerate(atk_picks):
        cx = 740 + k * 148
        fr = boss["clips"]["attack"][fi]
        paste_scaled(canvas, fr, cx, boss_floor, 2, boss["feet_anchor"][1])
        # Subtle dark label pill so text stays readable below glowing sky-pillar
        lx, ly = cx - 30, boss_floor + 16
        draw.rectangle([lx - 4, ly - 2, lx + 56, ly + 16], fill=PANEL_BG)
        draw.text((lx, ly), f"atk_{fi:02d}", font=font_small, fill=ACCENT_RED)

    # Row 3: Walker (Zombie-Green Recolor)
    r3_y0, r3_y1 = 744, 956
    panel(
        28, r3_y0, W - 28, r3_y1,
        "3. WALKER  (f4_nightfiend, zombie-green palette shift  |  Run 4f + Attack 6f  |  2x zoom)",
        ACCENT_GREEN,
    )
    wkr = unit_data["mob_walker"]
    wkr_floor = r3_y1 - 36
    draw.line([(56, wkr_floor), (W - 56, wkr_floor)], fill=FLOOR_LINE, width=1)
    for k, fi in enumerate(sample_indices(len(wkr["clips"]["run"]), 4)):
        cx = 135 + k * 145
        paste_scaled(canvas, wkr["clips"]["run"][fi], cx, wkr_floor, 2, wkr["feet_anchor"][1])
        draw.text((cx - 26, wkr_floor + 8), f"run_{fi:02d}", font=font_small, fill=TEXT_SUB)
    draw.line([(655, r3_y0 + 44), (655, r3_y1 - 16)], fill=PANEL_BORDER, width=2)
    for k, fi in enumerate(sample_indices(len(wkr["clips"]["attack"]), 6)):
        cx = 765 + k * 190
        paste_scaled(canvas, wkr["clips"]["attack"][fi], cx, wkr_floor, 2, wkr["feet_anchor"][1])
        draw.text((cx - 28, wkr_floor + 8), f"atk_{fi:02d}", font=font_small, fill=ACCENT_GREEN)

    # Row 4: Runner (f4_crawler)
    r4_y0, r4_y1 = 972, 1136
    panel(
        28, r4_y0, W - 28, r4_y1,
        "4. RUNNER  (f4_crawler  |  Run 4f + Razor-Claw Slash 6f  |  2x zoom)",
        ACCENT_RED,
    )
    rnr = unit_data["mob_runner"]
    rnr_floor = r4_y1 - 36
    draw.line([(56, rnr_floor), (W - 56, rnr_floor)], fill=FLOOR_LINE, width=1)
    for k, fi in enumerate(sample_indices(len(rnr["clips"]["run"]), 4)):
        cx = 135 + k * 145
        paste_scaled(canvas, rnr["clips"]["run"][fi], cx, rnr_floor, 2, rnr["feet_anchor"][1])
        draw.text((cx - 26, rnr_floor + 8), f"run_{fi:02d}", font=font_small, fill=TEXT_SUB)
    draw.line([(655, r4_y0 + 44), (655, r4_y1 - 16)], fill=PANEL_BORDER, width=2)
    for k, fi in enumerate(sample_indices(len(rnr["clips"]["attack"]), 6)):
        cx = 765 + k * 190
        paste_scaled(canvas, rnr["clips"]["attack"][fi], cx, rnr_floor, 2, rnr["feet_anchor"][1])
        draw.text((cx - 28, rnr_floor + 8), f"atk_{fi:02d}", font=font_small, fill=ACCENT_RED)

    # Row 5: Dawn Beacon (f3_obelyskgoldenflame)
    r5_y0, r5_y1 = 1152, 1344
    panel(
        28, r5_y0, W - 28, r5_y1,
        "5. DAWN BEACON  (f3_obelyskgoldenflame  |  Idle Hover 4f + Golden Flame Burst 6f  |  2x zoom)",
        ACCENT_GOLD,
    )
    bcn = unit_data["dawn_beacon"]
    bcn_floor = r5_y1 - 36
    draw.line([(56, bcn_floor), (W - 56, bcn_floor)], fill=FLOOR_LINE, width=1)
    for k, fi in enumerate(sample_indices(len(bcn["clips"]["idle"]), 4)):
        cx = 135 + k * 145
        paste_scaled(canvas, bcn["clips"]["idle"][fi], cx, bcn_floor, 2, bcn["feet_anchor"][1])
        draw.text((cx - 28, bcn_floor + 8), f"idle_{fi:02d}", font=font_small, fill=TEXT_SUB)
    draw.line([(655, r5_y0 + 44), (655, r5_y1 - 16)], fill=PANEL_BORDER, width=2)
    for k, fi in enumerate(sample_indices(len(bcn["clips"]["attack"]), 6)):
        cx = 765 + k * 190
        paste_scaled(canvas, bcn["clips"]["attack"][fi], cx, bcn_floor, 2, bcn["feet_anchor"][1])
        draw.text((cx - 32, bcn_floor + 8), f"burst_{fi:02d}", font=font_small, fill=ACCENT_GOLD)

    # Row 6: Combat VFX (impact_red_big + explosion_big + fire_slash)
    r6_y0, r6_y1 = 1360, 1542
    panel(
        28, r6_y0, W - 28, r6_y1,
        "6. PACKAGE A COMBAT VFX  (impact_red_big 5f  |  explosion_big 5f  |  fire_slash 4f  |  2x/1x nearest)",
        ACCENT_RED,
    )
    vfx_cy = r6_y0 + 102

    # impact_red_big (5f at 2x)
    imp = vfx_data["impact_red_big"]
    for k, fi in enumerate(sample_indices(len(imp), 5)):
        fr = imp[fi]
        up = fr.resize((fr.width * 2, fr.height * 2), Image.Resampling.NEAREST)
        cx = 120 + k * 112
        canvas.paste(up, (cx - up.width // 2, vfx_cy - up.height // 2), up)
    draw.text((70, r6_y1 - 24), "fx_impactredbig (2x)", font=font_small, fill=ACCENT_RED)
    draw.line([(640, r6_y0 + 44), (640, r6_y1 - 16)], fill=PANEL_BORDER, width=2)

    # explosion_big (5f at 2x)
    exp = vfx_data["explosion_big"]
    for k, fi in enumerate(sample_indices(len(exp), 5)):
        fr = exp[fi]
        up = fr.resize((fr.width * 2, fr.height * 2), Image.Resampling.NEAREST)
        cx = 720 + k * 124
        canvas.paste(up, (cx - up.width // 2, vfx_cy - up.height // 2), up)
    draw.text((665, r6_y1 - 24), "fx_explosionbig (2x)", font=font_small, fill=ACCENT_GOLD)
    draw.line([(1295, r6_y0 + 44), (1295, r6_y1 - 16)], fill=PANEL_BORDER, width=2)

    # fire_slash (4f at 1x so full dramatic diagonal sweep fits cleanly)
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
    args = parser.parse_args()

    src_dir: Path = args.src
    out_dir: Path = args.out_dir
    out_dir.mkdir(parents=True, exist_ok=True)

    manifest_atlases: dict[str, dict[str, Any]] = {}
    manifest_entities: dict[str, dict[str, Any]] = {}
    preview_units: dict[str, dict[str, Any]] = {}

    # 1. Crimson Warden Boss (boss_chaosknight)
    boss_clips, boss_src_sz = load_plist_clips(src_dir / "units_boss_chaosknight")
    boss_selected = {
        "idle": [boss_clips["boss_chaosknight_idle"][i] for i in range(0, 16, 2)],  # 8f
        "run": boss_clips["boss_chaosknight_run"],  # 10f
        "attack": boss_clips["boss_chaosknight_attack"],  # 39f full uncut
        "hit": boss_clips["boss_chaosknight_hit"],  # 3f
        "death": [boss_clips["boss_chaosknight_death"][i] for i in range(0, 25, 2)],  # 13f
    }
    boss_all = [fr for frs in boss_selected.values() for fr in frs]
    boss_bbox = union_bbox(boss_all)
    boss_cell = (112, 136)
    boss_cropped = {
        k: [center_crop_to_cell(fr, boss_bbox, boss_cell, bottom_pad=2) for fr in frs]
        for k, frs in boss_selected.items()
    }
    boss_feet = estimate_feet_anchor(boss_cropped["idle"] + boss_cropped["run"], boss_cell)
    boss_idle_bb = union_bbox(boss_cropped["idle"])
    boss_body_h = boss_idle_bb[3] - boss_idle_bb[1]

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

    manifest_entities["mob_boss_crimson_warden"] = {
        "sourceSheet": "units_boss_chaosknight",
        "sourceSize": list(boss_src_sz),
        "cropBBox": list(boss_bbox),
        "cellSize": list(boss_cell),
        "feetAnchorPx": list(boss_feet),
        "nativeBodyHeightPx": boss_body_h,
        "recommendedDisplayScale": 1.85,
        "recommendedWorldHeightStuds": round((boss_body_h / 12.0) * 1.85, 2),
        "note": "In-game scale ~1.85-2.0x over native 12 px/stud keeps Boss ~2.0-2.2x taller than Walker/Hero per A-007.",
        "clips": {
            "idle": {"atlas": b_stat_name, "fps": 8, "loop": True, "flipXAllowed": True, "frames": b_stat_rects["idle"]},
            "run": {"atlas": b_comb_name, "fps": 12, "loop": True, "flipXAllowed": True, "frames": b_comb_rects["run"]},
            "attack": {"atlas": b_comb_name, "fps": 16, "loop": False, "flipXAllowed": True, "frames": b_comb_rects["attack"]},
            "hit": {"atlas": b_comb_name, "fps": 12, "loop": False, "flipXAllowed": True, "frames": b_comb_rects["hit"]},
            "death": {"atlas": b_stat_name, "fps": 10, "loop": False, "flipXAllowed": True, "frames": b_stat_rects["death"]},
        },
    }
    preview_units["mob_boss_crimson_warden"] = {
        "clips": boss_cropped,
        "feet_anchor": boss_feet,
        "native_body_h": boss_body_h,
    }

    # 2. Walker (f4_nightfiend, optional zombie-green recolor)
    w_clips, w_src_sz = load_plist_clips(src_dir / "units_f4_nightfiend")
    w_selected = {
        "idle": w_clips["f4_nightfiend_idle"],  # 13f
        "run": w_clips["f4_nightfiend_run"],  # 8f
        "attack": w_clips["f4_nightfiend_attack"],  # 23f
        "hit": w_clips["f4_nightfiend_hit"],  # 3f
        "death": w_clips["f4_nightfiend_death"],  # 18f
    }
    if not args.no_walker_recolor:
        w_selected = {k: [recolor_walker_zombie_green(fr) for fr in frs] for k, frs in w_selected.items()}
    w_all = [fr for frs in w_selected.values() for fr in frs]
    w_bbox = union_bbox(w_all)
    w_cell = (80, 72)
    w_cropped = {
        k: [center_crop_to_cell(fr, w_bbox, w_cell, bottom_pad=2) for fr in frs]
        for k, frs in w_selected.items()
    }
    w_feet = estimate_feet_anchor(w_cropped["idle"] + w_cropped["run"], w_cell)
    w_idle_bb = union_bbox(w_cropped["idle"])
    w_body_h = w_idle_bb[3] - w_idle_bb[1]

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
        "recommendedWorldHeightStuds": round(w_body_h / 12.0, 2),
        "clips": {
            "idle": {"atlas": w_name, "fps": 10, "loop": True, "flipXAllowed": True, "frames": w_rects["idle"]},
            "run": {"atlas": w_name, "fps": 10, "loop": True, "flipXAllowed": True, "frames": w_rects["run"]},
            "attack": {"atlas": w_name, "fps": 14, "loop": False, "flipXAllowed": True, "frames": w_rects["attack"]},
            "hit": {"atlas": w_name, "fps": 12, "loop": False, "flipXAllowed": True, "frames": w_rects["hit"]},
            "death": {"atlas": w_name, "fps": 12, "loop": False, "flipXAllowed": True, "frames": w_rects["death"]},
        },
    }
    preview_units["mob_walker"] = {"clips": w_cropped, "feet_anchor": w_feet, "native_body_h": w_body_h}

    # 3. Runner (f4_crawler)
    r_clips, r_src_sz = load_plist_clips(src_dir / "units_f4_crawler")
    r_selected = {
        "idle": r_clips["f4_crawler_idle"],  # 12f
        "run": r_clips["f4_crawler_run"],  # 6f
        "attack": r_clips["f4_crawler_attack"],  # 10f
        "hit": r_clips["f4_crawler_damage"],  # 3f
        "death": r_clips["f4_crawler_death"],  # 8f
    }
    r_all = [fr for frs in r_selected.values() for fr in frs]
    r_bbox = union_bbox(r_all)
    r_cell = (60, 38)
    r_cropped = {
        k: [center_crop_to_cell(fr, r_bbox, r_cell, bottom_pad=2) for fr in frs]
        for k, frs in r_selected.items()
    }
    r_feet = estimate_feet_anchor(r_cropped["idle"] + r_cropped["run"], r_cell)
    r_idle_bb = union_bbox(r_cropped["idle"])
    r_body_h = r_idle_bb[3] - r_idle_bb[1]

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
        "sourceSize": list(r_src_sz),
        "cropBBox": list(r_bbox),
        "cellSize": list(r_cell),
        "feetAnchorPx": list(r_feet),
        "nativeBodyHeightPx": r_body_h,
        "recommendedWorldHeightStuds": round(r_body_h / 12.0, 2),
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
        "idle": b_clips["f3_obelyskgoldenflame_idle"],  # 11f
        "attack": b_clips["f3_obelyskgoldenflame_attack"],  # 12f
        "hit": b_clips["f3_obelyskgoldenflame_hit"],  # 3f
        "death": b_clips["f3_obelyskgoldenflame_death"],  # 20f
    }
    b_all = [fr for frs in b_selected.values() for fr in frs]
    b_bbox = union_bbox(b_all)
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

    imp_frs = imp_clips["fx_impactredbig"]  # 7f, 72x56
    exp_frs = exp_clips["fx_explosionbig"]  # 11f, 80x66
    bld_frs = exp_clips["fx_bloodbig"]  # 15f, 42x48
    fsl_raw = fsl_clips["fx_fireslash"]  # 13f, 128x128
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
    manifest_atlases[vfx_name] = {"size": list(vfx_img.size), "frameCount": vfx_total, "emptyFrames": vfx_empty}
    manifest_entities["vfx_package_a"] = {
        "sourceSheets": ["fx_fx_impactred", "fx_fx_blood_explosion", "fx_fx_fireslash"],
        "clips": {
            "impact_red_big": {"atlas": vfx_name, "fps": 18, "loop": False, "flipXAllowed": True, "cellSize": list(imp_frs[0].size), "frames": vfx_rects["impact_red_big"]},
            "explosion_big": {"atlas": vfx_name, "fps": 16, "loop": False, "flipXAllowed": True, "cellSize": list(exp_frs[0].size), "frames": vfx_rects["explosion_big"]},
            "blood_burst_big": {"atlas": vfx_name, "fps": 16, "loop": False, "flipXAllowed": True, "cellSize": list(bld_frs[0].size), "frames": vfx_rects["blood_burst_big"]},
            "fire_slash": {"atlas": vfx_name, "fps": 18, "loop": False, "flipXAllowed": True, "cellSize": list(fsl_cell), "frames": vfx_rects["fire_slash"]},
        },
    }

    manifest = {
        "version": "1.0.0",
        "package": "A",
        "sourceRepo": SOURCE_REPO,
        "sourceLicense": SOURCE_LICENSE,
        "resampleMode": "Pixelated",
        "gutterPx": GUTTER,
        "targetTexelDensityPxPerStud": 12,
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
    )

    print("=== PACK COMPLETE (0 gutter bleed, all atlases <= 1024x1024) ===")
    for k, info in manifest_atlases.items():
        sz = info["size"]
        print(f"  {k:40s} {sz[0]:4d}x{sz[1]:<4d}  frames={info['frameCount']:2d}  empty={len(info['emptyFrames'])}")
        if info["emptyFrames"]:
            print(f"    (empty frames: {info['emptyFrames']})")
    print(f"  Manifest: {manifest_path}")
    print(f"  Preview:  {args.preview}")


if __name__ == "__main__":
    main()
