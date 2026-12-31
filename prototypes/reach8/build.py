"""Self-contained Emberfall V8.2 atlas packer (Python 3 + Pillow).
Reads ONLY relative repo paths (no sibling worktree paths) and generates:
  - prototypes/reach8/out/Textures.luau
  - prototypes/reach8/out/tiles.json
  - prototypes/reach8/generated.project.json
Usage: python prototypes/reach8/build.py
"""
from __future__ import annotations

from itertools import groupby
import json
import math
from pathlib import Path
import random
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
REACH_DIR = HERE.parent / "reach"
ART_DIR = HERE / "art"
ART_W2_DIR = ART_DIR / "wave2"
HERO_DIR = ROOT / "assets/sprites/hero_marksman_female/chuan_80px"
DECODER_SRC = ROOT / "tools/build_sprite_preview.py"
OUT_DIR = HERE / "out"

WORLD_ATLAS_KEYS = (
    "gate shutter ridge skyline pine dial hall records furnace spire bell bridge "
    "pier desk water slate brick drop wall bank awning trickle pavilion post hoist steps"
).split()

WORLD_SPRITE_KEYS = (
    "sack wardrobe camp_step camp_parapet sun_mosaic rubble gate_light pine grass ivy moss "
    "barrel camp_banner camp_tent camp_bench tool_rack anvil lamp_light fire hearth_base "
    "burning_bowl supply_crate books training_dummy ready_ring ready_lit shade blue warm "
    "cloud_bank ember_spark beacon_dark beacon_pulse forge_light"
).split()

A16_MAP = {
    "a16_tree_trunk": "amber_tree_trunk",
    "a16_tree_canopy": "amber_tree_canopy",
    "a16_gate_glow": "sun_gate_glow",
    "a16_gate_stone": "sun_gate_stone",
    "a16_gate_gold": "sun_gate_gold",
    "a16_cliff_stair_l": "cliff_stair_corner_l",
    "a16_cliff_stair_s": "cliff_stair_straight",
    "a16_cliff_stair_r": "cliff_stair_corner_r",
    "a16_cliff_forge_l": "cliff_forge_corner_l",
    "a16_cliff_forge_s": "cliff_forge_straight",
    "a16_cliff_forge_r": "cliff_forge_corner_r",
    "a16_cliff_creek_l": "cliff_creek_corner_l",
    "a16_cliff_creek_s": "cliff_creek_straight",
    "a16_cliff_creek_r": "cliff_creek_corner_r",
    "a16_outfitter_posts": "outfitter_counter_posts",
    "a16_outfitter_awning": "outfitter_awning_canopy",
}

A16_W2_MAP = {
    "a16_w2_forge_pavilion": "forge_pavilion",
    "a16_w2_guild_hall": "guild_hall",
    "a16_w2_dock_bell": "dock_bell_hoist",
    "a16_w2_footbridge": "footbridge_east",
    "a16_w2_waterfall": "east_waterfall",
    "a16_w2_camp_tent": "camp_tent",
    "a16_w2_pine": "pine_tree_hero",
    "a16_w2_cliff_east": "cliff_side_east",
}


def pack_frames(frames: list[dict], out_size: int = 1024) -> tuple[Image.Image, dict, int]:
    atlas = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    tiles: dict[str, list[list[int] | None]] = {}
    x, y, line = 1, 1, 0
    for item in sorted(frames, key=lambda f: f["h"], reverse=True):
        w, h = item["w"], item["h"]
        if x + w >= out_size:
            x = 1
            y += line + 2
            line = 0
        if y + h >= out_size:
            raise RuntimeError(f"Atlas overflow while packing {item['key']} ({w}x{h} at y={y})")
        crop = item["image"].crop((item["x"], item["y"], item["x"] + w, item["y"] + h))
        atlas.paste(crop, (x, y))
        bucket = tiles.setdefault(item["key"], [])
        while len(bucket) <= item["index"]:
            bucket.append(None)
        bucket[item["index"]] = [x, y, w, h]
        line = max(line, h)
        x += w + 2
    return atlas, tiles, y + line


def encode_rle(img: Image.Image) -> str:
    raw = img.convert("RGBA").tobytes()
    values = (int.from_bytes(raw[i : i + 4], "little") for i in range(0, len(raw), 4))
    return "".join(f"{sum(1 for _ in seq):x}:{val:x};" for val, seq in groupby(values))


BAYER4 = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)


def _bayer(x: int, y: int) -> float:
    return (BAYER4[y & 3][x & 3] + 0.5) / 16.0


def _make_radial_glow(
    w: int, h: int, stops: list[tuple[float, tuple[int, int, int, int]]], bands: int = 8
) -> Image.Image:
    """Pixel-stepped Bayer-dithered radial glow."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    cx, cy = (w - 1) * 0.5, (h - 1) * 0.5
    rx, ry = w * 0.5, h * 0.5
    for y in range(h):
        for x in range(w):
            dx, dy = (x - cx) / rx, (y - cy) / ry
            d = math.sqrt(dx * dx + dy * dy)
            if d >= 1.0:
                continue
            t = 1.0 - d
            # Quantize smoothly with Bayer dither for authentic pixel-art light pools
            tf = t * bands
            b = _bayer(x, y)
            tq = min(1.0, max(0.0, (int(tf) + (1 if (tf - int(tf)) > b else 0)) / bands))
            if tq <= 0.0:
                continue
            r, g, bl, a = stops[0][1]
            for i in range(len(stops) - 1):
                t0, c0 = stops[i]
                t1, c1 = stops[i + 1]
                if t0 <= tq <= t1:
                    f = (tq - t0) / max(1e-6, t1 - t0)
                    r = int(c0[0] + (c1[0] - c0[0]) * f)
                    g = int(c0[1] + (c1[1] - c0[1]) * f)
                    bl = int(c0[2] + (c1[2] - c0[2]) * f)
                    a = int(c0[3] + (c1[3] - c0[3]) * f)
                    break
            else:
                if tq > stops[-1][0]:
                    r, g, bl, a = stops[-1][1]
            px[x, y] = (r, g, bl, a)
    return img


def build_v83_frames() -> list[dict]:
    """Generate cohesive V8.4 emberfall.png-palette assets (animated turquoise creek,
    meadow surround tile, soft AO, subtle lantern glow, autumn leaves & muted wildflowers).
    Also loads optional Gemini Veo flipbooks if present under art/video_loops/.
    """
    rng = random.Random(8402026)
    frames: list[dict] = []

    def add(key: str, im: Image.Image, index: int = 0) -> None:
        frames.append({"key": key, "index": index, "image": im, "x": 0, "y": 0, "w": im.width, "h": im.height})

    # 1. Four-frame seamless tileable turquoise-cerulean creek water (128x128)
    # Matches emberfall.png crystalline brook palette (no dark navy sea void!)
    deep = (42, 118, 158, 255)      # #2A769E
    mid = (62, 160, 198, 255)       # #3EA0C6
    hi = (106, 202, 226, 255)       # #6ACAE2
    foam = (196, 242, 250, 255)     # #C4F2FA
    w_size = 128
    # Fixed ripple feature seeds wrapped toroidally so frames scroll seamlessly
    ripple_seeds = [
        (rng.randint(0, w_size - 1), rng.randint(0, w_size - 1), rng.randint(10, 22), rng.random())
        for _ in range(44)
    ]
    glint_seeds = [
        (rng.randint(0, w_size - 1), rng.randint(0, w_size - 1), rng.randint(3, 6), rng.random())
        for _ in range(28)
    ]
    for fidx in range(4):
        im = Image.new("RGBA", (w_size, w_size), deep)
        px = im.load()
        phase = fidx / 4.0
        # Soft diagonal water current bands scrolling gently eastward & southward
        for y in range(w_size):
            for x in range(w_size):
                u = (x + fidx * 32) % w_size
                v = (y + fidx * 16) % w_size
                w1 = math.sin(u * (2 * math.pi / 64.0) + math.sin(v * (2 * math.pi / 64.0)) * 1.1)
                w2 = math.cos(v * (2 * math.pi / 32.0) - u * (2 * math.pi / 128.0))
                val = (w1 * 0.55 + w2 * 0.45 + 1.0) * 0.5
                if val > 0.62:
                    px[x, y] = hi if (val > 0.80 and (x + y) % 2 == 0) else mid
        dw = ImageDraw.Draw(im)
        for sx, sy, slen, sp in ripple_seeds:
            rx = (sx + int(phase * w_size)) % w_size
            ry = (sy + int(math.sin((phase + sp) * math.pi * 2) * 2)) % w_size
            col = hi if sp > 0.4 else mid
            for dx in range(slen):
                dw.point(((rx + dx) % w_size, ry), fill=col)
                if dx % 5 == 2 and sp > 0.55:
                    dw.point(((rx + dx) % w_size, (ry + 1) % w_size), fill=mid)
        for gx, gy, glen, gp in glint_seeds:
            if math.sin((phase + gp) * math.pi * 2) > 0.05:
                rx = (gx + int(phase * w_size)) % w_size
                ry = (gy + int(math.cos((phase + gp) * math.pi * 2) * 1.5)) % w_size
                for dx in range(glen):
                    dw.point(((rx + dx) % w_size, ry), fill=foam)
        add("v84_creek_water", im, fidx)

    # 2. Exact 16 px/stud village meadow surround tile (128x128)
    with Image.open(ART_W2_DIR / "ground_meadow_tile.png") as mt:
        add("v84_meadow_tile", mt.convert("RGBA"))

    # 3. Subtle twilight grounding AO shadow strip (64x32, max alpha 115)
    ao = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
    px = ao.load()
    for y in range(32):
        yf = 1.0 - (y / 31.0)
        val = (yf ** 1.35) * 0.85
        qf = val * 6.0
        for x in range(64):
            q = min(1.0, (int(qf) + (1 if (qf - int(qf)) > _bayer(x, y) else 0)) / 6.0)
            if q > 0:
                px[x, y] = (18, 26, 48, int(q * 115))
    add("v84_soft_ao", ao)

    # 4. Autumn fallen leaves matching amber_tree palette (64x48)
    lc = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    dl = ImageDraw.Draw(lc)
    leaf_palette = [
        (142, 68, 34, 235),   # #8E4422 soft rust
        (200, 104, 36, 245),  # #C86824 burnt amber
        (226, 155, 52, 245),  # #E29B34 ochre
        (240, 184, 78, 240),  # soft gold
    ]
    for _ in range(72):
        ang = rng.uniform(0, math.pi * 2)
        rad = math.sqrt(rng.random())
        lx = int(32 + math.cos(ang) * rad * 26)
        ly = int(24 + math.sin(ang) * rad * 18)
        col = rng.choice(leaf_palette)
        lw = rng.randint(2, 3)
        lh = rng.randint(1, 2)
        dl.rectangle([lx, ly, lx + lw - 1, ly + lh - 1], fill=col)
    add("v84_leaf_carpet", lc)

    # 5. Muted pastel gold wildflowers matching emberfall.png (48x32)
    fg = Image.new("RGBA", (48, 32), (0, 0, 0, 0))
    dg = ImageDraw.Draw(fg)
    greens = [(44, 78, 66, 235), (58, 100, 78, 240), (78, 122, 92, 235)]
    for _ in range(16):
        bx = rng.randint(6, 40)
        by = rng.randint(10, 26)
        dg.rectangle([bx - 2, by, bx + 2, by + 2], fill=rng.choice(greens))
        dg.point((bx, by - 1), fill=greens[2])
    for _ in range(10):
        fx = rng.randint(7, 39)
        fy = rng.randint(6, 24)
        petal = rng.choice([(236, 202, 110, 255), (242, 224, 156, 255), (222, 168, 92, 255)])
        dg.point((fx, fy), fill=(252, 246, 224, 255))
        for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            dg.point((fx + ox, fy + oy), fill=petal)
    add("v84_flowers_gold", fg)

    # 6. Muted pastel lilac-lavender & cream wildflowers (48x32, no neon cyan!)
    fl = Image.new("RGBA", (48, 32), (0, 0, 0, 0))
    dlv = ImageDraw.Draw(fl)
    for _ in range(16):
        bx = rng.randint(6, 40)
        by = rng.randint(10, 26)
        dlv.rectangle([bx - 2, by, bx + 2, by + 2], fill=rng.choice(greens))
        dlv.point((bx, by - 1), fill=(84, 130, 102, 235))
    for _ in range(10):
        fx = rng.randint(7, 39)
        fy = rng.randint(6, 24)
        petal = rng.choice([(188, 168, 228, 255), (214, 198, 236, 255), (238, 240, 248, 255)])
        dlv.point((fx, fy), fill=(250, 242, 212, 255))
        for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            dlv.point((fx + ox, fy + oy), fill=petal)
    add("v84_flowers_lavender", fl)

    # 7. Ultra-subtle tight warm lantern contact halo (64x64, max alpha 95)
    add(
        "v84_soft_glow",
        _make_radial_glow(
            64,
            64,
            [
                (0.0, (238, 168, 78, 0)),
                (0.35, (248, 194, 96, 32)),
                (0.70, (255, 212, 130, 68)),
                (1.0, (255, 228, 164, 95)),
            ],
            bands=6,
        ),
    )

    # 8. Tiny warm 2-pixel firefly speck (12x12)
    add(
        "v84_firefly",
        _make_radial_glow(
            12,
            12,
            [
                (0.0, (255, 220, 120, 0)),
                (0.45, (255, 232, 148, 95)),
                (0.85, (255, 248, 208, 230)),
            ],
            bands=4,
        ),
    )

    # 9. V8.5 architectural bevelled stone coping curb (vertical 16x64 & horizontal 64x16)
    def make_stone_curb(w: int, h: int, vertical: bool) -> Image.Image:
        img = Image.new("RGBA", (w, h), (76, 86, 108, 255))
        px = img.load()
        for y in range(h):
            for x in range(w):
                if vertical:
                    if x in (0, w - 1):
                        px[x, y] = (34, 42, 60, 255)
                    elif x in (1, 2):
                        px[x, y] = (146, 158, 182, 255)
                    elif x in (w - 3, w - 2):
                        px[x, y] = (48, 56, 76, 255)
                    elif y % 16 == 0:
                        px[x, y] = (44, 52, 70, 255)
                    elif y % 16 == 1:
                        px[x, y] = (128, 138, 162, 255)
                    else:
                        n = ((x * 7 + y * 13) % 5)
                        if n == 0 and 4 <= x <= 10 and (y % 29) < 3:
                            px[x, y] = (82, 122, 74, 255)  # subtle moss fleck
                        elif n == 1:
                            px[x, y] = (92, 102, 126, 255)
                        elif n == 2:
                            px[x, y] = (68, 78, 98, 255)
                else:
                    if y in (0, h - 1):
                        px[x, y] = (34, 42, 60, 255)
                    elif y in (1, 2):
                        px[x, y] = (146, 158, 182, 255)
                    elif y in (h - 3, h - 2):
                        px[x, y] = (48, 56, 76, 255)
                    elif x % 16 == 0:
                        px[x, y] = (44, 52, 70, 255)
                    elif x % 16 == 1:
                        px[x, y] = (128, 138, 162, 255)
                    else:
                        n = ((x * 11 + y * 7) % 5)
                        if n == 0 and 4 <= y <= 10 and (x % 29) < 3:
                            px[x, y] = (82, 122, 74, 255)
                        elif n == 1:
                            px[x, y] = (92, 102, 126, 255)
                        elif n == 2:
                            px[x, y] = (68, 78, 98, 255)
        return img

    add("v85_stone_curb_v", make_stone_curb(16, 64, True))
    add("v85_stone_curb_h", make_stone_curb(64, 16, False))

    # 10. V8.5 eastward elevation shadow cast onto lower grass beside +2/+4 terraces (32x64)
    ao_e = Image.new("RGBA", (32, 64), (0, 0, 0, 0))
    px = ao_e.load()
    for x in range(32):
        xf = 1.0 - (x / 31.0)
        val = (xf ** 1.35) * 0.90
        qf = val * 6.0
        for y in range(64):
            q = min(1.0, (int(qf) + (1 if (qf - int(qf)) > _bayer(x, y) else 0)) / 6.0)
            if q > 0:
                px[x, y] = (16, 22, 42, int(q * 138))
    add("v85_ao_east", ao_e)

    # 11. V8.5 directional pixel-dithered contact shadow ellipse (64x32)
    cs = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
    px = cs.load()
    for y in range(32):
        for x in range(64):
            dx = (x - 31.5) / 31.0
            dy = (y - 15.5) / 15.0
            d = math.sqrt(dx * dx + dy * dy)
            if d < 1.0:
                val = ((1.0 - d) ** 0.75) * 0.92
                qf = val * 4.0
                q = min(1.0, (int(qf) + (1 if (qf - int(qf)) > _bayer(x, y) else 0)) / 4.0)
                if q > 0:
                    px[x, y] = (16, 23, 42, int(q * 155))
    add("v85_cast_shadow", cs)

    # 12. V8.5 delicate non-glowing emberfall.png waterline foam strip (64x16)
    wl = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
    px = wl.load()
    for x in range(64):
        crest = int(3 + math.sin(x * 0.25) * 1.4 + math.cos(x * 0.12) * 0.8)
        for y in range(max(0, crest), min(16, crest + 4)):
            d = y - crest
            if d == 0:
                px[x, y] = (196, 240, 248, 210)
            elif d == 1:
                px[x, y] = (108, 200, 224, 155)
            elif (x + y) % 2 == 0:
                px[x, y] = (68, 162, 198, 90)
    add("v85_waterline", wl)

    return frames


def build_video_loop_frames(loop_name: str, key: str) -> list[dict]:
    out: list[dict] = []
    sub = ART_DIR / "video_loops" / loop_name
    if sub.is_dir():
        for idx, fp in enumerate(sorted(sub.glob("frame_*.png"))):
            with Image.open(fp) as lf:
                im = lf.convert("RGBA")
            out.append({"key": key, "index": idx, "image": im, "x": 0, "y": 0, "w": im.width, "h": im.height})
    return out


def build_v86_frames() -> list[dict]:
    """Pack V8.6 living village NPCs, ruins, cottages, cracked-sun inlays & valley vista."""
    frames: list[dict] = []
    v86_dir = ART_DIR / "v86"

    def add(key: str, im: Image.Image, index: int = 0) -> None:
        frames.append({"key": key, "index": index, "image": im, "x": 0, "y": 0, "w": im.width, "h": im.height})

    def load_seq(prefix: str, count: int) -> None:
        for i in range(count):
            with Image.open(v86_dir / f"{prefix}_{i}.png") as im:
                add(prefix, im.convert("RGBA"), i)

    load_seq("v86_traveler", 4)
    load_seq("v86_blacksmith", 4)
    load_seq("v86_gate_guard", 2)
    for single in ("v86_ruin_arch_l", "v86_ruin_arch_r", "v86_distant_cottage"):
        with Image.open(v86_dir / f"{single}.png") as im:
            add(single, im.convert("RGBA"))

    # 1. Cracked-Sun Medallion inlay (160x80) for Landing (0, 2.05, -16.5) — dormant & lit states
    def make_cracked_sun(lit: bool) -> Image.Image:
        w, h = 160, 80
        im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        dw = ImageDraw.Draw(im)
        cx, cy = w // 2, h // 2
        # Weathered sandstone base disc
        dw.ellipse([cx - 68, cy - 33, cx + 68, cy + 33], fill=(56, 62, 78, 225), outline=(28, 32, 46, 255), width=2)
        dw.ellipse([cx - 60, cy - 28, cx + 60, cy + 28], fill=(92, 96, 112, 235), outline=(44, 48, 62, 255), width=2)
        # Carved sun ring & rays (antique bronze when dim, radiant dawn gold when lit)
        ring_col = (255, 226, 128, 255) if lit else (156, 134, 92, 210)
        ray_col = (255, 204, 96, 245) if lit else (132, 116, 86, 195)
        core_col = (255, 244, 192, 255) if lit else (72, 76, 94, 240)
        if lit:
            # Soft warm glow rim
            dw.ellipse([cx - 56, cy - 26, cx + 56, cy + 26], outline=(255, 196, 84, 150), width=4)
        for i in range(12):
            ang = i * (math.pi * 2 / 12)
            # Split the sun visually with slight fracture gap at top!
            ox = -2 if math.cos(ang) < 0 else 2
            r0 = 20
            r1 = 54 if i % 2 == 0 else 44
            p0 = (cx + ox + math.cos(ang) * r0, cy + math.sin(ang) * (r0 * 0.48))
            p1 = (cx + ox + math.cos(ang) * r1, cy + math.sin(ang) * (r1 * 0.48))
            dw.line([p0, p1], fill=ray_col, width=4 if lit else 3)
        dw.ellipse([cx - 22, cy - 11, cx + 22, cy + 11], fill=core_col, outline=ring_col, width=3)
        dw.ellipse([cx - 42, cy - 21, cx + 42, cy + 21], outline=ring_col, width=2)
        # Central cracked fracture seam splitting the sun motif
        crack = [(cx - 3, cy - 30), (cx + 2, cy - 18), (cx - 4, cy - 6), (cx + 3, cy + 5), (cx - 2, cy + 19), (cx + 1, cy + 31)]
        dw.line(crack, fill=(255, 248, 212, 255) if lit else (26, 30, 44, 255), width=3 if lit else 2)
        return im

    add("v86_cracked_sun_inlay", make_cracked_sun(False))
    add("v86_cracked_sun_lit", make_cracked_sun(True))

    # 2. Narrow stair threshold cracked-sun glyph (112x32)
    def make_stair_glyph(lit: bool) -> Image.Image:
        w, h = 112, 32
        im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        dw = ImageDraw.Draw(im)
        cx, cy = w // 2, h // 2
        col = (255, 224, 128, 255) if lit else (138, 124, 94, 175)
        dim = (255, 192, 86, 165) if lit else (72, 76, 94, 160)
        dw.rectangle([6, cy - 2, w - 6, cy + 2], fill=dim)
        dw.polygon([(cx - 16, cy), (cx, cy - 12), (cx + 16, cy), (cx, cy + 12)], fill=col, outline=(32, 34, 48, 240))
        dw.line([(cx, cy - 13), (cx, cy + 13)], fill=(255, 248, 216, 255) if lit else (28, 30, 44, 255), width=2)
        for sx in (24, w - 24):
            dw.ellipse([sx - 5, cy - 5, sx + 5, cy + 5], fill=col)
        return im

    add("v86_stair_glyph_dim", make_stair_glyph(False))
    add("v86_stair_glyph_lit", make_stair_glyph(True))

    # 3. Gentle Bayer-dithered motivated warm amber bounce wash (96x96, max alpha 84 — ZERO neon!)
    add(
        "v86_warm_bounce",
        _make_radial_glow(
            96,
            96,
            [
                (0.0, (255, 176, 78, 0)),
                (0.35, (255, 186, 88, 26)),
                (0.70, (255, 198, 108, 56)),
                (1.0, (255, 216, 138, 84)),
            ],
            bands=6,
        ),
    )

    # 4. Tiny warm hanging lantern for Amber Tree boughs (16x32)
    lan = Image.new("RGBA", (16, 32), (0, 0, 0, 0))
    dl = ImageDraw.Draw(lan)
    dl.line([(8, 0), (8, 10)], fill=(38, 34, 46, 255), width=1)
    dl.rectangle([5, 10, 11, 12], fill=(42, 46, 62, 255))
    dl.rectangle([4, 12, 12, 22], fill=(42, 46, 62, 255))
    dl.rectangle([5, 13, 11, 21], fill=(255, 196, 86, 255))
    dl.rectangle([6, 14, 10, 20], fill=(255, 238, 168, 255))
    dl.rectangle([5, 22, 11, 24], fill=(42, 46, 62, 255))
    dl.point((8, 25), fill=(42, 46, 62, 255))
    add("v86_hanging_lantern", lan)

    # 5. Forge west supply lane: coal cart (64x48) & stacked firewood (48x32)
    cart = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    dc = ImageDraw.Draw(cart)
    # Mound of dark blue-slate coal chunks
    dc.ellipse([10, 8, 54, 28], fill=(32, 38, 54, 255), outline=(18, 22, 32, 255), width=2)
    for cx, cy in ((20, 16), (30, 12), (42, 16), (26, 20), (36, 19), (16, 21), (46, 20)):
        dc.rectangle([cx - 3, cy - 2, cx + 3, cy + 2], fill=(56, 66, 90, 255))
        dc.point((cx - 1, cy - 1), fill=(96, 112, 144, 255))
    # Wooden cart bed & iron bands
    dc.rectangle([8, 20, 56, 36], fill=(104, 68, 42, 255), outline=(28, 24, 34, 255), width=2)
    dc.line([(10, 26), (54, 26)], fill=(66, 42, 28, 255), width=1)
    dc.rectangle([16, 20, 19, 36], fill=(64, 72, 90, 255))
    dc.rectangle([45, 20, 48, 36], fill=(64, 72, 90, 255))
    # Handle & spoke wheels
    dc.line([(56, 28), (62, 24)], fill=(78, 50, 32, 255), width=3)
    for wx in (18, 46):
        dc.ellipse([wx - 6, 32, wx + 6, 44], fill=(52, 38, 30, 255), outline=(22, 22, 32, 255), width=2)
        dc.ellipse([wx - 2, 36, wx + 2, 40], fill=(128, 134, 152, 255))
    add("v86_coal_cart", cart)

    wood = Image.new("RGBA", (48, 32), (0, 0, 0, 0))
    df = ImageDraw.Draw(wood)
    for row_idx, (y, cnt) in enumerate([(20, 4), (13, 3), (7, 2)]):
        start_x = 6 + row_idx * 5
        for j in range(cnt):
            lx = start_x + j * 9
            df.rectangle([lx, y, lx + 8, y + 7], fill=(102, 64, 38, 255), outline=(28, 22, 32, 255))
            df.ellipse([lx + 1, y + 1, lx + 7, y + 6], fill=(172, 126, 78, 255))
            df.point((lx + 4, y + 3), fill=(116, 76, 46, 255))
    add("v86_firewood", wood)

    # 6. Atmospheric twilight misty valley vista visible THROUGH the Sun Gate arch (320x160)
    vw, vh = 320, 160
    vista = Image.new("RGBA", (vw, vh), (0, 0, 0, 0))
    vp = vista.load()
    rng = random.Random(8655)
    # Soft gradient twilight sky -> misty horizon glow behind the arch
    for y in range(vh):
        t = y / (vh - 1)
        r = int(28 + t * 58)
        g = int(38 + t * 68)
        b = int(72 + t * 76)
        a = int(min(255, 220 + t * 35))
        for x in range(vw):
            # Subtle pale eclipse-dawn halo peeking straight down the center valley
            dx = (x - vw * 0.5) / (vw * 0.36)
            dy = (y - vh * 0.62) / (vh * 0.45)
            halo = max(0.0, 1.0 - (dx * dx + dy * dy)) ** 1.8
            rr = min(255, int(r + halo * 52))
            gg = min(255, int(g + halo * 58))
            bb = min(255, int(b + halo * 66))
            vp[x, y] = (rr, gg, bb, a)
    dv = ImageDraw.Draw(vista)
    # Subtle distant stars above the jagged mountains
    for _ in range(28):
        sx = rng.randint(12, vw - 12)
        sy = rng.randint(6, 56)
        dv.point((sx, sy), fill=(214, 226, 255, 185))
    # Far jagged peaks (deep misty periwinkle)
    far_pts = [(0, vh)]
    for x in range(0, vw + 1, 16):
        center_dip = math.exp(-((x - vw * 0.5) / 48.0) ** 2) * 32.0
        peak_y = 66 + center_dip + math.sin(x * 0.045) * 18 + rng.randint(-5, 5)
        far_pts.append((x, int(peak_y)))
    far_pts.append((vw, vh))
    dv.polygon(far_pts, fill=(44, 56, 94, 240))
    # Mid misty ridge with valley notch framing the distant unknown world
    mid_pts = [(0, vh)]
    for x in range(0, vw + 1, 12):
        center_dip = math.exp(-((x - vw * 0.5) / 42.0) ** 2) * 36.0
        peak_y = 84 + center_dip + math.cos(x * 0.06) * 14 + rng.randint(-3, 3)
        mid_pts.append((x, int(peak_y)))
    mid_pts.append((vw, vh))
    dv.polygon(mid_pts, fill=(32, 42, 74, 250))
    # Soft pale valley fog ribbon drifting through the central pass
    for y in range(106, vh):
        f = (y - 106) / max(1, vh - 106)
        for x in range(vw):
            if _bayer(x, y) < f * 0.65:
                r, g, b, a = vp[x, y]
                vp[x, y] = (min(255, r + 42), min(255, g + 50), min(255, b + 58), a)
    # Feather top, left, and right edges cleanly to alpha=0 so zero rectangular border appears
    for y in range(vh):
        fy = min(1.0, y / 44.0)
        for x in range(vw):
            fx = min(1.0, x / 56.0, (vw - 1 - x) / 56.0)
            fade = fx * fy
            if fade < 1.0:
                r, g, b, a = vp[x, y]
                vp[x, y] = (r, g, b, int(a * fade))
    add("v86_valley_vista", vista)

    # 7. Crisp subtle circular Hero foot-readability ring (48x48)
    hr = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    dh = ImageDraw.Draw(hr)
    dh.ellipse([3, 3, 44, 44], outline=(255, 255, 255, 190), width=2)
    dh.ellipse([6, 6, 41, 41], outline=(255, 255, 255, 90), width=1)
    add("v86_hero_ring", hr)

    return frames


def main() -> None:
    world_frames: list[dict] = []

    with Image.open(REACH_DIR / "atlas.png") as im:
        atlas_img = im.convert("RGBA")
    rects = json.loads((REACH_DIR / "rects.json").read_text(encoding="utf-8"))
    for key in WORLD_ATLAS_KEYS:
        for idx, (rx, ry, rw, rh) in enumerate(rects[key]):
            world_frames.append(
                {"key": f"r_{key}", "index": idx, "image": atlas_img, "x": rx, "y": ry, "w": rw, "h": rh}
            )

    with Image.open(REACH_DIR / "sprites.png") as im:
        sprites_img = im.convert("RGBA")
    sprite_rects = json.loads((REACH_DIR / "tiles.json").read_text(encoding="utf-8"))
    for key in WORLD_SPRITE_KEYS:
        for idx, (rx, ry, rw, rh) in enumerate(sprite_rects[key]):
            world_frames.append(
                {"key": key, "index": idx, "image": sprites_img, "x": rx, "y": ry, "w": rw, "h": rh}
            )

    for key in ("front", "back", "front_hat", "back_hat"):
        with Image.open(HERO_DIR / f"marksman_{key}.png") as im:
            h_img = im.convert("RGBA")
        world_frames.append(
            {"key": key, "index": 0, "image": h_img, "x": 0, "y": 0, "w": h_img.width, "h": h_img.height}
        )

    world_atlas, world_tiles, world_h = pack_frames(world_frames, 1024)

    a16_frames: list[dict] = []
    for key, fname in A16_MAP.items():
        with Image.open(ART_DIR / f"{fname}.png") as im:
            img = im.convert("RGBA")
        a16_frames.append({"key": key, "index": 0, "image": img, "x": 0, "y": 0, "w": img.width, "h": img.height})
    a16_atlas, a16_tiles, a16_h = pack_frames(a16_frames, 1024)

    a16_w2_frames: list[dict] = []
    for key, fname in A16_W2_MAP.items():
        with Image.open(ART_W2_DIR / f"{fname}.png") as im:
            img = im.convert("RGBA")
        a16_w2_frames.append({"key": key, "index": 0, "image": img, "x": 0, "y": 0, "w": img.width, "h": img.height})
    a16_w2_atlas, a16_w2_tiles, a16_w2_h = pack_frames(a16_w2_frames, 1024)

    a16_v83_frames = build_v83_frames()
    a16_v83_atlas, a16_v83_tiles, a16_v83_h = pack_frames(a16_v83_frames, 512)

    a16_v86_frames = build_v86_frames()
    a16_v86_atlas, a16_v86_tiles, a16_v86_h = pack_frames(a16_v86_frames, 1024)

    wf_loop = build_video_loop_frames("waterfall", "v85_loop_waterfall")
    at_loop = build_video_loop_frames("amber_tree", "v85_loop_amber_tree")
    sg_loop = build_video_loop_frames("sun_gate", "v85_loop_sun_gate")
    loops_env_frames = wf_loop + at_loop
    loops_env_atlas, loops_env_tiles, loops_env_h = pack_frames(loops_env_frames, 1024)
    loops_gate_atlas, loops_gate_tiles, loops_gate_h = pack_frames(sg_loop, 1024)

    with Image.open(ART_W2_DIR / "ground_west.png") as im:
        gw = im.convert("RGBA")
    with Image.open(ART_W2_DIR / "ground_east.png") as im:
        ge = im.convert("RGBA")

    assert gw.width <= 1024 and gw.height <= 1024, "ground_west exceeds EditableImage limit"
    assert ge.width <= 1024 and ge.height <= 1024, "ground_east exceeds EditableImage limit"

    decoder = DECODER_SRC.read_text(encoding="utf-8").split('DECODER = """')[1].split('"""')[0]
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    textures_luau = (
        decoder
        + f'\nadd("world",1024,1024,"{encode_rle(world_atlas)}")\n'
        + f'add("a16",1024,1024,"{encode_rle(a16_atlas)}")\n'
        + f'add("a16_w2",1024,1024,"{encode_rle(a16_w2_atlas)}")\n'
        + f'add("a16_v83",512,512,"{encode_rle(a16_v83_atlas)}")\n'
        + f'add("a16_v86",1024,1024,"{encode_rle(a16_v86_atlas)}")\n'
        + f'add("a16_loops_env",1024,1024,"{encode_rle(loops_env_atlas)}")\n'
        + f'add("a16_loops_gate",1024,1024,"{encode_rle(loops_gate_atlas)}")\n'
        + f'add("ground_w",{gw.width},{gw.height},"{encode_rle(gw)}")\n'
        + f'add("ground_e",{ge.width},{ge.height},"{encode_rle(ge)}")\n'
        + "return images\n"
    )
    (OUT_DIR / "Textures.luau").write_text(textures_luau, encoding="utf-8")

    all_tiles = {
        **world_tiles,
        **a16_tiles,
        **a16_w2_tiles,
        **a16_v83_tiles,
        **a16_v86_tiles,
        **loops_env_tiles,
        **loops_gate_tiles,
    }
    (OUT_DIR / "tiles.json").write_text(json.dumps(all_tiles, separators=(",", ":")), encoding="utf-8")

    project = json.loads((HERE / "reach8.project.json").read_text(encoding="utf-8"))
    project["tree"]["StarterPlayer"]["StarterPlayerScripts"]["World"]["Rects"]["$properties"]["Value"] = json.dumps(
        all_tiles, separators=(",", ":")
    )
    (HERE / "generated.project.json").write_text(json.dumps(project, indent=2), encoding="utf-8")

    print(
        f"Emberfall V8.6 build OK | world={len(world_frames)}f maxY={world_h} "
        f"| a16={len(a16_frames)}f maxY={a16_h} "
        f"| a16_w2={len(a16_w2_frames)}f maxY={a16_w2_h} "
        f"| a16_v83={len(a16_v83_frames)}f maxY={a16_v83_h} "
        f"| a16_v86={len(a16_v86_frames)}f maxY={a16_v86_h} "
        f"| loops_env={len(loops_env_frames)}f maxY={loops_env_h} "
        f"| loops_gate={len(sg_loop)}f maxY={loops_gate_h} "
        f"| ground_w={gw.width}x{gw.height} ground_e={ge.width}x{ge.height} "
        f"| Textures.luau={len(textures_luau) / 1_048_576:.2f} MB"
    )


if __name__ == "__main__":
    main()
