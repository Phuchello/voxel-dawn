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
    """Generate 12 deterministic pixel-dithered atmospheric & botanical sprites for V8.3."""
    rng = random.Random(8302026)
    frames: list[dict] = []

    def add(key: str, im: Image.Image) -> None:
        frames.append({"key": key, "index": 0, "image": im, "x": 0, "y": 0, "w": im.width, "h": im.height})

    # 1. Warm amber-gold radial light pool (128x128)
    add(
        "v83_light_warm",
        _make_radial_glow(
            128,
            128,
            [
                (0.0, (195, 86, 20, 0)),
                (0.18, (220, 108, 30, 58)),
                (0.48, (255, 168, 62, 128)),
                (0.78, (255, 214, 118, 178)),
                (1.0, (255, 240, 182, 220)),
            ],
            bands=9,
        ),
    )

    # 2. Turquoise-cyan waterfall plunge pool glow (96x96)
    add(
        "v83_light_cyan",
        _make_radial_glow(
            96,
            96,
            [
                (0.0, (18, 110, 148, 0)),
                (0.25, (38, 168, 198, 68)),
                (0.60, (86, 226, 238, 145)),
                (1.0, (198, 252, 255, 210)),
            ],
            bands=8,
        ),
    )

    # 3. Radiant dawn gold aura for Sun Gate & Ready Circle (128x128)
    add(
        "v83_light_dawn",
        _make_radial_glow(
            128,
            128,
            [
                (0.0, (180, 120, 48, 0)),
                (0.22, (238, 168, 72, 65)),
                (0.55, (255, 214, 118, 142)),
                (0.85, (255, 242, 186, 196)),
                (1.0, (255, 252, 228, 235)),
            ],
            bands=9,
        ),
    )

    # 4. Angled volumetric dawn god-rays streaming from Sun Gate arch (96x144)
    gr = Image.new("RGBA", (96, 144), (0, 0, 0, 0))
    px = gr.load()
    beams = [(42.0, 11.0, 1.0), (54.0, 14.0, 0.85), (66.0, 8.0, 0.65)]
    for y in range(144):
        yf = y / 143.0
        fade_y = max(0.0, (1.0 - yf) ** 1.15) * (0.45 + 0.55 * min(1.0, yf * 5.0))
        for x in range(96):
            best = 0.0
            for bx, bw, weight in beams:
                cx = bx - yf * 20.0
                hw = bw * (0.55 + yf * 0.95)
                dist = abs(x - cx) / hw
                if dist < 1.0:
                    val = (1.0 - dist * dist) * fade_y * weight
                    if val > best:
                        best = val
            if best > 0.04:
                bf = best * 6.0
                bq = min(1.0, (int(bf) + (1 if (bf - int(bf)) > _bayer(x, y) else 0)) / 6.0)
                if bq > 0:
                    a = int(bq * 145)
                    r = 255
                    g = int(206 + 44 * bq)
                    bl = int(102 + 115 * bq)
                    px[x, y] = (r, g, bl, a)
    add("v83_godray", gr)

    # 5. Ambient occlusion elevation drop-shadow strip (64x32, dark twilight indigo top->bottom fade)
    ao = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
    px = ao.load()
    for y in range(32):
        yf = 1.0 - (y / 31.0)
        val = (yf ** 1.4) * 0.9
        qf = val * 7.0
        for x in range(64):
            q = min(1.0, (int(qf) + (1 if (qf - int(qf)) > _bayer(x, y) else 0)) / 7.0)
            if q > 0:
                px[x, y] = (8, 14, 30, int(q * 195))
    add("v83_ao_strip", ao)

    # 6. Horizontal pixel-rippled lantern water reflection (96x48)
    wr = Image.new("RGBA", (96, 48), (0, 0, 0, 0))
    px = wr.load()
    for y in range(48):
        yf = y / 47.0
        falloff = (1.0 - yf * 0.88) ** 1.2
        if (y % 4) in (2, 3) and rng.random() < 0.72:
            continue
        shift = math.sin(y * 0.65) * 6.0
        half_w = (28.0 + math.sin(y * 0.9) * 8.0) * (1.0 - yf * 0.45)
        for x in range(96):
            dx = abs(x - (48.0 + shift)) / max(1.0, half_w)
            if dx < 1.0:
                intensity = (1.0 - dx * dx) * falloff
                if intensity > _bayer(x, y) * 0.35 + 0.08:
                    r = 255
                    g = int(170 + 68 * intensity)
                    bl = int(72 + 88 * intensity)
                    px[x, y] = (r, g, bl, int(70 + 135 * intensity))
    add("v83_water_reflect", wr)

    # 7. Twilight violet-indigo valley mist band (160x48)
    mb = Image.new("RGBA", (160, 48), (0, 0, 0, 0))
    px = mb.load()
    for y in range(48):
        yn = abs((y - 23.5) / 24.0)
        for x in range(160):
            xn = abs((x - 79.5) / 80.0)
            wave = 0.75 + 0.25 * math.sin(x * 0.09 + 0.5) * math.cos(x * 0.04)
            v = max(0.0, (1.0 - yn * yn) * (1.0 - xn * xn) * wave)
            vf = v * 5.0
            vq = min(1.0, (int(vf) + (1 if (vf - int(vf)) > _bayer(x, y) else 0)) / 5.0)
            if vq > 0:
                r = int(58 + 38 * vq)
                g = int(68 + 46 * vq)
                bl = int(124 + 54 * vq)
                px[x, y] = (r, g, bl, int(vq * 130))
    add("v83_mist_band", mb)

    # 8. Autumn amber / burnt-orange / crimson fallen leaf carpet (64x48)
    lc = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    dl = ImageDraw.Draw(lc)
    leaf_palette = [
        (178, 68, 28, 240),
        (216, 108, 32, 245),
        (244, 162, 52, 250),
        (255, 206, 92, 245),
        (142, 46, 26, 225),
    ]
    for _ in range(95):
        ang = rng.uniform(0, math.pi * 2)
        rad = math.sqrt(rng.random())
        lx = int(32 + math.cos(ang) * rad * 27)
        ly = int(24 + math.sin(ang) * rad * 18)
        col = rng.choice(leaf_palette)
        lw = rng.randint(2, 4)
        lh = rng.randint(1, 2)
        dl.rectangle([lx, ly, lx + lw - 1, ly + lh - 1], fill=col)
    add("v83_leaf_carpet", lc)

    # 9. Lush moss tuft with marigold-gold blossoms (48x32)
    fg = Image.new("RGBA", (48, 32), (0, 0, 0, 0))
    dg = ImageDraw.Draw(fg)
    greens = [(32, 74, 62, 240), (46, 102, 74, 245), (68, 134, 86, 240)]
    for _ in range(18):
        bx = rng.randint(6, 40)
        by = rng.randint(10, 26)
        dg.rectangle([bx - 2, by, bx + 2, by + 2], fill=rng.choice(greens))
        dg.point((bx, by - 1), fill=greens[2])
    for _ in range(12):
        fx = rng.randint(7, 39)
        fy = rng.randint(6, 24)
        petal = rng.choice([(255, 196, 54, 255), (255, 152, 42, 255), (255, 228, 118, 255)])
        dg.point((fx, fy), fill=(255, 248, 210, 255))
        for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            dg.point((fx + ox, fy + oy), fill=petal)
    add("v83_flowers_gold", fg)

    # 10. Lush emerald tuft with luminous cyan & lavender lantern-blooms (48x32)
    fc = Image.new("RGBA", (48, 32), (0, 0, 0, 0))
    dc = ImageDraw.Draw(fc)
    for _ in range(18):
        bx = rng.randint(6, 40)
        by = rng.randint(10, 26)
        dc.rectangle([bx - 2, by, bx + 2, by + 2], fill=rng.choice(greens))
        dc.point((bx, by - 1), fill=(72, 154, 118, 240))
    for _ in range(11):
        fx = rng.randint(7, 39)
        fy = rng.randint(6, 24)
        petal = rng.choice([(92, 232, 255, 255), (144, 192, 255, 255), (192, 148, 255, 255)])
        dc.point((fx, fy), fill=(235, 252, 255, 255))
        for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            dc.point((fx + ox, fy + oy), fill=petal)
    add("v83_flowers_cyan", fc)

    # 11. Turquoise-white shoreline foam ripple strip (64x16)
    sf = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
    px = sf.load()
    for x in range(64):
        crest = int(5 + math.sin(x * 0.28) * 1.8 + math.cos(x * 0.11) * 1.0)
        for y in range(max(0, crest - 1), min(16, crest + 6)):
            d = y - crest
            if d <= 0:
                px[x, y] = (204, 252, 255, 210)
            elif d <= 2:
                px[x, y] = (92, 218, 232, 165)
            elif (x + y) % 2 == 0:
                px[x, y] = (46, 156, 188, 95)
    add("v83_shore_foam", sf)

    # 12. Two-tier pixel firefly core + halo (16x16)
    add(
        "v83_firefly",
        _make_radial_glow(
            16,
            16,
            [
                (0.0, (255, 224, 96, 0)),
                (0.35, (255, 238, 128, 110)),
                (0.72, (255, 250, 192, 225)),
                (1.0, (255, 255, 240, 255)),
            ],
            bands=5,
        ),
    )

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
        + f'add("ground_w",{gw.width},{gw.height},"{encode_rle(gw)}")\n'
        + f'add("ground_e",{ge.width},{ge.height},"{encode_rle(ge)}")\n'
        + "return images\n"
    )
    (OUT_DIR / "Textures.luau").write_text(textures_luau, encoding="utf-8")

    all_tiles = {**world_tiles, **a16_tiles, **a16_w2_tiles, **a16_v83_tiles}
    (OUT_DIR / "tiles.json").write_text(json.dumps(all_tiles, separators=(",", ":")), encoding="utf-8")

    project = json.loads((HERE / "reach8.project.json").read_text(encoding="utf-8"))
    project["tree"]["StarterPlayer"]["StarterPlayerScripts"]["World"]["Rects"]["$properties"]["Value"] = json.dumps(
        all_tiles, separators=(",", ":")
    )
    (HERE / "generated.project.json").write_text(json.dumps(project, indent=2), encoding="utf-8")

    print(
        f"Emberfall V8.3 build OK | world={len(world_frames)}f maxY={world_h} "
        f"| a16={len(a16_frames)}f maxY={a16_h} "
        f"| a16_w2={len(a16_w2_frames)}f maxY={a16_w2_h} "
        f"| a16_v83={len(a16_v83_frames)}f maxY={a16_v83_h} "
        f"| ground_w={gw.width}x{gw.height} ground_e={ge.width}x{ge.height} "
        f"| Textures.luau={len(textures_luau) / 1_048_576:.2f} MB"
    )


if __name__ == "__main__":
    main()
