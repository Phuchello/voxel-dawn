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
    # Strictly match bright cyan/turquoise streams & ivory foam — NEVER dark slate rock ledges!
    is_opaque = a > 128
    is_cyan_water = (b > r + 24.0) & (g > r + 14.0) & (lum > 105.0)
    is_white_foam = (lum > 158.0) & (b >= r - 2.0)
    return is_opaque & (is_cyan_water | is_white_foam)


def build_waterfall_anim(wf_img: Image.Image, n_frames: int = 4) -> list[Image.Image]:
    """Scroll ONLY real cascading water-curtain pixels downward while keeping rock ledges stationary.
    Uses exact cyclic spacing (fidx * run_len / n_frames) so f0->f1->f2->f3->f0 transitions stay uniform.
    Also breaks the bottom 18 px into irregular whitewater tongues so zero straight horizontal cut appears.
    """
    base = np.asarray(wf_img.convert("RGBA"), dtype=np.uint8)
    water_mask = _extract_water_mask(wf_img)
    h, w = base.shape[:2]
    # Deterministic broken whitewater fade profile along the bottom 18 px
    xs = np.arange(w, dtype=np.float32)
    tongue_depth = (
        8.0
        + np.sin(xs * 0.42) * 4.5
        + np.cos(xs * 0.91 + 1.2) * 3.0
        + np.sin(xs * 1.65) * 2.0
    )
    frames: list[Image.Image] = []
    for fidx in range(n_frames):
        out = base.copy()
        for x in range(w):
            # Scroll each contiguous vertical water run independently with exact cyclic phase!
            col_mask = water_mask[:, x]
            y = 0
            while y < h:
                if not col_mask[y]:
                    y += 1
                    continue
                y0 = y
                while y < h and col_mask[y]:
                    y += 1
                run_len = y - y0
                if run_len >= 8:
                    shift = int(round(fidx * run_len / n_frames))
                    seg = base[y0:y, x, :].copy()
                    out[y0:y, x, :] = np.roll(seg, shift, axis=0)
        # Break bottom horizontal edge into organic falling whitewater tongues (zero diagonal stripes!)
        for y in range(h - 18, h):
            dist_bot = float((h - 1) - y)
            for x in range(w):
                if out[y, x, 3] == 0:
                    continue
                cut = tongue_depth[x]
                if dist_bot < cut * 0.42:
                    out[y, x] = (0, 0, 0, 0)
                elif dist_bot < cut:
                    hval = (((x // 2) * 37 + (y // 2) * 53 + fidx * 19) ^ (x * 13)) & 15
                    keep_thresh = 4 + int((dist_bot - cut * 0.42) / max(1.0, cut * 0.58) * 10)
                    if hval > keep_thresh:
                        out[y, x] = (0, 0, 0, 0)
                    else:
                        out[y, x, 0] = min(255, int(out[y, x, 0]) + 16)
                        out[y, x, 1] = min(255, int(out[y, x, 1]) + 20)
                        out[y, x, 2] = min(255, int(out[y, x, 2]) + 18)
        frames.append(_quantize_alpha(Image.fromarray(out, mode="RGBA"), colors=32))
    return frames


def clean_plunge_pool_interior(pool_img: Image.Image) -> Image.Image:
    """Replace squiggly warm brown mud pixels INSIDE the pool basin with luminance-matched
    real turquoise/deep water colors while preserving outer banks, stones & whitewater foam.
    """
    arr = np.asarray(pool_img.convert("RGBA"), dtype=np.float32).copy()
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    # Elliptical basin interior mask (stays inside outer mossy shoreline while cleaning inner mud rings)
    cx, cy = w * 0.50, h * 0.50
    rx, ry = w * 0.36, h * 0.34
    d = np.hypot((xx - cx) / rx, (yy - cy) / ry)
    interior = (d < 1.0) & (arr[..., 3] > 128)

    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    # Detect warm brown/tan/olive streaks inside water (not bright white foam)
    is_brown = interior & (r >= b - 14.0) & (lum < 156.0) & ((r - g) > -14.0)
    # Catch residual desaturated grey-olive edges of those rings inside the pool center
    is_inner_mud = (d < 0.86) & interior & (b - r < 24.0) & (lum < 138.0)
    mask = is_brown | is_inner_mud

    # Luminance-matched Mentor palette water colors (#102A40 -> #16465A -> #237080 -> #488F99)
    l_m = lum[mask]
    nr = np.where(l_m < 54, 16, np.where(l_m < 82, 22, np.where(l_m < 112, 35, 72)))
    ng = np.where(l_m < 54, 42, np.where(l_m < 82, 70, np.where(l_m < 112, 112, 143)))
    nb = np.where(l_m < 54, 64, np.where(l_m < 82, 90, np.where(l_m < 112, 128, 153)))
    arr[mask, 0] = nr
    arr[mask, 1] = ng
    arr[mask, 2] = nb

    # Softly remove outer sharp corner fringe on top/bottom edges of plunge pool asset
    fade_edge = np.clip((1.0 - np.hypot((xx - cx) / (w * 0.48), (yy - cy) / (h * 0.48))) / 0.18, 0.0, 1.0)
    arr[..., 3] = np.where(arr[..., 3] * fade_edge > 100, 255, 0)
    return _quantize_alpha(Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA"), colors=30)


def build_splash_anim(wf_img: Image.Image, n_frames: int = 4) -> list[Image.Image]:
    """Slice real whitewater spray pixels directly from the base of v93_waterfall_curtain.
    Keeps the bottom 40% foam base anchored (zero horizontal flip flicker) while gently bobbing
    only the upper 60% mist rows across frames.
    """
    arr = np.asarray(wf_img.convert("RGBA"), dtype=np.uint8)
    h, w = arr.shape[:2]
    crop = arr[int(h * 0.78) : h, int(w * 0.08) : int(w * 0.92)].copy()
    base = Image.fromarray(crop, mode="RGBA").resize((48, 24), Image.Resampling.BOX)
    base = _clean_alpha(base, thresh=95)
    b_arr = np.asarray(base, dtype=np.uint8)
    bh = b_arr.shape[0]
    anchor_y = int(round(bh * 0.60))  # upper 60% mist bobs; lower 40% foam base stays stationary!
    yshifts = (0, -1, -2, -1)
    frames: list[Image.Image] = []
    for fidx in range(n_frames):
        cur = b_arr.copy()
        ys = yshifts[fidx % len(yshifts)]
        if ys != 0:
            upper = np.zeros_like(b_arr[:anchor_y])
            dst_start = max(0, ys)
            src_start = max(0, -ys)
            copy_len = anchor_y - max(dst_start, src_start)
            if copy_len > 0:
                upper[dst_start : dst_start + copy_len] = b_arr[src_start : src_start + copy_len]
            cur[:anchor_y] = upper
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
    # Reclaim ~0.12-0.18 MiB RLE headroom while preserving twilight pixel crispness
    return _quantize_alpha(macro, colors=18, run2=True)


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


def build_river_sheets(
    river_shape: dict,
    water_tile: np.ndarray,
    bank_west: Image.Image,
    pool_img: Image.Image,
    rocks_img: Image.Image,
    wf_img: Image.Image,
) -> tuple[Image.Image, Image.Image]:
    """Render ONE continuous scanline-warped river canvas spanning X in [20, 44], Z in [-20, +48]
    (384x1088 px @ 16 px/stud), then slice at z=+20.0 into north [0:640] & south [640:1088] sheets
    for a mathematically zero-seam join past every wide & narrow camera south edge!
    """
    x0, z0, W, H = 20.0, -20.0, 384, 1088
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
    # Runs all the way north to z=-18.5 (ZERO horizontal cutoff at z=-12.8!)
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
        if z_cur < -18.5:
            continue
        sy = r % bh
        sc = int(shore_col[sy])
        src_row = bank_seam_u8[sy]
        blend_w = max(8.0, min(20.0, (xe_px - xw_px) * 0.34))
        # WEST bank: full soil near shore, fading outward into mossy grass tufts!
        dst_start = xw_px - sc
        for sx in range(bw):
            if src_row[sx, 3] == 0:
                continue
            dx_p = dst_start + sx
            if 0 <= dx_p < mid_px + 2:
                in_water_d = float(dx_p - xw_px)
                out_soil_d = float(xw_px - dx_p)
                if in_water_d <= 0.0:
                    # Soften outer brown bank rim into mossy dark-green meadow tufts!
                    if out_soil_d > 14.0:
                        w_a = max(0.0, 1.0 - (out_soil_d - 14.0) / 14.0)
                        if ((dx_p * 7 + r * 11) % 5) < 2 and out_soil_d > 18.0:
                            w_a = 0.0
                    else:
                        w_a = 1.0
                else:
                    w_a = max(0.0, 1.0 - in_water_d / blend_w)
                if w_a > 0.05:
                    col = src_row[sx, :3].astype(np.float32)
                    if out_soil_d > 10.0:
                        moss_t = min(0.75, (out_soil_d - 10.0) / 14.0)
                        col = col * (1.0 - moss_t) + np.array([46.0, 74.0, 62.0]) * moss_t
                    bank_f[r, dx_p, :3] = col
                    bank_f[r, dx_p, 3] = max(bank_f[r, dx_p, 3], w_a * 255.0)
        # EAST bank (mirrored)
        dst_e_end = xe_px + sc
        for sx in range(bw):
            if src_row[sx, 3] == 0:
                continue
            dx_p = dst_e_end - sx
            if mid_px - 2 <= dx_p < W:
                in_water_d = float(xe_px - dx_p)
                out_soil_d = float(dx_p - xe_px)
                if in_water_d <= 0.0:
                    if out_soil_d > 14.0:
                        w_a = max(0.0, 1.0 - (out_soil_d - 14.0) / 14.0)
                        if ((dx_p * 7 + r * 11) % 5) < 2 and out_soil_d > 18.0:
                            w_a = 0.0
                    else:
                        w_a = 1.0
                else:
                    w_a = max(0.0, 1.0 - in_water_d / blend_w)
                if w_a > 0.05:
                    col = src_row[sx, :3].astype(np.float32)
                    if out_soil_d > 10.0:
                        moss_t = min(0.75, (out_soil_d - 10.0) / 14.0)
                        col = col * (1.0 - moss_t) + np.array([46.0, 74.0, 62.0]) * moss_t
                    bank_f[r, dx_p, :3] = col
                    bank_f[r, dx_p, 3] = max(bank_f[r, dx_p, 3], w_a * 255.0)

    # Soft bridge shadow darkening across channel interior under bridge (z = 4.5)
    br_z = np.abs(wz - river_shape["bridge_center_z"])
    br_mask = np.clip((2.4 - br_z) / 1.1, 0.0, 1.0) * np.clip(1.0 - np.abs(wx - 30.8) / 6.2, 0.0, 1.0)
    rgb *= (1.0 - br_mask * 0.42)[..., None]

    canvas = Image.fromarray(np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), alpha]), mode="RGBA")
    canvas.alpha_composite(Image.fromarray(np.clip(bank_f, 0, 255).astype(np.uint8), mode="RGBA"))

    # Layer 3: Composite CLEANED plunge pool seamlessly inside northern basin (soft feathered rim!)
    pool_w, pool_h = pool_img.size
    pool_cx = int(round((river_shape["plunge_pool"]["x"] - x0) * 16.0))
    pool_top = int(round((-19.8 - z0) * 16.0))
    p_arr = np.asarray(pool_img.convert("RGBA"), dtype=np.float32).copy()
    pyy, pxx = np.mgrid[0:pool_h, 0:pool_w].astype(np.float32)
    pd = np.hypot((pxx - pool_w * 0.5) / (pool_w * 0.44), (pyy - pool_h * 0.46) / (pool_h * 0.42))
    pfade = np.clip((1.0 - pd) / 0.25, 0.0, 1.0)
    p_arr[..., 3] = p_arr[..., 3] * pfade
    canvas.alpha_composite(
        Image.fromarray(np.clip(p_arr, 0, 255).astype(np.uint8), mode="RGBA"),
        (pool_cx - pool_w // 2, max(0, pool_top)),
    )

    # Layer 3.5: V9.3.4 Submerged rocks beneath water shimmer + Bridge cast shadow onto water!
    sub_rock = rocks_img.resize((28, 22), Image.Resampling.BOX)
    sub_arr = np.asarray(sub_rock, dtype=np.float32).copy()
    sub_arr[..., 0] *= 0.55
    sub_arr[..., 1] *= 0.78
    sub_arr[..., 2] *= 0.88
    sub_arr[..., 3] *= 0.48
    sub_img = Image.fromarray(np.clip(sub_arr, 0, 255).astype(np.uint8), mode="RGBA")
    sub_flip = sub_img.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    for rx_w, rz_w, flip in [
        (31.2, -10.4, False),
        (28.4, -1.6, True),
        (32.8, 12.6, False),
        (34.2, 23.4, True),
    ]:
        px = int(round((rx_w - x0) * 16.0)) - 14
        py = int(round((rz_w - z0) * 16.0)) - 11
        canvas.alpha_composite(sub_flip if flip else sub_img, (max(0, min(W - 28, px)), max(0, min(H - 22, py))))

    # Real cropped whitewater foam wisps immediately downstream of mid-stream rocks
    wf_arr = np.asarray(wf_img.convert("RGBA"), dtype=np.uint8)
    wh, ww = wf_arr.shape[:2]
    foam_crop = Image.fromarray(wf_arr[int(wh * 0.80) : int(wh * 0.94), int(ww * 0.25) : int(ww * 0.75)], mode="RGBA")
    foam_wisp = foam_crop.resize((22, 8), Image.Resampling.BOX)
    fa = np.asarray(foam_wisp, dtype=np.float32).copy()
    fa[..., 3] *= 0.58
    foam_wisp = Image.fromarray(np.clip(fa, 0, 255).astype(np.uint8), mode="RGBA")

    # Bridge Cast Shadow onto river water directly beneath East Bridge (X in [25.6..36.0], Z in [2.2..6.8])
    c_sh = np.asarray(canvas, dtype=np.float32).copy()
    bx_mask = np.clip(np.minimum((wx - 25.4) / 0.6, (36.2 - wx) / 0.6), 0.0, 1.0)
    bz_mask = np.clip(np.minimum((wz - 2.0) / 0.6, (7.0 - wz) / 0.6), 0.0, 1.0)
    sh_w = bx_mask * bz_mask * (c_sh[..., 3] > 128)
    c_sh[..., 0] *= 1.0 - sh_w * 0.42  # 0.58 cool navy under bridge
    c_sh[..., 1] *= 1.0 - sh_w * 0.38  # 0.62
    c_sh[..., 2] *= 1.0 - sh_w * 0.28  # 0.72
    canvas = Image.fromarray(np.clip(c_sh, 0, 255).astype(np.uint8), mode="RGBA")

    # Layer 4: Stamp REAL v93_mossy_rocks clusters along rapids & bends (+ downstream foam wisps!)
    rock_sm = rocks_img.resize((34, 28), Image.Resampling.BOX)
    rock_flip = rock_sm.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    foam_spots = {(27.0, -7.8), (30.4, -4.6), (34.6, 11.4), (29.8, 25.4)}
    for rx_w, rz_w, flip in [
        (27.0, -7.8, False),
        (30.4, -4.6, True),
        (26.6, 0.2, True),
        (34.6, 11.4, False),
        (30.2, 14.6, True),
        (37.6, 21.8, False),
        (29.8, 25.4, True),
        (35.2, 31.2, False),
    ]:
        px = int(round((rx_w - x0) * 16.0)) - 17
        py = int(round((rz_w - z0) * 16.0)) - 14
        if (rx_w, rz_w) in foam_spots:
            fx = max(0, min(W - 22, px + 6))
            fy = max(0, min(H - 8, py + 24))
            canvas.alpha_composite(foam_wisp, (fx, fy))
        canvas.alpha_composite(rock_flip if flip else rock_sm, (max(0, min(W - 34, px)), max(0, min(H - 28, py))))

    # Quantize ONE unified canvas before slicing at z=+20.0 (row 640) => exact pixel/palette continuity!
    full = _quantize_alpha(canvas, colors=28, run2=True)
    return full.crop((0, 0, W, 640)), full.crop((0, 640, W, H))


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

    # World-space UV modulo ensures pixel-exact tile continuity across z=+18.0 into south road!
    cu = np.floor(wx * 16.0).astype(np.int64) % 128
    cv = np.floor(wz * 16.0).astype(np.int64) % 128
    su = np.floor(wx * 16.0).astype(np.int64) % 48
    sv = np.floor(wz * 16.0).astype(np.int64) % 48

    rgb = np.zeros((H, W, 3), dtype=np.float32)
    alpha = np.zeros((H, W), dtype=np.uint8)

    dirt_m = dirt_sdf > 0.0
    rgb[dirt_m] = soil_tile[sv, su][dirt_m]
    alpha[dirt_m] = 255

    cobble_m = cm > 0.0
    rgb[cobble_m] = cobble_tile[cv, cu][cobble_m]

    # V9.3.4 Worn soil doorsteps directly outside Guild Hall (18.0, -11.2) & Tailor (13.5, 7.6)
    guild_wear = np.clip(1.0 - np.hypot((wx - 18.0) / 2.2, (wz + 11.2) / 1.1), 0.0, 1.0)
    tailor_wear = np.clip(1.0 - np.hypot((wx - 13.5) / 1.9, (wz - 7.6) / 1.0), 0.0, 1.0)
    wear_m = np.maximum(guild_wear, tailor_wear) > 0.35
    if np.any(wear_m):
        rgb[wear_m] = rgb[wear_m] * 0.42 + soil_tile[sv, su][wear_m] * 0.58
        alpha[wear_m] = 255

    # Subtle warm hearthstone bounce directly beneath central Hearth (-10.5, -4.5)
    hd = np.hypot((wx + 10.5) / 1.05, (wz + 4.5) / 0.95)
    warm_w = np.clip((7.6 - hd) / 5.0, 0.0, 1.0) * cobble_m
    rgb[..., 0] = np.clip(rgb[..., 0] + warm_w * 34.0, 0, 255)
    rgb[..., 1] = np.clip(rgb[..., 1] + warm_w * 18.0, 0, 255)
    rgb[..., 2] = np.clip(rgb[..., 2] - warm_w * 8.0, 0, 255)
    soot_w = np.clip((2.2 - hd) / 1.3, 0.0, 1.0) * 0.50
    rgb *= (1.0 - soot_w)[..., None]

    # Feather west border only; keep south border at full opacity for seamless join at z=+18.0!
    west_fade = np.clip((wx - (x0 + 0.8)) / 2.2, 0.0, 1.0)
    alpha = np.where((alpha.astype(np.float32) * west_fade) > 96, 255, 0).astype(np.uint8)
    return _quantize_alpha(
        Image.fromarray(np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), alpha]), mode="RGBA"),
        colors=26,
        run2=True,
    )


def build_south_road_overlay(cobble_tile: np.ndarray, soil_tile: np.ndarray) -> Image.Image:
    """Continuing Old South Village Road past all camera bounds (X in [-14, +10], Z in [+18, +48]).
    Uses world-space UV modulo matching build_plaza_overlay for zero-seam join at z=+18.0!
    """
    x0, z0, W, H = -14.0, 18.0, 384, 480
    xs = x0 + (np.arange(W, dtype=np.float32) + 0.5) / 16.0
    zs = z0 + (np.arange(H, dtype=np.float32) + 0.5) / 16.0
    wx, wz = np.meshgrid(xs, zs)

    main_road = _poly_margin(
        wx,
        wz,
        [(0.6, 17.5, 2.5), (1.4, 22.5, 2.4), (0.6, 28.5, 2.3), (-0.8, 35.5, 2.3), (-1.4, 42.5, 2.4), (-1.0, 48.5, 2.5)],
    )
    sw_spur = _poly_margin(
        wx,
        wz,
        [(-10.4, 24.8, 1.8), (-6.8, 24.4, 1.8), (-1.8, 22.8, 1.9), (1.0, 22.2, 2.0)],
    )
    sdf = _smax(main_road, sw_spur, 1.4)
    wiggle = _edge_wiggle(wx, wz)
    cm = sdf + wiggle * 0.65
    dirt_sdf = cm + 0.95

    cu = np.floor(wx * 16.0).astype(np.int64) % 128
    cv = np.floor(wz * 16.0).astype(np.int64) % 128
    su = np.floor(wx * 16.0).astype(np.int64) % 48
    sv = np.floor(wz * 16.0).astype(np.int64) % 48

    rgb = np.zeros((H, W, 3), dtype=np.float32)
    alpha = np.zeros((H, W), dtype=np.uint8)
    dirt_m = dirt_sdf > 0.0
    rgb[dirt_m] = soil_tile[sv, su][dirt_m]
    alpha[dirt_m] = 255
    cobble_m = cm > 0.0
    rgb[cobble_m] = cobble_tile[cv, cu][cobble_m]

    # V9.3.4 Worn soil doorstep outside SW Homestead gate (-11.0, 24.8)
    sw_wear = np.clip(1.0 - np.hypot((wx + 11.0) / 2.0, (wz - 24.8) / 1.1), 0.0, 1.0) > 0.32
    if np.any(sw_wear):
        rgb[sw_wear] = rgb[sw_wear] * 0.40 + soil_tile[sv, su][sw_wear] * 0.60
        alpha[sw_wear] = 255

    # Softly blend outer dirt edge into muted moss-green meadow tone
    moss_m = dirt_m & (cm < -0.35)
    rgb[moss_m] = rgb[moss_m] * 0.55 + np.array([46.0, 74.0, 62.0]) * 0.45

    return _quantize_alpha(
        Image.fromarray(np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), alpha]), mode="RGBA"),
        colors=24,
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


def build_west_trails_overlay(cobble_tile: np.ndarray, soil_tile: np.ndarray) -> Image.Image:
    """REAL cobble + soil trails connecting Plaza -> Training Yard -> Forge South & Hearth -> Forge East!
    Covers X in [-38, -16], Z in [-16, +12] (352x448 px @ 16 px/stud).
    """
    x0, z0, W, H = -38.0, -16.0, 352, 448
    xs = x0 + (np.arange(W, dtype=np.float32) + 0.5) / 16.0
    zs = z0 + (np.arange(H, dtype=np.float32) + 0.5) / 16.0
    wx, wz = np.meshgrid(xs, zs)

    # Path 1: Plaza West (-16, 4.5) -> Training Yard worn apron (-30.5, 6.0)
    to_train = _poly_margin(wx, wz, [(-16.0, 4.2, 2.0), (-21.5, 5.2, 1.9), (-26.8, 6.0, 2.2), (-31.0, 6.0, 2.6)])
    train_ring = 4.4 - np.hypot((wx + 30.5) / 1.15, (wz - 6.0) / 0.90)
    # Path 2: Training Yard -> Forge South haul path (-29.0, -3.5)
    to_forge_s = _poly_margin(wx, wz, [(-29.5, 2.8, 1.9), (-29.2, -0.5, 2.0), (-29.0, -3.6, 2.6)])
    # Path 3: Hearth / Amber Tree -> Forge East steps (-16.0, -12.0)
    to_forge_e = _poly_margin(wx, wz, [(-16.2, -7.8, 1.8), (-16.4, -10.5, 1.8), (-16.8, -12.2, 2.2)])

    sdf = _smax(_smax(to_train, train_ring, 1.5), _smax(to_forge_s, to_forge_e, 1.2), 1.3)
    wiggle = _edge_wiggle(wx, wz)
    cm = sdf + wiggle * 0.55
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
    cobble_m = cm > 0.25
    rgb[cobble_m] = cobble_tile[cv, cu][cobble_m]

    # V9.3.4 Subtle cart wheel-rut tracks along Forge South haul path (x ~ -29, z in [-3..+4.5])
    in_haul_z = (wz >= -3.0) & (wz <= 4.5)
    rut_l = np.abs(wx - (-29.2 - 0.8 + np.sin(wz * 0.55) * 0.12)) < 0.24
    rut_r = np.abs(wx - (-29.2 + 0.8 + np.sin(wz * 0.55) * 0.12)) < 0.24
    rut_m = in_haul_z & (rut_l | rut_r) & dirt_m
    if np.any(rut_m):
        rgb[rut_m] = soil_tile[sv, su][rut_m] * 0.82

    # Softly blend outer dirt edge into muted moss-green meadow tone
    moss_m = dirt_m & (cm < -0.35)
    rgb[moss_m] = rgb[moss_m] * 0.55 + np.array([46.0, 74.0, 62.0]) * 0.45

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
        if fname == "v93_plunge_pool.png":
            h_im = clean_plunge_pool_interior(h_im)
        h_im.save(OUT_DIR / fname, "PNG")
        loaded[fname] = h_im
        print(f"  harmonized {fname:28s} -> {h_im.size}")

    # 2. Extract real-pixel animation strips (waterfall 4f exact cyclic, splash 4f anchored, water flow 4f, reeds sway 4f)
    for stale in ("v93_waterfall_anim_f4.png", "v93_waterfall_anim_f5.png"):
        stale_p = OUT_DIR / stale
        if stale_p.exists():
            stale_p.unlink()
    wf_frames = build_waterfall_anim(loaded["v93_waterfall_curtain.png"], n_frames=4)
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

    river_ov, river_south_ov = build_river_sheets(
        river_shape,
        water,
        loaded["v93_riverbank_segment.png"],
        loaded["v93_plunge_pool.png"],
        loaded["v93_mossy_rocks.png"],
        loaded["v93_waterfall_curtain.png"],
    )
    plaza_ov = build_plaza_overlay(cobble, soil)
    south_road_ov = build_south_road_overlay(cobble, soil)
    yard_ov = build_east_yard_overlay(cobble, soil)
    west_ov = build_west_trails_overlay(cobble, soil)
    meadow_macro = build_meadow_macro_tile(loaded["v93_river_reeds.png"], loaded["v93_mossy_rocks.png"])

    river_ov.save(OUT_DIR / "v93_river_sheet.png", "PNG")
    river_south_ov.save(OUT_DIR / "v93_river_south_sheet.png", "PNG")
    plaza_ov.save(OUT_DIR / "v93_plaza_overlay.png", "PNG")
    south_road_ov.save(OUT_DIR / "v93_south_road_overlay.png", "PNG")
    yard_ov.save(OUT_DIR / "v93_east_yard_overlay.png", "PNG")
    west_ov.save(OUT_DIR / "v93_west_trails_overlay.png", "PNG")
    meadow_macro.save(OUT_DIR / "meadow_tile_v93.png", "PNG")
    print(
        f"V9.3.3 overlays saved: plaza={plaza_ov.size}, south_road={south_road_ov.size}, "
        f"west={west_ov.size}, river={river_ov.size}, river_south={river_south_ov.size}, "
        f"east_yard={yard_ov.size}, meadow={meadow_macro.size}"
    )

    if args.preview_dir:
        pdir = Path(args.preview_dir)
        pdir.mkdir(parents=True, exist_ok=True)
        # Composite full valley ground preview spanning X in [-38,+54], Z in [-20,+48] (1472x1088)
        canvas = Image.new("RGBA", (1472, 1088), (36, 56, 50, 255))
        for y in range(0, 1088, 256):
            for x in range(0, 1472, 256):
                canvas.paste(meadow_macro, (x, y))
        canvas.alpha_composite(west_ov, (0, 64))         # X=-38 -> 0, Z=-16 -> 64
        canvas.alpha_composite(river_ov, (928, 0))       # X=20 -> 928, Z=-20 -> 0
        canvas.alpha_composite(river_south_ov, (928, 640))  # X=20 -> 928, Z=20 -> 640
        canvas.alpha_composite(plaza_ov, (224, 128))     # X=-24 -> 224, Z=-12 -> 128
        canvas.alpha_composite(south_road_ov, (384, 608))  # X=-14 -> (-14+38)*16=384, Z=18 -> (18+20)*16=608
        canvas.alpha_composite(yard_ov, (1152, 320))     # X=34 -> 1152, Z=0 -> 320
        canvas.save(pdir / "preview_v933_south_continuity.png", "PNG")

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
