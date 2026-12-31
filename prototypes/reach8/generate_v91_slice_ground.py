"""Generate high-craft 16 px/stud V9.1 Vertical Slice ground & mountain brook texture.
Covers exact 64 x 38 studs: X in [-24, +40], Z in [-18, +20] -> 1024 x 608 px.
Blends real harmonized ground_meadow_tile.png & ground_cobble_tile.png (cleanly cropped
to avoid bottom-right tile seam artifact), adds organic SDF footpaths, gnarled Amber Tree
roots lifting flagstones, hearthstone warmth/soot, curved gathering terrace curb, wildflowers,
and a 5-layer natural winding mountain brook with mossy cobble banks, pebbles, shallow shelf,
deep twilight water, bridge shadow, golden lantern reflections, boulders & whitewater foam.

Usage: python prototypes/reach8/generate_v91_slice_ground.py [--preview path.png]
"""
from __future__ import annotations

import argparse
import math
from pathlib import Path
import random
from PIL import Image, ImageDraw
import numpy as np

# Exact world coverage (16 px/stud)
X_MIN, X_MAX = -24.0, 40.0
Z_MIN, Z_MAX = -18.0, 20.0
W_PX = int((X_MAX - X_MIN) * 16)  # 1024
H_PX = int((Z_MAX - Z_MIN) * 16)  # 608

HERE = Path(__file__).resolve().parent
ART_W2 = HERE / "art" / "wave2"
OUT_DIR = HERE / "art" / "v91"

# Palette constants anchored strictly to Emberfall Twilight LUT
GRASS_LIP_SHADOW = (19, 30, 38)
GRASS_EDGE_DARK = (32, 52, 48)
GRASS_EDGE_MID = (48, 76, 60)
GRASS_EDGE_HI = (70, 102, 74)

MOSS_DARK = (40, 68, 50)
MOSS_MID = (58, 94, 62)
MOSS_HI = (84, 122, 76)

DIRT_WET = (42, 37, 42)
DIRT_DARK = (58, 50, 48)
DIRT_MID = (82, 68, 60)
DIRT_WARM = (104, 86, 70)

STONE_DARK = (52, 56, 70)
STONE_MID = (78, 86, 102)
STONE_HI = (108, 118, 134)
STONE_WARM = (138, 122, 104)
STONE_WARM_HI = (168, 148, 120)

SHALLOW_OUTER = (42, 92, 108)
SHALLOW_INNER = (54, 112, 130)
DEEP_EDGE = (26, 64, 88)
DEEP_MID = (21, 49, 71)
DEEP_CORE = (16, 37, 56)

FOAM_MID = (138, 198, 214)
FOAM_HI = (206, 238, 248)

ROOT_DARK = (54, 36, 26)
ROOT_MID = (88, 58, 38)
ROOT_HI = (124, 84, 52)
LEAF_COLS = [(186, 96, 34), (218, 146, 48), (138, 66, 32), (232, 178, 74)]

# Smooth brook centerline & half-width waypoints: (z, x_center, full_width)
BROOK_PTS = [
    (-22.0, 33.4, 4.2),
    (-18.0, 33.2, 4.6),
    (-12.0, 31.3, 6.2),
    (-5.0, 29.2, 3.8),
    (0.2, 29.9, 5.8),
    (4.5, 30.8, 7.6),
    (9.2, 31.8, 6.0),
    (13.5, 32.0, 4.8),
    (20.0, 30.2, 5.6),
    (24.0, 30.6, 5.8),
]


def w2p(x: float, z: float) -> tuple[int, int]:
    return (int(round((x - X_MIN) * 16.0)), int(round((z - Z_MIN) * 16.0)))


def _catmull_rom_vec(pts: list[tuple[float, float, float]], z: float) -> tuple[float, float]:
    """Interpolate (x_center, full_width) smoothly along z via Catmull-Rom."""
    if z <= pts[0][0]:
        return pts[0][1], pts[0][2]
    if z >= pts[-1][0]:
        return pts[-1][1], pts[-1][2]
    idx = 0
    for i in range(len(pts) - 1):
        if pts[i][0] <= z <= pts[i + 1][0]:
            idx = i
            break
    p0 = pts[max(0, idx - 1)]
    p1 = pts[idx]
    p2 = pts[idx + 1]
    p3 = pts[min(len(pts) - 1, idx + 2)]
    t = (z - p1[0]) / max(1e-6, p2[0] - p1[0])
    t2 = t * t
    t3 = t2 * t

    def cr(v0: float, v1: float, v2: float, v3: float) -> float:
        return 0.5 * (
            (2.0 * v1)
            + (-v0 + v2) * t
            + (2.0 * v0 - 5.0 * v1 + 4.0 * v2 - v3) * t2
            + (-v0 + 3.0 * v1 - 3.0 * v2 + v3) * t3
        )

    xc = cr(p0[1], p1[1], p2[1], p3[1])
    fw = max(3.2, min(8.4, cr(p0[2], p1[2], p2[2], p3[2])))
    return xc, fw


def _hash2_np(ix: np.ndarray, iy: np.ndarray, seed: int) -> np.ndarray:
    n = (ix.astype(np.int64) * 374761393 + iy.astype(np.int64) * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFFFF).astype(np.float32) / float(0x1000000)


def vnoise_np(x: np.ndarray, y: np.ndarray, scale: float, seed: int) -> np.ndarray:
    sx = x / scale
    sy = y / scale
    ix = np.floor(sx)
    iy = np.floor(sy)
    fx = sx - ix
    fy = sy - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)
    a = _hash2_np(ix, iy, seed)
    b = _hash2_np(ix + 1, iy, seed)
    c = _hash2_np(ix, iy + 1, seed)
    d = _hash2_np(ix + 1, iy + 1, seed)
    return a + (b - a) * ux + (c - a) * uy + (a - b - c + d) * ux * uy


def fbm_np(x: np.ndarray, y: np.ndarray, seed: int) -> np.ndarray:
    return (
        vnoise_np(x, y, 7.0, seed) * 0.50
        + vnoise_np(x, y, 3.0, seed + 17) * 0.30
        + vnoise_np(x, y, 1.25, seed + 41) * 0.20
    )


def dist_seg_np(x: np.ndarray, y: np.ndarray, ax: float, ay: float, bx: float, by: float) -> tuple[np.ndarray, np.ndarray]:
    abx, aby = bx - ax, by - ay
    denom = max(1e-6, abx * abx + aby * aby)
    t = np.clip(((x - ax) * abx + (y - ay) * aby) / denom, 0.0, 1.0)
    cx = ax + abx * t
    cy = ay + aby * t
    return np.hypot(x - cx, y - cy), t


def polyline_margin_np(x: np.ndarray, y: np.ndarray, pts: list[tuple[float, float, float]]) -> np.ndarray:
    best = np.full_like(x, -999.0, dtype=np.float32)
    for i in range(len(pts) - 1):
        ax, ay, aw = pts[i]
        bx, by, bw = pts[i + 1]
        d, t = dist_seg_np(x, y, ax, ay, bx, by)
        w = aw + (bw - aw) * t
        best = np.maximum(best, w - d)
    return best


def smax_np(a: np.ndarray, b: np.ndarray, k: float = 1.6) -> np.ndarray:
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.maximum(a, b) + h * h * k * 0.25


def make_clean_cobble_tile() -> np.ndarray:
    """Build a genuinely seamless Twilight-LUT cobblestone tile (zero tile grid seams!)."""
    with Image.open(ART_W2 / "ground_cobble_tile.png") as im:
        src = im.convert("RGB")
    # Crop clean 104x104 region (avoids bottom-right seam artifact) and make it toroidally seamless
    # using a 4-way diamond blend with a half-shifted copy (zero linear grid seams!).
    base = np.asarray(src.crop((0, 0, 104, 104)).resize((128, 128), Image.Resampling.NEAREST), dtype=np.float32)
    shifted = np.roll(np.roll(base, 64, axis=0), 64, axis=1)
    y = np.linspace(-1.0, 1.0, 128, dtype=np.float32)[:, None]
    x = np.linspace(-1.0, 1.0, 128, dtype=np.float32)[None, :]
    # Soft diamond weight = 1 in center, 0 at tile borders (seamless wrap!)
    d = np.clip(1.0 - np.maximum(np.abs(x), np.abs(y)), 0.0, 1.0)
    w = np.clip((d - 0.05) / 0.35, 0.0, 1.0)
    w = (w * w * (3.0 - 2.0 * w))[..., None]
    arr = shifted * (1.0 - w) + base * w
    # Harmonize gently into calm Emberfall Twilight value budget (V ~26-44%)
    luma = (0.299 * arr[..., 0] + 0.587 * arr[..., 1] + 0.114 * arr[..., 2])[..., None]
    arr = luma + (arr - luma) * 0.56
    arr[..., 0] = arr[..., 0] * 0.68 + 14.0
    arr[..., 1] = arr[..., 1] * 0.72 + 16.0
    arr[..., 2] = arr[..., 2] * 0.82 + 24.0
    return np.clip(arr, 0, 255).astype(np.uint8)


def make_meadow_array(wx: np.ndarray, wz: np.ndarray) -> np.ndarray:
    """Tile real ground_meadow_tile.png aligned cleanly to world space, softened with macro moss variation."""
    with Image.open(ART_W2 / "ground_meadow_tile.png") as im:
        tile = np.asarray(im.convert("RGB"), dtype=np.float32)
    # Exact 16 px/stud world-space phase so ValleyGround ScaleType=Tile aligns 1:1 at slice edge
    u = np.floor(wx * 16.0).astype(np.int64) % 128
    v = np.floor(wz * 16.0).astype(np.int64) % 128
    base = tile[v, u]
    # Blend a rotated/offset octave softly in the interior to erase repeating dark rock marks!
    u2 = np.floor((wx * 0.73 + wz * 0.27) * 16.0 + 47.0).astype(np.int64) % 128
    v2 = np.floor((-wx * 0.29 + wz * 0.71) * 16.0 + 83.0).astype(np.int64) % 128
    alt = tile[v2, u2]
    # Mask blend to interior only (outer 24px feather returns cleanly to pure tile)
    mix_n = fbm_np(wx, wz, 53)
    interior = (
        np.clip((wx - X_MIN - 1.5) / 3.0, 0.0, 1.0)
        * np.clip((X_MAX - wx - 1.5) / 3.0, 0.0, 1.0)
        * np.clip((wz - Z_MIN - 1.5) / 3.0, 0.0, 1.0)
        * np.clip((Z_MAX - wz - 1.5) / 3.0, 0.0, 1.0)
    )
    blended = base * (1.0 - 0.52 * interior[..., None]) + alt * (0.52 * interior[..., None])
    # Organic twilight lush meadow patches (soft emerald/sage variation)
    macro = fbm_np(wx, wz, 71)
    mod = 0.88 + macro * 0.26
    out = blended * mod[..., None]
    out[..., 0] *= 205.0 / 255.0
    out[..., 1] *= 214.0 / 255.0
    out[..., 2] *= 228.0 / 255.0
    # Subtle painterly darker moss hollows & sunlit grass tips
    hollow = (macro < 0.36) & (interior > 0.3)
    out[hollow] *= 0.86
    lush = (macro > 0.66) & (interior > 0.3)
    out[lush, 1] = np.clip(out[lush, 1] + 9.0, 0, 255)
    out[lush, 0] = np.clip(out[lush, 0] + 4.0, 0, 255)
    # Crisp micro grass blade flecks inside interior meadow
    gh = _hash2_np(np.floor(wx * 8.0), np.floor(wz * 8.0), 173)
    tuft = (gh > 0.945) & (mix_n > 0.44) & (interior > 0.4)
    out[tuft] = np.array((74, 108, 78), dtype=np.float32)
    return np.clip(out, 0, 255).astype(np.uint8)


def _draw_pixel_slab(
    draw: ImageDraw.ImageDraw,
    cx: int,
    cy: int,
    w: int,
    h: int,
    ang: float,
    fill: tuple[int, int, int],
    hi: tuple[int, int, int],
    moss: bool = False,
) -> None:
    ca, sa = math.cos(ang), math.sin(ang)
    hw, hh = w * 0.5, h * 0.5
    pts = [(-hw, -hh), (hw, -hh), (hw, hh), (-hw, hh)]
    poly = [(cx + ux * ca - uy * sa, cy + ux * sa + uy * ca) for ux, uy in pts]
    sh = [(px + 2, py + 2) for px, py in poly]
    draw.polygon(sh, fill=(22, 26, 36))
    draw.polygon(poly, fill=fill, outline=(36, 40, 54))
    draw.line([poly[0], poly[1]], fill=hi, width=1)
    if moss:
        mx = int((poly[0][0] + poly[3][0]) * 0.5)
        my = int((poly[0][1] + poly[3][1]) * 0.5)
        draw.ellipse([mx - 3, my - 2, mx + 3, my + 2], fill=MOSS_MID)
        draw.point((mx - 1, my - 1), fill=MOSS_HI)


def _draw_boulder(
    draw: ImageDraw.ImageDraw,
    rng: random.Random,
    wx: float,
    wz: float,
    rx: int,
    ry: int,
    in_water: bool = True,
) -> None:
    cx, cy = w2p(wx, wz)
    if in_water:
        # Whitewater crescent foam hugging upstream (north) side of boulder
        draw.arc([cx - rx - 4, cy - ry - 4, cx + rx + 4, cy + ry + 3], 190, 350, fill=FOAM_MID, width=2)
        draw.arc([cx - rx - 2, cy - ry - 3, cx + rx + 2, cy + ry + 1], 210, 330, fill=FOAM_HI, width=1)
        # Subtle water ripple shadow downstream
        draw.ellipse([cx - rx + 1, cy - ry + 3, cx + rx + 2, cy + ry + 4], fill=(16, 36, 54))
    else:
        draw.ellipse([cx - rx + 2, cy - ry + 2, cx + rx + 3, cy + ry + 3], fill=(20, 28, 34))
    draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=STONE_DARK, outline=(24, 30, 42))
    draw.ellipse([cx - rx + 2, cy - ry + 1, cx + rx - 2, cy + ry - 3], fill=STONE_MID)
    draw.ellipse([cx - rx + 4, cy - ry + 2, cx + rx - 5, cy - 1], fill=STONE_HI)
    # Moss cap on NW sunlit edge
    if rng.random() < 0.85:
        draw.ellipse([cx - rx + 2, cy - ry + 1, cx + 1, cy - ry + 5], fill=MOSS_MID)
        draw.point((cx - rx + 4, cy - ry + 2), fill=MOSS_HI)


def draw_hand_pixeled_details(img: Image.Image) -> None:
    rng = random.Random(9102026)
    dw = ImageDraw.Draw(img)

    # 1. Organic mossy flagstone gathering rim around the Hearth (irregular stone blocks, zero wire arc)
    curb_arc_pts = [
        (-13.6, -1.5), (-11.8, -0.5), (-9.6, -0.3), (-7.2, -0.7),
        (-5.2, -1.8), (-4.2, -3.8), (-4.5, -6.2),
    ]
    for i in range(len(curb_arc_pts) - 1):
        ax, az = curb_arc_pts[i]
        bx, bz = curb_arc_pts[i + 1]
        for s in range(2):
            t = (s + 0.5) / 2.0
            px, pz = ax + (bx - ax) * t + rng.uniform(-0.12, 0.12), az + (bz - az) * t + rng.uniform(-0.10, 0.10)
            ang = math.atan2(bz - az, bx - ax) + rng.uniform(-0.12, 0.12)
            cx, cy = w2p(px, pz)
            _draw_pixel_slab(
                dw, cx, cy, rng.randint(15, 22), rng.randint(8, 12), ang,
                STONE_WARM if rng.random() < 0.35 else STONE_MID,
                STONE_HI, moss=(rng.random() < 0.55)
            )

    # 2. Broken mossy threshold flagstones at foot of North Sun Gate stairs (-1.5, -10.5)
    for wx, wz, sw, sh, ang, moss in [
        (-5.8, -10.4, 24, 11, -0.05, True),
        (-3.6, -10.2, 26, 12, 0.03, True),
        (-1.4, -10.3, 24, 12, -0.02, False),
        (0.7, -10.2, 26, 11, 0.04, False),
        (2.8, -10.4, 24, 11, -0.05, True),
        (-4.4, -9.4, 18, 9, 0.08, True),
        (1.6, -9.4, 18, 9, -0.07, True),
    ]:
        cx, cy = w2p(wx, wz)
        _draw_pixel_slab(dw, cx, cy, sw, sh, ang, STONE_MID, STONE_HI, moss=moss)

    # 3. Amber Tree roots (-15.5, -8.5) lifting tilted sandstone slabs + lush curved roots & autumn leaves
    for wx, wz, sw, sh, ang, moss in [
        (-13.2, -6.7, 20, 12, 0.22, True),
        (-14.6, -6.1, 18, 11, -0.18, True),
        (-16.9, -6.3, 18, 11, 0.28, True),
        (-17.8, -7.8, 16, 10, -0.22, False),
        (-12.6, -8.2, 16, 10, 0.14, True),
    ]:
        cx, cy = w2p(wx, wz)
        _draw_pixel_slab(dw, cx, cy, sw, sh, ang, STONE_WARM, STONE_WARM_HI, moss=moss)

    for pts in [
        [(-15.5, -8.4), (-14.7, -7.8), (-13.9, -7.2), (-13.2, -6.6), (-12.5, -6.2)],
        [(-15.5, -8.4), (-15.1, -7.6), (-14.6, -6.8), (-14.3, -5.9), (-14.0, -5.4)],
        [(-15.5, -8.4), (-16.0, -7.6), (-16.6, -6.9), (-17.2, -6.2), (-17.7, -5.8)],
        [(-15.5, -8.4), (-16.3, -8.1), (-17.1, -7.8), (-18.0, -7.4), (-18.5, -7.0)],
        [(-15.5, -8.4), (-14.6, -8.6), (-13.7, -8.6), (-12.8, -8.3), (-12.0, -7.9)],
    ]:
        ppts = [w2p(a, b) for a, b in pts]
        for i in range(len(ppts) - 1):
            w = max(2, 7 - i * 2)
            dw.line(
                [(ppts[i][0] + 1, ppts[i][1] + 2), (ppts[i + 1][0] + 1, ppts[i + 1][1] + 2)],
                fill=(20, 24, 34),
                width=w + 2,
            )
            dw.line([ppts[i], ppts[i + 1]], fill=ROOT_DARK, width=w + 1)
            dw.line([ppts[i], ppts[i + 1]], fill=ROOT_MID, width=max(2, w - 1))
            if i < 2:
                dw.line(
                    [(ppts[i][0], ppts[i][1] - 1), (ppts[i + 1][0], ppts[i + 1][1] - 1)],
                    fill=ROOT_HI,
                    width=max(1, w // 3),
                )

    for _ in range(96):
        ang = rng.uniform(0, math.pi * 2)
        rad = math.sqrt(rng.random()) * 4.4
        ox = -15.2 + math.cos(ang) * rad * 1.15
        oz = -7.6 + math.sin(ang) * rad * 0.85
        lx, ly = w2p(ox, oz)
        if rng.random() < 0.28:
            dw.ellipse([lx - 2, ly - 1, lx + 2, ly + 1], fill=MOSS_MID)
            dw.point((lx, ly - 1), fill=MOSS_HI)
        else:
            dw.rectangle([lx, ly, lx + rng.randint(1, 2), ly + rng.randint(0, 1)], fill=rng.choice(LEAF_COLS))

    # 4. Loose stray mossy stepping stones along lane edges
    for wx, wz in [
        (4.8, 3.2), (8.2, 7.6), (11.6, 8.8), (18.6, 8.2), (22.4, 7.0),
        (22.6, 2.2), (38.2, 2.4), (38.6, 6.8), (10.2, -3.6), (14.6, -7.2),
        (-5.6, 10.6), (-0.8, 12.6), (-5.2, 16.2), (-1.0, 17.6),
    ]:
        cx, cy = w2p(wx, wz)
        _draw_pixel_slab(
            dw,
            cx,
            cy,
            rng.randint(10, 15),
            rng.randint(6, 10),
            rng.uniform(-0.3, 0.3),
            STONE_MID if rng.random() < 0.65 else STONE_DARK,
            STONE_HI,
            moss=(rng.random() < 0.55),
        )

    # 5. Embedded mossy riverbank cobbles along the winding East Brook shoreline!
    for i in range(0, 74):
        z = -17.5 + i * 0.50 + rng.uniform(-0.14, 0.14)
        xc, fw = _catmull_rom_vec(BROOK_PTS, z)
        hw = fw * 0.5
        for side in (-1, 1):
            # Leave bridge stone abutment openings clean
            if 2.2 < z < 6.8:
                continue
            rx_world = xc + side * (hw + rng.uniform(0.18, 0.68))
            cx, cy = w2p(rx_world, z)
            rad_x = rng.randint(3, 6)
            rad_y = rng.randint(2, 5)
            col = rng.choice([STONE_DARK, STONE_MID, (64, 72, 82)])
            dw.ellipse([cx - rad_x, cy - rad_y, cx + rad_x, cy + rad_y], fill=col, outline=(28, 34, 44))
            dw.point((cx - 1, cy - 1), fill=STONE_HI)
            if rng.random() < 0.45:
                dw.ellipse([cx - rad_x + 1, cy - rad_y, cx, cy - rad_y + 2], fill=MOSS_MID)

    # 6. Hand-pixeled mossy stone bridge abutment foundations anchored into BOTH banks
    for ax in (25.4, 36.2):
        for kz in (2.8, 3.6, 4.4, 5.2, 6.0):
            cx, cy = w2p(ax, kz)
            _draw_pixel_slab(dw, cx, cy, 22, 12, 0.0, STONE_MID, STONE_HI, moss=(kz in (2.8, 6.0)))

    # 7. Hand-pixeled mossy granite boulders inside narrow rapids chutes + waterfall splash rings!
    for wx, wz, rx, ry in [
        (32.0, -14.8, 9, 7),
        (30.3, -6.2, 8, 6),
        (28.4, -3.5, 10, 7),
        (32.8, 12.2, 8, 6),
        (30.2, 15.8, 9, 6),
    ]:
        _draw_boulder(dw, rng, wx, wz, rx, ry, in_water=True)

    # Waterfall plunge pool concentric foam rings at (33.2, -16.8)
    wcx, wcy = w2p(33.2, -16.8)
    for rx, ry, col in [(22, 10, FOAM_MID), (15, 7, FOAM_HI), (8, 4, (226, 246, 252))]:
        dw.ellipse([wcx - rx, wcy - ry, wcx + rx, wcy + ry], outline=col, width=1)

    # Extra bank boulders on meadow shoulder
    for wx, wz, rx, ry in [(26.8, -8.8, 8, 6), (34.4, -2.5, 7, 5), (34.8, 10.6, 8, 6)]:
        _draw_boulder(dw, rng, wx, wz, rx, ry, in_water=False)

    # 8. Muted pastel gold & twilight lavender wildflower clusters tucked near paths & banks
    flower_spots = [
        (-6.2, 11.4), (0.8, 10.8), (6.8, 1.8), (11.2, 1.4), (21.2, 1.0),
        (23.2, 10.6), (25.6, -1.2), (38.8, -1.4), (38.4, 9.6), (-18.4, 1.4),
        (-15.0, 12.0), (14.4, -2.8), (22.0, -5.2), (16.4, 13.8),
    ]
    for fx, fz in flower_spots:
        base_col = rng.choice([(228, 194, 108), (186, 166, 224), (226, 228, 240)])
        for _ in range(rng.randint(3, 6)):
            ox = fx + rng.uniform(-1.3, 1.3)
            oz = fz + rng.uniform(-0.9, 0.9)
            px, py = w2p(ox, oz)
            dw.ellipse([px - 2, py - 1, px + 2, py + 2], fill=MOSS_DARK)
            dw.point((px, py - 1), fill=base_col)
            dw.point((px + 1, py), fill=base_col)
            dw.point((px - 1, py), fill=base_col)
            dw.point((px, py), fill=(248, 242, 214))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", type=str, default="", help="Optional preview PNG path")
    args = ap.parse_args()

    # Coordinate grids (shape H x W)
    xs = X_MIN + (np.arange(W_PX, dtype=np.float32) + 0.5) / 16.0
    zs = Z_MIN + (np.arange(H_PX, dtype=np.float32) + 0.5) / 16.0
    wx, wz = np.meshgrid(xs, zs)

    # 1. Seamless world-aligned meadow base
    meadow = make_meadow_array(wx, wz)
    img_arr = meadow.copy().astype(np.float32)

    # 2. Clean harmonized real cobblestone tile aligned in world space
    cobble_tile = make_clean_cobble_tile().astype(np.float32)
    cu = np.floor(wx * 16.0).astype(np.int64) % 128
    cv = np.floor(wz * 16.0).astype(np.int64) % 128
    cobble = cobble_tile[cv, cu]

    # 3. Organic plaza + tapering footpaths SDF mask
    hearth_lobe = 6.2 - np.hypot((wx + 10.2) / 1.12, (wz + 4.2) / 0.94)
    center_axis = polyline_margin_np(
        wx, wz, [(-1.5, -10.4, 5.4), (-1.8, -5.0, 5.0), (-2.2, 1.0, 4.6), (-2.5, 5.5, 4.2)]
    )
    plaza = smax_np(hearth_lobe, center_axis, 2.0)

    lane_bridge = polyline_margin_np(
        wx, wz,
        [(-1.2, 3.2, 2.4), (5.5, 4.8, 2.0), (13.0, 6.2, 2.6), (19.5, 5.4, 2.0), (25.2, 4.5, 2.6)],
    )
    lane_east = polyline_margin_np(wx, wz, [(36.4, 4.5, 2.6), (40.5, 4.8, 2.2)])
    lane_guild = polyline_margin_np(
        wx, wz, [(2.4, -2.5, 2.1), (9.5, -4.5, 1.8), (15.5, -8.5, 2.0), (18.2, -11.6, 2.8)]
    )
    lane_west = polyline_margin_np(wx, wz, [(-12.5, 2.5, 2.0), (-18.5, 4.8, 1.8), (-25.0, 5.8, 2.2)])
    lane_forge = polyline_margin_np(wx, wz, [(-14.0, -9.8, 1.9), (-17.5, -11.8, 2.4), (-21.0, -12.0, 2.4)])
    lane_south = polyline_margin_np(
        wx, wz, [(-2.6, 6.0, 2.4), (-3.5, 12.8, 2.0), (-2.9, 20.5, 2.0)]
    )

    cobble_sdf = plaza
    for ln in (lane_bridge, lane_east, lane_guild, lane_west, lane_forge, lane_south):
        cobble_sdf = smax_np(cobble_sdf, ln, 1.2)

    edge_noise = (fbm_np(wx + 9.1, wz - 3.7, 101) - 0.5) * 1.9 + (vnoise_np(wx, wz, 0.9, 211) - 0.5) * 0.7
    cm = cobble_sdf + edge_noise

    # Use crisp 2px horizontal pixel runs for RLE-friendly, hand-pixeled grass/dirt edges!
    dirt_sdf = cm + 0.85 + (vnoise_np(wx, wz, 1.3, 331) - 0.5) * 0.55
    dn = fbm_np(wx, wz, 307)
    blade_h = _hash2_np(np.floor(wx * 5.0), np.floor(wz * 8.0), 409)
    dirt_col = np.empty_like(img_arr)
    dirt_col[...] = np.array(DIRT_MID, dtype=np.float32)
    dirt_col[dn > 0.60] = DIRT_WARM
    dirt_col[dn < 0.38] = DIRT_DARK
    dirt_col[(blade_h > 0.90) & (dn > 0.45)] = (98, 92, 86)  # scattered pebbles

    # Feather dirt edge softly into meadow via probability dither (ZERO hard cartoon rim!)
    dirt_prob = np.clip(dirt_sdf / 0.72, 0.0, 1.0)
    dirt_mask = (dirt_sdf > 0.0) & (blade_h < (0.28 + dirt_prob * 0.88))
    img_arr[dirt_mask] = dirt_col[dirt_mask]
    # Grass blade creep specks along rim
    encroach = dirt_mask & (dirt_sdf < 0.38) & (blade_h > 0.58)
    img_arr[encroach] = np.array(GRASS_EDGE_MID, dtype=np.float32)

    # Composite seamless harmonized cobblestones inside plaza & lanes with mossy dithered border
    cob_prob = np.clip(cm / 0.55, 0.0, 1.0)
    c_mask = (cm > 0.0) & (blade_h < (0.35 + cob_prob * 0.85))
    img_arr[c_mask] = cobble[c_mask]
    moss_rim = c_mask & (cm < 0.48) & (fbm_np(wx, wz, 503) > 0.48)
    img_arr[moss_rim] = np.array(MOSS_MID, dtype=np.float32)
    moss_hi_rim = moss_rim & (blade_h > 0.72)
    img_arr[moss_hi_rim] = np.array(MOSS_HI, dtype=np.float32)

    # Warm hearthstone glow bounce + dark soot directly beneath hearth (-10.5, -4.5)
    hd = np.hypot((wx + 10.5) / 1.05, (wz + 4.5) / 0.95)
    warm_w = np.clip((7.8 - hd) / 5.2, 0.0, 1.0) * (cm > -0.3)
    img_arr[..., 0] = np.clip(img_arr[..., 0] + warm_w * 34.0, 0, 255)
    img_arr[..., 1] = np.clip(img_arr[..., 1] + warm_w * 20.0, 0, 255)
    img_arr[..., 2] = np.clip(img_arr[..., 2] - warm_w * 6.0, 0, 255)
    soot_w = np.clip((2.4 - hd) / 1.4, 0.0, 1.0) * 0.55
    img_arr *= (1.0 - soot_w)[..., None]

    # 4. 5-LAYER NATURAL WINDING MOUNTAIN BROOK (smooth Catmull-Rom + shoreline noise!)
    xc_row = np.zeros(H_PX, dtype=np.float32)
    hw_row = np.zeros(H_PX, dtype=np.float32)
    for r in range(H_PX):
        cx, fw = _catmull_rom_vec(BROOK_PTS, float(zs[r]))
        xc_row[r] = cx
        hw_row[r] = fw * 0.5
    xc = xc_row[:, None]
    hw = hw_row[:, None]
    shore_noise = (fbm_np(wx * 1.1, wz * 0.85, 613) - 0.5) * 0.85 + (vnoise_np(wx, wz, 1.1, 719) - 0.5) * 0.35
    # Distance from water edge: negative = inside water, positive = on land
    bdist = np.abs(wx - xc) - (hw + shore_noise)

    # Layer 1: Dark overhanging grass lip shadow & grassy bank rim (0.0 -> 1.15 studs outside water)
    bank_outer = (bdist >= 0.35) & (bdist < 1.18)
    bn = fbm_np(wx, wz, 823)
    img_arr[bank_outer & (bn > 0.45)] = np.array(MOSS_MID, dtype=np.float32)
    img_arr[bank_outer & (bn <= 0.45)] = np.array(GRASS_EDGE_DARK, dtype=np.float32)

    # Layer 2: Sloped wet earth & mossy embankment (0.0 -> 0.52 studs outside waterline)
    wet_bank = (bdist >= 0.0) & (bdist < 0.52)
    img_arr[wet_bank] = np.array(DIRT_WET, dtype=np.float32)
    img_arr[wet_bank & (bn > 0.58)] = np.array(DIRT_DARK, dtype=np.float32)
    lip_shadow = (bdist >= 0.46) & (bdist < 0.64)
    img_arr[lip_shadow] = np.array(GRASS_LIP_SHADOW, dtype=np.float32)

    # Layer 3: Translucent shallow pebble shelf (-0.58 -> 0.0 inside water)
    shallow = (bdist < 0.0) & (bdist >= -0.58)
    peb_h = _hash2_np(np.floor(wx * 8.0), np.floor(wz * 8.0), 911)
    img_arr[shallow] = np.array(SHALLOW_OUTER, dtype=np.float32)
    img_arr[shallow & (bdist < -0.24)] = np.array(SHALLOW_INNER, dtype=np.float32)
    img_arr[shallow & (peb_h > 0.78)] = np.array((68, 108, 118), dtype=np.float32)
    img_arr[shallow & (peb_h < 0.16)] = np.array((32, 66, 82), dtype=np.float32)

    # Layer 4: Deep midnight-twilight core channel (< -0.58)
    deep = bdist < -0.58
    img_arr[deep] = np.array(DEEP_EDGE, dtype=np.float32)
    img_arr[bdist < -1.05] = np.array(DEEP_MID, dtype=np.float32)
    img_arr[bdist < -1.65] = np.array(DEEP_CORE, dtype=np.float32)

    # Crisp 2px-clustered water shimmer dashes (clean pixel-art runs, zero 1px static!)
    flow_fine = vnoise_np((wx - xc) * 3.0, wz * 0.85, 1.0, 997)
    flow_band = vnoise_np((wx - xc) * 2.0, wz * 0.35, 1.4, 1021)
    dash_h = _hash2_np(np.floor((wx - xc) * 4.0), np.floor(wz * 8.0), 1049)
    streak = (bdist < -0.25) & (flow_fine > 0.72) & (flow_band > 0.44) & (dash_h > 0.42)
    img_arr[streak] = np.array((58, 118, 140), dtype=np.float32)
    glint = (bdist < -0.45) & (flow_fine > 0.83) & (flow_band > 0.55) & (dash_h > 0.74)
    img_arr[glint] = np.array(FOAM_MID, dtype=np.float32)
    foam_edge = (bdist < -0.02) & (bdist > -0.20) & (flow_fine > 0.78) & (blade_h > 0.56)
    img_arr[foam_edge] = np.array(FOAM_HI, dtype=np.float32)

    # Soft cast shadow directly beneath the Arched East Stone Bridge (x in [25.6, 36.0], z in [2.3, 6.7])
    in_water = bdist < 0.0
    br_sh = in_water & (wx > 25.4) & (wx < 36.2) & (wz > 2.4) & (wz < 6.8)
    img_arr[br_sh] *= 0.62

    # Warm golden lantern shimmer reflections beneath bridge lanterns (25.9, 4.2) & (35.7, 4.2)
    for lx, lz in [(26.8, 5.2), (34.8, 5.2)]:
        ld = np.hypot((wx - lx) * 1.1, (wz - lz) * 0.85)
        lw = np.clip((2.8 - ld) / 2.8, 0.0, 1.0) * in_water * (blade_h > 0.35)
        img_arr[..., 0] = np.clip(img_arr[..., 0] + lw * 125.0, 0, 255)
        img_arr[..., 1] = np.clip(img_arr[..., 1] + lw * 92.0, 0, 255)
        img_arr[..., 2] = np.clip(img_arr[..., 2] + lw * 26.0, 0, 255)

    # 5. Hand-pixeled overlays (curb, roots, stones, bridge abutments, boulders, foam, flowers)
    img = Image.fromarray(np.clip(img_arr, 0, 255).astype(np.uint8), mode="RGB")
    draw_hand_pixeled_details(img)

    # 6. Seamless outer 24px feather back into world-aligned meadow (except continuous lane/brook exits!)
    final_arr = np.asarray(img, dtype=np.float32)
    fx = np.minimum(np.arange(W_PX, dtype=np.float32), (W_PX - 1) - np.arange(W_PX, dtype=np.float32))[None, :]
    fz = np.minimum(np.arange(H_PX, dtype=np.float32), (H_PX - 1) - np.arange(H_PX, dtype=np.float32))[:, None]
    edge_t = np.clip(np.minimum(fx, fz) / 24.0, 0.0, 1.0)
    # Keep exits open where footpaths or brook cross slice edge
    keep_exit = (bdist < 1.2) | (cm > 0.0)
    blend = np.where(keep_exit, 1.0, edge_t)[..., None]
    blended = meadow.astype(np.float32) * (1.0 - blend) + final_arr * blend
    # 7. Crisp 2x1 horizontal pixel-art run alignment + 32-color Emberfall palette (razor-sharp vertical + tight RLE!)
    blended_u8 = np.clip(blended, 0, 255).astype(np.uint8)
    blended_u8[:, 1::2] = blended_u8[:, 0::2]
    out_rgb = Image.fromarray(blended_u8, mode="RGB")
    out_q = out_rgb.quantize(colors=32, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out_path = OUT_DIR / "slice_ground.png"
    out_q.save(out_path, "PNG")
    print(f"Saved V9.1 slice ground -> {out_path} ({out_q.width}x{out_q.height})")

    if args.preview:
        prev = Path(args.preview)
        prev.parent.mkdir(parents=True, exist_ok=True)
        # Save clean 1x + zoomed detail crop strip for visual QA
        out_q.save(prev, "PNG")
        print(f"Saved QA preview -> {prev}")


if __name__ == "__main__":
    main()
