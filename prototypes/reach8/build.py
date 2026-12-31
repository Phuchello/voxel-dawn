"""Self-contained Emberfall Valley V9 atlas packer (Python 3 + Pillow).
Consolidates atlases with tight cropped heights (zero wasted empty RGBA rows),
removes dropped Dock / ocean / giant ground_w/e sheets, enforces strict MiB budgets:
  - Total Textures.luau (encoded RLE): <= 8.5 MiB
  - Total Decoded RGBA RAM:            <= 16.0 MiB
Generates:
  - prototypes/reach8/out/Textures.luau
  - prototypes/reach8/out/tiles.json
  - prototypes/reach8/out/budget_report.json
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
import numpy as np
from harmonize_v87 import harmonize_rgba

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
REACH_DIR = HERE.parent / "reach"
ART_DIR = HERE / "art"
ART_W2_DIR = ART_DIR / "wave2"
HERO_DIR = ROOT / "assets/sprites/hero_marksman_female/chuan_80px"
DECODER_SRC = ROOT / "tools/build_sprite_preview.py"
OUT_DIR = HERE / "out"

MAX_ENCODED_MIB = 8.5
MAX_DECODED_RGBA_MIB = 16.0

WORLD_ATLAS_KEYS = (
    "ridge skyline pine dial records desk slate brick drop wall post"
).split()

WORLD_SPRITE_KEYS = (
    "sack wardrobe camp_step sun_mosaic rubble grass ivy moss barrel camp_banner "
    "tool_rack lamp_light fire hearth_base burning_bowl supply_crate books "
    "training_dummy ready_ring ready_lit shade ember_spark beacon_dark beacon_pulse "
    "pine distant_ruin cliff fallen_arch broken_column sun_pillar camp_bench guide_sign "
    "banner_torn mode_board codex candle_light crack_decal dawn_seam cloud_bank rope ash"
).split()

A16_MAP = {
    "a16_tree_trunk": "amber_tree_trunk",
    "a16_gate_stone": "sun_gate_stone",
    "a16_gate_gold": "sun_gate_gold",
    "a16_cliff_stair_l": "cliff_stair_corner_l",
    "a16_cliff_stair_s": "cliff_stair_straight",
    "a16_cliff_stair_r": "cliff_stair_corner_r",
    "a16_cliff_forge_l": "cliff_forge_corner_l",
    "a16_cliff_forge_s": "cliff_forge_straight",
    "a16_cliff_forge_r": "cliff_forge_corner_r",
}

A16_W2_MAP = {
    "a16_w2_forge_pavilion": "forge_pavilion",
    "a16_w2_guild_hall": "guild_hall",
    "a16_w2_footbridge": "footbridge_east",
    "a16_w2_camp_tent": "camp_tent",
    "a16_w2_pine": "pine_tree_hero",
    "a16_w2_cliff_east": "cliff_side_east",
}


def pack_frames_tight(
    frames: list[dict], width: int = 1024, max_h: int = 1024
) -> tuple[Image.Image, dict, int]:
    """Shelf-pack frames tightly and crop atlas height to a multiple of 16."""
    canvas = Image.new("RGBA", (width, max_h), (0, 0, 0, 0))
    tiles: dict[str, list[list[int] | None]] = {}
    x, y, line = 1, 1, 0
    for item in sorted(frames, key=lambda f: f["h"], reverse=True):
        w, h = item["w"], item["h"]
        if x + w >= width:
            x = 1
            y += line + 2
            line = 0
        if y + h >= max_h:
            raise RuntimeError(f"Atlas overflow while packing {item['key']} ({w}x{h} at y={y})")
        crop = item["image"].crop((item["x"], item["y"], item["x"] + w, item["y"] + h))
        canvas.paste(crop, (x, y))
        bucket = tiles.setdefault(item["key"], [])
        while len(bucket) <= item["index"]:
            bucket.append(None)
        bucket[item["index"]] = [x, y, w, h]
        line = max(line, h)
        x += w + 2
    used_h = y + line + 1
    tight_h = min(max_h, max(16, ((used_h + 15) // 16) * 16))
    return canvas.crop((0, 0, width, tight_h)), tiles, tight_h


def pack_frames_split(
    frames: list[dict], base_name: str, width: int = 1024, max_h: int = 1024
) -> list[tuple[str, Image.Image, dict, int]]:
    """Pack frames into 1 tight atlas, splitting into _a/_b only if overflow occurs."""
    try:
        img, tiles, th = pack_frames_tight(frames, width=width, max_h=max_h)
        return [(base_name, img, tiles, th)]
    except RuntimeError:
        ordered = sorted(frames, key=lambda f: f["h"], reverse=True)
        group_a: list[dict] = []
        group_b: list[dict] = []
        # First-fit into A up to max_h, rest into B
        x, y, line = 1, 1, 0
        for item in ordered:
            w, h = item["w"], item["h"]
            nx, ny, nline = x, y, line
            if nx + w >= width:
                nx = 1
                ny += nline + 2
                nline = 0
            if ny + h < max_h:
                group_a.append(item)
                x = nx + w + 2
                y = ny
                line = max(nline, h)
            else:
                group_b.append(item)
        img_a, tiles_a, th_a = pack_frames_tight(group_a, width=width, max_h=max_h)
        img_b, tiles_b, th_b = pack_frames_tight(group_b, width=width, max_h=max_h)
        return [(f"{base_name}_a", img_a, tiles_a, th_a), (f"{base_name}_b", img_b, tiles_b, th_b)]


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


def quantize_preserve_alpha(img: Image.Image, colors: int = 32) -> Image.Image:
    """Adaptive palette quantization preserving exact alpha transparency."""
    rgba = img.convert("RGBA")
    rgb = rgba.convert("RGB")
    alpha = rgba.getchannel("A")
    q_rgb = rgb.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    q_rgba = q_rgb.convert("RGBA")
    q_rgba.putalpha(alpha)
    return q_rgba


def make_crooked_pine(src: Image.Image) -> Image.Image:
    """Create a 3rd distinct pine silhouette by subtly shearing & trimming pine_tree_hero."""
    rgba = src.convert("RGBA").resize((96, 136), Image.Resampling.NEAREST)
    arr = np.asarray(rgba, dtype=np.uint8)
    out = np.zeros_like(arr)
    h, w = arr.shape[:2]
    for y in range(h):
        # Gentle organic trunk lean to the left near the crown
        t = 1.0 - (y / max(1, h - 1))
        shift = int(round(math.sin(t * math.pi * 0.85) * -7.0))
        if 0 <= shift < w:
            out[y, shift:] = arr[y, : w - shift]
        elif -w < shift < 0:
            out[y, : w + shift] = arr[y, -shift:]
    # Trim excess side transparency cleanly
    img = Image.fromarray(out, mode="RGBA")
    bbox = img.getbbox()
    return img.crop(bbox) if bbox else img


def build_v9_env_frames() -> list[dict]:
    """Load V9.3 real-pixel VFX strips (derived from Nano Banana art) + minimal legacy utility glow masks."""
    rng = random.Random(9202026)
    frames: list[dict] = []
    v93_h = ART_DIR / "v93" / "harmonized"

    def add(key: str, im: Image.Image, index: int = 0) -> None:
        frames.append({"key": key, "index": index, "image": im, "x": 0, "y": 0, "w": im.width, "h": im.height})

    # Real-pixel animation strips derived from V9.3 Nano Banana assets
    for fidx in range(4):
        with Image.open(v93_h / f"v93_water_flow_f{fidx}.png") as im:
            add("v93_water_flow", im.convert("RGBA"), fidx)
        with Image.open(v93_h / f"v93_splash_f{fidx}.png") as im:
            add("v93_splash", im.convert("RGBA"), fidx)
        with Image.open(v93_h / f"v93_reeds_sway_f{fidx}.png") as im:
            add("v93_reeds_sway", im.convert("RGBA"), fidx)

    # Utility soft smoke/leaf/bird specks (minimal VFX accents)
    for fidx in range(3):
        im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        r = 3 + fidx * 2
        a = max(40, 145 - fidx * 42)
        d.ellipse([8 - r, 8 - r, 8 + r, 8 + r], fill=(154, 168, 194, a))
        d.ellipse([7 - r + 2, 7 - r + 1, 8 + r - 2, 8 + r - 2], fill=(198, 210, 230, min(255, a + 24)))
        add("v92_smoke_puff", im, fidx)

    lf = Image.new("RGBA", (8, 8), (0, 0, 0, 0))
    dlf = ImageDraw.Draw(lf)
    dlf.rectangle([2, 2, 5, 4], fill=(218, 146, 48, 245))
    dlf.point((3, 1), fill=(242, 194, 86, 255))
    dlf.point((5, 5), fill=(168, 82, 34, 240))
    add("v92_leaf_fall", lf)

    for fidx in range(2):
        bd = Image.new("RGBA", (14, 8), (0, 0, 0, 0))
        dbd = ImageDraw.Draw(bd)
        c = (38, 48, 76, 215)
        if fidx == 0:
            dbd.line([(1, 2), (5, 4), (7, 5), (9, 4), (12, 2)], fill=c, width=1)
        else:
            dbd.line([(1, 5), (5, 3), (7, 3), (9, 3), (12, 5)], fill=c, width=1)
        add("v92_bird", bd, fidx)

    # 6. Atmospheric indigo-blue dusk valley mist strip (96x48)
    add(
        "v91_valley_mist",
        _make_radial_glow(
            96,
            48,
            [
                (0.0, (56, 72, 118, 0)),
                (0.40, (66, 84, 134, 42)),
                (0.75, (82, 102, 152, 74)),
                (1.0, (98, 120, 168, 92)),
            ],
            bands=6,
        ),
    )

    # 7. Grounding AO shadow strips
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

    # 4. Directional pixel-dithered contact shadow ellipse (64x32)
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

    # 5. Architectural bevelled stone coping curb (16x64 & 64x16)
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
                        n = (x * 7 + y * 13) % 5
                        if n == 0 and 4 <= x <= 10 and (y % 29) < 3:
                            px[x, y] = (82, 122, 74, 255)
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
                        n = (x * 11 + y * 7) % 5
                        if n == 0 and 4 <= y <= 10 and (x % 29) < 3:
                            px[x, y] = (82, 122, 74, 255)
                        elif n == 1:
                            px[x, y] = (92, 102, 126, 255)
                        elif n == 2:
                            px[x, y] = (68, 78, 98, 255)
        return img

    add("v85_stone_curb_v", make_stone_curb(16, 64, True))
    add("v85_stone_curb_h", make_stone_curb(64, 16, False))

    # 6. Soft light masks & firefly speck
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
    add(
        "v86_warm_bounce",
        _make_radial_glow(
            64,
            64,
            [
                (0.0, (255, 176, 78, 0)),
                (0.35, (255, 186, 88, 24)),
                (0.70, (255, 198, 108, 52)),
                (1.0, (255, 216, 138, 78)),
            ],
            bands=6,
        ),
    )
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

    # 7. Autumn fallen leaves (64x48) & delicate brook rapids foam (64x16)
    lc = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    dl = ImageDraw.Draw(lc)
    leaf_palette = [
        (142, 68, 34, 235),
        (200, 104, 36, 245),
        (226, 155, 52, 245),
        (240, 184, 78, 240),
    ]
    for _ in range(68):
        ang = rng.uniform(0, math.pi * 2)
        rad = math.sqrt(rng.random())
        lx = int(32 + math.cos(ang) * rad * 26)
        ly = int(24 + math.sin(ang) * rad * 18)
        dl.rectangle([lx, ly, lx + rng.randint(1, 2), ly + rng.randint(0, 1)], fill=rng.choice(leaf_palette))
    add("v84_leaf_carpet", lc)

    wl = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
    px = wl.load()
    for x in range(64):
        crest = int(3 + math.sin(x * 0.25) * 1.4 + math.cos(x * 0.12) * 0.8)
        for y in range(max(0, crest), min(16, crest + 4)):
            d = y - crest
            if d == 0:
                px[x, y] = (176, 218, 230, 190)
            elif d == 1:
                px[x, y] = (88, 156, 180, 140)
            elif (x + y) % 2 == 0:
                px[x, y] = (54, 114, 138, 82)
    add("v85_waterline", wl)

    # 8. Hanging lantern (16x32) & hero foot ring (48x48)
    lan = Image.new("RGBA", (16, 32), (0, 0, 0, 0))
    dln = ImageDraw.Draw(lan)
    dln.line([(8, 0), (8, 10)], fill=(27, 32, 48, 255), width=1)
    dln.rectangle([5, 10, 11, 12], fill=(42, 46, 62, 255))
    dln.rectangle([4, 12, 12, 22], fill=(27, 32, 48, 255))
    dln.rectangle([5, 13, 11, 21], fill=(255, 196, 86, 255))
    dln.rectangle([6, 14, 10, 20], fill=(255, 238, 168, 255))
    dln.rectangle([5, 22, 11, 24], fill=(27, 32, 48, 255))
    dln.point((8, 25), fill=(27, 32, 48, 255))
    add("v86_hanging_lantern", lan)

    hr = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    dh = ImageDraw.Draw(hr)
    dh.ellipse([3, 3, 44, 44], outline=(255, 255, 255, 190), width=2)
    dh.ellipse([6, 6, 41, 41], outline=(255, 255, 255, 90), width=1)
    add("v86_hero_ring", hr)

    return frames


def build_video_loop_frames(loop_name: str, key: str, max_height: int, sample_indices: tuple[int, ...]) -> list[dict]:
    out: list[dict] = []
    sub = ART_DIR / "video_loops" / loop_name
    if not sub.is_dir():
        return out
    files = sorted(sub.glob("frame_*.png"))
    for out_idx, src_idx in enumerate(sample_indices):
        if src_idx >= len(files):
            continue
        with Image.open(files[src_idx]) as lf:
            im = lf.convert("RGBA")
        if im.height > max_height:
            new_w = max(1, round(im.width * (max_height / im.height)))
            im = im.resize((new_w, max_height), Image.Resampling.NEAREST)
        out.append({"key": key, "index": out_idx, "image": im, "x": 0, "y": 0, "w": im.width, "h": im.height})
    return out


def build_structure_frames() -> list[dict]:
    """Consolidate A-016 structures, wave 2 buildings, harmonized NPCs & V8.7/V8.8 kits."""
    frames: list[dict] = []
    v86_dir = ART_DIR / "v86"
    v87_dir = ART_DIR / "v87"
    v88_dir = ART_DIR / "v88"

    def add(key: str, im: Image.Image, index: int = 0) -> None:
        frames.append({"key": key, "index": index, "image": im, "x": 0, "y": 0, "w": im.width, "h": im.height})

    for key, fname in A16_MAP.items():
        with Image.open(ART_DIR / f"{fname}.png") as im:
            add(key, im.convert("RGBA"))

    for key, fname in A16_W2_MAP.items():
        with Image.open(ART_W2_DIR / f"{fname}.png") as im:
            img = im.convert("RGBA")
        if key in ("a16_w2_forge_pavilion", "a16_w2_guild_hall", "a16_w2_footbridge", "a16_w2_camp_tent"):
            img = harmonize_rgba(img, mode="structure", strength=0.22)
        elif key in ("a16_w2_pine", "a16_w2_cliff_east"):
            img = harmonize_rgba(img, mode="prop", strength=0.18)
        add(key, img)
        if key == "a16_w2_pine":
            add("v92_pine_crooked", harmonize_rgba(make_crooked_pine(img), mode="prop", strength=0.12))

    def load_seq(prefix: str, count: int, strength: float = 0.16) -> None:
        for i in range(count):
            with Image.open(v86_dir / f"{prefix}_{i}.png") as im:
                add(prefix, harmonize_rgba(im.convert("RGBA"), mode="character", strength=strength), i)

    load_seq("v86_traveler", 4, 0.16)
    load_seq("v86_blacksmith", 4, 0.16)
    load_seq("v86_gate_guard", 2, 0.16)
    for single in ("v86_ruin_arch_l", "v86_ruin_arch_r"):
        with Image.open(v86_dir / f"{single}.png") as im:
            add(single, harmonize_rgba(im.convert("RGBA"), mode="structure", strength=0.22))

    v87_map = {
        "v86_distant_cottage": "ef_bldg_cottage_distant_v01.png",
        "v86_coal_cart": "ef_prop_coal_cart_v01.png",
        "v86_firewood": "ef_prop_firewood_stack_v01.png",
        "v86_cracked_sun_inlay": "ef_floor_cracked_sun_inlay_v01_dim.png",
        "v86_cracked_sun_lit": "ef_floor_cracked_sun_inlay_v01_lit.png",
        "v86_stair_glyph_dim": "ef_floor_stair_glyph_v01_dim.png",
        "v86_stair_glyph_lit": "ef_floor_stair_glyph_v01_lit.png",
        "v86_valley_vista": "ef_bg_valley_vista_v01.png",
    }
    for key, fname in v87_map.items():
        with Image.open(v87_dir / fname) as im:
            add(key, im.convert("RGBA"))

    if v88_dir.is_dir():
        v88_singles = {
            "v86_outfitter_shop": "ef_bldg_outfitter_shop_v01.png",
            "v86_target_dummy": "ef_prop_target_dummy_v01.png",
            "v86_backstop": "ef_prop_backstop_v01.png",
            "v86_fence": "ef_prop_fence_v01.png",
        }
        for key, fname in v88_singles.items():
            fp = v88_dir / fname
            if fp.is_file():
                with Image.open(fp) as im:
                    add(key, im.convert("RGBA"))
        for i in range(4):
            fp = v88_dir / f"ef_npc_trainee_v01_f{i:02d}.png"
            if fp.is_file():
                with Image.open(fp) as im:
                    add("v86_trainee", im.convert("RGBA"), i)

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
            crop_s = sprites_img.crop((rx, ry, rx + rw, ry + rh))
            # Harmonize & quantize reused sprites cleanly into Twilight LUT (zero PIL.ImageDraw!)
            if key in ("pine", "distant_ruin", "cliff", "fallen_arch", "broken_column", "sun_pillar", "camp_bench", "guide_sign", "banner_torn", "mode_board", "codex"):
                crop_s = harmonize_rgba(crop_s, mode="prop", strength=0.22)
            crop_s = quantize_preserve_alpha(crop_s, colors=28)
            world_frames.append(
                {"key": key, "index": idx, "image": crop_s, "x": 0, "y": 0, "w": rw, "h": rh}
            )

    for key in ("front", "back", "front_hat", "back_hat"):
        with Image.open(HERO_DIR / f"marksman_{key}.png") as im:
            h_img = im.convert("RGBA")
        world_frames.append(
            {"key": key, "index": 0, "image": h_img, "x": 0, "y": 0, "w": h_img.width, "h": h_img.height}
        )

    packed_atlases: list[tuple[str, Image.Image, dict, int]] = []

    world_atlas, world_tiles, world_h = pack_frames_tight(world_frames, width=1024, max_h=768)
    packed_atlases.append(("world", world_atlas, world_tiles, world_h))

    struct_frames = build_structure_frames()
    for item in struct_frames:
        item["image"] = quantize_preserve_alpha(item["image"], colors=32)
    packed_atlases.extend(pack_frames_split(struct_frames, "v9_structures", width=1024, max_h=1024))

    env_frames = build_v9_env_frames()
    env_atlas, env_tiles, env_h = pack_frames_tight(env_frames, width=512, max_h=512)
    packed_atlases.append(("a16_v83", env_atlas, env_tiles, env_h))

    # V9.3 Real-Pixel Nano Banana Environment Kit (A-J + real bridge layers + 6f animated waterfall!)
    v93_h = ART_DIR / "v93" / "harmonized"
    v93_kit_frames: list[dict] = []
    for k in (
        "v93_waterfall_cliff",
        "v93_mossy_rocks",
        "v93_river_reeds",
        "v93_pine_cluster",
        "v93_cottage_garden",
        "v93_terrain_ledge",
        "v93_bridge_deck",
        "v93_bridge_rail_back",
        "v93_bridge_rail_front",
    ):
        with Image.open(v93_h / f"{k}.png") as im_k:
            img_k = im_k.convert("RGBA")
        v93_kit_frames.append({"key": k, "index": 0, "image": img_k, "x": 0, "y": 0, "w": img_k.width, "h": img_k.height})
    for fidx in range(4):
        with Image.open(v93_h / f"v93_waterfall_anim_f{fidx}.png") as im_wf:
            img_wf = im_wf.convert("RGBA")
        v93_kit_frames.append({"key": "v93_waterfall_anim", "index": fidx, "image": img_wf, "x": 0, "y": 0, "w": img_wf.width, "h": img_wf.height})
    kit_atlas, kit_tiles, kit_h = pack_frames_tight(v93_kit_frames, width=1024, max_h=768)
    packed_atlases.append(("v93_kit", kit_atlas, kit_tiles, kit_h))

    # Compact amber tree (4f) + sun gate (4f) loops (waterfall now uses sharper v93_waterfall_anim!)
    at_loop = build_video_loop_frames("amber_tree", "v85_loop_amber_tree", max_height=148, sample_indices=(0, 2, 4, 6))
    sg_loop = build_video_loop_frames("sun_gate", "v85_loop_sun_gate", max_height=164, sample_indices=(0, 2, 4, 6))
    for item in at_loop + sg_loop:
        item["image"] = quantize_preserve_alpha(item["image"], colors=28)
    loops_atlas, loops_tiles, loops_h = pack_frames_tight(at_loop + sg_loop, width=1024, max_h=512)
    packed_atlases.append(("a16_loops_env", loops_atlas, loops_tiles, loops_h))

    # V9.3 real-pixel backdrop + overlays + macro meadow tile
    with Image.open(v93_h / "v93_valley_backdrop.png") as im_bg:
        bg_ov = im_bg.convert("RGBA")
    with Image.open(v93_h / "v93_plaza_overlay.png") as im_p:
        plaza_ov = im_p.convert("RGBA")
    with Image.open(v93_h / "v93_river_sheet.png") as im_r:
        river_ov = im_r.convert("RGBA")
    with Image.open(v93_h / "v93_river_south_sheet.png") as im_rs:
        river_south_ov = im_rs.convert("RGBA")
    with Image.open(v93_h / "v93_east_yard_overlay.png") as im_y:
        yard_ov = im_y.convert("RGBA")
    with Image.open(v93_h / "v93_west_trails_overlay.png") as im_w:
        west_ov = im_w.convert("RGBA")
    with Image.open(v93_h / "v93_south_road_overlay.png") as im_sr:
        south_road_ov = im_sr.convert("RGBA")
    with Image.open(v93_h / "meadow_tile_v93.png") as mt_im:
        meadow_tile_img = mt_im.convert("RGBA")

    packed_atlases.append(("v93_valley_backdrop", bg_ov, {"v93_valley_backdrop": [[0, 0, bg_ov.width, bg_ov.height]]}, bg_ov.height))
    packed_atlases.append(("v92_plaza_overlay", plaza_ov, {"v92_plaza_overlay": [[0, 0, plaza_ov.width, plaza_ov.height]]}, plaza_ov.height))
    packed_atlases.append(("v92_river_sheet", river_ov, {"v92_river_sheet": [[0, 0, river_ov.width, river_ov.height]]}, river_ov.height))
    packed_atlases.append(("v93_river_south_sheet", river_south_ov, {"v93_river_south_sheet": [[0, 0, river_south_ov.width, river_south_ov.height]]}, river_south_ov.height))
    packed_atlases.append(("v92_east_yard_overlay", yard_ov, {"v92_east_yard_overlay": [[0, 0, yard_ov.width, yard_ov.height]]}, yard_ov.height))
    packed_atlases.append(("v93_west_trails_overlay", west_ov, {"v93_west_trails_overlay": [[0, 0, west_ov.width, west_ov.height]]}, west_ov.height))
    packed_atlases.append(("v93_south_road_overlay", south_road_ov, {"v93_south_road_overlay": [[0, 0, south_road_ov.width, south_road_ov.height]]}, south_road_ov.height))
    packed_atlases.append(("meadow_tile", meadow_tile_img, {"meadow_tile": [[0, 0, meadow_tile_img.width, meadow_tile_img.height]]}, meadow_tile_img.height))

    decoder = DECODER_SRC.read_text(encoding="utf-8").split('DECODER = """')[1].split('"""')[0]
    luau_parts = [decoder, ""]
    all_tiles: dict[str, list] = {}
    atlas_map: dict[str, str] = {}
    report_atlases = []
    total_decoded_bytes = 0
    total_rle_bytes = 0

    for name, img, tdict, tight_h in packed_atlases:
        rle = encode_rle(img)
        dec_bytes = img.width * img.height * 4
        rle_bytes = len(rle)
        total_decoded_bytes += dec_bytes
        total_rle_bytes += rle_bytes
        luau_parts.append(f'add("{name}",{img.width},{img.height},"{rle}")')
        for k, v in tdict.items():
            all_tiles[k] = v
            atlas_map[k] = name
        report_atlases.append({
            "name": name,
            "width": img.width,
            "height": img.height,
            "keys": len(tdict),
            "rle_mib": round(rle_bytes / 1_048_576, 3),
            "decoded_rgba_mib": round(dec_bytes / 1_048_576, 3),
        })

    luau_parts.append("return images\n")
    # Zero-byte sub-rect roof-only occlusion splits (reuse exact packed atlas pixels!)
    for split_key in ("v86_outfitter_shop", "v86_distant_cottage", "a16_w2_guild_hall"):
        if split_key in all_tiles and split_key in atlas_map:
            rx, ry, rw, rh = all_tiles[split_key][0]
            roof_h = int(round(rh * 0.52))
            base_h = rh - roof_h
            all_tiles[f"{split_key}_roof"] = [[rx, ry, rw, roof_h]]
            all_tiles[f"{split_key}_base"] = [[rx, ry + roof_h, rw, base_h]]
            atlas_map[f"{split_key}_roof"] = atlas_map[split_key]
            atlas_map[f"{split_key}_base"] = atlas_map[split_key]

    # Zero-byte sub-rect canopy-only occlusion/sway splits for tall trees (top 72% canopy, bottom 28% static trunk!)
    for tree_key in ("v93_pine_cluster", "a16_w2_pine", "v92_pine_crooked", "pine"):
        if tree_key in all_tiles and tree_key in atlas_map:
            rx, ry, rw, rh = all_tiles[tree_key][0]
            canopy_h = int(round(rh * 0.72))
            trunk_h = rh - canopy_h
            all_tiles[f"{tree_key}_canopy"] = [[rx, ry, rw, canopy_h]]
            all_tiles[f"{tree_key}_trunk"] = [[rx, ry + canopy_h, rw, trunk_h]]
            atlas_map[f"{tree_key}_canopy"] = atlas_map[tree_key]
            atlas_map[f"{tree_key}_trunk"] = atlas_map[tree_key]

    textures_luau = "\n".join(luau_parts)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    (OUT_DIR / "Textures.luau").write_text(textures_luau, encoding="utf-8")

    # Pack atlas routing table inside tiles.json as __atlas so World.client routes cleanly
    payload = dict(all_tiles)
    payload["__atlas"] = atlas_map
    (OUT_DIR / "tiles.json").write_text(json.dumps(payload, separators=(",", ":")), encoding="utf-8")

    project = json.loads((HERE / "reach8.project.json").read_text(encoding="utf-8"))
    project["name"] = "EmberfallV9Gate1"
    project["tree"]["StarterPlayer"]["StarterPlayerScripts"]["World"]["Rects"]["$properties"]["Value"] = json.dumps(
        payload, separators=(",", ":")
    )
    (HERE / "generated.project.json").write_text(json.dumps(project, indent=2), encoding="utf-8")

    total_textures_mib = len(textures_luau) / 1_048_576
    total_decoded_mib = total_decoded_bytes / 1_048_576
    report = {
        "version": "V9-Gate1",
        "atlases": report_atlases,
        "total_rle_mib": round(total_rle_bytes / 1_048_576, 3),
        "total_textures_luau_mib": round(total_textures_mib, 3),
        "total_decoded_rgba_mib": round(total_decoded_mib, 3),
        "budget_encoded_mib": MAX_ENCODED_MIB,
        "budget_decoded_rgba_mib": MAX_DECODED_RGBA_MIB,
        "v88_baseline_encoded_mib": 14.14,
        "v88_baseline_decoded_rgba_mib": 29.69,
    }
    (OUT_DIR / "budget_report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")

    print("Emberfall V9 Gate 1 Atlas Report:")
    for a in report_atlases:
        print(
            f"  {a['name']:16s} {a['width']:4d}x{a['height']:<4d} "
            f"keys={a['keys']:2d}  RLE={a['rle_mib']:.3f} MiB  RGBA={a['decoded_rgba_mib']:.3f} MiB"
        )
    print(
        f"TOTAL Textures.luau={total_textures_mib:.3f} MiB (limit {MAX_ENCODED_MIB:.1f} MiB) "
        f"| Decoded RGBA={total_decoded_mib:.3f} MiB (limit {MAX_DECODED_RGBA_MIB:.1f} MiB)"
    )
    assert total_textures_mib <= MAX_ENCODED_MIB, f"Encoded budget exceeded: {total_textures_mib:.3f} > {MAX_ENCODED_MIB}"
    assert total_decoded_mib <= MAX_DECODED_RGBA_MIB, f"Decoded RGBA budget exceeded: {total_decoded_mib:.3f} > {MAX_DECODED_RGBA_MIB}"


if __name__ == "__main__":
    main()
