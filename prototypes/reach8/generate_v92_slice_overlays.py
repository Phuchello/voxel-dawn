"""Generate V9.2 sparse alpha-masked 16 px/stud overlays for the Living Valley Slice.
Replaces monolithic opaque slice_ground.png (2.044 MiB RLE, mostly redundant meadow)
with 3 lean overlays:
  1. art/v92/plaza_overlay.png     (640x448 = 40x28 studs, X in [-20,+20], Z in [-12,+16])
  2. art/v92/river_water.png       (384x640 = 24x40 studs, X in [20,+44],  Z in [-20,+20])
  3. art/v92/east_yard_overlay.png (320x320 = 20x20 studs, X in [34,+54],  Z in [0,+20])

Uses exact Mentor V9.2 Water Palette:
  Deep #102A40, Mid #16465A, Shallow #237080, Reflection #488F99,
  Foam #A8D9D4, Wet Rock #344952, Moss #426452.

Usage: python prototypes/reach8/generate_v92_slice_overlays.py [--preview path.png]
"""
from __future__ import annotations

import argparse
import math
from pathlib import Path
import random
from PIL import Image, ImageDraw
import numpy as np

HERE = Path(__file__).resolve().parent
ART_W2 = HERE / "art" / "wave2"
OUT_DIR = HERE / "art" / "v92"

# Exact Mentor V9.2 water & riverbank palette
DEEP_WATER = (16, 42, 64)       # #102A40
MID_WATER = (22, 70, 90)        # #16465A
SHALLOW_WATER = (35, 112, 128)  # #237080
REFLECTION = (72, 143, 153)     # #488F99
FOAM = (168, 217, 212)          # #A8D9D4
FOAM_BRIGHT = (214, 240, 236)
WET_ROCK = (52, 73, 82)         # #344952
WET_ROCK_HI = (84, 106, 116)
WET_ROCK_DARK = (28, 40, 48)
MOSS = (66, 100, 82)            # #426452
MOSS_DARK = (40, 66, 52)
MOSS_HI = (94, 130, 88)

DIRT_DARK = (54, 46, 44)
DIRT_MID = (78, 66, 56)
DIRT_WARM = (102, 84, 68)
SOIL_DARK = (44, 34, 30)
SOIL_MID = (64, 48, 38)

STONE_DARK = (48, 54, 68)
STONE_MID = (76, 84, 100)
STONE_HI = (108, 118, 136)
STONE_WARM = (138, 120, 98)
STONE_WARM_HI = (168, 146, 118)

ROOT_DARK = (52, 34, 24)
ROOT_MID = (86, 56, 36)
ROOT_HI = (122, 82, 50)
LEAF_COLS = [(186, 96, 34), (218, 146, 48), (138, 66, 32), (232, 178, 74)]

# Asymmetrical natural river centerline & bank offsets: (z, x_center, west_hw, east_hw)
# Non-parallel banks: 12.6-stud plunge pool -> 3.6-stud rocky rapids -> 6.4 eroded bend -> 8.2 bridge basin -> SE forest outflow!
RIVER_PTS = [
    (-22.0, 33.2, 2.4, 2.2),
    (-18.5, 33.2, 4.4, 4.2),   # cliff throat opens
    (-14.8, 32.8, 6.8, 5.6),   # ~12.4-stud Natural Plunge Pool!
    (-11.0, 30.8, 3.6, 2.6),   # tapers into rapids
    (-7.2, 28.6, 1.9, 2.0),    # ~3.9-stud Rocky Rapids!
    (-3.2, 28.4, 1.8, 1.9),    # ~3.7-stud pinched chute
    (0.6, 29.8, 3.6, 2.8),     # ~6.4-stud Eroded Bend (wider west cut-bank!)
    (4.5, 30.8, 4.1, 4.1),     # ~8.2-stud Arched Bridge Crossing Basin
    (9.2, 32.0, 3.2, 2.8),     # ~6.0-stud south pool
    (13.8, 32.6, 2.2, 2.8),    # ~5.0-stud boulder bend
    (18.0, 33.8, 3.4, 3.8),    # ~7.2-stud forest outflow widening
    (22.0, 35.0, 4.0, 4.4),
]


def _catmull_river(z: float) -> tuple[float, float, float]:
    pts = RIVER_PTS
    if z <= pts[0][0]:
        return pts[0][1], pts[0][2], pts[0][3]
    if z >= pts[-1][0]:
        return pts[-1][1], pts[-1][2], pts[-1][3]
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
    t2, t3 = t * t, t * t * t

    def cr(a, b, c, d):
        return 0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (-a + 3 * b - 3 * c + d) * t3)

    xc = cr(p0[1], p1[1], p2[1], p3[1])
    whw = max(1.6, min(7.2, cr(p0[2], p1[2], p2[2], p3[2])))
    ehw = max(1.6, min(6.4, cr(p0[3], p1[3], p2[3], p3[3])))
    return xc, whw, ehw


def _hash2_np(ix: np.ndarray, iy: np.ndarray, seed: int) -> np.ndarray:
    n = (ix.astype(np.int64) * 374761393 + iy.astype(np.int64) * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFFFF).astype(np.float32) / float(0x1000000)


def vnoise_np(x: np.ndarray, y: np.ndarray, scale: float, seed: int) -> np.ndarray:
    sx, sy = x / scale, y / scale
    ix, iy = np.floor(sx), np.floor(sy)
    fx, fy = sx - ix, sy - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)
    a = _hash2_np(ix, iy, seed)
    b = _hash2_np(ix + 1, iy, seed)
    c = _hash2_np(ix, iy + 1, seed)
    d = _hash2_np(ix + 1, iy + 1, seed)
    return a + (b - a) * ux + (c - a) * uy + (a - b - c + d) * ux * uy


def fbm_np(x: np.ndarray, y: np.ndarray, seed: int) -> np.ndarray:
    return (
        vnoise_np(x, y, 6.5, seed) * 0.50
        + vnoise_np(x, y, 2.8, seed + 19) * 0.30
        + vnoise_np(x, y, 1.15, seed + 43) * 0.20
    )


def dist_seg_np(x, y, ax, ay, bx, by):
    abx, aby = bx - ax, by - ay
    denom = max(1e-6, abx * abx + aby * aby)
    t = np.clip(((x - ax) * abx + (y - ay) * aby) / denom, 0.0, 1.0)
    return np.hypot(x - (ax + abx * t), y - (ay + aby * t)), t


def poly_margin(x, y, pts):
    best = np.full_like(x, -999.0, dtype=np.float32)
    for i in range(len(pts) - 1):
        ax, ay, aw = pts[i]
        bx, by, bw = pts[i + 1]
        d, t = dist_seg_np(x, y, ax, ay, bx, by)
        best = np.maximum(best, (aw + (bw - aw) * t) - d)
    return best


def smax(a, b, k=1.5):
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.maximum(a, b) + h * h * k * 0.25


def make_clean_cobble_tile() -> np.ndarray:
    with Image.open(ART_W2 / "ground_cobble_tile.png") as im:
        src = im.convert("RGB")
    base = np.asarray(src.crop((0, 0, 104, 104)).resize((128, 128), Image.Resampling.NEAREST), dtype=np.float32)
    shifted = np.roll(np.roll(base, 64, axis=0), 64, axis=1)
    y = np.linspace(-1.0, 1.0, 128, dtype=np.float32)[:, None]
    x = np.linspace(-1.0, 1.0, 128, dtype=np.float32)[None, :]
    d = np.clip(1.0 - np.maximum(np.abs(x), np.abs(y)), 0.0, 1.0)
    w = np.clip((d - 0.05) / 0.35, 0.0, 1.0)
    w = (w * w * (3.0 - 2.0 * w))[..., None]
    arr = shifted * (1.0 - w) + base * w
    luma = (0.299 * arr[..., 0] + 0.587 * arr[..., 1] + 0.114 * arr[..., 2])[..., None]
    arr = luma + (arr - luma) * 0.54
    arr[..., 0] = arr[..., 0] * 0.68 + 14.0
    arr[..., 1] = arr[..., 1] * 0.72 + 16.0
    arr[..., 2] = arr[..., 2] * 0.82 + 24.0
    return np.clip(arr, 0, 255).astype(np.uint8)


def quantize_alpha_rgba(rgb: np.ndarray, alpha: np.ndarray, colors: int = 28, run2: bool = True) -> Image.Image:
    """Quantize RGB palette while keeping binary crisp alpha and optional 2x1 horizontal runs for compact RLE."""
    if run2:
        rgb = rgb.copy()
        rgb[:, 1::2] = rgb[:, 0::2]
        a_out = alpha.copy()
        a_out[:, 1::2] = a_out[:, 0::2]
    else:
        a_out = alpha
    a_bin = np.where(a_out > 127, 255, 0).astype(np.uint8)
    pil_rgb = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), mode="RGB")
    q_rgb = pil_rgb.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    rgba = q_rgb.convert("RGBA")
    rgba.putalpha(Image.fromarray(a_bin, mode="L"))
    return rgba


def _slab(dw: ImageDraw.ImageDraw, cx, cy, w, h, ang, fill, hi, moss=False):
    ca, sa = math.cos(ang), math.sin(ang)
    hw, hh = w * 0.5, h * 0.5
    poly = [(cx + ux * ca - uy * sa, cy + ux * sa + uy * ca) for ux, uy in [(-hw, -hh), (hw, -hh), (hw, hh), (-hw, hh)]]
    dw.polygon([(px + 2, py + 2) for px, py in poly], fill=(22, 26, 36, 255))
    dw.polygon(poly, fill=(*fill, 255), outline=(34, 38, 52, 255))
    dw.line([poly[0], poly[1]], fill=(*hi, 255), width=1)
    if moss:
        mx, my = int((poly[0][0] + poly[3][0]) * 0.5), int((poly[0][1] + poly[3][1]) * 0.5)
        dw.ellipse([mx - 3, my - 2, mx + 3, my + 2], fill=(*MOSS, 255))
        dw.point((mx - 1, my - 1), fill=(*MOSS_HI, 255))


def build_plaza_overlay(cobble_tile: np.ndarray) -> Image.Image:
    """Sparse alpha-masked Central Plaza + Tailor apron + Village lanes (736x448, X in [-20,+26], Z in [-12,+16])."""
    x0, z0, W, H = -20.0, -12.0, 736, 448
    xs = x0 + (np.arange(W, dtype=np.float32) + 0.5) / 16.0
    zs = z0 + (np.arange(H, dtype=np.float32) + 0.5) / 16.0
    wx, wz = np.meshgrid(xs, zs)

    hearth = 6.2 - np.hypot((wx + 10.2) / 1.15, (wz + 4.2) / 0.94)
    axis = poly_margin(wx, wz, [(-1.5, -10.5, 5.2), (-1.8, -5.0, 4.8), (-2.2, 1.0, 4.6), (-2.5, 5.5, 4.0)])
    plaza = smax(hearth, axis, 2.0)

    # Extends seamlessly to West Bridge masonry abutment (x = 25.6, z = 4.5)!
    to_tailor = poly_margin(
        wx, wz, [(-1.0, 3.2, 2.2), (5.8, 5.0, 1.9), (13.2, 6.2, 2.8), (19.6, 5.2, 2.0), (25.4, 4.5, 2.5)]
    )
    to_guild = poly_margin(wx, wz, [(2.4, -2.5, 2.0), (9.5, -4.5, 1.8), (15.5, -8.5, 2.0), (18.2, -11.4, 2.5)])
    to_west = poly_margin(wx, wz, [(-12.5, 2.5, 1.9), (-17.5, 4.8, 1.8), (-20.0, 5.5, 2.0)])
    to_south = poly_margin(wx, wz, [(-2.6, 6.0, 2.3), (-3.4, 11.2, 1.9), (-3.0, 14.8, 1.4)])
    sdf = plaza
    for ln in (to_tailor, to_guild, to_west, to_south):
        sdf = smax(sdf, ln, 1.2)

    edge_n = (fbm_np(wx + 9.1, wz - 3.7, 101) - 0.5) * 1.8 + (vnoise_np(wx, wz, 0.9, 211) - 0.5) * 0.65
    # Taper bottom south & west exits softly so ZERO straight edge clips appear
    south_fade = np.clip((15.4 - wz) / 2.2, 0.0, 1.0)
    west_fade = np.clip((wx - (x0 + 0.6)) / 2.2, 0.0, 1.0)
    cm = sdf + edge_n - (1.0 - south_fade) * 2.4 - (1.0 - west_fade) * 2.4
    dirt_sdf = cm + 0.85 + (vnoise_np(wx, wz, 1.25, 331) - 0.5) * 0.5
    blade_h = _hash2_np(np.floor(wx * 5.0), np.floor(wz * 8.0), 409)
    dn = fbm_np(wx, wz, 307)

    rgb = np.zeros((H, W, 3), dtype=np.float32)
    alpha = np.zeros((H, W), dtype=np.uint8)

    # Outer packed-earth shoulder + worn cart ruts
    dirt_mask = (dirt_sdf > 0.0) & (blade_h < (0.30 + np.clip(dirt_sdf / 0.72, 0.0, 1.0) * 0.85))
    alpha[dirt_mask] = 255
    rgb[dirt_mask] = np.array(DIRT_MID, dtype=np.float32)
    rgb[dirt_mask & (dn > 0.60)] = DIRT_WARM
    rgb[dirt_mask & (dn < 0.36)] = DIRT_DARK

    # Cobblestone interior
    cu = np.floor(wx * 16.0).astype(np.int64) % 128
    cv = np.floor(wz * 16.0).astype(np.int64) % 128
    cobble = cobble_tile[cv, cu].astype(np.float32)
    c_mask = (cm > 0.0) & (blade_h < (0.38 + np.clip(cm / 0.55, 0.0, 1.0) * 0.80))
    alpha[c_mask] = 255
    rgb[c_mask] = cobble[c_mask]
    # Moss rim along broken stone perimeter
    moss_rim = c_mask & (cm < 0.48) & (fbm_np(wx, wz, 503) > 0.47)
    rgb[moss_rim] = MOSS
    rgb[moss_rim & (blade_h > 0.72)] = MOSS_HI

    # Warm hearthstone glow bounce + dark soot directly beneath hearth (-10.5, -4.5)
    hd = np.hypot((wx + 10.5) / 1.05, (wz + 4.5) / 0.95)
    warm_w = np.clip((7.8 - hd) / 5.2, 0.0, 1.0) * c_mask
    rgb[..., 0] = np.clip(rgb[..., 0] + warm_w * 36.0, 0, 255)
    rgb[..., 1] = np.clip(rgb[..., 1] + warm_w * 20.0, 0, 255)
    rgb[..., 2] = np.clip(rgb[..., 2] - warm_w * 8.0, 0, 255)
    soot_w = np.clip((2.4 - hd) / 1.4, 0.0, 1.0) * 0.56
    rgb *= (1.0 - soot_w)[..., None]

    # Hand-placed pixel accents (woven tailor mat, cracked stair threshold, roots, stray stones, hearth rim)
    im_rgba = Image.fromarray(np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), alpha]), mode="RGBA")
    dw = ImageDraw.Draw(im_rgba)
    rng = random.Random(9201)

    def p(x, z):
        return (int(round((x - x0) * 16.0)), int(round((z - z0) * 16.0)))

    # Woven muted teal-cream doorway rug directly in front of Tailor Shop (13.5, 7.6)
    rx, ry = p(13.5, 7.6)
    dw.rectangle([rx - 18, ry - 9, rx + 18, ry + 9], fill=(56, 78, 86, 255), outline=(28, 36, 48, 255))
    dw.rectangle([rx - 15, ry - 6, rx + 15, ry + 6], fill=(124, 114, 96, 255))
    dw.rectangle([rx - 12, ry - 3, rx + 12, ry + 3], fill=(74, 112, 108, 255))
    dw.line([(rx - 14, ry), (rx + 14, ry)], fill=(192, 166, 118, 255))

    # Irregular mossy flagstone gathering rim around Hearth
    for ax, az, bx, bz in [
        (-13.6, -1.6, -11.4, -0.5), (-11.4, -0.5, -8.4, -0.4),
        (-8.4, -0.4, -5.8, -1.6), (-5.8, -1.6, -4.4, -4.2),
    ]:
        for s in range(2):
            t = (s + 0.5) / 2.0
            cx, cy = p(ax + (bx - ax) * t, az + (bz - az) * t)
            _slab(dw, cx, cy, rng.randint(14, 20), rng.randint(7, 11), math.atan2(bz - az, bx - ax), STONE_MID, STONE_HI, moss=(rng.random() < 0.55))

    # Broken mossy threshold slabs at foot of North stairs
    for wx_s, wz_s, sw, sh, ang, moss in [
        (-5.6, -10.3, 24, 11, -0.05, True), (-3.4, -10.1, 26, 12, 0.03, True),
        (-1.2, -10.2, 24, 12, -0.02, False), (0.9, -10.1, 26, 11, 0.04, False),
        (3.0, -10.3, 24, 11, -0.05, True),
    ]:
        cx, cy = p(wx_s, wz_s)
        _slab(dw, cx, cy, sw, sh, ang, STONE_MID, STONE_HI, moss=moss)

    # Amber Tree roots lifting cracked warm flagstones + autumn leaves
    for wx_s, wz_s, sw, sh, ang in [
        (-13.2, -6.7, 20, 11, 0.22), (-14.7, -6.1, 18, 10, -0.18),
        (-16.9, -6.3, 18, 11, 0.28), (-12.6, -8.1, 15, 9, 0.14),
    ]:
        cx, cy = p(wx_s, wz_s)
        _slab(dw, cx, cy, sw, sh, ang, STONE_WARM, STONE_WARM_HI, moss=True)
    for pts in [
        [(-15.5, -8.4), (-14.6, -7.7), (-13.6, -6.9), (-12.4, -6.2)],
        [(-15.5, -8.4), (-15.0, -7.5), (-14.5, -6.4), (-14.0, -5.4)],
        [(-15.5, -8.4), (-16.2, -7.4), (-17.1, -6.4), (-17.7, -5.8)],
        [(-15.5, -8.4), (-16.6, -8.0), (-17.9, -7.4), (-18.6, -7.0)],
    ]:
        ppts = [p(a, b) for a, b in pts]
        for i in range(len(ppts) - 1):
            w = max(2, 7 - i * 2)
            dw.line([ppts[i], ppts[i + 1]], fill=(*ROOT_DARK, 255), width=w + 1)
            dw.line([ppts[i], ppts[i + 1]], fill=(*ROOT_MID, 255), width=max(2, w - 1))
            if i < 2:
                dw.line([(ppts[i][0], ppts[i][1] - 1), (ppts[i + 1][0], ppts[i + 1][1] - 1)], fill=(*ROOT_HI, 255), width=1)
    for _ in range(72):
        ang = rng.uniform(0, math.pi * 2)
        rad = math.sqrt(rng.random()) * 4.1
        lx, ly = p(-15.2 + math.cos(ang) * rad * 1.15, -7.6 + math.sin(ang) * rad * 0.85)
        dw.rectangle([lx, ly, lx + rng.randint(1, 2), ly + rng.randint(0, 1)], fill=(*rng.choice(LEAF_COLS), 255))

    # Loose mossy stray stones along curving edges
    for sx, sz in [(4.8, 3.2), (8.2, 7.6), (18.2, 7.8), (10.2, -3.6), (14.6, -7.2), (-5.6, 10.6), (-0.8, 12.6)]:
        cx, cy = p(sx, sz)
        _slab(dw, cx, cy, rng.randint(10, 14), rng.randint(6, 9), rng.uniform(-0.3, 0.3), STONE_MID, STONE_HI, moss=True)

    arr = np.asarray(im_rgba)
    return quantize_alpha_rgba(arr[..., :3], arr[..., 3], colors=28, run2=True)


def build_river_sheet() -> Image.Image:
    """Recessed natural river ecosystem & mossy banks (384x640 = 24x40 studs, X in [20,+44], Z in [-20,+20])."""
    x0, z0, W, H = 20.0, -20.0, 384, 640
    xs = x0 + (np.arange(W, dtype=np.float32) + 0.5) / 16.0
    zs = z0 + (np.arange(H, dtype=np.float32) + 0.5) / 16.0
    wx, wz = np.meshgrid(xs, zs)

    xc_row = np.zeros(H, dtype=np.float32)
    whw_row = np.zeros(H, dtype=np.float32)
    ehw_row = np.zeros(H, dtype=np.float32)
    for r in range(H):
        xc, whw, ehw = _catmull_river(float(zs[r]))
        xc_row[r], whw_row[r], ehw_row[r] = xc, whw, ehw
    xc = xc_row[:, None]
    whw = whw_row[:, None]
    ehw = ehw_row[:, None]

    # Organic asymmetrical shore wiggle (zero parallel ruler edges!)
    shore_w = (fbm_np(wx * 1.15, wz * 0.85, 613) - 0.5) * 1.15
    shore_e = (fbm_np(wx * 1.05 + 7.3, wz * 0.92, 677) - 0.5) * 1.25
    dx = wx - xc
    bdist = np.where(dx < 0.0, (-dx) - (whw + shore_w), dx - (ehw + shore_e))

    rgb = np.zeros((H, W, 3), dtype=np.float32)
    alpha = np.zeros((H, W), dtype=np.uint8)
    bn = fbm_np(wx, wz, 823)
    peb_h = _hash2_np(np.floor(wx * 6.0), np.floor(wz * 6.0), 911)
    blade_h = _hash2_np(np.floor(wx * 6.0), np.floor(wz * 8.0), 941)

    # Layer 0: Wet mossy bank collar extending onto dry slope (alpha = 0 outside 1.55 studs!)
    bank_m = (bdist >= 0.0) & (bdist < 1.55) & (blade_h < (0.35 + np.clip((1.55 - bdist) / 1.1, 0.0, 1.0) * 0.85))
    alpha[bank_m] = 255
    rgb[bank_m] = np.array(MOSS_DARK, dtype=np.float32)
    rgb[bank_m & (bn > 0.48)] = MOSS
    rgb[bank_m & (bdist < 0.62)] = WET_ROCK_DARK
    rgb[bank_m & (bdist < 0.42) & (bn > 0.56)] = WET_ROCK

    # Layer 1-3: Water depth layers (exact Mentor palette #237080 -> #16465A -> #102A40!)
    in_water = bdist < 0.0
    alpha[in_water] = 255
    rgb[in_water] = SHALLOW_WATER
    rgb[in_water & (peb_h > 0.78) & (bdist > -0.75)] = (58, 96, 102)  # submerged pebbles
    rgb[in_water & (peb_h < 0.16) & (bdist > -0.75)] = (26, 74, 88)
    rgb[bdist < -0.68] = MID_WATER
    rgb[bdist < -1.45] = DEEP_WATER

    # Hand-painted dark recessed bank-overhang rim along curving shoreline (carved depth, zero straight box lines!)
    lip_dark = in_water & (bdist > -0.28)
    lip_mid = in_water & (bdist <= -0.28) & (bdist > -0.42)
    rgb[lip_mid] = (30, 44, 54)
    rgb[lip_dark] = (20, 29, 38)
    # Slightly stronger drop overhang on upper/west cut-banks where oblique camera looks down into water
    north_west_lip = in_water & ((dx < 0.0) | (wz < -12.0)) & (bdist > -0.35)
    rgb[north_west_lip] = (20, 29, 38)

    # Layer 4: Directional N->S flow streaks & reflections
    flow_fine = vnoise_np((wx - xc) * 3.0, wz * 0.85, 1.0, 997)
    flow_band = vnoise_np((wx - xc) * 1.8, wz * 0.35, 1.4, 1021)
    dash_h = _hash2_np(np.floor((wx - xc) * 4.0), np.floor(wz * 8.0), 1049)
    rgb[in_water & (bdist < -0.35) & (flow_fine > 0.72) & (flow_band > 0.45) & (dash_h > 0.45)] = REFLECTION
    rgb[in_water & (bdist < -0.45) & (flow_fine > 0.85) & (flow_band > 0.56) & (dash_h > 0.72)] = FOAM

    # Soft organic plunge pool impact gradient (NO hard flat circle!)
    pd = np.hypot((wx - 33.2) / 1.15, (wz + 16.4) / 0.90) + (fbm_np(wx, wz, 1117) - 0.5) * 1.4
    rgb[in_water & (pd < 4.6) & (flow_fine > 0.30)] = SHALLOW_WATER
    rgb[in_water & (pd < 3.4) & (flow_fine > 0.42)] = REFLECTION
    rgb[in_water & (pd < 2.2) & (blade_h > 0.36)] = FOAM
    rgb[in_water & (pd < 1.2) & (blade_h > 0.25)] = FOAM_BRIGHT

    # Smooth feathered dark cliff overhang shadow behind plunge pool north wall
    north_w = np.clip((-15.4 - wz + (fbm_np(wx, wz, 1151) - 0.5) * 1.2) / 2.2, 0.0, 1.0) * in_water
    rgb *= (1.0 - north_w * 0.44)[..., None]

    # Smooth arched cast shadow beneath Arched Bridge (zero straight rectangle edges!)
    br_z_dist = np.abs(wz - 4.5)
    br_half = 2.0 + 0.35 * np.cos(np.clip((wx - 30.8) / 5.2, -1.0, 1.0) * math.pi * 0.5)
    br_t = np.clip((br_half - br_z_dist + 0.5) / 1.0, 0.0, 1.0)
    br_x = np.clip(1.0 - (np.abs(wx - 30.8) - 4.8) / 1.2, 0.0, 1.0)
    br_w = br_t * br_x * in_water * 0.46
    rgb *= (1.0 - br_w)[..., None]

    # Subtle golden lantern shimmer reflections beneath both bridge lanterns
    for lx, lz in [(26.8, 5.2), (34.8, 5.2)]:
        ld = np.hypot((wx - lx) * 1.1, (wz - lz) * 0.85)
        lw = np.clip((2.9 - ld) / 2.9, 0.0, 1.0) * in_water * (blade_h > 0.38)
        rgb[..., 0] = np.clip(rgb[..., 0] + lw * 128.0, 0, 255)
        rgb[..., 1] = np.clip(rgb[..., 1] + lw * 94.0, 0, 255)
        rgb[..., 2] = np.clip(rgb[..., 2] + lw * 24.0, 0, 255)

    # Hand-pixeled wet granite boulders, mossy shore cobbles, foam wakes & bridge abutment stone pads
    im_rgba = Image.fromarray(np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), alpha]), mode="RGBA")
    dw = ImageDraw.Draw(im_rgba)
    rng = random.Random(9202)

    def p(x, z):
        return (int(round((x - x0) * 16.0)), int(round((z - z0) * 16.0)))

    # Embedded mossy cobbles in organic asymmetric clusters (leaving restful resting gaps!)
    for i in range(62):
        z = -18.0 + i * 0.60 + rng.uniform(-0.18, 0.18)
        if 2.1 < z < 6.9:
            continue
        xc_v, whw_v, ehw_v = _catmull_river(z)
        # Cluster density unevenly using sin(z) so banks never look uniformly dotted
        if rng.random() < 0.32 + 0.25 * math.sin(z * 0.55):
            side = -1 if rng.random() < 0.52 else 1
            hw_v = whw_v if side == -1 else ehw_v
            bx, by = p(xc_v + side * (hw_v + rng.uniform(0.15, 0.72)), z)
            rx, ry = rng.randint(4, 9), rng.randint(3, 6)
            dw.ellipse([bx - rx, by - ry, bx + rx, by + ry], fill=(*WET_ROCK, 255), outline=(*WET_ROCK_DARK, 255))
            dw.ellipse([bx - rx + 2, by - ry + 1, bx + rx - 2, by - 1], fill=(*WET_ROCK_HI, 255))
            if rng.random() < 0.55:
                dw.ellipse([bx - rx + 1, by - ry, bx + 1, by - ry + 3], fill=(*MOSS, 255))

    # In-stream granite boulders splitting rapids flow with V-wake whitewater foam
    for bx_w, bz_w, rx, ry in [
        (30.4, -14.2, 11, 8), (35.8, -13.0, 12, 9),
        (28.0, -7.8, 10, 7), (29.7, -4.6, 11, 8),
        (28.6, 0.4, 9, 6), (33.4, 11.8, 11, 8), (31.0, 15.2, 10, 7),
    ]:
        cx, cy = p(bx_w, bz_w)
        # Natural curved foam collar hugging upstream side + broken pixel ripple wakes downstream
        dw.arc([cx - rx - 3, cy - ry - 3, cx + rx + 3, cy + ry + 2], 195, 345, fill=(*FOAM, 255), width=2)
        for ox, oy in [(-rx - 2, 2), (-rx - 4, 6), (-rx - 1, 9), (rx + 2, 2), (rx + 4, 6), (rx + 1, 9)]:
            dw.rectangle([cx + ox, cy + oy, cx + ox + 1, cy + oy], fill=(*REFLECTION, 255))
        dw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(*WET_ROCK, 255), outline=(*WET_ROCK_DARK, 255))
        dw.ellipse([cx - rx + 2, cy - ry + 1, cx + rx - 3, cy - 1], fill=(*WET_ROCK_HI, 255))
        dw.ellipse([cx - rx + 2, cy - ry + 1, cx + 1, cy - ry + 4], fill=(*MOSS_HI, 255))

    # Organic broken frothy whitewater arcs & spray clusters in plunge pool (no bullseye ellipses!)
    wcx, wcy = p(33.2, -16.4)
    for ox, oy, rx, ry, a0, a1, col in [
        (0, -1, 14, 7, 15, 165, FOAM_BRIGHT),
        (-6, 2, 12, 6, 195, 315, FOAM),
        (7, 3, 13, 6, 25, 145, FOAM),
        (-10, 6, 16, 7, 110, 195, REFLECTION),
        (9, 7, 18, 8, 355, 75, REFLECTION),
        (0, 10, 22, 9, 45, 135, REFLECTION),
    ]:
        dw.arc([wcx + ox - rx, wcy + oy - ry, wcx + ox + rx, wcy + oy + ry], a0, a1, fill=(*col, 255), width=2)
    for _ in range(38):
        ang = rng.uniform(0, math.pi * 2)
        dist = rng.uniform(2, 26)
        fx = int(wcx + math.cos(ang) * dist * 1.15)
        fy = int(wcy + math.sin(ang) * dist * 0.55)
        col = FOAM_BRIGHT if dist < 11 else (FOAM if dist < 19 else REFLECTION)
        dw.rectangle([fx, fy, fx + rng.randint(1, 2), fy + rng.randint(0, 1)], fill=(*col, 255))

    # Stone bridge abutment masonry pads gripping both dry banks
    for ax in (25.2, 36.4):
        for kz in (2.8, 3.6, 4.4, 5.2, 6.0):
            cx, cy = p(ax, kz)
            _slab(dw, cx, cy, 24, 12, 0.0, STONE_MID, STONE_HI, moss=(kz in (2.8, 6.0)))

    # Smooth bottom forest mist fade so SE outflow never cuts off sharply!
    arr = np.asarray(im_rgba).copy()
    fade_bot = np.clip((z0 + (np.arange(H, dtype=np.float32) + 0.5) / 16.0 - 16.8) / 3.0, 0.0, 1.0)
    arr[fade_bot > 0.5, 3] = 0
    return quantize_alpha_rgba(arr[..., :3], arr[..., 3], colors=28, run2=True)


def build_east_yard_overlay(cobble_tile: np.ndarray) -> Image.Image:
    """Sparse alpha-masked Eastern Cottage Compound yard, stepping path & vegetable garden (320x320, X in [34,+54], Z in [0,+20])."""
    x0, z0, W, H = 34.0, 0.0, 320, 320
    xs = x0 + (np.arange(W, dtype=np.float32) + 0.5) / 16.0
    zs = z0 + (np.arange(H, dtype=np.float32) + 0.5) / 16.0
    wx, wz = np.meshgrid(xs, zs)

    path_m = poly_margin(wx, wz, [(36.4, 4.5, 2.2), (40.5, 5.8, 1.9), (44.2, 9.5, 2.2), (48.0, 12.2, 1.6)])
    yard = 5.4 - np.hypot((wx - 44.8) / 1.35, (wz - 11.4) / 0.90)
    sdf = smax(path_m, yard, 1.2) + (fbm_np(wx, wz, 701) - 0.5) * 1.1
    blade_h = _hash2_np(np.floor(wx * 5.0), np.floor(wz * 8.0), 733)
    dn = fbm_np(wx, wz, 751)

    rgb = np.zeros((H, W, 3), dtype=np.float32)
    alpha = np.zeros((H, W), dtype=np.uint8)
    mask = (sdf > 0.0) & (blade_h < (0.35 + np.clip(sdf / 0.65, 0.0, 1.0) * 0.85))
    alpha[mask] = 255
    rgb[mask] = DIRT_MID
    rgb[mask & (dn > 0.60)] = DIRT_WARM
    rgb[mask & (dn < 0.36)] = DIRT_DARK
    rgb[mask & (sdf < 0.45) & (blade_h > 0.62)] = MOSS

    im_rgba = Image.fromarray(np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), alpha]), mode="RGBA")
    dw = ImageDraw.Draw(im_rgba)
    rng = random.Random(9203)

    def p(x, z):
        return (int(round((x - x0) * 16.0)), int(round((z - z0) * 16.0)))

    # Winding stone stepping stones from East Bridge to Cottage doorway
    for sx, sz in [(37.2, 4.6), (38.8, 5.2), (40.2, 6.2), (41.6, 7.6), (42.9, 9.2), (44.0, 10.6)]:
        cx, cy = p(sx, sz)
        _slab(dw, cx, cy, rng.randint(18, 24), rng.randint(10, 13), rng.uniform(-0.18, 0.18), STONE_MID, STONE_HI, moss=(rng.random() < 0.5))

    # Tilled dark-loam vegetable garden patch (3 neat raised beds with pixel cabbages & herbs!)
    gx0, gy0 = p(46.2, 11.4)
    dw.rectangle([gx0, gy0, gx0 + 62, gy0 + 48], fill=(*SOIL_DARK, 255), outline=(*ROOT_DARK, 255))
    for row in range(3):
        ry = gy0 + 5 + row * 14
        dw.rectangle([gx0 + 4, ry, gx0 + 58, ry + 9], fill=(*SOIL_MID, 255))
        for col in range(5):
            px_c = gx0 + 10 + col * 10 + rng.randint(-1, 1)
            py_c = ry + 4
            leaf_c = (72, 120, 74, 255) if row != 1 else (106, 138, 78, 255)
            hi_c = (128, 170, 96, 255) if row != 1 else (218, 184, 98, 255)
            dw.ellipse([px_c - 3, py_c - 3, px_c + 3, py_c + 3], fill=leaf_c)
            dw.point((px_c - 1, py_c - 1), fill=hi_c)

    # Small flowerbed box beneath left cottage front window
    fx, fy = p(40.8, 12.2)
    dw.rectangle([fx - 12, fy - 6, fx + 12, fy + 6], fill=(*ROOT_MID, 255), outline=(*ROOT_DARK, 255))
    dw.rectangle([fx - 10, fy - 4, fx + 10, fy + 4], fill=(*MOSS_DARK, 255))
    for ox, col in [(-6, (226, 188, 102, 255)), (0, (190, 166, 224, 255)), (6, (226, 188, 102, 255))]:
        dw.ellipse([fx + ox - 2, fy - 2, fx + ox + 2, fy + 2], fill=col)

    arr = np.asarray(im_rgba)
    return quantize_alpha_rgba(arr[..., :3], arr[..., 3], colors=24, run2=True)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", type=str, default="")
    args = ap.parse_args()

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    cobble = make_clean_cobble_tile()
    plaza = build_plaza_overlay(cobble)
    river = build_river_sheet()
    yard = build_east_yard_overlay(cobble)

    plaza.save(OUT_DIR / "plaza_overlay.png", "PNG")
    river.save(OUT_DIR / "river_water.png", "PNG")
    yard.save(OUT_DIR / "east_yard_overlay.png", "PNG")
    print(f"V9.2 overlays saved: plaza={plaza.size}, river={river.size}, east_yard={yard.size}")

    if args.preview:
        with Image.open(ART_W2 / "ground_meadow_tile.png") as mt:
            tile = mt.convert("RGBA")
        # Composite all 3 over tiled meadow spanning X in [-20,+54], Z in [-20,+20] (1184x640)
        canvas = Image.new("RGBA", (1184, 640), (36, 56, 50, 255))
        for y in range(0, 640, 128):
            for x in range(0, 1184, 128):
                canvas.paste(tile, (x, y))
        canvas.alpha_composite(plaza, (0, 128))      # X=-20 -> 0, Z=-12 -> (-12+20)*16=128
        canvas.alpha_composite(river, (640, 0))      # X=20 -> (20+20)*16=640, Z=-20 -> 0
        canvas.alpha_composite(yard, (864, 320))     # X=34 -> 54*16=864, Z=0 -> 320
        prev = Path(args.preview)
        prev.parent.mkdir(parents=True, exist_ok=True)
        canvas.save(prev, "PNG")
        print(f"Preview saved -> {prev}")


if __name__ == "__main__":
    main()
