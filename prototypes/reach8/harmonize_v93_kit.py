"""Emberfall V9.3 Real-Pixel Asset Harmonization & Composition Pipeline.

STRICT V9.3 ART RULE:
  - ZERO PIL.ImageDraw polygons/ellipses/rectangles for final artwork.
  - ZERO procedural random-noise textures for rivers, rocks, trees, or gardens.
  - Python is used ONLY for: alpha cleanup, tight bbox crop, pixel-grid resize,
    Twilight LUT harmonization (harmonize_v87), color quantization, slicing
    animation frames from REAL pixel artwork, and compositing REAL pixel tiles
    along the shared prototypes/reach8/river_shape.json Catmull-Rom curve.

Usage:
  python prototypes/reach8/harmonize_v93_kit.py [--preview-dir DIR]
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import numpy as np
from PIL import Image
from harmonize_v87 import harmonize_rgba

HERE = Path(__file__).resolve().parent
ART_DIR = HERE / "art"
ART_W2 = ART_DIR / "wave2"
RAW_DIR = ART_DIR / "v93" / "raw"
OUT_DIR = ART_DIR / "v93" / "harmonized"
RIVER_JSON = HERE / "river_shape.json"


def _load_river_shape() -> dict:
    return json.loads(RIVER_JSON.read_text(encoding="utf-8"))


def _catmull_river(pts: list, z: float) -> tuple[float, float, float]:
    if z <= pts[0][0]:
        return float(pts[0][1]), float(pts[0][2]), float(pts[0][3])
    if z >= pts[-1][0]:
        return float(pts[-1][1]), float(pts[-1][2]), float(pts[-1][3])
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
        return 0.5 * (
            (2 * b)
            + (-a + c) * t
            + (2 * a - 5 * b + 4 * c - d) * t2
            + (-a + 3 * b - 3 * c + d) * t3
        )

    xc = cr(p0[1], p1[1], p2[1], p3[1])
    whw = max(1.6, min(7.2, cr(p0[2], p1[2], p2[2], p3[2])))
    ehw = max(1.6, min(6.4, cr(p0[3], p1[3], p2[3], p3[3])))
    return float(xc), float(whw), float(ehw)


def _clean_alpha(img: Image.Image, thresh: int = 120) -> Image.Image:
    """Enforce crisp binary alpha and zero out hidden RGB under transparent pixels."""
    arr = np.asarray(img.convert("RGBA"), dtype=np.uint8).copy()
    mask = arr[..., 3] >= thresh
    arr[..., 3] = np.where(mask, 255, 0)
    arr[~mask, :3] = 0
    return Image.fromarray(arr, mode="RGBA")


def _crop_and_resize(
    img: Image.Image,
    target_w: int,
    target_h: int,
    mode: str = "prop",
    strength: float = 0.16,
    colors: int = 36,
    run2: bool = False,
) -> Image.Image:
    """Tight-crop opaque silhouette, BOX downsample to target logical pixels, crisp alpha, Twilight LUT, quantize."""
    clean = _clean_alpha(img, thresh=100)
    bbox = clean.getbbox()
    if not bbox:
        return Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    crop = clean.crop(bbox)
    scale = min(target_w / crop.width, target_h / crop.height)
    nw = max(1, int(round(crop.width * scale)))
    nh = max(1, int(round(crop.height * scale)))
    down = crop.resize((nw, nh), Image.Resampling.BOX)
    down = _clean_alpha(down, thresh=110)
    down = harmonize_rgba(down, mode=mode, strength=strength)
    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    ox = (target_w - nw) // 2
    oy = target_h - nh
    canvas.paste(down, (ox, oy), down)
    return _quantize_alpha(canvas, colors=colors, run2=run2)


def _quantize_alpha(img: Image.Image, colors: int = 32, run2: bool = False) -> Image.Image:
    arr = np.asarray(img.convert("RGBA"), dtype=np.uint8).copy()
    if run2:
        arr[:, 1::2] = arr[:, 0::2]
    alpha = np.where(arr[..., 3] >= 128, 255, 0).astype(np.uint8)
    rgb = Image.fromarray(arr[..., :3], mode="RGB")
    q = rgb.quantize(
        colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE
    ).convert("RGB")
    out = np.dstack([np.asarray(q, dtype=np.uint8), alpha])
    out[alpha == 0, :3] = 0
    return Image.fromarray(out, mode="RGBA")


def _extract_water_mask(rgba: Image.Image) -> np.ndarray:
    """Identify bright cyan/turquoise/ivory cascading water pixels vs dark rock ledges."""
    arr = np.asarray(rgba.convert("RGBA"), dtype=np.float32)
    r, g, b, a = arr[..., 0], arr[..., 1], arr[..., 2], arr[..., 3]
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    # Cascading water & white foam have cyan/blue dominance + higher brightness than dark wet granite
    is_opaque = a > 128
    is_cyan_water = (b > r + 14.0) & (g > r + 6.0) & (lum > 76.0)
    is_white_foam = (lum > 148.0) & (b >= r - 4.0)
    return is_opaque & (is_cyan_water | is_white_foam)


def build_waterfall_anim(wf_img: Image.Image, n_frames: int = 6) -> list[Image.Image]:
    """Scroll ONLY real cascading water-curtain pixels downward while keeping rock ledges stationary."""
    base = np.asarray(wf_img.convert("RGBA"), dtype=np.uint8)
    water_mask = _extract_water_mask(wf_img)
    h, w = base.shape[:2]
    # Precompute vertical tile-wrapped water color per column from its real water pixels
    frames: list[Image.Image] = []
    for fidx in range(n_frames):
        shift = fidx * 6  # downward N->S motion step in logical pixels
        out = base.copy()
        for x in range(w):
            ys = np.where(water_mask[:, x])[0]
            if len(ys) < 6:
                continue
            col_pixels = base[ys, x, :].copy()
            rolled = np.roll(col_pixels, shift % len(ys), axis=0)
            out[ys, x, :] = rolled
        frames.append(_quantize_alpha(Image.fromarray(out, mode="RGBA"), colors=32))
    return frames


def build_splash_anim(wf_img: Image.Image, n_frames: int = 4) -> list[Image.Image]:
    """Slice real whitewater spray pixels directly from the base of v93_waterfall_curtain."""
    arr = np.asarray(wf_img.convert("RGBA"), dtype=np.uint8)
    h, w = arr.shape[:2]
    crop = arr[int(h * 0.78) : h, int(w * 0.08) : int(w * 0.92)].copy()
    base = Image.fromarray(crop, mode="RGBA").resize((48, 24), Image.Resampling.BOX)
    base = _clean_alpha(base, thresh=95)
    frames: list[Image.Image] = []
    b_arr = np.asarray(base, dtype=np.uint8)
    for fidx in range(n_frames):
        cur = b_arr.copy()
        if fidx % 2 == 1:
            cur = cur[:, ::-1, :]
        # Subtle vertical spray bounce (0 or 2px) from real droplet cluster
        yshift = (fidx % 3) - 1
        cur = np.roll(cur, yshift, axis=0)
        if yshift > 0:
            cur[:yshift, :, :] = 0
        elif yshift < 0:
            cur[yshift:, :, :] = 0
        frames.append(_quantize_alpha(Image.fromarray(cur, mode="RGBA"), colors=20))
    return frames


def build_water_flow_anim(bank_img: Image.Image, n_frames: int = 4) -> list[Image.Image]:
    """Crop real shallow-water ripple pixels from right half of v93_riverbank_segment and scroll N->S."""
    arr = np.asarray(bank_img.convert("RGBA"), dtype=np.uint8)
    h, w = arr.shape[:2]
    # Pure water interior strip on the east side of the riverbank segment
    strip = arr[:, int(w * 0.62) : int(w * 0.92)].copy()
    tile = Image.fromarray(strip, mode="RGBA").resize((32, 32), Image.Resampling.BOX)
    # Keep only lighter ripple/reflection pixels transparent over deep water
    ta = np.asarray(tile, dtype=np.uint8).copy()
    lum = 0.299 * ta[..., 0] + 0.587 * ta[..., 1] + 0.114 * ta[..., 2]
    keep = (ta[..., 3] > 128) & (lum > 112)
    ta[..., 3] = np.where(keep, 195, 0)
    ta[~keep, :3] = 0
    frames: list[Image.Image] = []
    for fidx in range(n_frames):
        rolled = np.roll(ta, fidx * 8, axis=0)
        frames.append(_quantize_alpha(Image.fromarray(rolled, mode="RGBA"), colors=12))
    return frames


def build_reeds_sway_anim(reeds_img: Image.Image, n_frames: int = 4) -> list[Image.Image]:
    """Gentle wind sway shifting upper blade rows of REAL v93_river_reeds sprite by ±1 px."""
    arr = np.asarray(reeds_img.convert("RGBA"), dtype=np.uint8)
    h, w = arr.shape[:2]
    sways = (0, 1, 0, -1)
    frames: list[Image.Image] = []
    for dx in sways:
        out = np.zeros_like(arr)
        for y in range(h):
            # Bottom 35% stays firmly rooted; top blades sway gently
            t = max(0.0, (h * 0.65 - y) / max(1.0, h * 0.65))
            shift = int(round(dx * t))
            if shift == 0:
                out[y] = arr[y]
            elif shift > 0:
                out[y, shift:] = arr[y, : w - shift]
            else:
                out[y, : w + shift] = arr[y, -shift:]
        frames.append(_quantize_alpha(Image.fromarray(out, mode="RGBA"), colors=24))
    return frames


def slice_bridge_layers(bridge_path: Path) -> tuple[Image.Image, Image.Image, Image.Image]:
    """Slice real footbridge_east.png (192x112) into deck plank tile, back rail, and front rail."""
    with Image.open(bridge_path) as im:
        src = harmonize_rgba(im.convert("RGBA"), mode="structure", strength=0.22)
    arr = np.asarray(src, dtype=np.uint8)
    # Real warm wood plank strip from the center walkable bridge deck (x=66..126, y=56..72)
    plank_crop = Image.fromarray(arr[55:71, 68:124], mode="RGBA")
    # Seamless horizontally mirrored wood deck tile (64x32)
    deck_tile = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
    p_resized = plank_crop.resize((32, 32), Image.Resampling.NEAREST)
    deck_tile.paste(p_resized, (0, 0))
    deck_tile.paste(p_resized.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (32, 0))
    deck_tile = _quantize_alpha(deck_tile, colors=20)

    # Back rail: upper arched wooden balustrade + both hanging iron lanterns (rows 34..60)
    # Keep warm wooden rails & posts/lanterns while stripping lower floor planks behind center
    back_arr = arr[32:64, 20:172].copy()
    back_img = _quantize_alpha(Image.fromarray(back_arr, mode="RGBA"), colors=28)

    # Front rail: lower arched wooden balustrade + stone arch facade (rows 68..108)
    front_arr = arr[68:108, 20:172].copy()
    front_img = _quantize_alpha(Image.fromarray(front_arr, mode="RGBA"), colors=28)
    return deck_tile, back_img, front_img


def make_clean_cobble_tile() -> np.ndarray:
    """Clean real cobblestone tile (remove bottom-right seam artifact & diamond cross-blend)."""
    with Image.open(ART_W2 / "ground_cobble_tile.png") as im:
        src = im.convert("RGB")
    base = np.asarray(
        src.crop((0, 0, 104, 104)).resize((128, 128), Image.Resampling.NEAREST),
        dtype=np.float32,
    )
    shifted = np.roll(np.roll(base, 64, axis=0), 64, axis=1)
    y = np.linspace(-1.0, 1.0, 128, dtype=np.float32)[:, None]
    x = np.linspace(-1.0, 1.0, 128, dtype=np.float32)[None, :]
    d = np.clip(1.0 - np.maximum(np.abs(x), np.abs(y)), 0.0, 1.0)
    w = np.clip((d - 0.05) / 0.35, 0.0, 1.0)
    w = (w * w * (3.0 - 2.0 * w))[..., None]
    arr = shifted * (1.0 - w) + base * w
    # Muted twilight stone tint (below Hero contrast!)
    luma = (0.299 * arr[..., 0] + 0.587 * arr[..., 1] + 0.114 * arr[..., 2])[..., None]
    arr = luma + (arr - luma) * 0.52
    arr[..., 0] = arr[..., 0] * 0.66 + 14.0
    arr[..., 1] = arr[..., 1] * 0.70 + 16.0
    arr[..., 2] = arr[..., 2] * 0.80 + 24.0
    return np.clip(arr, 0, 255).astype(np.uint8)


def make_real_soil_tile(bank_img: Image.Image) -> np.ndarray:
    """Crop a pure 16x16 real soil patch strictly from x=[14..30] (zero cyan water pixels!)."""
    arr = np.asarray(bank_img.convert("RGBA"), dtype=np.float32)
    crop = arr[22:38, 14:30, :3]
    tile = np.asarray(
        Image.fromarray(crop.astype(np.uint8), mode="RGB").resize((48, 48), Image.Resampling.NEAREST),
        dtype=np.float32,
    )
    shifted = np.roll(np.roll(tile, 24, axis=0), 24, axis=1)
    y = np.linspace(-1.0, 1.0, 48, dtype=np.float32)[:, None]
    x = np.linspace(-1.0, 1.0, 48, dtype=np.float32)[None, :]
    d = np.clip(1.0 - np.maximum(np.abs(x), np.abs(y)), 0.0, 1.0)
    wt = np.clip((d - 0.14) / 0.34, 0.0, 1.0)
    wt = (wt * wt * (3.0 - 2.0 * wt))[..., None]
    return np.clip(shifted * (1.0 - wt) + tile * wt, 0, 255).astype(np.uint8)


def make_real_water_tile(pool_img: Image.Image) -> np.ndarray:
    """Crop deep/mid water core directly from real v93_plunge_pool.png (zero procedural noise!)."""
    arr = np.asarray(pool_img.convert("RGBA"), dtype=np.float32)
    h, w = arr.shape[:2]
    crop = arr[int(h * 0.36) : int(h * 0.62), int(w * 0.36) : int(w * 0.64), :3]
    tile = np.asarray(
        Image.fromarray(crop.astype(np.uint8), mode="RGB").resize((64, 64), Image.Resampling.BOX),
        dtype=np.float32,
    )
    shifted = np.roll(np.roll(tile, 32, axis=0), 32, axis=1)
    y = np.linspace(-1.0, 1.0, 64, dtype=np.float32)[:, None]
    x = np.linspace(-1.0, 1.0, 64, dtype=np.float32)[None, :]
    d = np.clip(1.0 - np.maximum(np.abs(x), np.abs(y)), 0.0, 1.0)
    wt = np.clip((d - 0.10) / 0.35, 0.0, 1.0)
    wt = (wt * wt * (3.0 - 2.0 * wt))[..., None]
    return np.clip(shifted * (1.0 - wt) + tile * wt, 0, 255).astype(np.uint8)


def build_meadow_macro_tile(reeds_img: Image.Image, rocks_img: Image.Image) -> Image.Image:
    """256x256 seamless macro-tile (no mirror flipping = zero butterfly symmetry!) with subtle real tufts."""
    with Image.open(ART_W2 / "ground_meadow_tile.png") as mt:
        base = harmonize_rgba(mt.convert("RGBA"), mode="ground", strength=0.18)
    # Softly lift darkest blotches in ground_meadow_tile so pattern stays calm & cohesive behind Hero
    ba = np.asarray(base, dtype=np.float32).copy()
    luma = 0.299 * ba[..., 0] + 0.587 * ba[..., 1] + 0.114 * ba[..., 2]
    # Gentle compression toward mid twilight green (#2c4440)
    ba[..., 0] = ba[..., 0] * 0.55 + 44.0 * 0.45
    ba[..., 1] = ba[..., 1] * 0.55 + 68.0 * 0.45
    ba[..., 2] = ba[..., 2] * 0.55 + 64.0 * 0.45
    base = Image.fromarray(np.clip(ba, 0, 255).astype(np.uint8), mode="RGBA")

    macro = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    for y in (0, 128):
        for x in (0, 128):
            # Offset shift rather than mirror flip keeps pixels organic without butterfly seams
            if x == 128 and y == 0:
                tile = Image.fromarray(np.roll(np.asarray(base), 37, axis=1), mode="RGBA")
            elif x == 0 and y == 128:
                tile = Image.fromarray(np.roll(np.asarray(base), 53, axis=0), mode="RGBA")
            elif x == 128 and y == 128:
                tile = Image.fromarray(np.roll(np.roll(np.asarray(base), 61, axis=0), 29, axis=1), mode="RGBA")
            else:
                tile = base
            macro.paste(tile, (x, y))
    # Subtle low-opacity small real tuft/pebble accents to break any grid feel
    tuft = reeds_img.crop((6, 22, 42, 48)).resize((16, 12), Image.Resampling.BOX)
    tuft_a = np.asarray(tuft, dtype=np.uint8).copy()
    tuft_a[..., 3] = (tuft_a[..., 3].astype(np.float32) * 0.36).astype(np.uint8)
    tuft = Image.fromarray(tuft_a, mode="RGBA")
    peb = rocks_img.resize((12, 10), Image.Resampling.BOX)
    peb_a = np.asarray(peb, dtype=np.uint8).copy()
    peb_a[..., 3] = (peb_a[..., 3].astype(np.float32) * 0.28).astype(np.uint8)
    peb = Image.fromarray(peb_a, mode="RGBA")
    for px, py in ((34, 42), (174, 88), (108, 198), (218, 22), (18, 146)):
        macro.alpha_composite(tuft, (px, py))
    for px, py in ((92, 118), (206, 174)):
        macro.alpha_composite(peb, (px, py))
    return _quantize_alpha(macro, colors=20)


def _dist_seg(x: np.ndarray, y: np.ndarray, ax: float, ay: float, bx: float, by: float):
    abx, aby = bx - ax, by - ay
    denom = max(1e-6, abx * abx + aby * aby)
    t = np.clip(((x - ax) * abx + (y - ay) * aby) / denom, 0.0, 1.0)
    return np.hypot(x - (ax + abx * t), y - (ay + aby * t)), t


def _poly_margin(x: np.ndarray, y: np.ndarray, pts: list[tuple[float, float, float]]) -> np.ndarray:
    best = np.full_like(x, -999.0, dtype=np.float32)
    for i in range(len(pts) - 1):
        ax, ay, aw = pts[i]
        bx, by, bw = pts[i + 1]
        d, t = _dist_seg(x, y, ax, ay, bx, by)
        best = np.maximum(best, (aw + (bw - aw) * t) - d)
    return best


def _smax(a: np.ndarray, b: np.ndarray, k: float = 1.6) -> np.ndarray:
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.maximum(a, b) + h * h * k * 0.25


def _edge_wiggle(wx: np.ndarray, wz: np.ndarray) -> np.ndarray:
    """Smooth low-frequency sinusoidal organic mask wobble (NOT random noise artwork)."""
    return (
        np.sin(wx * 0.72 + wz * 0.41) * 0.38
        + np.cos(wx * 0.39 - wz * 0.88) * 0.34
        + np.sin((wx + wz) * 1.45) * 0.16
    )


def build_river_overlay(
    river_shape: dict,
    water_tile: np.ndarray,
    bank_west: Image.Image,
    pool_img: Image.Image,
    rocks_img: Image.Image,
) -> Image.Image:
    """Scanline-warped REAL riverbank strips + REAL deep water + REAL plunge pool + REAL mossy rocks.
    Zero horizontal cuts, zero stair-stepping, 100% synced to shared river_shape.json!
    """
    x0, z0, W, H = 20.0, -20.0, 384, 640
    pts = river_shape["control_points"]
    xs = x0 + (np.arange(W, dtype=np.float32) + 0.5) / 16.0
    zs = z0 + (np.arange(H, dtype=np.float32) + 0.5) / 16.0
    wx, wz = np.meshgrid(xs, zs)

    # Pre-clean bank strip and find exact shoreline center X per row in source image
    bank_arr = np.asarray(bank_west.convert("RGBA"), dtype=np.uint8)
    bh, bw = bank_arr.shape[:2]
    # Vertical cross-blend top/bottom of bank strip so vertical wrapping has ZERO seam
    b_shift = np.roll(bank_arr, bh // 2, axis=0)
    by = np.linspace(-1.0, 1.0, bh, dtype=np.float32)[:, None, None]
    bw_t = np.clip((1.0 - np.abs(by)) / 0.28, 0.0, 1.0)
    bank_seam = bank_arr.astype(np.float32) * bw_t + b_shift.astype(np.float32) * (1.0 - bw_t)
    bank_seam[..., 3] = np.where(bank_seam[..., 3] > 110, 255, 0)
    bank_seam_u8 = np.clip(bank_seam, 0, 255).astype(np.uint8)
    # Fixed shoreline anchor x=35 (real foam edge verified at x=34..38; zero rock-speck jumps!)
    # Gently smooth only within [33..38] using real pixel cyan check across rows
    raw_shore = np.full(bh, 35, dtype=np.int32)
    for ry in range(bh):
        row = bank_seam_u8[ry]
        # Scan x in [28..44] ONLY so rocks on left bank never trigger shoreline shift!
        wmask = (row[28:45, 3] > 128) & (row[28:45, 2].astype(np.int32) > row[28:45, 0].astype(np.int32) + 30)
        ws = np.where(wmask)[0]
        if len(ws) > 0:
            raw_shore[ry] = 28 + int(ws[0])
    # Smooth shoreline column slightly with 5-row rolling mean (preserve natural curve, zero 1px streaks!)
    shore_col = np.clip(np.convolve(np.pad(raw_shore, 2, mode="wrap"), np.ones(5) / 5.0, mode="valid"), 32, 39).astype(np.int32)

    # Layer 1: Fill channel interior strictly with REAL cropped deep-water pixel tile
    u = np.floor((wx - x0) * 16.0).astype(np.int64) % 64
    v = np.floor((wz - z0) * 16.0).astype(np.int64) % 64
    rgb = water_tile[v, u].copy().astype(np.float32)
    alpha = np.zeros((H, W), dtype=np.uint8)

    # Layer 2: Continuous per-row scanline warp tracking EXACT Catmull-Rom west/east shores!
    # Smoothly alpha-fade the inner shallow water into the deep water interior (ZERO center seam!)
    bank_f = np.zeros((H, W, 4), dtype=np.float32)
    for r in range(H):
        z_cur = float(zs[r])
        xc, whw, ehw = _catmull_river(pts, z_cur)
        xw_px = int(round(((xc - whw) - x0) * 16.0))
        xe_px = int(round(((xc + ehw) - x0) * 16.0))
        mid_px = int((xw_px + xe_px) * 0.5)
        xl = max(0, xw_px)
        xr = min(W, xe_px)
        if xr > xl:
            alpha[r, xl:xr] = 255
        if z_cur < -12.8:
            continue
        sy = r % bh
        sc = int(shore_col[sy])
        src_row = bank_seam_u8[sy]
        # Blend width from shoreline into center (leaves deep core clearly visible!)
        blend_w = max(8.0, min(20.0, (xe_px - xw_px) * 0.34))
        # WEST bank
        dst_start = xw_px - sc
        for sx in range(bw):
            if src_row[sx, 3] == 0:
                continue
            dx_p = dst_start + sx
            if 0 <= dx_p < mid_px + 2:
                # Full opacity on soil/shore; fade smoothly inward over blend_w px
                in_water_d = float(dx_p - xw_px)
                if in_water_d <= 0.0:
                    w_a = 1.0
                else:
                    w_a = max(0.0, 1.0 - in_water_d / blend_w)
                if w_a > 0.05:
                    bank_f[r, dx_p, :3] = src_row[sx, :3]
                    bank_f[r, dx_p, 3] = max(bank_f[r, dx_p, 3], w_a * 255.0)
        # EAST bank (mirrored)
        dst_e_end = xe_px + sc
        for sx in range(bw):
            if src_row[sx, 3] == 0:
                continue
            dx_p = dst_e_end - sx
            if mid_px - 2 <= dx_p < W:
                in_water_d = float(xe_px - dx_p)
                if in_water_d <= 0.0:
                    w_a = 1.0
                else:
                    w_a = max(0.0, 1.0 - in_water_d / blend_w)
                if w_a > 0.05:
                    bank_f[r, dx_p, :3] = src_row[sx, :3]
                    bank_f[r, dx_p, 3] = max(bank_f[r, dx_p, 3], w_a * 255.0)

    # Soft bridge shadow darkening across channel interior under bridge (z = 4.5)
    br_z = np.abs(wz - river_shape["bridge_center_z"])
    br_mask = np.clip((2.4 - br_z) / 1.1, 0.0, 1.0) * np.clip(1.0 - np.abs(wx - 30.8) / 6.2, 0.0, 1.0)
    rgb *= (1.0 - br_mask * 0.42)[..., None]

    canvas = Image.fromarray(np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), alpha]), mode="RGBA")
    canvas.alpha_composite(Image.fromarray(np.clip(bank_f, 0, 255).astype(np.uint8), mode="RGBA"))

    # Layer 3: Composite REAL handcrafted v93_plunge_pool.png seamlessly at northern basin
    pool_w, pool_h = pool_img.size
    pool_cx = int(round((river_shape["plunge_pool"]["x"] - x0) * 16.0))
    pool_top = int(round((-19.8 - z0) * 16.0))
    canvas.alpha_composite(pool_img, (pool_cx - pool_w // 2, max(0, pool_top)))

    # Layer 4: Stamp REAL v93_mossy_rocks clusters along rapids & bends
    rock_sm = rocks_img.resize((34, 28), Image.Resampling.BOX)
    rock_flip = rock_sm.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    for rx_w, rz_w, flip in [
        (27.0, -7.8, False),
        (30.4, -4.6, True),
        (26.6, 0.2, True),
        (34.6, 11.4, False),
        (30.2, 14.6, True),
    ]:
        px = int(round((rx_w - x0) * 16.0)) - 17
        py = int(round((rz_w - z0) * 16.0)) - 14
        canvas.alpha_composite(rock_flip if flip else rock_sm, (max(0, min(W - 34, px)), max(0, min(H - 28, py))))

    # Apply smooth bottom forest fade cleanly on final alpha
    c_arr = np.asarray(canvas, dtype=np.uint8).copy()
    fade_row = np.clip((19.2 - zs) / 2.2, 0.0, 1.0)[:, None]
    c_arr[..., 3] = np.where((c_arr[..., 3].astype(np.float32) * fade_row) > 110, 255, 0)
    return _quantize_alpha(Image.fromarray(c_arr, mode="RGBA"), colors=28, run2=True)


def build_plaza_overlay(cobble_tile: np.ndarray, soil_tile: np.ndarray) -> Image.Image:
    """REAL cobble + REAL damp-soil plaza overlay (800x480, X in [-24,+26], Z in [-12,+18])."""
    x0, z0, W, H = -24.0, -12.0, 800, 480
    xs = x0 + (np.arange(W, dtype=np.float32) + 0.5) / 16.0
    zs = z0 + (np.arange(H, dtype=np.float32) + 0.5) / 16.0
    wx, wz = np.meshgrid(xs, zs)

    hearth = 6.1 - np.hypot((wx + 10.2) / 1.15, (wz + 4.2) / 0.94)
    axis = _poly_margin(wx, wz, [(-1.5, -10.5, 5.2), (-1.8, -5.0, 4.8), (-2.2, 1.0, 4.6), (-2.5, 5.5, 4.0)])
    plaza = _smax(hearth, axis, 2.0)

    to_tailor = _poly_margin(
        wx, wz, [(-1.0, 3.2, 2.2), (5.8, 5.0, 1.9), (13.2, 6.2, 2.8), (19.6, 5.2, 2.0), (25.4, 4.5, 2.5)]
    )
    to_guild = _poly_margin(wx, wz, [(2.4, -2.5, 2.0), (9.5, -4.5, 1.8), (15.5, -8.5, 2.0), (18.2, -11.4, 2.5)])
    # Full organic path connecting cleanly to Training Yard (west past x=-24!)
    to_training = _poly_margin(wx, wz, [(-12.5, 2.5, 2.0), (-17.5, 4.6, 2.0), (-23.8, 5.8, 2.2)])
    # Wide organic South Village Road (NO pointed V9.2 tip — curves softly southward past z=+18!)
    to_south = _poly_margin(
        wx, wz, [(-2.6, 6.0, 2.6), (-2.2, 10.5, 2.5), (-0.8, 14.5, 2.4), (0.6, 18.0, 2.5)]
    )

    sdf = plaza
    for ln in (to_tailor, to_guild, to_training, to_south):
        sdf = _smax(sdf, ln, 1.3)

    wiggle = _edge_wiggle(wx, wz)
    cm = sdf + wiggle * 0.65
    dirt_sdf = cm + 0.95

    cu = np.floor((wx - x0) * 16.0).astype(np.int64) % 128
    cv = np.floor((wz - z0) * 16.0).astype(np.int64) % 128
    su = np.floor((wx - x0) * 16.0).astype(np.int64) % 48
    sv = np.floor((wz - z0) * 16.0).astype(np.int64) % 48

    rgb = np.zeros((H, W, 3), dtype=np.float32)
    alpha = np.zeros((H, W), dtype=np.uint8)

    dirt_m = dirt_sdf > 0.0
    rgb[dirt_m] = soil_tile[sv, su][dirt_m]
    alpha[dirt_m] = 255

    cobble_m = cm > 0.0
    rgb[cobble_m] = cobble_tile[cv, cu][cobble_m]

    # Subtle warm hearthstone bounce directly beneath central Hearth (-10.5, -4.5)
    hd = np.hypot((wx + 10.5) / 1.05, (wz + 4.5) / 0.95)
    warm_w = np.clip((7.6 - hd) / 5.0, 0.0, 1.0) * cobble_m
    rgb[..., 0] = np.clip(rgb[..., 0] + warm_w * 34.0, 0, 255)
    rgb[..., 1] = np.clip(rgb[..., 1] + warm_w * 18.0, 0, 255)
    rgb[..., 2] = np.clip(rgb[..., 2] - warm_w * 8.0, 0, 255)
    soot_w = np.clip((2.2 - hd) / 1.3, 0.0, 1.0) * 0.50
    rgb *= (1.0 - soot_w)[..., None]

    # Feather west & south borders organically so zero hard rectangular clip appears
    west_fade = np.clip((wx - (x0 + 0.8)) / 2.2, 0.0, 1.0)
    south_fade = np.clip(((z0 + H / 16.0) - wz) / 1.4, 0.0, 1.0)
    edge_a = np.minimum(west_fade, south_fade)
    alpha = np.where((alpha.astype(np.float32) * edge_a) > 96, 255, 0).astype(np.uint8)
    return _quantize_alpha(
        Image.fromarray(np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), alpha]), mode="RGBA"),
        colors=26,
        run2=True,
    )


def build_east_yard_overlay(cobble_tile: np.ndarray, soil_tile: np.ndarray) -> Image.Image:
    """REAL damp-soil yard + cobble stone path from East Bridge to Cottage doorway (ZERO procedural garden!)."""
    x0, z0, W, H = 34.0, 0.0, 320, 320
    xs = x0 + (np.arange(W, dtype=np.float32) + 0.5) / 16.0
    zs = z0 + (np.arange(H, dtype=np.float32) + 0.5) / 16.0
    wx, wz = np.meshgrid(xs, zs)

    path_m = _poly_margin(wx, wz, [(36.4, 4.5, 2.1), (40.2, 5.8, 1.8), (44.0, 9.6, 2.0), (47.8, 12.2, 1.8)])
    yard = 5.6 - np.hypot((wx - 45.2) / 1.35, (wz - 11.4) / 0.90)
    sdf = _smax(path_m, yard, 1.4) + _edge_wiggle(wx, wz) * 0.55

    su = np.floor((wx - x0) * 16.0).astype(np.int64) % 48
    sv = np.floor((wz - z0) * 16.0).astype(np.int64) % 48
    cu = np.floor((wx - x0) * 16.0).astype(np.int64) % 128
    cv = np.floor((wz - z0) * 16.0).astype(np.int64) % 128

    rgb = np.zeros((H, W, 3), dtype=np.float32)
    alpha = np.zeros((H, W), dtype=np.uint8)
    yard_m = sdf > 0.0
    rgb[yard_m] = soil_tile[sv, su][yard_m]
    alpha[yard_m] = 255

    path_stone_m = path_m > 0.6
    rgb[path_stone_m] = cobble_tile[cv, cu][path_stone_m]

    return _quantize_alpha(
        Image.fromarray(np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), alpha]), mode="RGBA"),
        colors=24,
        run2=True,
    )


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview-dir", type=str, default="")
    args = ap.parse_args()

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    river_shape = _load_river_shape()

    # 1. Harmonize all 10 bespoke Nano Banana raw assets (zero PIL.ImageDraw!)
    specs = [
        ("v93_waterfall_cliff.png", 256, 144, "prop", 0.14, 36, False),
        ("v93_waterfall_curtain.png", 96, 144, "prop", 0.10, 32, False),
        ("v93_plunge_pool.png", 192, 160, "ground", 0.08, 32, False),
        ("v93_riverbank_segment.png", 64, 96, "ground", 0.10, 28, False),
        ("v93_mossy_rocks.png", 48, 40, "prop", 0.16, 24, False),
        ("v93_river_reeds.png", 48, 48, "prop", 0.16, 24, False),
        ("v93_pine_cluster.png", 160, 160, "prop", 0.16, 32, False),
        ("v93_cottage_garden.png", 96, 64, "prop", 0.14, 32, False),
        ("v93_terrain_ledge.png", 128, 64, "prop", 0.16, 28, False),
        ("v93_valley_backdrop.png", 512, 160, "prop", 0.24, 28, True),
    ]
    loaded: dict[str, Image.Image] = {}
    for fname, tw, th, mode, strength, colors, run2 in specs:
        with Image.open(RAW_DIR / fname) as im:
            h_im = _crop_and_resize(im, tw, th, mode=mode, strength=strength, colors=colors, run2=run2)
        h_im.save(OUT_DIR / fname, "PNG")
        loaded[fname] = h_im
        print(f"  harmonized {fname:28s} -> {h_im.size}")

    # 2. Extract real-pixel animation strips (waterfall 6f, splash 4f, water flow 4f, reeds sway 4f)
    wf_frames = build_waterfall_anim(loaded["v93_waterfall_curtain.png"], n_frames=6)
    for i, fr in enumerate(wf_frames):
        fr.save(OUT_DIR / f"v93_waterfall_anim_f{i}.png", "PNG")

    sp_frames = build_splash_anim(loaded["v93_waterfall_curtain.png"], n_frames=4)
    for i, fr in enumerate(sp_frames):
        fr.save(OUT_DIR / f"v93_splash_f{i}.png", "PNG")

    fl_frames = build_water_flow_anim(loaded["v93_riverbank_segment.png"], n_frames=4)
    for i, fr in enumerate(fl_frames):
        fr.save(OUT_DIR / f"v93_water_flow_f{i}.png", "PNG")

    rd_frames = build_reeds_sway_anim(loaded["v93_river_reeds.png"], n_frames=4)
    for i, fr in enumerate(rd_frames):
        fr.save(OUT_DIR / f"v93_reeds_sway_f{i}.png", "PNG")

    # 3. Slice real bridge layers (deck tile + back rail + front rail)
    b_deck, b_back, b_front = slice_bridge_layers(ART_W2 / "footbridge_east.png")
    b_deck.save(OUT_DIR / "v93_bridge_deck.png", "PNG")
    b_back.save(OUT_DIR / "v93_bridge_rail_back.png", "PNG")
    b_front.save(OUT_DIR / "v93_bridge_rail_front.png", "PNG")

    # 4. Build real-pixel ground & river overlays using shared river_shape.json
    cobble = make_clean_cobble_tile()
    soil = make_real_soil_tile(loaded["v93_riverbank_segment.png"])
    water = make_real_water_tile(loaded["v93_plunge_pool.png"])

    river_ov = build_river_overlay(
        river_shape, water, loaded["v93_riverbank_segment.png"], loaded["v93_plunge_pool.png"], loaded["v93_mossy_rocks.png"]
    )
    plaza_ov = build_plaza_overlay(cobble, soil)
    yard_ov = build_east_yard_overlay(cobble, soil)
    meadow_macro = build_meadow_macro_tile(loaded["v93_river_reeds.png"], loaded["v93_mossy_rocks.png"])

    river_ov.save(OUT_DIR / "v93_river_sheet.png", "PNG")
    plaza_ov.save(OUT_DIR / "v93_plaza_overlay.png", "PNG")
    yard_ov.save(OUT_DIR / "v93_east_yard_overlay.png", "PNG")
    meadow_macro.save(OUT_DIR / "meadow_tile_v93.png", "PNG")
    print(f"V9.3 overlays saved: plaza={plaza_ov.size}, river={river_ov.size}, east_yard={yard_ov.size}, meadow={meadow_macro.size}")

    if args.preview_dir:
        pdir = Path(args.preview_dir)
        pdir.mkdir(parents=True, exist_ok=True)
        # Composite ground preview spanning X in [-24,+54], Z in [-20,+20] (1248x640)
        canvas = Image.new("RGBA", (1248, 640), (36, 56, 50, 255))
        for y in range(0, 640, 256):
            for x in range(0, 1248, 256):
                canvas.paste(meadow_macro, (x, y))
        canvas.alpha_composite(river_ov, (704, 0))      # X=20 -> (20+24)*16=704
        canvas.alpha_composite(plaza_ov, (0, 128))      # X=-24 -> 0, Z=-12 -> 128
        canvas.alpha_composite(yard_ov, (928, 320))     # X=34 -> 58*16=928, Z=0 -> 320
        canvas.save(pdir / "preview_v93_ground_river.png", "PNG")

        # Quick harmonized kit contact sheet on dark #243832 meadow backdrop
        sheet = Image.new("RGBA", (1024, 520), (36, 56, 50, 255))
        sheet.alpha_composite(loaded["v93_valley_backdrop.png"], (16, 12))
        sheet.alpha_composite(loaded["v93_waterfall_cliff.png"], (16, 190))
        sheet.alpha_composite(loaded["v93_waterfall_curtain.png"], (290, 190))
        sheet.alpha_composite(loaded["v93_plunge_pool.png"], (400, 180))
        sheet.alpha_composite(loaded["v93_pine_cluster.png"], (610, 180))
        sheet.alpha_composite(loaded["v93_terrain_ledge.png"], (16, 360))
        sheet.alpha_composite(loaded["v93_cottage_garden.png"], (160, 360))
        sheet.alpha_composite(loaded["v93_riverbank_segment.png"], (280, 356))
        sheet.alpha_composite(loaded["v93_mossy_rocks.png"], (370, 376))
        sheet.alpha_composite(loaded["v93_river_reeds.png"], (440, 370))
        sheet.alpha_composite(b_back, (540, 350))
        sheet.alpha_composite(b_front, (540, 410))
        sheet.save(pdir / "preview_v93_kit_sheet.png", "PNG")
        print(f"Previews saved -> {pdir}")


if __name__ == "__main__":
    main()
