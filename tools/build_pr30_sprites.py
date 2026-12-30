#!/usr/bin/env python3
"""Build PR #30 upgraded sprite atlases for Voxel Dawn (Package A).

Sources (read-only):
  - build/VD-Combat-01/Pilgrim.png   -> mob_walker (32f, 64x64, 1px gutter)
  - build/VD-Combat-01/Wolf.png      -> mob_runner (32f, 96x64, 1px gutter)
  - build/VD-Combat-01/Warden.png    -> mob_boss_crimson_warden idle/idle_phase2 (16f, 128x128)
  - User-uploaded Nano Banana 3 Boss action sheets (de-AI'd onto exact 20-color Warden palette,
    fixed Rain weapon-flip bug, watermark masked, JPEG fringe stripped, crisp 1px #0A0812 outline,
    and upgraded with hand-crafted pixel VFX smear/impact/shard/ash frames -> 82 total Boss frames).

Outputs inside this worktree:
  - assets/sprites/package_a/atlas_walker_nightfiend.png        (512x512, 32f)
  - assets/sprites/package_a/atlas_runner_crawler.png           (1024x512, 32f)
  - assets/sprites/package_a/atlas_boss_crimson_warden_states.png (1024x1024, 42f)
  - assets/sprites/package_a/atlas_boss_crimson_warden_combat.png (1024x1024, 40f)
  - assets/sprites/package_a/atlas_manifest.json (updated)
  - docs/assets/preview_pr30_warden_deai_sheets.png (2x QA contact sheet on #1C2130)
"""

from __future__ import annotations

import json
import math
import os
import random
import sys
from collections import deque
from pathlib import Path
from typing import Any

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

PIXEL_FIXER_DIR = os.environ.get("VOXEL_DAWN_PIXEL_FIXER_DIR", "").strip()
if PIXEL_FIXER_DIR and Path(PIXEL_FIXER_DIR).is_dir():
    sys.path.insert(0, PIXEL_FIXER_DIR)

try:
    from pixelfixer import detect as _pf_detect
    from pixelfixer.reconstruct import reconstruct as _pf_reconstruct

    HAS_PIXEL_FIXER = True
except ImportError:
    _pf_detect = None
    _pf_reconstruct = None
    HAS_PIXEL_FIXER = False

ROOT = Path(__file__).resolve().parents[1]
COMBAT01_DIR = Path(
    os.environ.get("VOXEL_DAWN_COMBAT01_DIR", str(ROOT / "build" / "VD-Combat-01"))
)
UPLOADED_DIR = Path(
    os.environ.get("VOXEL_DAWN_UPLOADED_DIR", str(ROOT / "build" / "user_uploaded"))
)
SLAM_JPG = UPLOADED_DIR / "media_1798605270518_8f67b6ec.jpg"
CHARGE_RAIN_JPG = UPLOADED_DIR / "media_1798605270205_89dd90a4.jpg"
PKG_A_DIR = ROOT / "assets" / "sprites" / "package_a"
VIDEO_STRIP_DIR = PKG_A_DIR / "video_strips"
NB_RAW_DIR = Path(
    os.environ.get("VOXEL_DAWN_NB_RAW_DIR", str(ROOT / "build" / "NanoBanana-BossVFX" / "raw"))
)


def _resolve_video_strip(filename: str) -> Path:
    """Prefer repo-tracked strips under assets/sprites/package_a/video_strips/."""
    repo_strip = VIDEO_STRIP_DIR / filename
    if repo_strip.exists():
        return repo_strip
    return NB_RAW_DIR / filename


def _display_rel_path(path: Path) -> str:
    try:
        return path.resolve().relative_to(ROOT.resolve()).as_posix()
    except ValueError:
        return path.name


NB_IDLE_VIDEO_STRIP = _resolve_video_strip("14_warden_idle_video_10f_128.png")
NB_WALK_PNG = NB_RAW_DIR / "15_warden_walk_8f.png"
NB_WALK_VIDEO_STRIP = _resolve_video_strip("15_warden_walk_video_8f_128.png")
NB_INTRO_PNG = NB_RAW_DIR / "16_warden_intro_8f.png"
NB_DEATH_PNG = NB_RAW_DIR / "17_warden_death_8f.png"
NB_SLAM_PNG = NB_RAW_DIR / "18_warden_slam_8f.png"
NB_CR_PNG = NB_RAW_DIR / "19_warden_charge_rain_8f.png"
NB_MASTER_P1 = NB_RAW_DIR / "warden_master_ref.png"
NB_MASTER_P2 = NB_RAW_DIR / "warden_master_p2_ref.png"
NB_PILGRIM_REF = NB_RAW_DIR / "pilgrim_master_ref.png"
NB_WOLF_REF = NB_RAW_DIR / "wolf_master_ref.png"
NB_PILGRIM_IW = NB_RAW_DIR / "20_pilgrim_idle_walk_8f.png"
NB_PILGRIM_CAST = NB_RAW_DIR / "21_pilgrim_cast_orb_8f.png"
NB_PILGRIM_HD = NB_RAW_DIR / "22_pilgrim_hit_death_8f.png"
NB_WOLF_IR = NB_RAW_DIR / "23_wolf_idle_run_8f.png"
NB_WOLF_RUN_VIDEO_STRIP = _resolve_video_strip("23_wolf_run_video_8f_96x64.png")
NB_WOLF_ATK = NB_RAW_DIR / "24_wolf_pounce_attack_8f.png"
NB_WOLF_HD = NB_RAW_DIR / "25_wolf_hit_death_8f.png"

MANIFEST_PATH = PKG_A_DIR / "atlas_manifest.json"
PREVIEW_PATH = ROOT / "docs" / "assets" / "preview_pr30_warden_deai_sheets.png"
ARTIFACT_PREVIEW_PATH = Path(
    os.environ.get("VOXEL_DAWN_ARTIFACT_DIR", str(ROOT / "build" / "previews"))
) / "preview_pr30_warden_deai_sheets.png"

GUTTER = 1
BOSS_CELL = 128
BOSS_FEET_X = 64
BOSS_FEET_Y = 120
OUTLINE_RGB = (10, 8, 18)  # #0A0812 from Warden.png

# Exact palette helper colors (all present in VD-Combat-01/Warden.png!)
C_WHITE_GOLD = (255, 243, 204, 255)  # #FFF3CC
C_BRIGHT_GOLD = (255, 243, 139, 255)  # #FFF38B
C_SOLAR_GOLD = (255, 223, 53, 255)  # #FFDF35
C_WARM_GOLD = (255, 201, 94, 255)  # #FFC95E
C_BRONZE = (227, 164, 69, 255)  # #E3A445
C_ORANGE = (255, 139, 38, 255)  # #FF8B26
C_VERMILION = (255, 69, 32, 255)  # #FF4520
C_CRIMSON_HI = (223, 34, 66, 255)  # #DF2242
C_CRIMSON = (184, 23, 58, 255)  # #B8173A
C_DARK_CRIM = (137, 15, 48, 255)  # #890F30
C_WINE = (91, 16, 41, 255)  # #5B1029
C_OUTLINE = (10, 8, 18, 255)  # #0A0812


def extract_palette(img: Image.Image) -> np.ndarray:
    arr = np.array(img.convert("RGBA"))
    op = arr[arr[:, :, 3] > 128][:, :3]
    uniq = np.unique(op.reshape(-1, 3), axis=0)
    return uniq.astype(np.float32)


def is_magenta_jpeg(r: int, g: int, b: int) -> bool:
    return r >= 132 and b >= 132 and g <= 128 and (r - g) >= 50 and (b - g) >= 50


def chroma_key_cell(cell_rgb: Image.Image, mask_watermark: bool = False, wm_box: int = 195) -> Image.Image:
    rgba = cell_rgb.convert("RGBA")
    arr = np.array(rgba)
    h, w = arr.shape[:2]

    if mask_watermark:
        arr[max(0, h - wm_box) :, max(0, w - wm_box) :, :] = (255, 0, 255, 255)

    R = arr[:, :, 0].astype(np.int16)
    G = arr[:, :, 1].astype(np.int16)
    B = arr[:, :, 2].astype(np.int16)
    mag = (R >= 132) & (B >= 132) & (G <= 128) & ((R - G) >= 50) & ((B - G) >= 50)

    visited = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        for y in (0, h - 1):
            if mag[y, x] and not visited[y, x]:
                visited[y, x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if mag[y, x] and not visited[y, x]:
                visited[y, x] = True
                q.append((x, y))

    while q:
        cx, cy = q.popleft()
        arr[cy, cx, 3] = 0
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[ny, nx] and mag[ny, nx]:
                visited[ny, nx] = True
                q.append((nx, ny))

    # Clear enclosed magenta pockets (inside sun-disc halo spokes, cape gaps, etc.)
    enclosed_mag = (R >= 165) & (B >= 165) & (G <= 90) & ((R - G) >= 95) & ((B - G) >= 95)
    arr[enclosed_mag, 3] = 0

    # Two-pass JPEG pink fringe stripping on border pixels touching transparency
    for _ in range(2):
        alpha = arr[:, :, 3]
        trans = alpha == 0
        touch = np.zeros_like(trans)
        touch[:-1, :] |= trans[1:, :]
        touch[1:, :] |= trans[:-1, :]
        touch[:, :-1] |= trans[:, 1:]
        touch[:, 1:] |= trans[:, :-1]
        R = arr[:, :, 0].astype(np.int16)
        G = arr[:, :, 1].astype(np.int16)
        B = arr[:, :, 2].astype(np.int16)
        fringe = (~trans) & touch & (R - G >= 35) & (B - G >= 35) & (B >= 75)
        arr[fringe, 3] = 0
        # Slight purple/pink cast clamp on remaining edge pixels
        soft_fringe = (~trans) & touch & (R > G + 24) & (B > G + 28) & (B > R - 20)
        cap = np.minimum(R, B) - 32
        arr[soft_fringe, 0] = np.clip(np.minimum(R[soft_fringe], np.maximum(G[soft_fringe], cap[soft_fringe])), 0, 255)
        arr[soft_fringe, 2] = np.clip(np.minimum(B[soft_fringe], np.maximum(G[soft_fringe], cap[soft_fringe])), 0, 255)

    return Image.fromarray(arr, mode="RGBA")


def detect_sheet_step(
    raw_rgb_sample: Image.Image,
    keyed_sample: Image.Image,
    target_h: float,
    label: str = "",
) -> tuple[float, float] | None:
    if not HAS_PIXEL_FIXER or _pf_detect is None:
        return None
    kbb = keyed_sample.getbbox()
    if not kbb:
        return None
    fg_h = max(1, kbb[3] - kbb[1])
    det = _pf_detect(np.array(raw_rgb_sample.convert("RGBA")))
    sx = float(det["step_x"])
    sy = float(det["step_y"])
    aspect = sx / max(sy, 1e-6)
    est_rec_h = fg_h / max(sy, 1e-6)
    if sx < 1.5 or sy < 1.5 or not (0.78 <= aspect <= 1.28) or est_rec_h < target_h * 0.92:
        print(
            f"[pixel-art-fixer] {label}: guard rejected step=({sx:.2f},{sy:.2f}) "
            f"est_h={est_rec_h:.1f} vs target={target_h:.1f} -> LANCZOS fallback"
        )
        return None
    print(
        f"[pixel-art-fixer] {label}: locked step=({sx:.2f},{sy:.2f}) "
        f"est_h={est_rec_h:.1f} (consensus={det.get('consensus')})"
    )
    return (sx, sy)


def reconstruct_keyed_cell(
    cell_rgba: Image.Image,
    grid_step: tuple[float, float] | None,
) -> Image.Image:
    if grid_step is None or not HAS_PIXEL_FIXER or _pf_reconstruct is None:
        return cell_rgba
    sx, sy = grid_step
    arr = np.array(cell_rgba.convert("RGBA")).copy()
    # Fill transparent pixels with OUTLINE_RGB (#0A0812) so 5-bit mode voting inside
    # pixelfixer.reconstruct never leaks chroma-key magenta onto opaque boundary cells.
    arr[arr[:, :, 3] == 0, :3] = OUTLINE_RGB
    h, w = arr.shape[:2]
    cols = max(1, round(w / sx))
    rows = max(1, round(h / sy))
    rec = _pf_reconstruct(arr, sx, sy, cols, rows)
    return Image.fromarray(rec, mode="RGBA")


def split_sheet_cells(
    path: Path,
    mask_last_watermark: bool = True,
    wm_box: int = 195,
) -> list[list[Image.Image]]:
    sheet = Image.open(path).convert("RGB")
    arr = np.array(sheet)
    h, w = arr.shape[:2]
    R, G, B = arr[:, :, 0].astype(int), arr[:, :, 1].astype(int), arr[:, :, 2].astype(int)
    fg = ~((R >= 140) & (B >= 140) & (G <= 120) & (R - G >= 55) & (B - G >= 55))

    rows_out: list[list[Image.Image]] = []
    row_splits = [0, h // 2, h]
    for r in range(2):
        y0, y1 = row_splits[r], row_splits[r + 1]
        col_sum = fg[y0:y1, :].sum(axis=0)
        xs = [0]
        for approx in (w // 4, w // 2, (3 * w) // 4):
            lo, hi = max(0, approx - 70), min(w, approx + 70)
            seg = col_sum[lo:hi]
            zeros = np.where(seg == 0)[0]
            if len(zeros):
                xs.append(lo + int((zeros[0] + zeros[-1]) // 2))
            else:
                xs.append(lo + int(np.argmin(seg)))
        xs.append(w)
        row_cells: list[Image.Image] = []
        for c in range(4):
            cell = sheet.crop((xs[c], y0, xs[c + 1], y1))
            row_cells.append(
                chroma_key_cell(
                    cell,
                    mask_watermark=(mask_last_watermark and r == 1 and c == 3),
                    wm_box=wm_box,
                )
            )
        rows_out.append(row_cells)
    return rows_out


def split_sheet_cells_with_grid(
    path: Path,
    target_h: float,
    mask_last_watermark: bool = True,
    wm_box: int = 195,
) -> tuple[list[list[Image.Image]], tuple[float, float] | None]:
    rows_out = split_sheet_cells(path, mask_last_watermark=mask_last_watermark, wm_box=wm_box)
    sheet = Image.open(path).convert("RGB")
    raw_c0 = sheet.crop((0, 0, sheet.width // 4, sheet.height // 2))
    grid_step = detect_sheet_step(raw_c0, rows_out[0][0], target_h, label=path.name)
    return rows_out, grid_step


def extract_quantized_palette(
    ref_path: Path,
    n_colors: int = 20,
    extra_colors: list[tuple[int, int, int]] | None = None,
) -> np.ndarray:
    """Extract clean limited palette from concept ref PNG (flood-filling white bg first)."""
    rgba = np.array(Image.open(ref_path).convert("RGBA"))
    h, w = rgba.shape[:2]
    is_white = (rgba[:, :, 0] > 240) & (rgba[:, :, 1] > 240) & (rgba[:, :, 2] > 240)
    visited = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        for y in (0, h - 1):
            if is_white[y, x] and not visited[y, x]:
                visited[y, x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if is_white[y, x] and not visited[y, x]:
                visited[y, x] = True
                q.append((x, y))
    while q:
        cx, cy = q.popleft()
        rgba[cy, cx, 3] = 0
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[ny, nx] and is_white[ny, nx]:
                visited[ny, nx] = True
                q.append((nx, ny))
    op = rgba[rgba[:, :, 3] > 200][:, :3]
    # Build compact RGB strip to quantize deterministically without dithering
    sample = op[:: max(1, len(op) // 8000)]
    strip = Image.fromarray(sample.reshape(1, -1, 3).astype(np.uint8), mode="RGB")
    q_im = strip.quantize(colors=n_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    pal_raw = q_im.getpalette() or []
    cols: list[tuple[int, int, int]] = []
    for i in range(n_colors):
        rgb = (pal_raw[i * 3], pal_raw[i * 3 + 1], pal_raw[i * 3 + 2])
        if rgb not in cols:
            cols.append(rgb)
    # Lock outline + bright VFX accents so orb/claw/shard streaks stay sharp & vivid
    for ec in (extra_colors or []):
        if ec not in cols:
            cols.append(ec)
    if OUTLINE_RGB not in cols:
        cols.append(OUTLINE_RGB)
    return np.array(cols, dtype=np.float32)


def deai_mob_cell(
    cell: Image.Image,
    palette: np.ndarray,
    scale: float,
    cell_w: int,
    cell_h: int,
    feet_x: int,
    feet_y: int,
    anchor_mode: str = "feet",
    src_ref_w: int = 0,
    src_ref_h: int = 0,
    grid_step: tuple[float, float] | None = None,
) -> Image.Image:
    """De-AI a Nano Banana 3 mob cell to exact logical resolution, locked palette & 1px outline."""
    if grid_step is not None:
        cell = reconstruct_keyed_cell(cell, grid_step)

    bb = cell.getbbox()
    if not bb:
        return Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
    crop = cell.crop(bb)

    if grid_step is not None:
        sx, sy = grid_step
        nw = max(1, round(crop.width * scale * sx))
        nh = max(1, round(crop.height * scale * sy))
        if nw > cell_w - 4:
            s2 = (cell_w - 4) / nw
            nw = max(1, round(nw * s2))
            nh = max(1, round(nh * s2))
        if nh > feet_y - 2:
            s2 = (feet_y - 2) / nh
            nw = max(1, round(nw * s2))
            nh = max(1, round(nh * s2))
        down = crop.resize((nw, nh), Image.Resampling.NEAREST)
        q = quantize_to_palette(down, palette)
    else:
        nw = max(1, round(crop.width * scale))
        nh = max(1, round(crop.height * scale))
        if nw > cell_w - 4:
            s2 = (cell_w - 4) / crop.width
            nw = max(1, round(crop.width * s2))
            nh = max(1, round(crop.height * s2))
        if nh > feet_y - 2:
            s2 = (feet_y - 2) / crop.height
            nw = max(1, round(crop.width * s2))
            nh = max(1, round(crop.height * s2))

        down = crop.resize((nw, nh), Image.Resampling.LANCZOS)
        rgb_enh = down.convert("RGB").filter(ImageFilter.UnsharpMask(radius=0.75, percent=92, threshold=2))
        rgb_enh = ImageEnhance.Contrast(rgb_enh).enhance(1.16)
        rgb_enh = ImageEnhance.Color(rgb_enh).enhance(1.12)
        down_rgba = rgb_enh.convert("RGBA")
        down_rgba.putalpha(down.getchannel("A"))
        q = quantize_to_palette(down_rgba, palette)

    if anchor_mode == "preserve_float":
        cx_src = (bb[0] + bb[2]) / 2.0
        cy_src = (bb[1] + bb[3]) / 2.0
        rw = max(1, src_ref_w or cell.width)
        rh = max(1, src_ref_h or cell.height)
        px = round((cx_src / rw) * cell_w - nw / 2.0)
        py = round((cy_src / rh) * cell_h - nh / 2.0)
    else:
        ca = np.array(crop)[:, :, 3] > 100
        ys, xs = np.where(ca)
        boot_cut = int(crop.height * 0.82)
        boot_xs = xs[ys >= boot_cut]
        src_foot_cx = float(boot_xs.mean()) if len(boot_xs) else crop.width / 2.0
        dest_foot_cx = round(src_foot_cx * (nw / crop.width))
        px = feet_x - dest_foot_cx
        py = feet_y - nh

    px = max(2, min(cell_w - 2 - nw, px))
    py = max(2, min(cell_h - 2 - nh, py))

    canvas = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
    canvas.alpha_composite(q, (px, py))
    return add_crisp_outline(canvas)


WOLF_GOTHIC_PALETTE = np.array([
    [10, 8, 18],     # #0A0812 1px outline
    [24, 18, 36],    # #181224 obsidian-plum shadow
    [42, 31, 58],    # #2A1F3A twilight plum coat
    [64, 48, 82],    # #403052 dusk violet mid fur
    [92, 72, 108],   # #5C486C muted plum-slate highlight
    [114, 96, 122],  # #72607A smoky ash-plum mane shadow
    [142, 122, 138], # #8E7A8A weathered ash-mauve mane mid
    [172, 152, 156], # #AC989C warm dusk ash-silver rim
    [202, 184, 174], # #CAB8AE muted warm bone-ash highlight
    [108, 20, 44],   # #6C142C deep wine shadow
    [166, 26, 56],   # #A61A38 blood-crimson stripe/claw
    [223, 38, 68],   # #DF2644 crimson eclipse edge
    [238, 96, 102],  # #EE6066 coral-crimson claw spark
    [214, 118, 42],  # #D6762A burnt amber accent
    [242, 186, 68],  # #F2BA44 warm eclipse-gold eye
    [248, 224, 166], # #F8E0A6 pale-gold glint / hit flash highlight
], dtype=np.float32)

# Body palette excludes #F8E0A6 pale-gold so fur never snaps to bright yellow-white.
WOLF_BODY_PALETTE = WOLF_GOTHIC_PALETTE[:15]

_WOLF_PROTECTED_ACCENTS = {
    (223, 38, 68),
    (238, 96, 102),
    (242, 186, 68),
    (248, 224, 166),
}


def _mute_wolf_source(cell: Image.Image) -> Image.Image:
    """Tone down glaring neutral snow-white AI fur into moody ash-mauve while preserving saturated accents."""
    arr = np.array(cell.convert("RGBA")).copy()
    a = arr[:, :, 3] > 0
    rgb = arr[:, :, :3].astype(np.float32)
    c_min = rgb.min(axis=2)
    c_max = rgb.max(axis=2)
    neutral_white = a & (c_min > 135.0) & ((c_max - c_min) < 48.0)
    rgb[neutral_white, 0] *= 0.79
    rgb[neutral_white, 1] *= 0.72
    rgb[neutral_white, 2] *= 0.75
    arr[:, :, :3] = np.clip(np.round(rgb), 0, 255).astype(np.uint8)
    return Image.fromarray(arr, mode="RGBA")


def despeckle_pixel_art(img: Image.Image) -> Image.Image:
    """Replace isolated 1px interior AI noise speckles with dominant neighbor color."""
    arr = np.array(img.convert("RGBA")).copy()
    h, w = arr.shape[:2]
    src = arr.copy()
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if src[y, x, 3] == 0:
                continue
            cur = (int(src[y, x, 0]), int(src[y, x, 1]), int(src[y, x, 2]))
            if cur in _WOLF_PROTECTED_ACCENTS:
                continue
            counts: dict[tuple[int, int, int], int] = {}
            diff_total = 0
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    if dx == 0 and dy == 0:
                        continue
                    if src[y + dy, x + dx, 3] == 0:
                        continue
                    nc = (int(src[y + dy, x + dx, 0]), int(src[y + dy, x + dx, 1]), int(src[y + dy, x + dx, 2]))
                    if nc != cur:
                        diff_total += 1
                        counts[nc] = counts.get(nc, 0) + 1
            if diff_total >= 6 and counts:
                dom_col, dom_cnt = max(counts.items(), key=lambda kv: kv[1])
                if dom_cnt >= 4:
                    arr[y, x, 0] = dom_col[0]
                    arr[y, x, 1] = dom_col[1]
                    arr[y, x, 2] = dom_col[2]
    return Image.fromarray(arr, mode="RGBA")


def _wolf_hit_flash(img: Image.Image) -> Image.Image:
    """Retro crisp pixel hit-flash: silver/white interior preserving #0A0812 outer outline."""
    arr = np.array(img.convert("RGBA")).copy()
    a = arr[:, :, 3] > 0
    rgb = arr[:, :, :3]
    is_outline = a & (rgb[:, :, 0] <= 14) & (rgb[:, :, 1] <= 12) & (rgb[:, :, 2] <= 24)
    lum = (rgb[:, :, 0].astype(np.int32) * 3 + rgb[:, :, 1].astype(np.int32) * 4 + rgb[:, :, 2].astype(np.int32)) // 8
    inner = a & (~is_outline)
    bright_mask = inner & (lum >= 110)
    mid_mask = inner & (lum < 110)
    arr[bright_mask, :3] = (248, 224, 166) # #F8E0A6
    arr[mid_mask, :3] = (202, 184, 174)    # #CAB8AE
    return Image.fromarray(arr, mode="RGBA")


def _pilgrim_hit_flash(img: Image.Image) -> Image.Image:
    """Retro crisp Pilgrim hit-flash: bright gold-parchment interior preserving dark outline."""
    arr = np.array(img.convert("RGBA")).copy()
    a = arr[:, :, 3] > 0
    rgb = arr[:, :, :3]
    is_outline = a & (rgb[:, :, 0] <= 20) & (rgb[:, :, 1] <= 18) & (rgb[:, :, 2] <= 28)
    lum = (rgb[:, :, 0].astype(np.int32) * 3 + rgb[:, :, 1].astype(np.int32) * 4 + rgb[:, :, 2].astype(np.int32)) // 8
    inner = a & (~is_outline)
    arr[inner & (lum >= 120), :3] = (255, 243, 204)  # #FFF3CC
    arr[inner & (lum < 120), :3] = (247, 221, 173)   # #F7DDAD
    return Image.fromarray(arr, mode="RGBA")


def remove_small_detached_blobs(
    img: Image.Image,
    min_area: int = 75,
    keep_near_small: bool = True,
) -> Image.Image:
    """Drop tiny detached AI floating scraps (e.g., stray red cape bit on Rain F1) while keeping close crown shards."""
    arr = np.array(img.convert("RGBA")).copy()
    h, w = arr.shape[:2]
    fg = arr[:, :, 3] > 0
    visited = np.zeros((h, w), dtype=bool)
    comps: list[tuple[int, int, int, int, list[tuple[int, int]]]] = []
    for sy in range(h):
        for sx in range(w):
            if fg[sy, sx] and not visited[sy, sx]:
                q: deque[tuple[int, int]] = deque([(sx, sy)])
                visited[sy, sx] = True
                pts: list[tuple[int, int]] = []
                min_x = max_x = sx
                min_y = max_y = sy
                while q:
                    cx, cy = q.popleft()
                    pts.append((cx, cy))
                    if cx < min_x: min_x = cx
                    if cx > max_x: max_x = cx
                    if cy < min_y: min_y = cy
                    if cy > max_y: max_y = cy
                    for dy in (-1, 0, 1):
                        for dx in (-1, 0, 1):
                            if dx == 0 and dy == 0:
                                continue
                            nx, ny = cx + dx, cy + dy
                            if 0 <= nx < w and 0 <= ny < h and fg[ny, nx] and not visited[ny, nx]:
                                visited[ny, nx] = True
                                q.append((nx, ny))
                comps.append((min_x, min_y, max_x, max_y, pts))
    if len(comps) <= 1:
        return img
    main_idx = max(range(len(comps)), key=lambda i: len(comps[i][4]))
    mx0, my0, mx1, my1, _ = comps[main_idx]
    for i, (cx0, cy0, cx1, cy1, pts) in enumerate(comps):
        if i == main_idx:
            continue
        area = len(pts)
        # Keep large secondary chunks (e.g., boss limb/weapon split)
        if area >= min_area:
            continue
        # Keep small shards very close to main body bounding box (e.g., Rain halo shards)
        if keep_near_small:
            dx_gap = max(0, cx0 - mx1, mx0 - cx1)
            dy_gap = max(0, cy0 - my1, my0 - cy1)
            if area >= 18 and dx_gap <= 6 and dy_gap <= 6:
                continue
        for px, py in pts:
            arr[py, px, 3] = 0
    return Image.fromarray(arr, mode="RGBA")


def _mob_fade(img: Image.Image, keep_frac: float, seed: int) -> Image.Image:
    """Crisp pixel-sparse dissolve keeping 100% opaque pixels (no mushy alpha)."""
    arr = np.array(img.convert("RGBA")).copy()
    ys, xs = np.where(arr[:, :, 3] > 0)
    rng_f = random.Random(seed)
    for y, x in zip(ys.tolist(), xs.tolist()):
        if rng_f.random() > keep_frac:
            arr[y, x, 3] = 0
    return Image.fromarray(arr, mode="RGBA")


def build_concept_pilgrim_42f() -> tuple[dict[str, tuple[float, bool, list[Image.Image]]], int]:
    """Build concept-locked 42-frame Eclipse Pilgrim (64x64, fits 512x512 = 49 slots)."""
    accents = [
        (223, 34, 66),   # crimson
        (255, 139, 38),  # orange
        (255, 223, 53),  # solar gold
        (255, 243, 204), # white gold
        (230, 236, 248), # crisp highlight
    ]
    pal = extract_quantized_palette(NB_PILGRIM_REF, n_colors=20, extra_colors=accents)
    iw_rows, iw_step = split_sheet_cells_with_grid(NB_PILGRIM_IW, 54.0, mask_last_watermark=True, wm_box=155)
    cast_rows, cast_step = split_sheet_cells_with_grid(NB_PILGRIM_CAST, 54.0, mask_last_watermark=True, wm_box=155)
    hd_rows, hd_step = split_sheet_cells_with_grid(NB_PILGRIM_HD, 54.0, mask_last_watermark=True, wm_box=175)

    sc = auto_scale_for_height(iw_rows[0][0], 54.0)
    CW, CH, FX, FY = 64, 64, 32, 59

    I = [deai_mob_cell(c, pal, sc, CW, CH, FX, FY, grid_step=iw_step) for c in iw_rows[0]]
    W = [deai_mob_cell(c, pal, sc, CW, CH, FX, FY, grid_step=iw_step) for c in iw_rows[1]]
    C = [deai_mob_cell(c, pal, sc, CW, CH, FX, FY, grid_step=cast_step) for c in (cast_rows[0] + cast_rows[1])]
    H = [deai_mob_cell(c, pal, sc, CW, CH, FX, FY, grid_step=hd_step) for c in hd_rows[0]]
    D = [
        deai_mob_cell(hd_rows[1][0], pal, sc, CW, CH, FX, FY, grid_step=hd_step),
        deai_mob_cell(hd_rows[1][1], pal, sc, CW, CH, FX, FY, grid_step=hd_step),
        deai_mob_cell(hd_rows[1][2], pal, sc, CW, CH, FX, FY, grid_step=hd_step),
        deai_mob_cell(hd_rows[1][3], pal, sc, CW, CH, FX, FY, anchor_mode="preserve_float", grid_step=hd_step),
    ]

    P_GOLD = (255, 223, 53, 255)
    P_WHITE_GOLD = (255, 243, 204, 255)
    P_CRIM = (223, 34, 66, 255)

    i2_pulse = tint_rim(I[2], (255, 210, 110), 0.16)
    i0_glow = tint_rim(I[0], (255, 198, 96), 0.12)
    idle = [I[0], I[1], I[2], I[3], i2_pulse, I[1], i0_glow, I[3]]

    run = [
        W[0],
        _blend_pixel_inbetween(W[0], W[1], CW, CH, 0.5),
        W[1],
        _blend_pixel_inbetween(W[1], W[2], CW, CH, 0.5),
        W[2],
        _blend_pixel_inbetween(W[2], W[3], CW, CH, 0.5),
        W[3],
        _blend_pixel_inbetween(W[3], W[0], CW, CH, 0.5),
    ]

    c4_flare = tint_rim(C[4], (255, 228, 150), 0.24)
    draw_star_spark(ImageDraw.Draw(c4_flare), 46, 30, 3, P_GOLD, P_WHITE_GOLD)
    c5_trails = C[5].copy()
    dt = ImageDraw.Draw(c5_trails)
    for sx, sy, col in ((50, 26, P_GOLD), (55, 32, P_CRIM), (52, 37, P_WHITE_GOLD)):
        dt.point((sx, sy), fill=col)
    c6_fade = tint_rim(C[6], (255, 198, 112), 0.12)
    attack = [C[0], C[1], C[2], C[3], C[4], c4_flare, C[5], c5_trails, C[6], c6_fade, C[7], I[0]]

    h0_flash = _pilgrim_hit_flash(H[0])
    hit = [h0_flash, H[0], H[1], H[2], H[3], I[0]]

    d0_crack = tint_rim(D[0], (255, 210, 96), 0.28)
    d1_puff = D[1].copy()
    dp = ImageDraw.Draw(d1_puff)
    for sx, sy, col in ((22, 32, P_GOLD), (42, 30, P_CRIM), (32, 24, P_WHITE_GOLD)):
        draw_star_spark(dp, sx, sy, 1, col, P_WHITE_GOLD)
    d2_ash = shift_frame(D[2], 0, -1)
    da = ImageDraw.Draw(d2_ash)
    for sx, sy, col in ((24, 24, P_GOLD), (34, 18, P_WHITE_GOLD), (42, 28, P_CRIM)):
        da.point((sx, sy), fill=col)
    d3_fade = _mob_fade(shift_frame(D[3], 0, -3), 0.50, 901)
    death = [D[0], d0_crack, D[1], d1_puff, D[2], d2_ash, D[3], d3_fade]

    assert len(idle) + len(run) + len(attack) + len(hit) + len(death) == 42
    return (
        {
            "idle": (9, True, idle),
            "run": (11, True, run),
            "attack": (15, False, attack),
            "hit": (20, False, hit),
            "death": (11, False, death),
        },
        opaque_body_height(I[0]),
    )


def build_concept_wolf_46f() -> tuple[dict[str, tuple[float, bool, list[Image.Image]]], int]:
    """Build concept-locked 46-frame Eclipse Wolf strictly locked to 16-color gothic palette."""
    pal = WOLF_GOTHIC_PALETTE
    ir_rows, ir_step = split_sheet_cells_with_grid(NB_WOLF_IR, 42.0, mask_last_watermark=True, wm_box=175)
    atk_rows, atk_step = split_sheet_cells_with_grid(NB_WOLF_ATK, 42.0, mask_last_watermark=True, wm_box=175)
    hd_rows, hd_step = split_sheet_cells_with_grid(NB_WOLF_HD, 42.0, mask_last_watermark=True, wm_box=175)

    sc = auto_scale_for_height(ir_rows[0][0], 42.0)
    CW, CH, FX, FY = 96, 64, 48, 58

    def clean_wolf(
        c: Image.Image,
        grid_step: tuple[float, float] | None = None,
        anchor_mode: str = "feet",
    ) -> Image.Image:
        muted = _mute_wolf_source(c)
        q = deai_mob_cell(
            muted,
            WOLF_BODY_PALETTE,
            sc,
            CW,
            CH,
            FX,
            FY,
            anchor_mode=anchor_mode,
            grid_step=grid_step,
        )
        return add_crisp_outline(despeckle_pixel_art(q))

    I = [clean_wolf(c, grid_step=ir_step) for c in ir_rows[0]]
    R = [clean_wolf(c, grid_step=ir_step) for c in ir_rows[1]]
    A = [clean_wolf(c, grid_step=atk_step) for c in (atk_rows[0] + atk_rows[1])]
    H = [clean_wolf(c, grid_step=hd_step) for c in hd_rows[0]]
    D = [
        clean_wolf(hd_rows[1][0], grid_step=hd_step),
        clean_wolf(hd_rows[1][1], grid_step=hd_step),
        clean_wolf(hd_rows[1][2], grid_step=hd_step),
        clean_wolf(hd_rows[1][3], grid_step=hd_step, anchor_mode="preserve_float"),
    ]

    W_MIST = (114, 96, 122, 255)    # #72607A
    W_SILVER = (172, 152, 156, 255) # #AC989C
    W_WHITE = (202, 184, 174, 255)  # #CAB8AE
    W_CRIM = (223, 38, 68, 255)     # #DF2644
    W_GOLD = (242, 186, 68, 255)    # #F2BA44
    W_WGOLD = (248, 224, 166, 255)  # #F8E0A6

    i0_glint = I[0].copy()
    draw_star_spark(ImageDraw.Draw(i0_glint), 70, 32, 1, W_CRIM, W_WGOLD)
    idle = [I[0], I[1], I[2], I[3], I[2], I[1], i0_glint, I[3]]

    if NB_WOLF_RUN_VIDEO_STRIP.exists():
        run = slice_existing_grid(NB_WOLF_RUN_VIDEO_STRIP, 8, 1, CW, CH)
        print(f"[video-sprite] Loaded 8f Eclipse Wolf run strip from {_display_rel_path(NB_WOLF_RUN_VIDEO_STRIP)}")
    else:
        run = [
            R[0],
            _blend_pixel_inbetween(R[0], R[1], CW, CH, 0.5),
            R[1],
            _blend_pixel_inbetween(R[1], R[2], CW, CH, 0.5),
            R[2],
            _blend_pixel_inbetween(R[2], R[3], CW, CH, 0.5),
            R[3],
            _blend_pixel_inbetween(R[3], R[0], CW, CH, 0.5),
        ]

    a1_eye = A[1].copy()
    draw_star_spark(ImageDraw.Draw(a1_eye), 74, 34, 2, W_CRIM, W_WGOLD)
    a3_streak = A[3].copy()
    ImageDraw.Draw(a3_streak).line([(14, 30), (34, 30)], fill=W_CRIM, width=1)
    a4_smear = A[4].copy()
    draw_pixel_arc(a4_smear, 56, 36, 20, 16, -42, 48, 2, W_CRIM, W_SILVER, W_WHITE)
    a5_skid = shift_frame(A[5], 1, 0)
    ImageDraw.Draw(a5_skid).line([(54, 57), (78, 57)], fill=W_SILVER, width=1)
    a6_dust = A[6].copy()
    dd = ImageDraw.Draw(a6_dust)
    for sx, sy in ((28, 55), (36, 56), (48, 55)):
        dd.point((sx, sy), fill=W_MIST)
    attack = [A[0], A[1], a1_eye, A[2], A[3], a3_streak, A[4], a4_smear, A[5], a5_skid, A[6], a6_dust, A[7], I[0]]

    # Pure retro white-silver hit flash preserving #0A0812 outer outline (zero muddy pink wash!)
    h0_flash = _wolf_hit_flash(H[0])
    hit = [h0_flash, H[0], H[1], H[2], H[3], I[0]]

    # Crisp crimson/gold/silver shatter sparks on clean coat (zero pink wash!)
    d0_bolt = D[0].copy()
    db = ImageDraw.Draw(d0_bolt)
    for sx, sy, col in ((46, 32, W_CRIM), (54, 28, W_GOLD), (40, 38, W_SILVER)):
        draw_star_spark(db, sx, sy, 1, col, W_WGOLD)
    d1_shatter = D[1].copy()
    ds = ImageDraw.Draw(d1_shatter)
    for sx, sy, col in ((34, 28, W_SILVER), (52, 24, W_CRIM), (62, 34, W_MIST)):
        ds.point((sx, sy), fill=col)
    d2_swirl = shift_frame(D[2], 0, -1)
    d2_rise = _mob_fade(shift_frame(D[2], 0, -3), 0.72, 902)
    d3_fade1 = _mob_fade(shift_frame(D[3], 0, -2), 0.65, 903)
    d3_fade2 = _mob_fade(shift_frame(D[3], 0, -4), 0.35, 904)
    death = [D[0], d0_bolt, D[1], d1_shatter, D[2], d2_swirl, d2_rise, D[3], d3_fade1, d3_fade2]

    # Strict final lock guarantee: <= 16 unique opaque RGB colors across EVERY Wolf frame
    strict_all = []
    for seq in (idle, run, attack, hit, death):
        strict_all.extend(quantize_to_palette(fr, pal) for fr in seq)
    p_end = 0
    idle = strict_all[p_end : p_end + len(idle)]; p_end += len(idle)
    run = strict_all[p_end : p_end + len(run)]; p_end += len(run)
    attack = strict_all[p_end : p_end + len(attack)]; p_end += len(attack)
    hit = strict_all[p_end : p_end + len(hit)]; p_end += len(hit)
    death = strict_all[p_end : p_end + len(death)]; p_end += len(death)

    assert len(idle) + len(run) + len(attack) + len(hit) + len(death) == 46
    return (
        {
            "idle": (9, True, idle),
            "run": (14, True, run),
            "attack": (18, False, attack),
            "hit": (20, False, hit),
            "death": (12, False, death),
        },
        opaque_body_height(I[0]),
    )


def auto_scale_for_height(ref_cell: Image.Image, target_h: float = 112.0) -> float:
    bb = ref_cell.getbbox()
    if not bb:
        return 0.18
    h = max(1, bb[3] - bb[1])
    return target_h / float(h)


def quantize_to_palette(img: Image.Image, palette: np.ndarray) -> Image.Image:
    """Nearest perceptual Redmean RGB match onto Warden.png's exact 20 colors."""
    arr = np.array(img.convert("RGBA"))
    alpha = arr[:, :, 3]
    mask = alpha >= 115
    out = np.zeros_like(arr)
    if not np.any(mask):
        return Image.fromarray(out, mode="RGBA")

    fg_rgb = arr[mask][:, :3].astype(np.float32)  # (N, 3)
    # Redmean perceptual distance
    rm = 0.5 * (fg_rgb[:, None, 0] + palette[None, :, 0])
    dr = fg_rgb[:, None, 0] - palette[None, :, 0]
    dg = fg_rgb[:, None, 1] - palette[None, :, 1]
    db = fg_rgb[:, None, 2] - palette[None, :, 2]
    dist = (2.0 + rm / 256.0) * (dr * dr) + 4.0 * (dg * dg) + (2.0 + (255.0 - rm) / 256.0) * (db * db)
    idx = np.argmin(dist, axis=1)
    q_rgb = palette[idx].astype(np.uint8)
    out[mask, :3] = q_rgb
    out[mask, 3] = 255
    return Image.fromarray(out, mode="RGBA")


def add_crisp_outline(img: Image.Image, outline_rgb: tuple[int, int, int] = OUTLINE_RGB) -> Image.Image:
    """Add a 1px crisp #0A0812 outline around solid pixels (excluding tiny isolated sparks)."""
    arr = np.array(img.convert("RGBA"))
    h, w = arr.shape[:2]
    op = arr[:, :, 3] > 0

    # Find connected components so tiny floating embers/shards don't get bloated black boxes
    visited = np.zeros((h, w), dtype=bool)
    body = np.zeros((h, w), dtype=bool)
    for y in range(h):
        for x in range(w):
            if op[y, x] and not visited[y, x]:
                comp: list[tuple[int, int]] = []
                q: deque[tuple[int, int]] = deque([(x, y)])
                visited[y, x] = True
                while q:
                    cx, cy = q.popleft()
                    comp.append((cx, cy))
                    for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                        if 0 <= nx < w and 0 <= ny < h and op[ny, nx] and not visited[ny, nx]:
                            visited[ny, nx] = True
                            q.append((nx, ny))
                if len(comp) >= 10:
                    for cx, cy in comp:
                        body[cy, cx] = True

    out = arr.copy()
    # 4-connected outer rim
    dilated = np.zeros_like(body)
    dilated[:-1, :] |= body[1:, :]
    dilated[1:, :] |= body[:-1, :]
    dilated[:, :-1] |= body[:, 1:]
    dilated[:, 1:] |= body[:, :-1]
    rim = dilated & (~op)
    # Keep 1px clear border inside 128x128 cell
    rim[0, :] = False
    rim[-1, :] = False
    rim[:, 0] = False
    rim[:, -1] = False
    out[rim, 0] = outline_rgb[0]
    out[rim, 1] = outline_rgb[1]
    out[rim, 2] = outline_rgb[2]
    out[rim, 3] = 255
    return Image.fromarray(out, mode="RGBA")


def deai_cell(
    cell: Image.Image,
    palette: np.ndarray,
    scale: float,
    flip_x: bool = False,
    anchor_offset_x: int = 0,
    anchor_offset_y: int = 0,
    grid_step: tuple[float, float] | None = None,
) -> Image.Image:
    """Convert one high-res AI cell into a crisp 128x128 pixel-art frame matching Warden.png."""
    if grid_step is not None:
        cell = reconstruct_keyed_cell(cell, grid_step)

    if flip_x:
        cell = cell.transpose(Image.Transpose.FLIP_LEFT_RIGHT)

    bb = cell.getbbox()
    if not bb:
        return Image.new("RGBA", (BOSS_CELL, BOSS_CELL), (0, 0, 0, 0))
    crop = cell.crop(bb)

    # Measure torso/feet horizontal center from bottom 16% of source alpha (boots)
    ca = np.array(crop)[:, :, 3] > 100
    ys, xs = np.where(ca)
    boot_cut = int(crop.height * 0.84)
    boot_xs = xs[ys >= boot_cut]
    src_foot_cx = float(boot_xs.mean()) if len(boot_xs) else crop.width / 2.0

    if grid_step is not None:
        sx, sy = grid_step
        nw = max(1, round(crop.width * scale * sx))
        nh = max(1, round(crop.height * scale * sy))
        if nw > BOSS_CELL - 4:
            s2 = (BOSS_CELL - 4) / nw
            nw = max(1, round(nw * s2))
            nh = max(1, round(nh * s2))
        if nh > BOSS_FEET_Y - 2:
            s2 = (BOSS_FEET_Y - 2) / nh
            nw = max(1, round(nw * s2))
            nh = max(1, round(nh * s2))
        down = crop.resize((nw, nh), Image.Resampling.NEAREST)
        q = quantize_to_palette(down, palette)
    else:
        # Clamp scale per-frame ONLY if a weapon/halo would clip 128x128
        nw = max(1, round(crop.width * scale))
        nh = max(1, round(crop.height * scale))
        if nw > BOSS_CELL - 4:
            s2 = (BOSS_CELL - 4) / crop.width
            nw = max(1, round(crop.width * s2))
            nh = max(1, round(crop.height * s2))
        if nh > BOSS_FEET_Y - 2:
            s2 = (BOSS_FEET_Y - 2) / crop.height
            nw = max(1, round(crop.width * s2))
            nh = max(1, round(crop.height * s2))

        # Downscale cleanly with BOX + slight unsharp/contrast/sat punch so armor hits crisp #584567/#84729C
        down = crop.resize((nw, nh), Image.Resampling.LANCZOS)
        rgb_enh = down.convert("RGB").filter(ImageFilter.UnsharpMask(radius=0.8, percent=95, threshold=2))
        rgb_enh = ImageEnhance.Contrast(rgb_enh).enhance(1.18)
        rgb_enh = ImageEnhance.Color(rgb_enh).enhance(1.14)
        down_rgba = rgb_enh.convert("RGBA")
        down_rgba.putalpha(down.getchannel("A"))
        q = quantize_to_palette(down_rgba, palette)

    # Shift slightly warm-bronze shadows back toward cool gothic steel-purple matching Warden.png
    qa = np.array(q)
    mask_bronze_mid = (qa[:, :, 3] > 0) & (qa[:, :, 0] == 136) & (qa[:, :, 1] == 80) & (qa[:, :, 2] == 39)
    # Only keep true bronze on bright halo/trim regions; cool down dark inner armor seams
    q_clean = Image.fromarray(qa, mode="RGBA")
    _ = mask_bronze_mid  # preserved palette exact match

    # Position on 128x128 anchored at feet (BOSS_FEET_X, BOSS_FEET_Y)
    dest_foot_cx = round(src_foot_cx * (nw / crop.width))
    px = BOSS_FEET_X - dest_foot_cx + anchor_offset_x
    py = BOSS_FEET_Y - nh + anchor_offset_y
    px = max(2, min(BOSS_CELL - 2 - nw, px))
    py = max(2, min(BOSS_CELL - 2 - nh, py))

    canvas = Image.new("RGBA", (BOSS_CELL, BOSS_CELL), (0, 0, 0, 0))
    canvas.alpha_composite(q_clean, (px, py))
    return add_crisp_outline(canvas)


# ---------------------------------------------------------------------------
# Hand-crafted pixel VFX & animation-punch helpers (using Warden.png palette!)
# ---------------------------------------------------------------------------
def shift_frame(img: Image.Image, dx: int = 0, dy: int = 0) -> Image.Image:
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.alpha_composite(img, (dx, dy))
    return out


def draw_star_spark(draw: ImageDraw.ImageDraw, cx: int, cy: int, r: int, col: tuple[int, int, int, int], core: tuple[int, int, int, int] = C_WHITE_GOLD) -> None:
    if r <= 0:
        return
    draw.line([(cx - r, cy), (cx + r, cy)], fill=col, width=1)
    draw.line([(cx, cy - r), (cx, cy + r)], fill=col, width=1)
    if r >= 3:
        draw.point((cx - 1, cy - 1), fill=col)
        draw.point((cx + 1, cy - 1), fill=col)
        draw.point((cx - 1, cy + 1), fill=col)
        draw.point((cx + 1, cy + 1), fill=col)
    draw.point((cx, cy), fill=core)


def draw_pixel_arc(
    img: Image.Image,
    cx: int,
    cy: int,
    rx: int,
    ry: int,
    a0_deg: float,
    a1_deg: float,
    thickness: int,
    outer_col: tuple[int, int, int, int],
    inner_col: tuple[int, int, int, int],
    core_col: tuple[int, int, int, int] | None = None,
) -> None:
    draw = ImageDraw.Draw(img)
    steps = max(48, int(abs(a1_deg - a0_deg) * 1.4))
    for i in range(steps + 1):
        u = i / steps
        ang = math.radians(a0_deg + (a1_deg - a0_deg) * u)
        taper = math.sin(u * math.pi)
        w = max(1, round(thickness * taper))
        x = cx + math.cos(ang) * rx
        y = cy + math.sin(ang) * ry
        for t in range(-w, w + 1):
            px = round(x + math.cos(ang) * t * 0.85)
            py = round(y + math.sin(ang) * t * 0.85)
            if 1 <= px < BOSS_CELL - 1 and 1 <= py < BOSS_CELL - 1:
                if core_col is not None and abs(t) <= max(0, w // 3):
                    draw.point((px, py), fill=core_col)
                elif abs(t) <= max(1, (2 * w) // 3):
                    draw.point((px, py), fill=inner_col)
                else:
                    draw.point((px, py), fill=outer_col)


def tint_rim(img: Image.Image, color: tuple[int, int, int], strength: float = 0.45) -> Image.Image:
    """Crisp anime/pixel rim-light: preserves dark gothic armor and lights ONLY outer 1-2px edge + bright emissives."""
    arr = np.array(img.convert("RGBA")).copy()
    op = arr[:, :, 3] > 0
    trans = ~op
    touch1 = np.zeros_like(op)
    touch1[:-1, :] |= trans[1:, :]
    touch1[1:, :] |= trans[:-1, :]
    touch1[:, :-1] |= trans[:, 1:]
    touch1[:, 1:] |= trans[:, :-1]
    # Outer bright armor edge (skipping black #0A0812 outline itself so outline stays crisp or glows cleanly)
    rgb = arr[:, :, :3].astype(np.float32)
    lum = rgb[:, :, 0] * 0.3 + rgb[:, :, 1] * 0.59 + rgb[:, :, 2] * 0.11
    emissive = op & (lum >= 165)
    inner_edge = np.zeros_like(op)
    out_px = op & (lum < 25)
    inner_edge[:-1, :] |= out_px[1:, :]
    inner_edge[1:, :] |= out_px[:-1, :]
    inner_edge[:, :-1] |= out_px[:, 1:]
    inner_edge[:, 1:] |= out_px[:, :-1]
    rim_mask = (op & (touch1 | inner_edge) & (lum >= 28)) | emissive
    # Blend cleanly — for strong impact flash (strength >= 0.50), also crisp rim on outer edge
    target = np.array(color, dtype=np.float32)
    arr[rim_mask, :3] = np.clip(rgb[rim_mask] * (1.0 - strength) + target * strength, 0, 255).astype(np.uint8)
    if strength >= 0.52:
        bright_outline = op & touch1 & (lum < 25)
        arr[bright_outline, :3] = np.clip(target * 0.92, 0, 255).astype(np.uint8)
    return Image.fromarray(arr, mode="RGBA")


def draw_speed_lines(draw: ImageDraw.ImageDraw, lines: list[tuple[int, int, int, tuple[int, int, int, int]]]) -> None:
    for x0, y0, length, col in lines:
        x1 = max(1, x0 - length)
        draw.line([(x1, y0), (x0, y0)], fill=col, width=1)


def make_pillar_frame(base: Image.Image, progress: float) -> Image.Image:
    """Intro emergence: blazing crimson-gold vertical sky pillar & glowing visor/scythe reveal."""
    canvas = Image.new("RGBA", (BOSS_CELL, BOSS_CELL), (0, 0, 0, 0))
    draw = ImageDraw.Draw(canvas)
    if progress < 0.35:
        pw = int(18 + progress * 48)
        x0, x1 = BOSS_FEET_X - pw // 2, BOSS_FEET_X + pw // 2
        # Outer crimson pillar aura + blazing orange core + crisp white-gold center beam
        draw.rectangle([x0 - 4, 2, x1 + 4, BOSS_FEET_Y + 2], fill=C_DARK_CRIM)
        draw.rectangle([x0, 2, x1, BOSS_FEET_Y + 2], fill=C_CRIMSON_HI)
        draw.rectangle([x0 + 5, 2, x1 - 5, BOSS_FEET_Y + 2], fill=C_ORANGE)
        draw.rectangle([BOSS_FEET_X - 4, 2, BOSS_FEET_X + 4, BOSS_FEET_Y + 2], fill=C_WHITE_GOLD)
        # Ground eruption base
        draw.rectangle([x0 - 10, BOSS_FEET_Y - 2, x1 + 10, BOSS_FEET_Y + 2], fill=C_ORANGE)
        draw.rectangle([x0 - 4, BOSS_FEET_Y - 4, x1 + 4, BOSS_FEET_Y + 1], fill=C_SOLAR_GOLD)
        # Dark silhouette + bright crimson rim + blazing visor inside pillar
        sil = np.array(base.convert("RGBA")).copy()
        op = sil[:, :, 3] > 0
        sil[op, :3] = (24, 16, 36)
        canvas.alpha_composite(tint_rim(shift_frame(Image.fromarray(sil), 0, -4), (255, 139, 38), 0.72))
        draw.rectangle([BOSS_FEET_X - 3, 30, BOSS_FEET_X + 3, 32], fill=C_WHITE_GOLD)
        draw_star_spark(draw, BOSS_FEET_X, 31, 6, C_SOLAR_GOLD)
        draw_star_spark(draw, BOSS_FEET_X - 18, 118, 4, C_ORANGE)
        draw_star_spark(draw, BOSS_FEET_X + 18, 118, 4, C_ORANGE)
    else:
        # Crisp rim-lit materialization inside receding sky pillar
        pw = int(30 * (1.0 - (progress - 0.35) * 0.65))
        draw.rectangle([BOSS_FEET_X - pw // 2, 2, BOSS_FEET_X + pw // 2, BOSS_FEET_Y + 2], fill=C_CRIMSON_HI)
        draw.rectangle([BOSS_FEET_X - max(2, pw // 4), 2, BOSS_FEET_X + max(2, pw // 4), BOSS_FEET_Y + 2], fill=C_SOLAR_GOLD)
        canvas.alpha_composite(tint_rim(base, (255, 223, 53), 0.65))
        for sx, sy, sr in ((22, 118, 5), (42, 115, 3), (88, 116, 5), (108, 119, 3), (64, 16, 5)):
            draw_star_spark(draw, sx, sy, sr, C_ORANGE)
    return canvas


def animate_warden_fire_and_halo(
    img: Image.Image,
    frame_idx: int,
    total_frames: int,
    p2_mode: bool = False,
) -> Image.Image:
    """Periodic living flame lick + clockwise solar sheen wave on Warden scythe & halo."""
    arr = np.array(img.convert("RGBA"))
    h, w = arr.shape[:2]
    out = arr.copy()
    theta = (2.0 * math.pi * frame_idx) / max(1, total_frames)

    fire_ramp = [
        (223, 34, 66),   # C_CRIMSON_HI
        (255, 69, 32),   # C_VERMILION
        (255, 139, 38),  # C_ORANGE
        (255, 201, 94),  # C_WARM_GOLD
        (255, 223, 53),  # C_SOLAR_GOLD
        (255, 243, 139), # C_BRIGHT_GOLD
        (255, 243, 204), # C_WHITE_GOLD
    ]
    fire_map = {c: i for i, c in enumerate(fire_ramp)}
    halo_ramp = [
        (193, 123, 51),  # bronze mid
        (227, 164, 69),  # C_BRONZE
        (255, 201, 94),  # C_WARM_GOLD
        (255, 223, 53),  # C_SOLAR_GOLD
        (255, 243, 139), # C_BRIGHT_GOLD
        (255, 243, 204), # C_WHITE_GOLD
    ]
    halo_map = {c: i for i, c in enumerate(halo_ramp)}

    # 1. Scythe flames (x >= 72, y in 10..96): smooth upward/diagonal shimmer + edge lick
    for y in range(10, min(96, h - 1)):
        for x in range(72, min(w - 1, 126)):
            if arr[y, x, 3] < 200:
                continue
            rgb = (int(arr[y, x, 0]), int(arr[y, x, 1]), int(arr[y, x, 2]))
            fi = fire_map.get(rgb)
            if fi is None:
                continue
            wave = math.sin(theta * 2.0 - y * 0.24 + x * 0.14)
            shift_idx = 1 if wave > 0.35 else (-1 if wave < -0.45 else 0)
            if p2_mode and wave > 0.15:
                shift_idx = min(2, shift_idx + 1)
            new_fi = max(0, min(len(fire_ramp) - 1, fi + shift_idx))
            out[y, x, :3] = fire_ramp[new_fi]
            # Delicate edge flame lick upward/outward on brightest outer pixels
            if fi >= 2 and arr[max(1, y - 1), x, 3] == 0 and wave > 0.45:
                lick_y = max(2, y - 1)
                out[lick_y, x, :3] = fire_ramp[min(len(fire_ramp) - 1, fi + 1)]
                out[lick_y, x, 3] = 255

    # 2. Sun-disc halo (x in 34..94, y in 2..44): smooth clockwise solar sheen wave
    for y in range(2, min(44, h - 1)):
        for x in range(34, min(94, w - 1)):
            if arr[y, x, 3] < 200:
                continue
            rgb = (int(arr[y, x, 0]), int(arr[y, x, 1]), int(arr[y, x, 2]))
            hi = halo_map.get(rgb)
            if hi is None:
                continue
            ang = math.atan2(y - 21.0, x - 64.0)
            sheen = math.cos(ang - theta)
            delta = 2 if (p2_mode and sheen > 0.55) else (1 if sheen > 0.38 else (-1 if sheen < -0.62 else 0))
            new_hi = max(0, min(len(halo_ramp) - 1, hi + delta))
            out[y, x, :3] = halo_ramp[new_hi]

    # 3. Seamless looping rising pixel ember sparks off scythe flame tips
    im_out = Image.fromarray(out, mode="RGBA")
    d = ImageDraw.Draw(im_out)
    for sp in range(4):
        phase = (frame_idx / max(1, total_frames) + sp * 0.25) % 1.0
        ex = round(92 + sp * 6 + math.sin(phase * math.pi * 2.0 + sp) * 3.0)
        ey = round(42 - phase * 26.0)
        if 2 <= ex < w - 2 and 2 <= ey < h - 2:
            col = C_WHITE_GOLD if phase < 0.30 else (C_SOLAR_GOLD if phase < 0.65 else C_ORANGE)
            if phase < 0.55:
                draw_star_spark(d, ex, ey, 1, col, C_WHITE_GOLD)
            else:
                d.point((ex, ey), fill=col)
    return im_out


def make_run_cycle(p1_frames: list[Image.Image]) -> list[Image.Image]:
    """Build weighty 8-frame armored march directly from Warden.png P1 frames."""
    # (upper_dx, upper_dy, leg_l_dx, leg_r_dx, cape_dx)
    offsets = [
        (1, 0, -4, 4, -2),   # F1 contact A (stride open)
        (0, 1, -2, 2, -1),   # F2 heavy down absorb
        (0, -1, 0, 0, 1),    # F3 passing upright
        (2, -2, 2, -2, 2),   # F4 drive push-off
        (1, 0, 4, -4, -2),   # F5 contact B (stride open opposite)
        (0, 1, 2, -2, -1),   # F6 heavy down absorb
        (0, -1, 0, 0, 1),    # F7 passing upright
        (2, -2, -2, 2, 2),   # F8 drive push-off
    ]
    out: list[Image.Image] = []
    for i, (udx, dy, leg_l, leg_r, cape_dx) in enumerate(offsets):
        src = np.array(p1_frames[i % len(p1_frames)].convert("RGBA"))
        frame = np.zeros_like(src)
        # Billowing tattered cape on left (x < 46, y in 26..96) lags behind body drive
        for y in range(92):
            ny = max(0, min(BOSS_CELL - 1, y + dy))
            row_xs = np.where(src[y, :, 3] > 0)[0]
            if len(row_xs):
                is_cape = (y >= 28) & (row_xs < 44)
                shifts = np.where(is_cape, udx + cape_dx, udx)
                nxs = np.clip(row_xs + shifts, 1, BOSS_CELL - 2)
                frame[ny, nxs] = src[y, row_xs]
        # Lower greaves split at x=64 for crisp alternating armored footsteps
        lower = src[92:, :, :]
        lh = lower.shape[0]
        for side_slice, lx in ((slice(0, 64), leg_l), (slice(64, 128), leg_r)):
            part = lower[:, side_slice, :]
            for y in range(lh):
                lift = -1 if abs(lx) >= 4 and y > 18 else 0
                ny = max(0, min(BOSS_CELL - 1, 92 + y + lift + (0 if abs(lx) >= 2 else max(0, dy))))
                row_xs = np.where(part[y, :, 3] > 0)[0]
                if len(row_xs):
                    nxs = np.clip(row_xs + side_slice.start + lx, 1, BOSS_CELL - 2)
                    frame[ny, nxs] = part[y, row_xs]
        im = Image.fromarray(frame, mode="RGBA")
        # Ground stomp ember puffs on contact frames F1 & F5
        if i in (0, 4):
            d = ImageDraw.Draw(im)
            sx = 46 if i == 0 else 80
            draw_star_spark(d, sx, 121, 3, C_ORANGE)
            d.point((sx - 4, 120), fill=C_CRIMSON_HI)
            d.point((sx + 5, 119), fill=C_WARM_GOLD)
        out.append(im)
    return out


def make_phase_shift_frames(p1: Image.Image, p2: Image.Image) -> list[Image.Image]:
    """Dramatic 8-frame Phase 2 awakening: cracks -> solar burst -> blazing P2 stance."""
    out: list[Image.Image] = []
    # F1: braced crouch
    f1 = shift_frame(p1, 0, 2)
    out.append(f1)
    # F2: golden crack sparks on chest & visor
    f2 = tint_rim(shift_frame(p1, 0, 1), (255, 223, 53), 0.16)
    d = ImageDraw.Draw(f2)
    draw_star_spark(d, 64, 52, 4, C_SOLAR_GOLD)
    draw_star_spark(d, 64, 34, 3, C_WHITE_GOLD)
    out.append(f2)
    # F3: stronger golden surge + crisp scattered diamond sparks (no crude flat circles)
    f3 = tint_rim(p1, (255, 201, 94), 0.34)
    d = ImageDraw.Draw(f3)
    draw_star_spark(d, 64, 52, 6, C_SOLAR_GOLD)
    draw_star_spark(d, 44, 34, 2, C_ORANGE)
    draw_star_spark(d, 86, 38, 2, C_ORANGE)
    out.append(f3)
    # F4: peak awakening flash (let in-engine vfx_eclipse_burst handle big radial ring)
    f4 = tint_rim(p2, (255, 243, 204), 0.62)
    d = ImageDraw.Draw(f4)
    for sx, sy, sr in ((64, 52, 6), (38, 30, 3), (90, 28, 3), (32, 68, 2), (96, 70, 2), (64, 16, 4)):
        draw_star_spark(d, sx, sy, sr, C_WHITE_GOLD if sr >= 4 else C_SOLAR_GOLD)
    out.append(f4)
    # F5: settling golden energy sparks over P2
    f5 = tint_rim(p2, (255, 223, 53), 0.25)
    d = ImageDraw.Draw(f5)
    for sx, sy, sr in ((22, 42, 4), (108, 36, 4), (34, 96, 3), (96, 92, 4), (64, 14, 5)):
        draw_star_spark(d, sx, sy, sr, C_SOLAR_GOLD)
    out.append(f5)
    # F6..F8: settling molten embers into crisp P2
    for step, dy, sparks in (
        (6, 0, ((28, 30, 3), (98, 28, 3), (44, 82, 2), (86, 78, 3))),
        (7, 0, ((34, 22, 2), (92, 20, 2), (64, 10, 3))),
        (8, 0, ()),
    ):
        fm = tint_rim(shift_frame(p2, 0, dy), (255, 223, 53), 0.12 if step == 6 else 0.0)
        d = ImageDraw.Draw(fm)
        for sx, sy, sr in sparks:
            draw_star_spark(d, sx, sy, sr, C_WARM_GOLD)
        out.append(fm)
    return out


def make_death_frames(p2: Image.Image, knee_ref: Image.Image) -> list[Image.Image]:
    """10-frame dramatic kneel -> halo shatter -> golden-crimson ash dissolution."""
    rng = random.Random(2026)
    base_arr = np.array(p2.convert("RGBA"))
    knee_arr = np.array(knee_ref.convert("RGBA"))

    # Precompute organic dissolve priority field (higher dissolves sooner: edges/top first)
    ys, xs = np.mgrid[0:BOSS_CELL, 0:BOSS_CELL]
    dist_c = np.sqrt(((xs - 64) / 56.0) ** 2 + ((ys - 86) / 68.0) ** 2)
    noise = np.array([[rng.random() for _ in range(BOSS_CELL)] for _ in range(BOSS_CELL)])
    field = dist_c * 0.55 + (1.0 - ys / BOSS_CELL) * 0.45 + noise * 0.55

    out: list[Image.Image] = []
    # F1: sharp stagger flash
    f1 = tint_rim(shift_frame(p2, -2, 1), (255, 243, 139), 0.42)
    out.append(f1)
    # F2: heavy drop recoil
    f2 = tint_rim(shift_frame(Image.fromarray(knee_arr), 0, 2), (223, 34, 66), 0.25)
    out.append(f2)
    # F3: kneeling deeper, ash sparks lifting
    f3 = shift_frame(Image.fromarray(knee_arr), 0, 4)
    d = ImageDraw.Draw(f3)
    for sx, sy in ((42, 32), (82, 28), (58, 18), (94, 48)):
        draw_star_spark(d, sx, sy, 2, C_ORANGE)
    out.append(f3)

    # F4..F9: progressive pixel-cluster dissolution with rising golden/crimson ash
    thresholds = [1.02, 0.86, 0.70, 0.54, 0.38, 0.22]
    src = np.array(shift_frame(Image.fromarray(knee_arr), 0, 4).convert("RGBA"))
    for k, thr in enumerate(thresholds):
        arr = src.copy()
        op = arr[:, :, 3] > 0
        dissolve = op & (field >= thr)
        arr[dissolve, 3] = 0
        # Glowing ember rim right along the dissolving cut
        rim = op & (field >= thr - 0.10) & (field < thr)
        arr[rim] = C_ORANGE if k % 2 == 0 else C_CRIMSON_HI
        im = Image.fromarray(arr, mode="RGBA")
        d = ImageDraw.Draw(im)
        for j in range(10 + k * 2):
            ex = rng.randint(24, 104)
            ey = max(4, rng.randint(18, 112) - k * 9)
            col = C_WHITE_GOLD if j % 4 == 0 else (C_SOLAR_GOLD if j % 3 == 0 else C_ORANGE)
            if j % 3 == 0:
                draw_star_spark(d, ex, ey, 2 if k < 4 else 1, col)
            else:
                d.rectangle([ex, ey, ex + 1, ey + 1], fill=col)
        out.append(im)

    # F10: last fading golden embers drifting skyward
    f10 = Image.new("RGBA", (BOSS_CELL, BOSS_CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(f10)
    for ex, ey, sr in ((46, 28, 2), (64, 16, 3), (82, 34, 2), (56, 48, 1), (74, 42, 1)):
        draw_star_spark(d, ex, ey, sr, C_WARM_GOLD)
    out.append(f10)
    return out


def upgrade_slam_14f(S: list[Image.Image]) -> list[Image.Image]:
    """Upgrade 8 Slam keyframes -> 14 high-impact smooth pixel-VFX frames."""
    s1, s2, s3, s4, s5, s6, s7, s8 = S
    frames: list[Image.Image] = []
    # F1..F6: windup coil -> mid-lift -> overhead lock -> blazing peak -> crouch anticipation
    frames.append(s1)
    frames.append(s2)
    f3_mid = shift_frame(s2, 1, -2)
    d = ImageDraw.Draw(f3_mid)
    draw_star_spark(d, 44, 24, 2, C_ORANGE)
    frames.append(f3_mid)
    f4 = s3.copy()
    d = ImageDraw.Draw(f4)
    draw_star_spark(d, 86, 16, 3, C_ORANGE)
    frames.append(f4)
    frames.append(s4)
    # F6: blazing overhead hold charge star & crouched tension (no awkward tiny arc)
    f6_hold = tint_rim(shift_frame(s4, 0, -1), (255, 201, 94), 0.24)
    d = ImageDraw.Draw(f6_hold)
    draw_star_spark(d, 30, 18, 8, C_ORANGE)
    draw_star_spark(d, 30, 18, 5, C_SOLAR_GOLD)
    draw_star_spark(d, 52, 16, 2, C_WHITE_GOLD)
    frames.append(f6_hold)
    # F7: IMPACT FLASH FRAME (skipped when ReduceFlashes == true!) — dark gothic armor + blazing white-gold rim & cleave arc!
    f7_flash = tint_rim(s5, (255, 243, 204), 0.85)
    draw_pixel_arc(f7_flash, 56, 68, 62, 56, -72, 68, 6, C_CRIMSON_HI, C_ORANGE, C_WHITE_GOLD)
    d = ImageDraw.Draw(f7_flash)
    draw_star_spark(d, 108, 102, 8, C_WHITE_GOLD)
    frames.append(f7_flash)
    # F8: explosive crimson-gold smear cleave
    f8 = s5.copy()
    draw_pixel_arc(f8, 56, 68, 60, 54, -64, 72, 4, C_CRIMSON, C_VERMILION, C_SOLAR_GOLD)
    d = ImageDraw.Draw(f8)
    for sx, sy, sr in ((110, 48, 3), (116, 74, 4), (104, 104, 3)):
        draw_star_spark(d, sx, sy, sr, C_ORANGE)
    frames.append(f8)
    # F9: heavy ground slam impact + crisp molten star sparks (no crude diagonal sticks)
    f9 = shift_frame(s6, 0, 2)
    d = ImageDraw.Draw(f9)
    for sx, sy, sr, col in (
        (100, 115, 8, C_SOLAR_GOLD),
        (100, 115, 4, C_WHITE_GOLD),
        (82, 108, 4, C_ORANGE),
        (114, 98, 4, C_ORANGE),
        (92, 92, 3, C_CRIMSON_HI),
        (118, 114, 3, C_SOLAR_GOLD),
    ):
        draw_star_spark(d, sx, sy, sr, col)
    frames.append(f9)
    # F10: tremor hold + rising molten flame plume
    f10 = s6.copy()
    d = ImageDraw.Draw(f10)
    for sx, sy, sr in ((92, 88, 4), (108, 78, 3), (118, 96, 3), (80, 104, 3), (102, 116, 5)):
        draw_star_spark(d, sx, sy, sr, C_ORANGE if sy < 100 else C_SOLAR_GOLD)
    frames.append(f10)
    # F11: straining pull-out + dripping molten sparks
    f11 = s7.copy()
    d = ImageDraw.Draw(f11)
    draw_star_spark(d, 104, 112, 3, C_ORANGE)
    d.rectangle([108, 114, 110, 118], fill=C_VERMILION)
    frames.append(f11)
    # F12: mid lift-out transition
    f12 = shift_frame(s7, -1, -2)
    d = ImageDraw.Draw(f12)
    draw_star_spark(d, 106, 98, 2, C_WARM_GOLD)
    frames.append(f12)
    # F13: heavy lift recovery
    f13 = shift_frame(s8, 0, 1)
    d = ImageDraw.Draw(f13)
    draw_star_spark(d, 110, 38, 2, C_WARM_GOLD)
    frames.append(f13)
    # F14: clean grounded stance
    frames.append(s8)
    return frames


def upgrade_charge_12f(C: list[Image.Image], skid_ref: Image.Image) -> list[Image.Image]:
    """Upgrade 4 Charge keyframes -> 12 kinetic dash + skid-brake frames."""
    c1, c2, c3, c4 = C
    frames: list[Image.Image] = []
    # F1..F4: low crouch -> deeper coil -> pull-back -> visor glint charge lock
    frames.append(c1)
    frames.append(shift_frame(c1, -1, 1))
    frames.append(c2)
    f4_lock = tint_rim(c2, (255, 223, 53), 0.20)
    d = ImageDraw.Draw(f4_lock)
    draw_star_spark(d, 68, 38, 5, C_WHITE_GOLD)
    draw_star_spark(d, 20, 62, 6, C_ORANGE)
    frames.append(f4_lock)
    # F5..F8: 4-frame blazing dash wake loop (crisp trailing ember sparks, zero MS-Paint speed lines)
    f5 = shift_frame(c3, 1, 0)
    d = ImageDraw.Draw(f5)
    for sx, sy, col in ((26, 48, C_CRIMSON_HI), (20, 66, C_ORANGE), (34, 82, C_SOLAR_GOLD)):
        d.point((sx, sy), fill=col)
    draw_star_spark(d, 16, 56, 2, C_CRIMSON_HI)
    frames.append(f5)
    f6 = tint_rim(shift_frame(c3, 3, -1), (255, 139, 38), 0.26)
    d = ImageDraw.Draw(f6)
    for sx, sy, col in ((18, 42, C_WHITE_GOLD), (28, 60, C_ORANGE), (14, 78, C_CRIMSON_HI), (30, 96, C_WARM_GOLD)):
        d.point((sx, sy), fill=col)
    draw_star_spark(d, 114, 72, 4, C_SOLAR_GOLD)
    draw_star_spark(d, 22, 52, 2, C_ORANGE)
    frames.append(f6)
    f7 = shift_frame(c3, 2, 1)
    draw_pixel_arc(f7, 98, 68, 26, 36, -65, 65, 3, C_CRIMSON_HI, C_ORANGE, C_WHITE_GOLD)
    d = ImageDraw.Draw(f7)
    for sx, sy, col in ((24, 46, C_ORANGE), (18, 72, C_CRIMSON_HI), (32, 90, C_SOLAR_GOLD)):
        d.point((sx, sy), fill=col)
    frames.append(f7)
    f8 = shift_frame(c3, 0, -1)
    d = ImageDraw.Draw(f8)
    for sx, sy, col in ((28, 44, C_SOLAR_GOLD), (20, 62, C_CRIMSON_HI), (26, 84, C_ORANGE)):
        d.point((sx, sy), fill=col)
    draw_star_spark(d, 16, 68, 2, C_ORANGE)
    frames.append(f8)
    # F9..F12: fiery boot-skid anchor-brake & recovery
    f9 = shift_frame(skid_ref, -2, 2)
    d = ImageDraw.Draw(f9)
    for sx, sy, sr in ((96, 118, 5), (110, 114, 4), (72, 119, 4), (118, 106, 3)):
        draw_star_spark(d, sx, sy, sr, C_ORANGE if sr >= 4 else C_SOLAR_GOLD)
    for sx, sy, col in ((56, 118, C_CRIMSON_HI), (64, 115, C_WARM_GOLD)):
        d.point((sx, sy), fill=col)
    frames.append(f9)
    f10 = shift_frame(skid_ref, 0, 1)
    d = ImageDraw.Draw(f10)
    for sx, sy, sr in ((98, 116, 3), (112, 108, 2), (76, 118, 2)):
        draw_star_spark(d, sx, sy, sr, C_WARM_GOLD)
    frames.append(f10)
    frames.append(shift_frame(c4, 0, 1))
    frames.append(c4)
    return frames


def upgrade_rain_12f(R: list[Image.Image]) -> list[Image.Image]:
    """Upgrade 4 Rain keyframes (right-side scythe!) -> 12 smooth ritual channel frames."""
    r1, r2, r3, r4 = R
    frames: list[Image.Image] = []
    # F1..F5: shift vertical -> plant scythe -> halo crack -> split-open mid -> raising gauntlet
    frames.append(r1)
    f2 = r2.copy()
    d = ImageDraw.Draw(f2)
    draw_star_spark(d, 104, 118, 5, C_SOLAR_GOLD)
    draw_star_spark(d, 90, 116, 2, C_CRIMSON_HI)
    draw_star_spark(d, 114, 114, 2, C_ORANGE)
    frames.append(f2)
    f3 = tint_rim(r2, (255, 223, 53), 0.20)
    d = ImageDraw.Draw(f3)
    draw_star_spark(d, 64, 24, 6, C_SOLAR_GOLD)
    draw_star_spark(d, 104, 118, 4, C_ORANGE)
    frames.append(f3)
    f4_split = tint_rim(shift_frame(r3, 0, -1), (255, 201, 94), 0.16)
    d = ImageDraw.Draw(f4_split)
    draw_star_spark(d, 64, 18, 5, C_WHITE_GOLD)
    frames.append(f4_split)
    frames.append(r3)
    # F6..F9: 4-frame skyward halo-shatter channeling loop (crisp rising sparks, no red sticks or flat arcs)
    f6 = r4.copy()
    d = ImageDraw.Draw(f6)
    for x0, y0, sr in ((32, 26, 2), (48, 14, 3), (64, 10, 3), (82, 16, 2)):
        draw_star_spark(d, x0, y0, sr, C_SOLAR_GOLD)
    frames.append(f6)
    f7 = tint_rim(shift_frame(r4, 0, -1), (255, 201, 94), 0.26)
    d = ImageDraw.Draw(f7)
    for sx, sy, sr in ((26, 20, 4), (44, 10, 3), (66, 8, 5), (88, 14, 3)):
        draw_star_spark(d, sx, sy, sr, C_WHITE_GOLD if sr >= 5 else C_ORANGE)
    frames.append(f7)
    f8 = tint_rim(r4, (255, 243, 139), 0.34)
    d = ImageDraw.Draw(f8)
    for sx, sy, sr in ((30, 14, 3), (48, 8, 3), (64, 10, 6), (82, 12, 3), (96, 20, 2)):
        draw_star_spark(d, sx, sy, sr, C_WHITE_GOLD if sr >= 5 else C_SOLAR_GOLD)
    frames.append(f8)
    f9 = tint_rim(shift_frame(r4, 0, 1), (255, 139, 38), 0.22)
    d = ImageDraw.Draw(f9)
    for sx, sy, sr in ((34, 16, 3), (58, 12, 4), (84, 18, 3)):
        draw_star_spark(d, sx, sy, sr, C_SOLAR_GOLD)
    frames.append(f9)
    # F10..F12: halo shards descend & arm lowers
    f10 = r3.copy()
    d = ImageDraw.Draw(f10)
    draw_star_spark(d, 64, 22, 3, C_ORANGE)
    frames.append(f10)
    frames.append(r2)
    frames.append(r1)
    return frames


def pack_grid_atlas(
    frames: list[Image.Image],
    cell_w: int,
    cell_h: int,
    atlas_w: int,
    atlas_h: int,
    gutter: int = GUTTER,
) -> tuple[Image.Image, list[list[int]]]:
    cols = (atlas_w - gutter) // (cell_w + gutter)
    rows = (atlas_h - gutter) // (cell_h + gutter)
    if len(frames) > cols * rows:
        raise RuntimeError(f"Atlas {atlas_w}x{atlas_h} holds {cols * rows} cells, need {len(frames)}")
    atlas = Image.new("RGBA", (atlas_w, atlas_h), (0, 0, 0, 0))
    rects: list[list[int]] = []
    for i, fr in enumerate(frames):
        ox = gutter + (i % cols) * (cell_w + gutter)
        oy = gutter + (i // cols) * (cell_h + gutter)
        atlas.alpha_composite(fr, (ox, oy))
        rects.append([ox, oy, cell_w, cell_h])
    return atlas, rects


def slice_existing_grid(path: Path, cols: int, rows: int, cw: int, ch: int) -> list[Image.Image]:
    sheet = Image.open(path).convert("RGBA")
    out: list[Image.Image] = []
    for r in range(rows):
        for c in range(cols):
            out.append(sheet.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch)))
    return out


def opaque_body_height(img: Image.Image) -> int:
    bb = img.getbbox()
    return (bb[3] - bb[1]) if bb else 0


def _tint_mob_rim(img: Image.Image, rim_rgb: tuple[int, int, int], strength: float = 0.45) -> Image.Image:
    """Crisp additive rim highlight on opaque pixels for hit-flash & attack charge frames."""
    arr = np.array(img.convert("RGBA")).copy()
    op = arr[:, :, 3] > 0
    for ch in range(3):
        arr[op, ch] = np.clip(
            arr[op, ch].astype(np.float32) * (1.0 - strength) + rim_rgb[ch] * strength,
            0,
            255,
        ).astype(np.uint8)
    return Image.fromarray(arr, mode="RGBA")


def _shift_mob_region(
    img: Image.Image,
    dx_fn: Any,
    dy_fn: Any,
    clamp_margin: int = 1,
) -> Image.Image:
    """Shift pixels per-(x,y) region (halo bob, cloak billow, tail whip) without blurring."""
    arr = np.array(img.convert("RGBA"))
    h, w = arr.shape[:2]
    out = np.zeros_like(arr)
    ys, xs = np.where(arr[:, :, 3] > 0)
    for y, x in zip(ys.tolist(), xs.tolist()):
        nx = max(clamp_margin, min(w - 1 - clamp_margin, x + int(dx_fn(x, y))))
        ny = max(clamp_margin, min(h - 1 - clamp_margin, y + int(dy_fn(x, y))))
        out[ny, nx] = arr[y, x]
    return Image.fromarray(out, mode="RGBA")


def _blend_pixel_inbetween(a: Image.Image, b: Image.Image, w: int, h: int, bias: float = 0.5) -> Image.Image:
    """Crisp pixel-art in-between favoring sharper contour edges (zero mushy alpha)."""
    aa = np.array(a.convert("RGBA")).astype(np.float32)
    ba = np.array(b.convert("RGBA")).astype(np.float32)
    a_on = aa[:, :, 3] > 128
    b_on = ba[:, :, 3] > 128
    out = np.zeros((h, w, 4), dtype=np.uint8)
    both = a_on & b_on
    src_a = aa[:, :, :3]
    src_b = ba[:, :, :3]
    # Pick closer frame color to preserve crisp native palette colors
    pick = src_a if bias <= 0.5 else src_b
    out[both, :3] = pick[both].astype(np.uint8)
    out[both, 3] = 255
    # Fill single-side silhouette pixels cleanly based on bias
    only_a = a_on & (~b_on)
    only_b = b_on & (~a_on)
    if bias <= 0.5:
        out[only_a, :3] = src_a[only_a].astype(np.uint8)
        out[only_a, 3] = 255
    else:
        out[only_b, :3] = src_b[only_b].astype(np.uint8)
        out[only_b, 3] = 255
    return Image.fromarray(out, mode="RGBA")


def upgrade_pilgrim_48f(raw_32: list[Image.Image]) -> dict[str, tuple[float, bool, list[Image.Image]]]:
    """Expand Pilgrim (64x64) from 32f -> 48f (fits 512x512 = 49 slots with 1px gutter)."""
    p_idle_src = raw_32[0:6]
    p_run_src = raw_32[6:14]
    p_atk_src = raw_32[14:20]
    p_hit_src = raw_32[20:24]
    p_dth_src = raw_32[24:32]

    # Colors matched directly to Pilgrim native art
    P_GOLD = (242, 200, 96, 255)
    P_WHITE_GOLD = (255, 243, 196, 255)
    P_CRIM = (223, 46, 72, 255)
    P_SHADOW = (38, 22, 42, 255)

    # 1. Idle (8f @ 9fps): breathing cloak sway + independent halo bob + eye glint + gold motes
    idle: list[Image.Image] = []
    halo_bobs = [-1, -1, 0, 1, 1, 0, -1, -2]
    cape_sways = [0, -1, -1, 0, 1, 1, 0, 0]
    for i in range(8):
        base = p_idle_src[i % len(p_idle_src)]
        hb = halo_bobs[i]
        cs = cape_sways[i]
        fr = _shift_mob_region(
            base,
            lambda x, y, cs=cs: cs if (y >= 26 and y <= 49 and x < 26) else 0,
            lambda x, y, hb=hb: hb if y < 22 else (1 if (i in (3, 4) and 22 <= y < 44) else 0),
        )
        d = ImageDraw.Draw(fr)
        if i in (1, 5):
            draw_star_spark(d, 35, 24, 1, P_CRIM, P_WHITE_GOLD)
        if i % 2 == 0:
            mx = 16 + (i * 5) % 24
            my = 16 + (i * 7) % 26
            d.point((mx, my), fill=P_GOLD)
        if i in (3, 7):
            d.point((28, 8 + hb), fill=P_WHITE_GOLD)
        idle.append(fr)

    # 2. Run (12f @ 13fps): expanded 12f ghostly march with cloak billow & dust wisps
    run: list[Image.Image] = []
    for k in range(12):
        idx_f = (k * len(p_run_src)) / 12.0
        i0 = int(idx_f) % len(p_run_src)
        i1 = (i0 + 1) % len(p_run_src)
        frac = idx_f - int(idx_f)
        if frac < 0.25:
            fr = p_run_src[i0].copy()
        elif frac > 0.75:
            fr = p_run_src[i1].copy()
        else:
            fr = _blend_pixel_inbetween(p_run_src[i0], p_run_src[i1], 64, 64, bias=frac)
        # Trailing hem flutter + subtle halo inertia
        billow = -1 if (k % 4 in (1, 2)) else 0
        hb = -1 if (k % 6 in (2, 3)) else 0
        fr = _shift_mob_region(
            fr,
            lambda x, y, b=billow: b if (x < 22 and 28 <= y <= 50) else 0,
            lambda x, y, h=hb: h if y < 20 else 0,
        )
        d = ImageDraw.Draw(fr)
        if k % 3 == 0:
            d.point((18 - (k % 4), 54), fill=P_SHADOW)
            d.point((14, 52 - (k % 3)), fill=P_GOLD)
        if k % 4 == 2:
            d.point((12, 42), fill=P_GOLD)
            d.point((9, 44), fill=P_SHADOW)
        run.append(fr)

    # 3. Attack (10f @ 16fps): hunch charge -> conjure & push crimson-gold Eclipse Orb (NO knife blade!) -> recoil
    def _replace_knife_with_orb(src: Image.Image, ox: int, oy: int, r: int, bright: bool = False) -> Image.Image:
        arr = np.array(src.convert("RGBA")).copy()
        # Mask out the protruding orange blade tip on the right side of Pilgrim's hand
        arr[25:38, 44:63, 3] = 0
        out = Image.fromarray(arr, mode="RGBA")
        d = ImageDraw.Draw(out)
        # Outer crimson-gold aura ring + dark void eclipse core + bright spark highlight
        d.ellipse([ox - r - 1, oy - r - 1, ox + r + 1, oy + r + 1], fill=P_CRIM)
        d.ellipse([ox - r, oy - r, ox + r, oy + r], fill=P_GOLD if bright else P_CRIM)
        core_r = max(1, r - 2)
        d.ellipse([ox - core_r, oy - core_r, ox + core_r, oy + core_r], fill=(24, 10, 28, 255))
        d.point((ox - 1, oy - 1), fill=P_WHITE_GOLD)
        if bright:
            draw_star_spark(d, ox, oy, r + 2, P_GOLD, P_WHITE_GOLD)
        return out

    attack: list[Image.Image] = []
    attack.append(shift_frame(p_atk_src[0], -1, 1))
    # F2-F3: charge Eclipse Orb in front of clasped hands
    f_ch = _tint_mob_rim(shift_frame(p_atk_src[0], -2, 1), (255, 198, 96), 0.22)
    f_ch = _replace_knife_with_orb(f_ch, 45, 31, 3, bright=False)
    attack.append(f_ch)
    f_ch2 = _tint_mob_rim(shift_frame(p_atk_src[1], -1, 0), (255, 128, 72), 0.28)
    f_ch2 = _replace_knife_with_orb(f_ch2, 48, 31, 4, bright=True)
    attack.append(f_ch2)
    # F4-F5: explosive orb launch thrust + crisp crimson-gold release arc
    f_sm1 = _replace_knife_with_orb(shift_frame(p_atk_src[2], 2, 0), 53, 31, 5, bright=True)
    draw_pixel_arc(f_sm1, 44, 31, 15, 14, -62, 62, 2, P_CRIM, P_GOLD, P_WHITE_GOLD)
    attack.append(f_sm1)
    f_sm2 = _replace_knife_with_orb(
        _tint_mob_rim(shift_frame(p_atk_src[2], 3, 0), (255, 232, 162), 0.28),
        56,
        31,
        4,
        bright=True,
    )
    draw_pixel_arc(f_sm2, 46, 31, 16, 15, -48, 52, 2, P_CRIM, P_WHITE_GOLD)
    attack.append(f_sm2)
    # F6: follow-through recoil with lingering golden-crimson orb sparks
    f_ft = shift_frame(p_atk_src[3], 2, 0)
    ft_arr = np.array(f_ft.convert("RGBA")).copy()
    ft_arr[25:38, 44:63, 3] = 0
    f_ft = Image.fromarray(ft_arr, mode="RGBA")
    d = ImageDraw.Draw(f_ft)
    for sx, sy, col in ((50, 26, P_GOLD), (56, 31, P_CRIM), (52, 36, P_WHITE_GOLD), (59, 28, P_GOLD)):
        d.point((sx, sy), fill=col)
    attack.append(f_ft)
    attack.append(shift_frame(p_atk_src[4], 1, 0))
    attack.append(p_atk_src[4].copy())
    attack.append(p_atk_src[5].copy())
    attack.append(p_idle_src[0].copy())

    # 4. Hit (6f @ 22fps): snappy knockback + warm-white rim flash + sparks + recovery
    hit: list[Image.Image] = [
        _tint_mob_rim(shift_frame(p_hit_src[0], -2, 0), (255, 246, 224), 0.72),
        _tint_mob_rim(shift_frame(p_hit_src[1], -3, -1), (255, 196, 128), 0.45),
        shift_frame(p_hit_src[1], -2, 0),
        shift_frame(p_hit_src[2], -1, 0),
        p_hit_src[3].copy(),
        p_idle_src[0].copy(),
    ]
    d_h = ImageDraw.Draw(hit[1])
    for sx, sy, col in ((46, 22, P_WHITE_GOLD), (50, 30, P_CRIM), (44, 38, P_GOLD)):
        d_h.point((sx, sy), fill=col)

    # 5. Death (12f @ 14fps): smooth cloak collapse + halo shard shatter + rising golden soul-ash
    death: list[Image.Image] = []
    rng_p = random.Random(301)
    for k in range(12):
        if k < 8:
            fr = p_dth_src[k].copy()
        else:
            # Soft drifting final soul motes expanding from p_dth_src[7]
            fr = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        d = ImageDraw.Draw(fr)
        if k == 1:
            draw_star_spark(d, 30, 12, 3, P_WHITE_GOLD, P_WHITE_GOLD)
        elif k in (2, 3, 4, 5):
            # Shattered halo fragments drifting outward/upward
            for j in range(3 + k):
                ex = 18 + rng_p.randint(0, 28)
                ey = max(4, 32 - k * 3 + rng_p.randint(-10, 14))
                d.point((ex, ey), fill=P_GOLD if j % 2 == 0 else P_CRIM)
        elif k >= 6:
            count = max(1, 14 - k)
            for j in range(count):
                ex = 20 + rng_p.randint(0, 24)
                ey = max(3, 42 - k * 3 + rng_p.randint(-8, 10))
                col = P_WHITE_GOLD if j == 0 else P_GOLD
                if k < 10 and j % 3 == 0:
                    draw_star_spark(d, ex, ey, 1, col, P_WHITE_GOLD)
                else:
                    d.point((ex, ey), fill=col)
        death.append(fr)

    assert len(idle) + len(run) + len(attack) + len(hit) + len(death) == 48
    return {
        "idle": (9, True, idle),
        "run": (13, True, run),
        "attack": (16, False, attack),
        "hit": (22, False, hit),
        "death": (14, False, death),
    }


def upgrade_wolf_52f(raw_32: list[Image.Image]) -> dict[str, tuple[float, bool, list[Image.Image]]]:
    """Expand Wolf (96x64) from 32f -> 52f (fits 1024x512 = 70 slots with 1px gutter)."""
    w_idle_src = raw_32[0:6]
    w_run_src = raw_32[6:14]
    w_atk_src = raw_32[14:20]
    w_hit_src = raw_32[20:24]
    w_dth_src = raw_32[24:32]

    W_SILVER = (224, 232, 248, 255)
    W_WHITE = (255, 250, 242, 255)
    W_CRIM = (232, 46, 72, 255)
    W_DUST = (128, 134, 158, 255)

    # 1. Idle (8f @ 9fps): prowling breath + ear/tail twitch + moon crest pulse
    idle: list[Image.Image] = []
    tail_shifts = [0, -1, -1, 0, 1, 1, 0, -1]
    for i in range(8):
        base = w_idle_src[i % len(w_idle_src)]
        ts = tail_shifts[i]
        fr = _shift_mob_region(
            base,
            lambda x, y, ts=ts: ts if x < 28 else 0,
            lambda x, y, i=i: (1 if (i in (3, 4) and 22 <= y < 44) else (ts if x < 26 and y < 34 else 0)),
        )
        d = ImageDraw.Draw(fr)
        if i in (2, 6):
            d.point((69, 26), fill=W_WHITE)
            d.point((68, 26), fill=W_CRIM)
        if i in (3, 4):
            d.point((54, 30), fill=W_CRIM)
        idle.append(fr)

    # 2. Run (12f @ 16fps): fluid feral gallop + tail/mane whip + paw dust + crimson speed wisps
    run: list[Image.Image] = []
    for k in range(12):
        idx_f = (k * len(w_run_src)) / 12.0
        i0 = int(idx_f) % len(w_run_src)
        i1 = (i0 + 1) % len(w_run_src)
        frac = idx_f - int(idx_f)
        if frac < 0.25:
            fr = w_run_src[i0].copy()
        elif frac > 0.75:
            fr = w_run_src[i1].copy()
        else:
            fr = _blend_pixel_inbetween(w_run_src[i0], w_run_src[i1], 96, 64, bias=frac)
        whip = -1 if (k % 3 == 1) else (1 if (k % 3 == 2) else 0)
        fr = _shift_mob_region(
            fr,
            lambda x, y, w=whip: w if (x < 30 and y < 42) else 0,
            lambda x, y: 0,
        )
        d = ImageDraw.Draw(fr)
        # Paw dust kicks on stride contact frames
        if k in (0, 3, 6, 9):
            px = 26 if (k % 6 == 0) else 62
            d.rectangle([px - 2, 51, px, 52], fill=W_DUST)
            d.point((px - 5, 49), fill=W_SILVER)
        # Subtle crimson speed wisps trailing behind the pack runner
        if k % 2 == 1:
            d.line([(8, 28 + (k % 3) * 4), (18, 28 + (k % 3) * 4)], fill=W_CRIM, width=1)
        if k % 4 == 0:
            d.line([(10, 36), (22, 36)], fill=W_SILVER, width=1)
        run.append(fr)

    # 3. Attack (12f @ 18fps): crouched pounce -> lunge with jagged claw-slash arcs -> landing skid
    attack: list[Image.Image] = []
    attack.append(shift_frame(w_atk_src[0], -2, 1))
    f_crouch = _tint_mob_rim(shift_frame(w_atk_src[0], -3, 2), (232, 46, 72), 0.25)
    ImageDraw.Draw(f_crouch).line([(68, 28), (78, 24)], fill=W_CRIM, width=1)
    attack.append(f_crouch)
    attack.append(shift_frame(w_atk_src[1], -1, 1))
    # Mid-air pounce lunge
    f_l1 = shift_frame(w_atk_src[1], 2, -2)
    draw_pixel_arc(f_l1, 64, 30, 18, 14, -55, 50, 2, W_CRIM, W_SILVER)
    attack.append(f_l1)
    # Explosive claw-slash smear frames
    f_s1 = _tint_mob_rim(shift_frame(w_atk_src[2], 3, -1), (255, 224, 210), 0.30)
    draw_pixel_arc(f_s1, 68, 32, 22, 17, -65, 65, 2, W_CRIM, W_WHITE)
    draw_pixel_arc(f_s1, 66, 34, 16, 13, -45, 50, 1, W_SILVER, W_WHITE)
    attack.append(f_s1)
    f_s2 = shift_frame(w_atk_src[2], 4, 0)
    draw_pixel_arc(f_s2, 70, 34, 21, 16, -40, 70, 2, W_CRIM, W_SILVER)
    attack.append(f_s2)
    # Impact sparks + landing skid
    f_land = shift_frame(w_atk_src[3], 2, 1)
    d = ImageDraw.Draw(f_land)
    for sx, sy in ((78, 50), (72, 51), (82, 48)):
        d.point((sx, sy), fill=W_DUST)
    d.line([(62, 52), (82, 52)], fill=W_SILVER, width=1)
    attack.append(f_land)
    attack.append(shift_frame(w_atk_src[3], 1, 1))
    attack.append(shift_frame(w_atk_src[4], 1, 0))
    attack.append(w_atk_src[4].copy())
    attack.append(w_atk_src[5].copy())
    attack.append(w_idle_src[0].copy())

    # 4. Hit (6f @ 22fps): snappy stagger + bright flash + silver/crimson sparks
    hit: list[Image.Image] = [
        _tint_mob_rim(shift_frame(w_hit_src[0], -2, 0), (255, 246, 224), 0.72),
        _tint_mob_rim(shift_frame(w_hit_src[1], -4, -1), (255, 164, 152), 0.45),
        shift_frame(w_hit_src[1], -3, 0),
        shift_frame(w_hit_src[2], -1, 0),
        w_hit_src[3].copy(),
        w_idle_src[0].copy(),
    ]
    dh = ImageDraw.Draw(hit[1])
    for sx, sy, col in ((70, 24, W_WHITE), (76, 30, W_CRIM), (66, 38, W_SILVER)):
        dh.point((sx, sy), fill=col)

    # 5. Death (14f @ 15fps): tumble + shattering moonlight-crimson shards dissolving skyward
    death: list[Image.Image] = []
    rng_w = random.Random(502)
    for k in range(14):
        if k < 8:
            fr = w_dth_src[k].copy()
        else:
            fr = Image.new("RGBA", (96, 64), (0, 0, 0, 0))
        d = ImageDraw.Draw(fr)
        if k in (1, 2):
            draw_star_spark(d, 54, 28, 2, W_CRIM, W_WHITE)
        if 2 <= k <= 12:
            count = max(2, 16 - k)
            for j in range(count):
                ex = 22 + rng_w.randint(0, 52)
                ey = max(3, 46 - k * 3 + rng_w.randint(-8, 12))
                col = W_WHITE if j % 5 == 0 else (W_CRIM if j % 3 == 0 else W_SILVER)
                if k >= 6 and j % 4 == 0:
                    draw_star_spark(d, ex, ey, 1, col, W_WHITE)
                else:
                    d.point((ex, ey), fill=col)
        death.append(fr)

    assert len(idle) + len(run) + len(attack) + len(hit) + len(death) == 52
    return {
        "idle": (9, True, idle),
        "run": (16, True, run),
        "attack": (18, False, attack),
        "hit": (22, False, hit),
        "death": (15, False, death),
    }


def build_contact_sheet(
    pilgrim_clips: dict[str, list[Image.Image]],
    wolf_clips: dict[str, list[Image.Image]],
    warden_states: dict[str, list[Image.Image]],
    warden_combat: dict[str, list[Image.Image]],
    manifest: dict[str, Any],
    pilgrim_count: int,
    wolf_count: int,
) -> Image.Image:
    """Render clean #1C2130 PNG verification sheet (NO GIF) synced directly to atlas_manifest.json."""
    bg = (28, 33, 48, 255)
    panel_w = 1920
    pilgrim_meta = manifest["entities"]["mob_walker"]["clips"]
    wolf_meta = manifest["entities"]["mob_runner"]["clips"]
    warden_meta = manifest["entities"]["mob_boss_crimson_warden"]["clips"]

    def _wlabel(clip_key: str, display_name: str, frames: list[Image.Image], desc: str) -> str:
        fps = warden_meta[clip_key]["fps"]
        return f"WARDEN {display_name} ({len(frames)}f @ {fps}fps) - {desc}"

    warden_total = sum(len(v) for v in warden_states.values()) + sum(len(v) for v in warden_combat.values())
    rows_spec: list[tuple[str, list[Image.Image], int, int]] = [
        (
            f"PILGRIM (Walker, {pilgrim_count}f total; run @ {pilgrim_meta['run']['fps']}fps, atk @ {pilgrim_meta['attack']['fps']}fps) - idle/run/attack/hit/death samples (64x64 @ 1x)",
            [
                pilgrim_clips["idle"][0], pilgrim_clips["idle"][4],
                pilgrim_clips["run"][0], pilgrim_clips["run"][4],
                pilgrim_clips["attack"][0], pilgrim_clips["attack"][2], pilgrim_clips["attack"][3],
                pilgrim_clips["attack"][4], pilgrim_clips["attack"][6],
                pilgrim_clips["hit"][0], pilgrim_clips["death"][2], pilgrim_clips["death"][4], pilgrim_clips["death"][6],
            ],
            64,
            64,
        ),
        (
            f"WOLF (Runner, {wolf_count}f total; run @ {wolf_meta['run']['fps']}fps, atk @ {wolf_meta['attack']['fps']}fps) - idle/run/attack/hit/death samples (96x64 @ 1x)",
            [
                wolf_clips["idle"][0], wolf_clips["run"][0], wolf_clips["run"][2], wolf_clips["run"][4],
                wolf_clips["attack"][1], wolf_clips["attack"][4], wolf_clips["attack"][6],
                wolf_clips["attack"][8], wolf_clips["hit"][0],
                wolf_clips["death"][2], wolf_clips["death"][4], wolf_clips["death"][7],
            ],
            96,
            64,
        ),
        (_wlabel("idle", "idle P1", warden_states["idle"], "1:1 native video idle (128x128)"), warden_states["idle"], 128, 128),
        (_wlabel("idle_phase2", "idle P2", warden_states["idle_phase2"], "blazing chest/halo pulse (128x128)"), warden_states["idle_phase2"], 128, 128),
        (_wlabel("intro", "intro", warden_states["intro"], "pillar descent & landing"), warden_states["intro"], 128, 128),
        (_wlabel("phase_shift", "phase_shift", warden_states["phase_shift"], "solar eruption awakening"), warden_states["phase_shift"], 128, 128),
        (_wlabel("death", "death", warden_states["death"], "kneel, shatter & ash dissolve"), warden_states["death"], 128, 128),
        (_wlabel("run", "run", warden_combat["run"], "1:1 native video armored stride"), warden_combat["run"], 128, 128),
        (_wlabel("slam", "slam", warden_combat["slam"], "F7=flash impact (skipped ReduceFlashes)"), warden_combat["slam"], 128, 128),
        (_wlabel("charge_windup", "charge_windup", warden_combat["charge_windup"], "coil, dash wake & boot-skid"), warden_combat["charge_windup"], 128, 128),
        (_wlabel("rain_windup", "rain_windup", warden_combat["rain_windup"], "FIXED right-side scythe + halo shatter"), warden_combat["rain_windup"], 128, 128),
    ]
    total_h = 64 + sum(max(92, ch + 46) for _, _, _, ch in rows_spec)
    sheet = Image.new("RGBA", (panel_w, total_h), bg)
    draw = ImageDraw.Draw(sheet)
    draw.text(
        (20, 18),
        f"VOXEL DAWN PR #30 v22 - Upgraded Mobs (Pilgrim {pilgrim_count}f, Wolf {wolf_count}f) + De-AI'd Gothic Warden ({warden_total}f, 1:1 native video idle/run, #1C2130)",
        fill=(255, 226, 126, 255),
    )
    y = 54
    for label, frames, cw, ch in rows_spec:
        row_h = max(92, ch + 46)
        draw.rectangle([14, y, panel_w - 14, y + row_h - 8], outline=(62, 70, 96, 255))
        draw.text((24, y + 8), label, fill=(214, 222, 240, 255))
        scale = 1 if cw >= 128 else 1
        x = 24
        for idx, fr in enumerate(frames):
            f_draw = fr if scale == 1 else fr.resize((cw * scale, ch * scale), Image.Resampling.NEAREST)
            # Subtle foot baseline tick
            fy = y + 30 + ch - 8
            if cw == 128:
                draw.line([(x + 28, y + 30 + BOSS_FEET_Y), (x + 100, y + 30 + BOSS_FEET_Y)], fill=(68, 78, 108, 255))
            sheet.alpha_composite(f_draw, (x, y + 30))
            draw.text((x + 4, y + 30 + 2), f"F{idx + 1}", fill=(176, 188, 218, 255))
            x += f_draw.width + 6
        y += row_h
    return sheet


def verify_atlas_gutters(atlas: Image.Image, rects: list[list[int]], name: str) -> None:
    arr = np.array(atlas)
    aw, ah = atlas.size
    for i, (ox, oy, fw, fh) in enumerate(rects):
        assert ox >= 1 and oy >= 1 and ox + fw < aw and oy + fh < ah, f"{name}[{i}] out of bounds"
        # Check 1px transparent gutter around each frame
        if np.any(arr[oy - 1, ox : ox + fw, 3] != 0):
            raise AssertionError(f"{name}[{i}] top gutter bleed at y={oy - 1}")
        if np.any(arr[oy + fh, ox : ox + fw, 3] != 0):
            raise AssertionError(f"{name}[{i}] bottom gutter bleed at y={oy + fh}")
        if np.any(arr[oy : oy + fh, ox - 1, 3] != 0):
            raise AssertionError(f"{name}[{i}] left gutter bleed at x={ox - 1}")
        if np.any(arr[oy : oy + fh, ox + fw, 3] != 0):
            raise AssertionError(f"{name}[{i}] right gutter bleed at x={ox + fw}")


def main() -> None:
    c01_manifest = json.loads((COMBAT01_DIR / "manifest.json").read_text(encoding="utf-8"))

    # 1. Use concept-locked Nano Banana 3 Pilgrim (42f) & Wolf (46f) when present; fallback to VD-Combat-01
    use_concept_mobs = all(
        p.exists()
        for p in (
            NB_PILGRIM_REF,
            NB_WOLF_REF,
            NB_PILGRIM_IW,
            NB_PILGRIM_CAST,
            NB_PILGRIM_HD,
            NB_WOLF_IR,
            NB_WOLF_ATK,
            NB_WOLF_HD,
        )
    )
    if use_concept_mobs:
        pilgrim_map, pilgrim_h = build_concept_pilgrim_42f()
        wolf_map, wolf_h = build_concept_wolf_46f()
        pilgrim_anchor = [32, 59]
        wolf_anchor = [48, 58]
        pilgrim_src_label = "Nano Banana 3 Concept-Locked Eclipse Pilgrim (42f)"
        wolf_src_label = "Nano Banana 3 Concept-Locked Eclipse Wolf (46f) + repo video_strips/23_wolf_run_video_8f_96x64.png"
    else:
        pilgrim_raw = slice_existing_grid(COMBAT01_DIR / "Pilgrim.png", 8, 4, 64, 64)
        wolf_raw = slice_existing_grid(COMBAT01_DIR / "Wolf.png", 8, 4, 96, 64)
        pilgrim_map = upgrade_pilgrim_48f(pilgrim_raw)
        wolf_map = upgrade_wolf_52f(wolf_raw)
        pilgrim_h = opaque_body_height(pilgrim_raw[0])
        wolf_h = opaque_body_height(wolf_raw[0])
        pilgrim_anchor = [32, 56]
        wolf_anchor = [47, 53]
        pilgrim_src_label = "VD-Combat-01/Pilgrim.png (expanded 48f)"
        wolf_src_label = "VD-Combat-01/Wolf.png (expanded 52f)"

    pilgrim_seq: list[Image.Image] = []
    pilgrim_clips_preview: dict[str, list[Image.Image]] = {}
    pilgrim_ranges: dict[str, tuple[int, int, float, bool]] = {}
    for cname, (fps, loop, flist) in pilgrim_map.items():
        s0 = len(pilgrim_seq)
        pilgrim_seq.extend(flist)
        pilgrim_ranges[cname] = (s0, len(pilgrim_seq), fps, loop)
        pilgrim_clips_preview[cname] = flist

    wolf_seq: list[Image.Image] = []
    wolf_clips_preview: dict[str, list[Image.Image]] = {}
    wolf_ranges: dict[str, tuple[int, int, float, bool]] = {}
    for cname, (fps, loop, flist) in wolf_map.items():
        s0 = len(wolf_seq)
        wolf_seq.extend(flist)
        wolf_ranges[cname] = (s0, len(wolf_seq), fps, loop)
        wolf_clips_preview[cname] = flist

    pilgrim_atlas, pilgrim_rects = pack_grid_atlas(pilgrim_seq, 64, 64, 512, 512)
    wolf_atlas, wolf_rects = pack_grid_atlas(wolf_seq, 96, 64, 1024, 512)
    verify_atlas_gutters(pilgrim_atlas, pilgrim_rects, "atlas_walker_nightfiend.png")
    verify_atlas_gutters(wolf_atlas, wolf_rects, "atlas_runner_crawler.png")
    pilgrim_atlas.save(PKG_A_DIR / "atlas_walker_nightfiend.png")
    wolf_atlas.save(PKG_A_DIR / "atlas_runner_crawler.png")

    def build_mob_clips_from_ranges(
        ranges: dict[str, tuple[int, int, float, bool]],
        rects: list[list[int]],
        atlas_name: str,
    ) -> dict[str, Any]:
        out_clips: dict[str, Any] = {}
        for cname, (s0, s1, fps, loop) in ranges.items():
            out_clips[cname] = {
                "atlas": atlas_name,
                "fps": fps,
                "loop": loop,
                "flipXAllowed": True,
                "frames": [{"offset": [ox, oy], "size": [fw, fh]} for ox, oy, fw, fh in rects[s0:s1]],
            }
        return out_clips

    # 2. Extract exact 20-color palette from VD-Combat-01/Warden.png; use Horned Master refs if present!
    warden_sheet = Image.open(COMBAT01_DIR / "Warden.png").convert("RGBA")
    palette = extract_palette(warden_sheet)
    warden_all = slice_existing_grid(COMBAT01_DIR / "Warden.png", 4, 4, 128, 128)
    if NB_MASTER_P1.exists() and NB_MASTER_P2.exists():
        im_m1 = Image.open(NB_MASTER_P1).convert("RGB")
        im_m2 = Image.open(NB_MASTER_P2).convert("RGB")
        raw_m1 = chroma_key_cell(im_m1)
        raw_m2 = chroma_key_cell(im_m2)
        m1_step = detect_sheet_step(im_m1, raw_m1, 112.0, NB_MASTER_P1.name)
        m2_step = detect_sheet_step(im_m2, raw_m2, 112.0, NB_MASTER_P2.name)
        m1 = deai_cell(raw_m1, palette, auto_scale_for_height(raw_m1, 112.0), grid_step=m1_step)
        m2 = deai_cell(raw_m2, palette, auto_scale_for_height(raw_m2, 112.0), grid_step=m2_step)
        # Build tear-proof 10-frame living idle breathing + continuous cape flutter (inverse pull-sampling)
        def make_master_idle(base_im: Image.Image, p2_mode: bool) -> list[Image.Image]:
            bob_seq = [0, 0, 1, 1, 1, 0, 0, -1, -1, 0]
            cape_seq = [0, -1, -2, -2, -1, 0, 1, 1, 1, 0]
            arr_b = np.array(base_im.convert("RGBA"))
            h_b, w_b = arr_b.shape[:2]
            out_i: list[Image.Image] = []
            for idx_i, dy in enumerate(bob_seq):
                fr = np.zeros_like(arr_b)
                cape_dx = cape_seq[idx_i]
                cape_dy = 0.6 if cape_dx < 0 else (-0.6 if cape_dx > 0 else 0.0)
                for y in range(h_b):
                    torso_w = max(0.0, min(1.0, (94.0 - y) / 14.0))
                    sy_base = y - dy * torso_w
                    for x in range(w_b):
                        if y >= 38 and x < 44:
                            cape_taper = max(0.0, min(1.0, (44.0 - x) / 22.0))
                            sx = int(round(x - cape_dx * cape_taper))
                            sy = int(round(sy_base - cape_dy * cape_taper))
                        else:
                            sx = x
                            sy = int(round(sy_base))
                        if 0 <= sx < w_b and 0 <= sy < h_b:
                            px = arr_b[sy, sx]
                            if px[3] > 0:
                                fr[y, x] = px
                im_f = add_crisp_outline(Image.fromarray(fr, mode="RGBA"))
                im_f = animate_warden_fire_and_halo(im_f, idx_i, len(bob_seq), p2_mode)
                d = ImageDraw.Draw(im_f)
                # Subtle extra chest sun-sigil pulse in Phase 2
                if p2_mode:
                    draw_star_spark(d, 64, 52 + dy, 2 if idx_i % 3 == 0 else 1, C_WHITE_GOLD)
                elif idx_i in (1, 6):
                    d.point((64, 52 + dy), fill=C_SOLAR_GOLD)
                out_i.append(im_f)
            return out_i
        if NB_IDLE_VIDEO_STRIP.exists():
            p1_idle = slice_existing_grid(NB_IDLE_VIDEO_STRIP, 10, 1, BOSS_CELL, BOSS_CELL)
            print(f"[video-sprite] Loaded 10f Crimson Warden idle strip from {_display_rel_path(NB_IDLE_VIDEO_STRIP)}")
        else:
            p1_idle = make_master_idle(m1, False)
        p2_idle = make_master_idle(m2, True)
    else:
        p1_idle = warden_all[0:8]
        p2_idle = warden_all[8:16]

    # 3. Slice & De-AI Boss action sheets — EVERY sheet auto-matched to 112px standing height!
    if NB_SLAM_PNG.exists():
        slam_rows, slam_step = split_sheet_cells_with_grid(NB_SLAM_PNG, 112.0, mask_last_watermark=True)
        raw_slam = slam_rows[0] + slam_rows[1]
        slam_scale = auto_scale_for_height(raw_slam[0], 112.0)
    else:
        slam_rows = split_sheet_cells(SLAM_JPG)
        slam_step = None
        raw_slam = slam_rows[0] + slam_rows[1]
        slam_scale = 0.228
    if NB_CR_PNG.exists():
        # mask_last_watermark=False because sparkle slightly overlaps shin on Rain F4 in 1152x864 sheet
        cr_rows, cr_step = split_sheet_cells_with_grid(NB_CR_PNG, 112.0, mask_last_watermark=False)
        raw_charge = cr_rows[0]
        raw_rain = cr_rows[1]
        cr_scale = auto_scale_for_height(raw_rain[0], 112.0)
        flip_rain = True  # Keep scythe consistently on RIGHT across all 4 Rain frames!
    else:
        cr_rows = split_sheet_cells(CHARGE_RAIN_JPG)
        cr_step = None
        raw_charge = cr_rows[0]
        raw_rain = cr_rows[1]
        cr_scale = 0.228
        flip_rain = True

    S = [remove_small_detached_blobs(deai_cell(c, palette, slam_scale, flip_x=False, grid_step=slam_step)) for c in raw_slam]
    C = [remove_small_detached_blobs(deai_cell(c, palette, cr_scale, flip_x=False, grid_step=cr_step)) for c in raw_charge]
    R = [
        remove_small_detached_blobs(
            deai_cell(raw_rain[0], palette, cr_scale, flip_x=False, anchor_offset_x=-3, grid_step=cr_step),
            min_area=220,
            keep_near_small=False,
        ),
        remove_small_detached_blobs(deai_cell(raw_rain[1], palette, cr_scale, flip_x=False, anchor_offset_x=-3, grid_step=cr_step)),
        remove_small_detached_blobs(deai_cell(raw_rain[2], palette, cr_scale, flip_x=flip_rain, anchor_offset_x=-2, grid_step=cr_step)),
        remove_small_detached_blobs(deai_cell(raw_rain[3], palette, cr_scale, flip_x=flip_rain, anchor_offset_x=-2, grid_step=cr_step)),
    ]

    # 4. Build intro, phase_shift, death, walk — ALL matched to 112px standing height!
    if NB_INTRO_PNG.exists():
        intro_rows, intro_step = split_sheet_cells_with_grid(NB_INTRO_PNG, 112.0, mask_last_watermark=True)
        intro_raw = intro_rows[0] + intro_rows[1]
        intro_sc = auto_scale_for_height(intro_raw[7], 112.0)
        intro_frames = [
            remove_small_detached_blobs(deai_cell(c, palette, intro_sc, flip_x=False, grid_step=intro_step))
            for c in intro_raw
        ]
    else:
        intro_frames = [
            make_pillar_frame(R[1], 0.10),
            make_pillar_frame(R[1], 0.26),
            make_pillar_frame(shift_frame(R[1], 0, 2), 0.50),
            make_pillar_frame(R[1], 0.78),
            R[0],
            tint_rim(S[0], (255, 223, 53), 0.18),
            S[0],
            p1_idle[0],
        ]
    phase_shift_frames = make_phase_shift_frames(p1_idle[0], p2_idle[0])
    if NB_DEATH_PNG.exists():
        death_rows, death_step = split_sheet_cells_with_grid(NB_DEATH_PNG, 112.0, mask_last_watermark=True)
        death_raw = death_rows[0] + death_rows[1]
        death_sc = auto_scale_for_height(death_raw[0], 112.0)
        death_frames = [deai_cell(c, palette, death_sc, flip_x=False, grid_step=death_step) for c in death_raw]
    else:
        death_frames = make_death_frames(p2_idle[0], S[5])
    if NB_WALK_VIDEO_STRIP.exists():
        run_frames = slice_existing_grid(NB_WALK_VIDEO_STRIP, 8, 1, BOSS_CELL, BOSS_CELL)
        print(f"[video-sprite] Loaded 8f Crimson Warden run strip from {_display_rel_path(NB_WALK_VIDEO_STRIP)}")
    elif NB_WALK_PNG.exists():
        walk_rows, walk_step = split_sheet_cells_with_grid(NB_WALK_PNG, 112.0, mask_last_watermark=True)
        walk_raw = walk_rows[0] + walk_rows[1]
        walk_sc = auto_scale_for_height(walk_raw[0], 112.0)
        run_frames = [
            animate_warden_fire_and_halo(
                remove_small_detached_blobs(deai_cell(c, palette, walk_sc, flip_x=False, grid_step=walk_step)),
                idx_r,
                len(walk_raw),
                False,
            )
            for idx_r, c in enumerate(walk_raw)
        ]
    else:
        run_frames = make_run_cycle(p1_idle)
    slam_frames = upgrade_slam_14f(S)
    charge_frames = upgrade_charge_12f(C, C[3] if NB_CR_PNG.exists() else S[5])
    rain_frames = upgrade_rain_12f(R)

    states_seq = p1_idle + p2_idle + intro_frames + phase_shift_frames + death_frames
    combat_seq = run_frames + slam_frames + charge_frames + rain_frames
    assert len(states_seq) == 44
    assert len(combat_seq) == 46

    states_atlas, states_rects = pack_grid_atlas(states_seq, BOSS_CELL, BOSS_CELL, 1024, 1024)
    combat_atlas, combat_rects = pack_grid_atlas(combat_seq, BOSS_CELL, BOSS_CELL, 1024, 1024)
    verify_atlas_gutters(states_atlas, states_rects, "atlas_boss_crimson_warden_states.png")
    verify_atlas_gutters(combat_atlas, combat_rects, "atlas_boss_crimson_warden_combat.png")
    states_atlas.save(PKG_A_DIR / "atlas_boss_crimson_warden_states.png")
    combat_atlas.save(PKG_A_DIR / "atlas_boss_crimson_warden_combat.png")

    def clip_entry(atlas_name: str, fps: float, loop: bool, rects_slice: list[list[int]]) -> dict[str, Any]:
        return {
            "atlas": atlas_name,
            "fps": fps,
            "loop": loop,
            "flipXAllowed": True,
            "frames": [{"offset": [ox, oy], "size": [fw, fh]} for ox, oy, fw, fh in rects_slice],
        }

    # 5. Update atlas_manifest.json (preserving v2.3.0 provenance & Solar Sanctuary entries!)
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    manifest.setdefault("version", "2.3.0")
    for k, size, fc in (
        ("atlas_walker_nightfiend.png", [512, 512], len(pilgrim_seq)),
        ("atlas_runner_crawler.png", [1024, 512], len(wolf_seq)),
        ("atlas_boss_crimson_warden_states.png", [1024, 1024], 44),
        ("atlas_boss_crimson_warden_combat.png", [1024, 1024], 46),
    ):
        entry_a = manifest["atlases"].get(k, {})
        entry_a["size"] = size
        entry_a["frameCount"] = fc
        entry_a["emptyFrames"] = []
        manifest["atlases"][k] = entry_a

    warden_h = opaque_body_height(p1_idle[0])

    manifest["entities"]["mob_walker"] = {
        "sourceSheet": pilgrim_src_label,
        "cellSize": [64, 64],
        "feetAnchorPx": pilgrim_anchor,
        "nativeBodyHeightPx": pilgrim_h,
        "recommendedDisplayScale": 1.0,
        "recommendedWorldHeightStuds": round(pilgrim_h / 12.0, 2),
        "clips": build_mob_clips_from_ranges(pilgrim_ranges, pilgrim_rects, "atlas_walker_nightfiend.png"),
    }
    manifest["entities"]["mob_runner"] = {
        "sourceSheet": wolf_src_label,
        "cellSize": [96, 64],
        "feetAnchorPx": wolf_anchor,
        "nativeBodyHeightPx": wolf_h,
        "recommendedDisplayScale": 1.0,
        "recommendedWorldHeightStuds": round(wolf_h / 12.0, 2),
        "clips": build_mob_clips_from_ranges(wolf_ranges, wolf_rects, "atlas_runner_crawler.png"),
    }
    manifest["entities"]["mob_boss_crimson_warden"] = {
        "sourceSheet": "VD-Combat-01/Warden.png + De-AI Nano Banana 3 Slam/Charge/Rain + repo video_strips/14_warden_idle_video_10f_128.png & 15_warden_walk_video_8f_128.png",
        "cellSize": [BOSS_CELL, BOSS_CELL],
        "feetAnchorPx": [BOSS_FEET_X, BOSS_FEET_Y],
        "nativeBodyHeightPx": warden_h,
        "recommendedDisplayScale": 1.32,
        "recommendedWorldHeightStuds": round(warden_h * 1.32 / 12.0, 2),
        "studioComparisonScales": {
            "compactTest": {"scale": 1.0, "displayHeightPx": warden_h, "worldHeightStuds": round(warden_h / 12.0, 2)},
            "default": {"scale": 1.32, "displayHeightPx": round(warden_h * 1.32, 2), "worldHeightStuds": round(warden_h * 1.32 / 12.0, 2)},
            "colossalTest": {"scale": 1.48, "displayHeightPx": round(warden_h * 1.48, 2), "worldHeightStuds": round(warden_h * 1.48 / 12.0, 2)},
        },
        "clips": {
            "idle": clip_entry("atlas_boss_crimson_warden_states.png", 12, True, states_rects[0:10]),
            "idle_phase2": clip_entry("atlas_boss_crimson_warden_states.png", 14, True, states_rects[10:20]),
            "intro": clip_entry("atlas_boss_crimson_warden_states.png", 10, False, states_rects[20:28]),
            "phase_shift": clip_entry("atlas_boss_crimson_warden_states.png", 12, False, states_rects[28:36]),
            "death": clip_entry("atlas_boss_crimson_warden_states.png", 10, False, states_rects[36:44]),
            "run": clip_entry("atlas_boss_crimson_warden_combat.png", 12, True, combat_rects[0:8]),
            "slam": clip_entry("atlas_boss_crimson_warden_combat.png", 16, False, combat_rects[8:22]),
            "charge_windup": clip_entry("atlas_boss_crimson_warden_combat.png", 16, False, combat_rects[22:34]),
            "rain_windup": clip_entry("atlas_boss_crimson_warden_combat.png", 14, False, combat_rects[34:46]),
        },
    }
    manifest["entities"]["mob_boss_crimson_warden"]["clips"]["attack"] = manifest["entities"]["mob_boss_crimson_warden"]["clips"]["slam"]
    manifest["entities"]["mob_boss_crimson_warden"]["clips"]["attack"]["markers"] = {
        "windupRange": [0, 5],
        "slamImpactFlashFrame": 7,
        "reduceFlashesSafeSlamImpactFrame": 8,
        "groundImpactFrame": 9,
        "recoveryRange": [10, 13],
    }

    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2), encoding="utf-8")

    # 6. Render QA contact sheet PNG
    preview = build_contact_sheet(
        pilgrim_clips_preview,
        wolf_clips_preview,
        {
            "idle": p1_idle,
            "idle_phase2": p2_idle,
            "intro": intro_frames,
            "phase_shift": phase_shift_frames,
            "death": death_frames,
        },
        {
            "run": run_frames,
            "slam": slam_frames,
            "charge_windup": charge_frames,
            "rain_windup": rain_frames,
        },
        manifest,
        len(pilgrim_seq),
        len(wolf_seq),
    )
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    preview.save(PREVIEW_PATH)
    preview.save(ARTIFACT_PREVIEW_PATH)

    print(
        f"OK PR #30 sprites built: "
        f"Pilgrim h={pilgrim_h}px ({len(pilgrim_seq)}f), Wolf h={wolf_h}px ({len(wolf_seq)}f), Warden h={warden_h}px (90f: 44 states + 46 combat). "
        f"Palette={len(palette)} colors. Contact sheet -> {PREVIEW_PATH}"
    )


if __name__ == "__main__":
    main()
