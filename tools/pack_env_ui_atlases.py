#!/usr/bin/env python3
"""Pack cohesive dark-fantasy pixel environment & UI atlases for Voxel Dawn Package A.

Inputs (CC0-1.0 open-duelyst/duelyst downloaded to candidate dir or passed via --src-dir):
  - runes/f3_runes.png + f3_runes.plist   (geometric solar runes)
  - runes/f4_runes.png + f4_runes.plist   (abyssal eclipse runes)
  - tiles/item_treasurechest.png + .plist (palette reference + reliquary latch motif)
  - decals/glow.png                       (soft radial ground glow quantized to pixel rings)
  - ui/bracket_enemy.png                  (Boss HP bar flanking brackets)
  - ui/vs_crest.png                       (Boss title/bar emblem)
  - ui/icon_hp.png                        (HP shield crest)
  - ui/diamond_main_menu_container.png    (ornamental diamond badge)

Outputs (deterministic, 1px transparent gutter, crisp nearest-neighbor pixel art):
  - assets/sprites/package_a/atlas_env_package_a.png  (512x512)
  - assets/sprites/package_a/atlas_ui_package_a.png   (512x256)
  - docs/assets/preview_env_ui_package_a.png          (visual QA contact sheet)
  - Updates assets/sprites/package_a/atlas_manifest.json to v1.2.0
"""

from __future__ import annotations

import argparse
import json
import math
import plistlib
import random
import re
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ATLAS_DIR = ROOT / "assets/sprites/package_a"
MANIFEST_PATH = ATLAS_DIR / "atlas_manifest.json"
PREVIEW_PATH = ROOT / "docs/assets/preview_env_ui_package_a.png"

DEFAULT_CANDIDATES = Path(
    r"C:\Users\lyle3\.gemini\antigravity\brain\c3dc1d38-f7d8-4fc4-8bc9-3f4d4bfeb1b2\scratch\duelyst_env_candidates"
)


def parse_rect(text: str) -> tuple[int, int, int, int]:
    nums = [int(x) for x in re.findall(r"-?\d+", text)]
    return nums[0], nums[1], nums[2], nums[3]


def extract_plist_frame(img_path: Path, plist_path: Path, frame_name: str) -> Image.Image:
    sheet = Image.open(img_path).convert("RGBA")
    data = plistlib.loads(plist_path.read_bytes())
    info = data["frames"][frame_name]
    x, y, w, h = parse_rect(info["frame"])
    rotated = bool(info.get("rotated", False))
    if rotated:
        crop = sheet.crop((x, y, x + h, y + w)).rotate(90, expand=True)
    else:
        crop = sheet.crop((x, y, x + w, y + h))
    bb = crop.getbbox()
    if bb:
        crop = crop.crop(bb)
    return crop


def hex_rgba(h: str, a: int = 255) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def build_stone_tile(variant: int, rng: random.Random) -> Image.Image:
    """Create a seamless 64x64 ancient indigo temple stone tile (4x4 sub-flagstones).

    Base value stays around #1C2130 so Walker green (>=55%) and Runner coral (>=70%)
    maintain strong figure-ground contrast.
    """
    im = Image.new("RGBA", (64, 64), hex_rgba("#1C2130"))
    px = im.load()

    mortar = hex_rgba("#101420")
    deep_seam = hex_rgba("#151926")
    tones = [
        hex_rgba("#1B202F"),
        hex_rgba("#1E2434"),
        hex_rgba("#212739"),
        hex_rgba("#191E2D"),
    ]
    hi_top = hex_rgba("#2B3349")
    hi_left = hex_rgba("#262D42")
    sh_bot = hex_rgba("#161A27")
    spec = hex_rgba("#323B54")
    moss = hex_rgba("#233336")
    moss_hi = hex_rgba("#2D4243")
    ash = hex_rgba("#282738")

    # 2x2 large slabs (32x32 each) arranged with subtle staggered bond by variant
    sub_size = 32
    y_split = [0, 32, 64]
    row_offsets = [0, 16] if variant % 2 == 0 else [16, 0]

    for r in range(2):
        y0, y1 = y_split[r], y_split[r + 1]
        off = row_offsets[r]
        # Draw base slab fill with subtle stone grain
        for y in range(y0, y1):
            for x in range(64):
                slab_id = ((x + off) // sub_size) % 2
                base = tones[(slab_id + r + variant) % len(tones)]
                n = rng.random()
                if n < 0.06:
                    c = sh_bot
                elif n < 0.11:
                    c = hi_left
                elif n < 0.125:
                    c = spec
                else:
                    c = base
                px[x, y] = c

        # Crisp mortar & carved bevel edges around each slab
        for s in range(2):
            sx0 = (s * sub_size - off) % 64
            sx1 = (sx0 + sub_size - 1) % 64
            for dx in range(sub_size):
                x = (sx0 + dx) % 64
                px[x, y0] = mortar
                px[x, y1 - 1] = deep_seam
                if 1 <= dx <= sub_size - 2:
                    px[x, y0 + 1] = hi_top
                    px[x, y1 - 2] = sh_bot
            for dy in range(1, sub_size - 1):
                y = y0 + dy
                px[sx0, y] = mortar
                px[(sx0 + 1) % 64, y] = hi_left
                px[sx1, y] = sh_bot
            # Micro bevel notch at corners for hand-crafted stone feel
            px[(sx0 + 1) % 64, y0 + 1] = spec
            px[(sx0 + 2) % 64, y0 + 1] = hi_top

    # Deterministic carved cracks / weathered pits / moss specks per variant
    if variant == 1:
        # Subtle diagonal hairline crack
        cx, cy = 12, 10
        for step in range(14):
            px[cx % 64, cy % 64] = mortar
            if step % 3 == 0:
                px[(cx + 1) % 64, cy % 64] = hi_left
            if rng.random() < 0.55:
                cx += 1
            cy += 1 if rng.random() < 0.7 else 0
    elif variant == 2:
        # Worn moss tufts nestled in mortar corners
        for mx, my in [(3, 2), (4, 2), (3, 3), (35, 34), (36, 34), (34, 33), (35, 33), (35, 35)]:
            px[mx % 64, my % 64] = moss_hi if rng.random() < 0.45 else moss
        # Small chipped stone flake
        for dx, dy in [(44, 18), (45, 18), (46, 18), (45, 19)]:
            px[dx, dy] = deep_seam
        px[45, 17] = spec
    elif variant == 3:
        # Carved subtle diamond relief in one slab + ash dust
        cx, cy = 48, 48
        for d in range(-6, 7):
            for e in (-6 + abs(d), 6 - abs(d)):
                px[(cx + d) % 64, (cy + e) % 64] = deep_seam
                if abs(e) > 0:
                    px[(cx + d) % 64, (cy + e - 1) % 64] = hi_left
        for _ in range(16):
            px[rng.randint(2, 61), rng.randint(2, 61)] = ash
    else:
        # Small weathered pits & edge chips
        for dx, dy in [(18, 46), (19, 46), (18, 47), (50, 12), (51, 12)]:
            px[dx, dy] = deep_seam
        px[18, 45] = spec

    # Subtle outer corner studs for clean tileability
    px[0, 0] = deep_seam
    px[63, 0] = deep_seam
    px[0, 63] = deep_seam
    px[63, 63] = deep_seam
    return im


def build_border_tile(rng: random.Random) -> Image.Image:
    """Create a 64x64 carved outer-rim temple border tile with recessed bronze inlay."""
    im = build_stone_tile(0, rng)
    draw = ImageDraw.Draw(im)
    draw.rectangle((0, 0, 63, 63), outline=hex_rgba("#111521"), width=2)
    draw.rectangle((2, 2, 61, 61), outline=hex_rgba("#38425E"), width=1)
    draw.rectangle((5, 5, 58, 58), outline=hex_rgba("#151A28"), width=1)
    # Recessed bronze corner rivets
    rivet = hex_rgba("#6A513B")
    rivet_hi = hex_rgba("#9B7A54")
    for rx, ry in [(6, 6), (54, 6), (6, 54), (54, 54)]:
        draw.rectangle((rx, ry, rx + 3, ry + 3), fill=rivet)
        im.putpixel((rx + 1, ry + 1), rivet_hi)
    # Subtle dashed center molding
    for i in range(14, 50, 6):
        draw.rectangle((i, 8, i + 3, 9), fill=hex_rgba("#2D354C"))
        draw.rectangle((i, 54, i + 3, 55), fill=hex_rgba("#2D354C"))
    return im


def make_alpha_glyph(img: Image.Image, target_size: int) -> Image.Image:
    """Convert a white-on-black or alpha rune sheet crop into crisp white pixel glyph."""
    rgba = img.convert("RGBA")
    out = Image.new("RGBA", rgba.size, (0, 0, 0, 0))
    src_px = rgba.load()
    dst_px = out.load()
    w, h = rgba.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = src_px[x, y]
            lum = max(r, g, b)
            eff = lum if a > 200 else int(lum * (a / 255.0))
            if eff >= 115:
                dst_px[x, y] = (255, 255, 255, 255)
    bb = out.getbbox()
    if bb:
        out = out.crop(bb)
    out.thumbnail((target_size, target_size), Image.Resampling.NEAREST)
    # Re-binarize to keep pure pixel edges
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            if px[x, y][3] >= 128:
                px[x, y] = (255, 255, 255, 255)
            else:
                px[x, y] = (0, 0, 0, 0)
    return out


def build_sundial_seal(src_dir: Path) -> Image.Image:
    """Create a 192x192 grayscale-white alpha pixel Ritual Sundial Seal.

    Designed for tinting via Roblox ImageColor3 across Night -> Blood Moon -> Dawn.
    Combines concentric Dong Son solar-compass rings, 8 cardinal/diagonal rays,
    and 8 real CC0 Duelyst solar (f3) & abyssal (f4) rune glyphs.
    """
    size = 192
    cx = size // 2
    cy = size // 2
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = im.load()

    def put_ring(r_inner: float, r_outer: float, alpha: int, shade: int = 255, dash_mod: int = 0) -> None:
        for y in range(size):
            for x in range(size):
                dx = x + 0.5 - cx
                dy = y + 0.5 - cy
                d = math.hypot(dx, dy)
                if r_inner <= d <= r_outer:
                    if dash_mod > 0:
                        ang = (math.atan2(dy, dx) + math.pi) / (2 * math.pi)
                        if int(ang * dash_mod) % 2 == 1:
                            continue
                    old = px[x, y]
                    if alpha >= old[3]:
                        px[x, y] = (shade, shade, shade, alpha)

    # Outer carved frame rings
    put_ring(88.5, 92.5, 225, 255)
    put_ring(84.5, 86.0, 155, 210)
    put_ring(64.5, 67.5, 215, 245)
    put_ring(60.5, 62.0, 145, 200, dash_mod=32)
    put_ring(37.5, 40.0, 210, 250)
    put_ring(26.5, 28.0, 150, 210, dash_mod=16)

    # Subtle filled band behind glyphs
    put_ring(68.0, 84.0, 32, 180)
    put_ring(10.0, 25.5, 26, 200)

    # 8 cardinal + diagonal compass rays (Dong Son solar star motif)
    draw = ImageDraw.Draw(im)
    for k in range(8):
        ang = k * (math.pi / 4.0)
        ca, sa = math.cos(ang), math.sin(ang)
        is_card = k % 2 == 0
        r0 = 40.0 if is_card else 42.0
        r1 = 93.0 if is_card else 87.5
        if is_card:
            draw.line(
                (cx + ca * r0, cy + sa * r0, cx + ca * r1, cy + sa * r1),
                fill=(255, 255, 255, 210),
                width=2,
            )
            # Diamond tick at outer rim
            tx, ty = cx + ca * 89.5, cy + sa * 89.5
            pts = [
                (tx + ca * 4.5, ty + sa * 4.5),
                (tx - sa * 3.5, ty + ca * 3.5),
                (tx - ca * 4.5, ty - sa * 4.5),
                (tx + sa * 3.5, ty - ca * 3.5),
            ]
            draw.polygon(pts, fill=(255, 255, 255, 245))
        else:
            draw.line(
                (cx + ca * r0, cy + sa * r0, cx + ca * r1, cy + sa * r1),
                fill=(225, 225, 225, 130),
                width=1,
            )

    # Center 8-point Dong Son eclipse star
    star_pts = []
    for i in range(16):
        ang = i * (math.pi / 8.0) - math.pi / 2.0
        rad = 24.0 if i % 2 == 0 else 10.5
        star_pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
    draw.polygon(star_pts, fill=(245, 245, 245, 185), outline=(255, 255, 255, 245))
    # Hollow center ring so hero stands cleanly in the eye of the sundial
    for y in range(cy - 8, cy + 9):
        for x in range(cx - 8, cx + 9):
            d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
            if d < 5.5:
                px[x, y] = (0, 0, 0, 0)
            elif d < 7.2:
                px[x, y] = (255, 255, 255, 235)

    # Place 8 real CC0 Duelyst rune glyphs evenly in the 68..84 band (mid-radius 76)
    f3_img = src_dir / "runes__f3_runes.png"
    f3_plist = src_dir / "runes__f3_runes.plist"
    f4_img = src_dir / "runes__f4_runes.png"
    f4_plist = src_dir / "runes__f4_runes.plist"

    glyph_names = [
        ("f3", "f3_rune_01.png"),
        ("f4", "f4_rune_01.png"),
        ("f3", "f3_rune_05.png"),
        ("f4", "f4_rune_04.png"),
        ("f3", "f3_rune_09.png"),
        ("f4", "f4_rune_07.png"),
        ("f3", "f3_rune_13.png"),
        ("f4", "f4_rune_11.png"),
    ]
    for idx, (sheet_key, gname) in enumerate(glyph_names):
        if sheet_key == "f3":
            raw = extract_plist_frame(f3_img, f3_plist, gname)
        else:
            raw = extract_plist_frame(f4_img, f4_plist, gname)
        glyph = make_alpha_glyph(raw, 13)
        ang = idx * (math.pi / 4.0) + (math.pi / 8.0)
        gx = int(round(cx + math.cos(ang) * 75.5)) - glyph.width // 2
        gy = int(round(cy + math.sin(ang) * 75.5)) - glyph.height // 2
        # Soft dark drop-back isn't needed on tinted white alpha; composite directly
        im.alpha_composite(glyph, (gx, gy))

    # Quantize alpha cleanly for crisp pixel art edge (avoid fuzzy anti-aliasing)
    for y in range(size):
        for x in range(size):
            r, g, b, a = px[x, y]
            if a < 18:
                px[x, y] = (0, 0, 0, 0)
            elif a < 70:
                px[x, y] = (r, g, b, 42)
            elif a < 175:
                px[x, y] = (r, g, b, 150)
            else:
                px[x, y] = (r, g, b, 240)

    return im


def build_reliquary_crate(src_dir: Path) -> Image.Image:
    """Create a crisp 66x48 pixel-art ancient ironbound reliquary cover crate.

    Built at native 12 px/stud (5.5 x 4.0 studs) to match Walker & Boss texel density
    zero mixels! Palette inspired by CC0 Duelyst item_treasurechest (dark obsidian-iron,
    weathered slate wood, muted antique bronze trim, warm amber seal latch).
    """
    # Sample latch accent from real CC0 chest to keep palette harmony
    _ = extract_plist_frame(
        src_dir / "tiles__item_treasurechest.png",
        src_dir / "tiles__item_treasurechest.plist",
        "item_treasurechest_idle_000.png",
    )

    w, h = 66, 48
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)

    outline = hex_rgba("#120E18")
    stone_dark = hex_rgba("#242736")
    stone_mid = hex_rgba("#303448")
    stone_hi = hex_rgba("#40465E")
    wood_dark = hex_rgba("#3A2926")
    wood_mid = hex_rgba("#4E3730")
    wood_hi = hex_rgba("#65473D")
    iron_dark = hex_rgba("#292C3A")
    iron_mid = hex_rgba("#3E4357")
    iron_hi = hex_rgba("#5E6580")
    bronze_dark = hex_rgba("#724C2B")
    bronze_mid = hex_rgba("#A36E38")
    bronze_hi = hex_rgba("#D69E52")
    amber = hex_rgba("#F2C464")
    amber_hi = hex_rgba("#FFF0B8")
    shadow_base = hex_rgba("#16111E")

    # Outer crisp silhouette (rounded-chamfered heavy reliquary box, slightly 2.5D top + front)
    draw.rectangle((4, 3, w - 5, h - 2), fill=outline)
    draw.rectangle((3, 5, w - 4, h - 3), fill=outline)
    draw.rectangle((2, 7, w - 3, h - 4), fill=outline)

    # Top lid face (y: 4..17) — visible under top-down 2.5D camera
    draw.rectangle((4, 4, w - 5, 17), fill=iron_mid)
    draw.rectangle((6, 5, w - 7, 15), fill=wood_mid)
    # Top planks
    for py in (8, 12):
        draw.line((6, py, w - 7, py), fill=wood_dark)
        draw.line((6, py + 1, w - 7, py + 1), fill=wood_hi)
    # Bevel highlights on front & back lip of lid
    draw.line((5, 4, w - 6, 4), fill=iron_hi)
    draw.line((4, 16, w - 5, 16), fill=iron_hi)
    draw.line((4, 17, w - 5, 17), fill=iron_dark)

    # Top lid diagonal / central iron straps
    for sx in (11, w - 15):
        draw.rectangle((sx, 4, sx + 3, 17), fill=iron_dark)
        draw.rectangle((sx + 1, 4, sx + 2, 16), fill=iron_mid)
        im.putpixel((sx + 1, 5), iron_hi)
    # Top center crest plate (bronze diamond)
    draw.rectangle((28, 7, 37, 13), fill=bronze_dark)
    draw.rectangle((29, 8, 36, 12), fill=bronze_mid)
    draw.line((29, 8, 36, 8), fill=bronze_hi)
    draw.rectangle((31, 9, 34, 11), fill=amber)
    im.putpixel((32, 9), amber_hi)

    # Front vertical body (y: 18..43)
    draw.rectangle((4, 18, w - 5, 43), fill=wood_dark)
    draw.rectangle((6, 19, w - 7, 41), fill=wood_mid)
    # Horizontal timber planks on front
    for py in (24, 30, 36):
        draw.line((6, py, w - 7, py), fill=wood_dark)
        draw.line((6, py + 1, w - 7, py + 1), fill=wood_hi)

    # Carved diagonal X-bracing (dark oak recessed behind iron straps)
    for i in range(18):
        lx = 16 + i
        ly = 21 + i
        if ly <= 39:
            draw.rectangle((lx, ly, lx + 2, ly + 1), fill=wood_dark)
            draw.rectangle((w - 1 - lx - 2, ly, w - 1 - lx, ly + 1), fill=wood_dark)
            if ly > 21:
                im.putpixel((lx + 1, ly - 1), wood_hi)
                im.putpixel((w - 2 - lx, ly - 1), wood_hi)

    # Left & Right heavy corner iron columns
    for sx in (4, w - 10):
        draw.rectangle((sx, 18, sx + 5, 43), fill=iron_dark)
        draw.rectangle((sx + 1, 18, sx + 4, 42), fill=iron_mid)
        draw.line((sx + 1, 19, sx + 1, 41), fill=iron_hi)
        # Rivets
        for ry in (21, 29, 38):
            draw.rectangle((sx + 2, ry, sx + 3, ry + 1), fill=bronze_mid)
            im.putpixel((sx + 2, ry), bronze_hi)

    # Upper & lower horizontal bronze-iron bands
    for by in (18, 39):
        draw.rectangle((4, by, w - 5, by + 3), fill=iron_dark)
        draw.rectangle((5, by, w - 6, by + 2), fill=iron_mid)
        draw.line((5, by, w - 6, by), fill=iron_hi)

    # Heavy bronze stone plinth feet (y: 42..46) grounding crate firmly on floor
    for fx in (5, w - 15):
        draw.rectangle((fx, 42, fx + 9, 45), fill=stone_dark)
        draw.rectangle((fx + 1, 42, fx + 8, 44), fill=stone_mid)
        draw.line((fx + 1, 42, fx + 8, 42), fill=stone_hi)
    draw.rectangle((14, 43, w - 15, 45), fill=shadow_base)

    # Glowing ancient amber-bronze central seal latch (visual tie to Dawn Beacons!)
    draw.rectangle((26, 17, 39, 30), fill=outline)
    draw.rectangle((27, 18, 38, 29), fill=bronze_dark)
    draw.rectangle((28, 19, 37, 28), fill=bronze_mid)
    draw.line((28, 19, 37, 19), fill=bronze_hi)
    draw.line((28, 19, 28, 28), fill=bronze_hi)
    # Recessed glowing rune gem inside latch
    draw.rectangle((30, 21, 35, 26), fill=outline)
    draw.rectangle((31, 22, 34, 25), fill=amber)
    draw.rectangle((31, 22, 32, 23), fill=amber_hi)
    # Corner studs on latch plate
    for rx, ry in [(28, 20), (37, 20), (28, 27), (37, 27)]:
        im.putpixel((rx, ry), bronze_hi)

    # Crisp 1px dark rim outline along final silhouette
    out = im.copy()
    opx = out.load()
    ipx = im.load()
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if ipx[x, y][3] == 0:
                if any(ipx[x + dx, y + dy][3] > 200 for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]):
                    opx[x, y] = outline
    return out


def build_glow_pool(src_dir: Path) -> Image.Image:
    """Create a 64x64 quantized pixel radial glow pool (white alpha for ImageColor3 tinting)."""
    raw = Image.open(src_dir / "decals__glow.png").convert("RGBA")
    small = raw.resize((64, 64), Image.Resampling.BILINEAR)
    px = small.load()
    out = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    opx = out.load()
    for y in range(64):
        for x in range(64):
            d = math.hypot(x + 0.5 - 32, y + 0.5 - 32) / 31.0
            a = px[x, y][3] if px[x, y][3] < 250 else max(px[x, y][0], px[x, y][1], px[x, y][2])
            eff = max(0.0, (1.0 - d * d)) * (a / 255.0)
            # Quantize to 4 crisp pixel rings so it feels native pixel art
            if eff > 0.65:
                opx[x, y] = (255, 255, 255, 190)
            elif eff > 0.38:
                opx[x, y] = (255, 255, 255, 115)
            elif eff > 0.16:
                opx[x, y] = (255, 255, 255, 58)
            elif eff > 0.05:
                opx[x, y] = (255, 255, 255, 24)
    return out


def quantize_ui_sprite(img: Image.Image, target_h: int) -> Image.Image:
    """Downscale a Duelyst UI ornament cleanly and keep sharp pixel borders."""
    rgba = img.convert("RGBA")
    bb = rgba.getbbox()
    if bb:
        rgba = rgba.crop(bb)
    ratio = target_h / max(1, rgba.height)
    tw = max(1, int(round(rgba.width * ratio)))
    # Bilinear downsample then gentle alpha cleanup for crisp edge
    small = rgba.resize((tw, target_h), Image.Resampling.LANCZOS)
    px = small.load()
    for y in range(small.height):
        for x in range(small.width):
            r, g, b, a = px[x, y]
            if a < 40:
                px[x, y] = (0, 0, 0, 0)
            elif a > 190:
                px[x, y] = (r, g, b, 255)
            else:
                px[x, y] = (r, g, b, 180)
    return small


def build_ui_corner() -> Image.Image:
    """Crisp 16x16 dark-fantasy gold/crimson corner filigree for BossHUD panels."""
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    outline = hex_rgba("#0E0810")
    gold_d = hex_rgba("#8A5D2E")
    gold_m = hex_rgba("#D6A04C")
    gold_h = hex_rgba("#FFE299")
    crim = hex_rgba("#DC384A")

    # Outer L-shape frame corner
    d.rectangle((0, 0, 15, 4), fill=outline)
    d.rectangle((0, 0, 4, 15), fill=outline)
    d.rectangle((1, 1, 14, 3), fill=gold_d)
    d.rectangle((1, 1, 3, 14), fill=gold_d)
    d.line((1, 1, 13, 1), fill=gold_h)
    d.line((1, 1, 1, 13), fill=gold_h)
    d.line((2, 2, 14, 2), fill=gold_m)
    d.line((2, 2, 2, 14), fill=gold_m)
    # Corner crimson jewel diamond
    d.rectangle((0, 0, 5, 5), fill=outline)
    d.rectangle((1, 1, 4, 4), fill=gold_m)
    d.rectangle((2, 2, 3, 3), fill=crim)
    im.putpixel((2, 2), gold_h)
    # Inner serif ticks
    d.rectangle((5, 5, 7, 6), fill=outline)
    im.putpixel((6, 5), gold_m)
    return im


def build_ui_boss_crest(src_dir: Path) -> Image.Image:
    """Recolor & clean Duelyst icon_hp shield into a crisp 36x36 Crimson Warden crest."""
    raw = quantize_ui_sprite(Image.open(src_dir / "ui__icon_hp.png"), 36)
    # Ensure square 36x36 canvas
    sq = Image.new("RGBA", (36, 36), (0, 0, 0, 0))
    sq.alpha_composite(raw, ((36 - raw.width) // 2, (36 - raw.height) // 2))
    px = sq.load()
    # Add crisp tiny gold diamond core inside the dark shield
    gold_h = hex_rgba("#FFE299")
    crim = hex_rgba("#FF3B52")
    outline = hex_rgba("#12060C")
    cx, cy = 17, 17
    pts = [(cx, cy - 5), (cx + 4, cy), (cx, cy + 5), (cx - 4, cy)]
    d = ImageDraw.Draw(sq)
    d.polygon(pts, fill=crim, outline=outline)
    px[cx, cy - 2] = gold_h
    px[cx, cy - 1] = gold_h
    px[cx - 1, cy - 1] = gold_h
    px[cx, cy] = gold_h
    return sq


def pack_atlas(
    items: dict[str, Image.Image], canvas_size: tuple[int, int], gutter: int = 1
) -> tuple[Image.Image, dict[str, tuple[int, int, int, int]]]:
    """Shelf-pack sprites deterministically with explicit transparent gutter."""
    cw, ch = canvas_size
    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    placements: dict[str, tuple[int, int, int, int]] = {}
    x, y, row_h = gutter, gutter, 0
    for name, sprite in items.items():
        sw, sh = sprite.size
        if x + sw + gutter > cw:
            x = gutter
            y += row_h + gutter
            row_h = 0
        if y + sh + gutter > ch:
            raise RuntimeError(f"Atlas {canvas_size} overflowed packing {name} ({sw}x{sh}) at ({x},{y})")
        canvas.alpha_composite(sprite, (x, y))
        placements[name] = (x, y, sw, sh)
        x += sw + gutter
        row_h = max(row_h, sh)
    return canvas, placements


def build_preview(env_items: dict[str, Image.Image], ui_items: dict[str, Image.Image]) -> None:
    """Create a dark-slate QA contact sheet showing actual pixel art & cohesion."""
    W, H = 960, 560
    bg = hex_rgba("#141824")
    sheet = Image.new("RGBA", (W, H), bg)
    d = ImageDraw.Draw(sheet)

    # Top row: 4x2 tiled stone floor preview + Sundial Seal + Crates
    floor_x, floor_y = 24, 36
    rng = random.Random(42)
    for gy in range(6):
        for gx in range(6):
            if gx in (0, 5) or gy in (0, 5):
                tile = env_items["tile_border"]
            else:
                tile = env_items[f"tile_stone_{rng.randint(0, 3)}"]
            sheet.alpha_composite(tile, (floor_x + gx * 64, floor_y + gy * 64))

    # Overlay center sundial seal tinted Blood Moon crimson & Night slate preview
    seal = env_items["seal_sundial_base"]
    tinted = Image.new("RGBA", seal.size, (0, 0, 0, 0))
    spx, tpx = seal.load(), tinted.load()
    for y in range(seal.height):
        for x in range(seal.width):
            _, _, _, a = spx[x, y]
            if a > 0:
                tpx[x, y] = (232, 58, 82, int(a * 0.85))
    sheet.alpha_composite(tinted, (floor_x + 96, floor_y + 96))

    # Place 2 crates on the tiled stone floor with contact shadows
    crate = env_items["prop_crate_idle"]
    for cx, cy in [(floor_x + 68, floor_y + 68), (floor_x + 250, floor_y + 250)]:
        d.ellipse((cx + 2, cy + 38, cx + 64, cy + 52), fill=(8, 10, 16, 150))
        sheet.alpha_composite(crate, (cx, cy))

    # Glow pool sample
    glow = env_items["decal_glow_pool"]
    gg = Image.new("RGBA", glow.size, (0, 0, 0, 0))
    gpx, ggpx = glow.load(), gg.load()
    for y in range(glow.height):
        for x in range(glow.width):
            _, _, _, a = gpx[x, y]
            if a > 0:
                ggpx[x, y] = (255, 198, 92, a)
    sheet.alpha_composite(gg, (floor_x + 250, floor_y + 60))

    # Right column: Raw atlas swatches at 2x / 1x
    rx = 520
    d.text((24, 14), "Environment In-Scene Composite (Blood Moon Seal + Stone Tiles + Reliquary Crates)", fill=(235, 238, 250, 255))
    d.text((rx, 14), "UI Atlas Ornaments (zoomed) & Palette QA", fill=(235, 238, 250, 255))

    uy = 42
    for uname, uimg in ui_items.items():
        scale = 2 if uimg.width <= 48 and uimg.height <= 48 else 1
        zoomed = uimg.resize((uimg.width * scale, uimg.height * scale), Image.Resampling.NEAREST)
        d.rectangle((rx - 4, uy - 2, rx + zoomed.width + 4, uy + zoomed.height + 2), fill=(26, 20, 32, 255), outline=(92, 68, 86, 255))
        sheet.alpha_composite(zoomed, (rx, uy))
        d.text((rx + zoomed.width + 12, uy + 4), f"{uname} ({uimg.width}x{uimg.height})", fill=(210, 214, 228, 255))
        uy += zoomed.height + 16

    # Bottom strip: 4 stone tiles + border side-by-side
    bx = 24
    by = 452
    d.text((bx, by - 18), "Individual Seamless 64x64 Stone Tiles + Border + 66x48 Reliquary Crate:", fill=(235, 238, 250, 255))
    for k in ["tile_stone_0", "tile_stone_1", "tile_stone_2", "tile_stone_3", "tile_border", "prop_crate_idle"]:
        sp = env_items[k]
        d.rectangle((bx - 2, by - 2, bx + sp.width + 2, by + sp.height + 2), fill=(12, 14, 22, 255), outline=(72, 82, 112, 255))
        sheet.alpha_composite(sp, (bx, by))
        bx += sp.width + 20

    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(PREVIEW_PATH)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--src-dir", type=Path, default=DEFAULT_CANDIDATES)
    args = parser.parse_args()
    src_dir: Path = args.src_dir

    rng = random.Random(2026)
    env_items: dict[str, Image.Image] = {
        "seal_sundial_base": build_sundial_seal(src_dir),
        "tile_stone_0": build_stone_tile(0, rng),
        "tile_stone_1": build_stone_tile(1, rng),
        "tile_stone_2": build_stone_tile(2, rng),
        "tile_stone_3": build_stone_tile(3, rng),
        "tile_border": build_border_tile(rng),
        "prop_crate_idle": build_reliquary_crate(src_dir),
        "decal_glow_pool": build_glow_pool(src_dir),
    }

    bracket_r = quantize_ui_sprite(Image.open(src_dir / "ui__bracket_enemy.png"), 52)
    bracket_l = bracket_r.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    crest_raw = quantize_ui_sprite(Image.open(src_dir / "ui__vs_crest.png"), 52)
    diamond_raw = quantize_ui_sprite(Image.open(src_dir / "ui__diamond_main_menu_container.png"), 36)
    # Harmonize cyan top highlight to antique gold/crimson dark-fantasy palette
    dpx = diamond_raw.load()
    for yy in range(diamond_raw.height):
        for xx in range(diamond_raw.width):
            rr, gg, bb, aa = dpx[xx, yy]
            if aa > 0 and bb > rr + 24 and gg > rr + 16:
                dpx[xx, yy] = (min(255, int(bb * 0.92)), min(255, int(gg * 0.72)), max(48, int(rr * 0.65)), aa)
            elif aa > 0 and abs(rr - gg) < 18 and abs(gg - bb) < 18:
                dpx[xx, yy] = (max(18, int(rr * 0.32)), max(14, int(gg * 0.25)), max(28, int(bb * 0.42)), aa)
    boss_crest = build_ui_boss_crest(src_dir)
    corner = build_ui_corner()

    ui_items: dict[str, Image.Image] = {
        "ui_bracket_left": bracket_l,
        "ui_bracket_right": bracket_r,
        "ui_boss_crest": boss_crest,
        "ui_vs_crest": crest_raw,
        "ui_diamond_badge": diamond_raw,
        "ui_frame_corner": corner,
    }

    ATLAS_DIR.mkdir(parents=True, exist_ok=True)
    env_atlas, env_pos = pack_atlas(env_items, (512, 512), gutter=1)
    ui_atlas, ui_pos = pack_atlas(ui_items, (512, 256), gutter=1)

    env_path = ATLAS_DIR / "atlas_env_package_a.png"
    ui_path = ATLAS_DIR / "atlas_ui_package_a.png"
    env_atlas.save(env_path, optimize=True)
    ui_atlas.save(ui_path, optimize=True)
    build_preview(env_items, ui_items)

    # Update atlas_manifest.json (v1.2.0) preserving all existing v1.1.0 entries
    manifest: dict[str, Any] = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    manifest["version"] = "1.2.0"
    manifest["atlases"]["atlas_env_package_a.png"] = {
        "size": [512, 512],
        "frameCount": len(env_pos),
        "emptyFrames": [],
    }
    manifest["atlases"]["atlas_ui_package_a.png"] = {
        "size": [512, 256],
        "frameCount": len(ui_pos),
        "emptyFrames": [],
    }

    def single_clip(atlas_name: str, key: str, pos: dict[str, tuple[int, int, int, int]]) -> dict[str, Any]:
        ox, oy, fw, fh = pos[key]
        return {
            "atlas": atlas_name,
            "fps": 1,
            "loop": False,
            "flipXAllowed": False,
            "cellSize": [fw, fh],
            "frames": [{"offset": [ox, oy], "size": [fw, fh]}],
        }

    manifest["entities"]["env_arena_pack"] = {
        "note": "Cohesive ancient temple floor tiles, Dong Son x Duelyst rune sundial seal, and pixel glow pool.",
        "clips": {
            "stone_0": single_clip("atlas_env_package_a.png", "tile_stone_0", env_pos),
            "stone_1": single_clip("atlas_env_package_a.png", "tile_stone_1", env_pos),
            "stone_2": single_clip("atlas_env_package_a.png", "tile_stone_2", env_pos),
            "stone_3": single_clip("atlas_env_package_a.png", "tile_stone_3", env_pos),
            "border": single_clip("atlas_env_package_a.png", "tile_border", env_pos),
            "sundial_seal": single_clip("atlas_env_package_a.png", "seal_sundial_base", env_pos),
            "glow_pool": single_clip("atlas_env_package_a.png", "decal_glow_pool", env_pos),
        },
    }
    manifest["entities"]["env_prop_crate"] = {
        "cellSize": [66, 48],
        "feetAnchorPx": [33, 45],
        "nativeBodyHeightPx": 48,
        "recommendedDisplayScale": 1.0,
        "recommendedWorldHeightStuds": 4.0,
        "clips": {
            "idle": single_clip("atlas_env_package_a.png", "prop_crate_idle", env_pos),
        },
    }
    manifest["entities"]["ui_package_a"] = {
        "note": "CC0 Duelyst-derived BossHUD brackets, crimson shield crest, diamond badge, and pixel frame corners.",
        "clips": {
            "bracket_left": single_clip("atlas_ui_package_a.png", "ui_bracket_left", ui_pos),
            "bracket_right": single_clip("atlas_ui_package_a.png", "ui_bracket_right", ui_pos),
            "boss_crest": single_clip("atlas_ui_package_a.png", "ui_boss_crest", ui_pos),
            "vs_crest": single_clip("atlas_ui_package_a.png", "ui_vs_crest", ui_pos),
            "diamond_badge": single_clip("atlas_ui_package_a.png", "ui_diamond_badge", ui_pos),
            "frame_corner": single_clip("atlas_ui_package_a.png", "ui_frame_corner", ui_pos),
        },
    }

    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"OK {env_path} ({env_path.stat().st_size} B)")
    print(f"OK {ui_path} ({ui_path.stat().st_size} B)")
    print(f"OK {PREVIEW_PATH} ({PREVIEW_PATH.stat().st_size} B)")
    print(f"OK {MANIFEST_PATH} updated to v1.2.0")


if __name__ == "__main__":
    main()
