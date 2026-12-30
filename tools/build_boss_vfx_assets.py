#!/usr/bin/env python3
"""De-AI & pack real Nano Banana 3 Boss VFX & Top-Down Floor Decals for Voxel Dawn (PR #30).

Reads organized raw PNGs from build/NanoBanana-BossVFX/raw/, removes #FF00FF magenta
(flood-fill + enclosed cutout clearing + 2-pass pink fringe strip) & Gemini sparkle
watermarks, downscales cleanly to logical pixel sizes, locks VFX onto VD-Combat-01/Warden.png's
exact 20-color gothic palette (keeping decal_shockwave_ring neutral white-gold for runtime tinting),
adds crisp #0A0812 outlines where solid, verifies 1px transparent gutters on EVERY rect,
and packs 3 clean <= 1024x1024 atlases:
  - atlas_vfx_boss_skills.png     (1024x1024, 28f: cleave 8, eruption 8, skid 4, meteor 8)
  - atlas_vfx_boss_cinematics.png (1024x1024, 24f: solar_pillar 8, eclipse_burst 8, ash_burst 8)
  - atlas_vfx_boss_floor.png      (1024x512, 7 SurfaceGui decals)
"""

from __future__ import annotations

import json
import os
from collections import deque
from pathlib import Path
from typing import Any

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
COMBAT01_WARDEN = Path(
    os.environ.get("VOXEL_DAWN_COMBAT01_DIR", str(ROOT / "build" / "VD-Combat-01"))
) / "Warden.png"
RAW_DIR = Path(
    os.environ.get("VOXEL_DAWN_NB_RAW_DIR", str(ROOT / "build" / "NanoBanana-BossVFX" / "raw"))
)
PKG_A_DIR = ROOT / "assets" / "sprites" / "package_a"
MANIFEST_PATH = PKG_A_DIR / "atlas_manifest.json"
PREVIEW_PATH = ROOT / "docs" / "assets" / "preview_pr30_boss_vfx_assets.png"
ARTIFACT_PREVIEW_PATH = Path(
    os.environ.get("VOXEL_DAWN_ARTIFACT_DIR", str(ROOT / "build" / "previews"))
) / "preview_pr30_boss_vfx_assets.png"

GUTTER = 1
SZ = 128
OUTLINE_RGB = (10, 8, 18)


def extract_palette(path: Path) -> np.ndarray:
    arr = np.array(Image.open(path).convert("RGBA"))
    op = arr[arr[:, :, 3] > 128][:, :3]
    return np.unique(op.reshape(-1, 3), axis=0).astype(np.float32)


def chroma_key_cell(cell_rgb: Image.Image, mask_watermark: bool = False, wm_box: int = 160) -> Image.Image:
    arr = np.array(cell_rgb.convert("RGBA"))
    h, w = arr.shape[:2]

    if mask_watermark:
        # Gemini sparkle sits near bottom-right corner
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

    # Clear enclosed magenta cutouts (inside hollow rings, rune circles, flame gaps)
    enclosed_mag = (R >= 165) & (B >= 165) & (G <= 95) & ((R - G) >= 90) & ((B - G) >= 90)
    arr[enclosed_mag, 3] = 0

    # Two-pass pink fringe cleanup on pixels bordering transparency
    for _ in range(2):
        trans = arr[:, :, 3] == 0
        touch = np.zeros_like(trans)
        touch[:-1, :] |= trans[1:, :]
        touch[1:, :] |= trans[:-1, :]
        touch[:, :-1] |= trans[:, 1:]
        touch[:, 1:] |= trans[:, :-1]
        R = arr[:, :, 0].astype(np.int16)
        G = arr[:, :, 1].astype(np.int16)
        B = arr[:, :, 2].astype(np.int16)
        fringe = (~trans) & touch & ((R - G) >= 35) & ((B - G) >= 35) & (B >= 75)
        arr[fringe, 3] = 0
        soft = (~trans) & touch & (R > G + 24) & (B > G + 28) & (B > R - 20)
        cap = np.minimum(R, B) - 32
        arr[soft, 0] = np.clip(np.minimum(R[soft], np.maximum(G[soft], cap[soft])), 0, 255)
        arr[soft, 2] = np.clip(np.minimum(B[soft], np.maximum(G[soft], cap[soft])), 0, 255)

    return Image.fromarray(arr, mode="RGBA")


def quantize_to_palette(img: Image.Image, palette: np.ndarray, alpha_cut: int = 110) -> Image.Image:
    arr = np.array(img.convert("RGBA"))
    mask = arr[:, :, 3] >= alpha_cut
    out = np.zeros_like(arr)
    if not np.any(mask):
        return Image.fromarray(out, mode="RGBA")
    fg = arr[mask][:, :3].astype(np.float32)
    rm = 0.5 * (fg[:, None, 0] + palette[None, :, 0])
    dr = fg[:, None, 0] - palette[None, :, 0]
    dg = fg[:, None, 1] - palette[None, :, 1]
    db = fg[:, None, 2] - palette[None, :, 2]
    dist = (2.0 + rm / 256.0) * (dr * dr) + 4.0 * (dg * dg) + (2.0 + (255.0 - rm) / 256.0) * (db * db)
    idx = np.argmin(dist, axis=1)
    out[mask, :3] = palette[idx].astype(np.uint8)
    out[mask, 3] = 255
    return Image.fromarray(out, mode="RGBA")


def quantize_neutral_tint(img: Image.Image, alpha_cut: int = 100) -> Image.Image:
    """Clean white-ivory-gray ramp so runtime ImageColor3 tint works sharply for P1/P2."""
    neutral = np.array([
        [150, 145, 160],
        [195, 192, 205],
        [232, 228, 220],
        [255, 250, 232],
        [255, 255, 255],
    ], dtype=np.float32)
    return quantize_to_palette(img, neutral, alpha_cut=alpha_cut)


def split_sheet(path: Path, cols: int, rows: int) -> list[Image.Image]:
    sheet = Image.open(path).convert("RGB")
    arr = np.array(sheet)
    h, w = arr.shape[:2]
    R, G, B = arr[:, :, 0].astype(int), arr[:, :, 1].astype(int), arr[:, :, 2].astype(int)
    fg = ~((R >= 140) & (B >= 140) & (G <= 120) & (R - G >= 55) & (B - G >= 55))

    # Row boundaries
    ys = [0]
    if rows > 1:
        row_sum = fg.sum(axis=1)
        for r in range(1, rows):
            approx = (h * r) // rows
            lo, hi = max(0, approx - 80), min(h, approx + 80)
            seg = row_sum[lo:hi]
            zeros = np.where(seg == 0)[0]
            ys.append(lo + int((zeros[0] + zeros[-1]) // 2) if len(zeros) else lo + int(np.argmin(seg)))
    ys.append(h)

    frames: list[Image.Image] = []
    for r in range(rows):
        y0, y1 = ys[r], ys[r + 1]
        col_sum = fg[y0:y1, :].sum(axis=0)
        xs = [0]
        for c in range(1, cols):
            approx = (w * c) // cols
            lo, hi = max(0, approx - 80), min(w, approx + 80)
            seg = col_sum[lo:hi]
            zeros = np.where(seg == 0)[0]
            xs.append(lo + int((zeros[0] + zeros[-1]) // 2) if len(zeros) else lo + int(np.argmin(seg)))
        xs.append(w)
        for c in range(cols):
            cell = sheet.crop((xs[c], y0, xs[c + 1], y1))
            is_last = r == rows - 1 and c == cols - 1
            frames.append(chroma_key_cell(cell, mask_watermark=is_last, wm_box=140))
    return frames


def normalize_vfx_frames(
    raw_cells: list[Image.Image],
    palette: np.ndarray,
    align: str = "center",
    pad: int = 4,
    bottom_y: int = 114,
    contrast: float = 1.14,
    preserve_layout: bool = False,
) -> list[Image.Image]:
    """Scale whole clip uniformly inside 128x128 so size progression stays dramatic & consistent."""
    if preserve_layout:
        # Preserve each frame's true relative position inside the clip's union bbox
        # (prevents falling meteors from teleporting onto the floor on F1-F3!).
        norm_w = max(1, max(c.width for c in raw_cells))
        norm_h = max(1, max(c.height for c in raw_cells))
        std_cells: list[Image.Image] = []
        boxes: list[tuple[int, int, int, int]] = []
        for c in raw_cells:
            if c.size != (norm_w, norm_h):
                tmp = Image.new("RGBA", (norm_w, norm_h), (0, 0, 0, 0))
                tmp.alpha_composite(c, ((norm_w - c.width) // 2, norm_h - c.height))
                c = tmp
            std_cells.append(c)
            bb = c.getbbox()
            if bb:
                boxes.append(bb)
        if not boxes:
            return [Image.new("RGBA", (SZ, SZ), (0, 0, 0, 0)) for _ in raw_cells]
        ux0 = min(b[0] for b in boxes)
        uy0 = min(b[1] for b in boxes)
        ux1 = max(b[2] for b in boxes)
        uy1 = max(b[3] for b in boxes)
        # Anchor impact X around bottom-most eruption frames (last 5 frames) so center hits dead-center
        erupt_boxes = [c.getbbox() for c in std_cells[3:] if c.getbbox()]
        if erupt_boxes:
            impact_cx = sum((b[0] + b[2]) / 2.0 for b in erupt_boxes) / len(erupt_boxes)
        else:
            impact_cx = (ux0 + ux1) / 2.0
        half_w = max(impact_cx - ux0, ux1 - impact_cx, 1.0)
        union_w = half_w * 2.0
        union_h = max(1.0, float(uy1 - uy0))
        usable_w = SZ - pad * 2
        usable_h = bottom_y - pad
        scale = min(usable_w / union_w, usable_h / union_h)
        out_p: list[Image.Image] = []
        for c in std_cells:
            bb = c.getbbox()
            if not bb:
                out_p.append(Image.new("RGBA", (SZ, SZ), (0, 0, 0, 0)))
                continue
            crop = c.crop(bb)
            nw = max(1, round(crop.width * scale))
            nh = max(1, round(crop.height * scale))
            down = crop.resize((nw, nh), Image.Resampling.LANCZOS)
            rgb = down.convert("RGB").filter(ImageFilter.UnsharpMask(radius=0.7, percent=85, threshold=2))
            rgb = ImageEnhance.Contrast(rgb).enhance(contrast)
            rgb = ImageEnhance.Color(rgb).enhance(1.12)
            rgba = rgb.convert("RGBA")
            rgba.putalpha(down.getchannel("A"))
            q = quantize_to_palette(rgba, palette, alpha_cut=105)
            px = round((SZ / 2.0) + (bb[0] - impact_cx) * scale)
            py = round(bottom_y - (uy1 - bb[1]) * scale)
            # Clip cleanly inside 128x128 preserving 1px margin for atlas gutter integrity
            canvas = Image.new("RGBA", (SZ, SZ), (0, 0, 0, 0))
            dst_x = max(1, min(SZ - 1, px))
            dst_y = max(1, min(SZ - 1, py))
            src_x0 = max(0, dst_x - px)
            src_y0 = max(0, dst_y - py)
            src_x1 = min(q.width, SZ - 1 - px)
            src_y1 = min(q.height, SZ - 1 - py)
            if src_x1 > src_x0 and src_y1 > src_y0:
                canvas.alpha_composite(q.crop((src_x0, src_y0, src_x1, src_y1)), (px + src_x0, py + src_y0))
            out_p.append(canvas)
        return out_p

    # Compute shared scale from largest cell bbox across the clip
    max_w = max(1, max((c.getbbox()[2] - c.getbbox()[0]) if c.getbbox() else 1 for c in raw_cells))
    max_h = max(1, max((c.getbbox()[3] - c.getbbox()[1]) if c.getbbox() else 1 for c in raw_cells))
    usable_w = SZ - pad * 2
    usable_h = (bottom_y - pad) if align == "bottom" else (SZ - pad * 2)
    scale = min(usable_w / max_w, usable_h / max_h)

    # Also compute uniform reference frame midpoint if keeping relative positions inside full cells
    out: list[Image.Image] = []
    for cell in raw_cells:
        bb = cell.getbbox()
        if not bb:
            out.append(Image.new("RGBA", (SZ, SZ), (0, 0, 0, 0)))
            continue
        crop = cell.crop(bb)
        nw = max(1, min(usable_w, round(crop.width * scale)))
        nh = max(1, min(usable_h, round(crop.height * scale)))
        down = crop.resize((nw, nh), Image.Resampling.LANCZOS)
        rgb = down.convert("RGB").filter(ImageFilter.UnsharpMask(radius=0.7, percent=85, threshold=2))
        rgb = ImageEnhance.Contrast(rgb).enhance(contrast)
        rgb = ImageEnhance.Color(rgb).enhance(1.12)
        rgba = rgb.convert("RGBA")
        rgba.putalpha(down.getchannel("A"))
        q = quantize_to_palette(rgba, palette, alpha_cut=105)

        canvas = Image.new("RGBA", (SZ, SZ), (0, 0, 0, 0))
        if align == "bottom":
            px = (SZ - nw) // 2
            py = bottom_y - nh
        elif align == "stretch_v":
            nw = max(1, min(usable_w, round(crop.width * (usable_h / max(1, crop.height)))))
            down_v = crop.resize((nw, usable_h), Image.Resampling.LANCZOS)
            rgb_v = ImageEnhance.Contrast(down_v.convert("RGB")).enhance(contrast)
            rgba_v = rgb_v.convert("RGBA")
            rgba_v.putalpha(down_v.getchannel("A"))
            q = quantize_to_palette(rgba_v, palette, alpha_cut=105)
            px = (SZ - nw) // 2
            py = pad
        else:
            px = (SZ - nw) // 2
            py = (SZ - nh) // 2
        px = max(2, min(SZ - 2 - q.width, px))
        py = max(2, min(SZ - 2 - q.height, py))
        canvas.alpha_composite(q, (px, py))
        out.append(canvas)
    return out


def normalize_decal(
    path: Path,
    target_w: int,
    target_h: int,
    palette: np.ndarray | None,
    pad: int = 3,
    stretch: bool = False,
) -> Image.Image:
    raw = Image.open(path).convert("RGB")
    cleaned = chroma_key_cell(raw, mask_watermark=True, wm_box=210)
    bb = cleaned.getbbox()
    if not bb:
        return Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    crop = cleaned.crop(bb)
    if stretch:
        nw, nh = target_w - pad * 2, target_h - pad * 2
    else:
        sc = min((target_w - pad * 2) / crop.width, (target_h - pad * 2) / crop.height)
        nw = max(1, round(crop.width * sc))
        nh = max(1, round(crop.height * sc))
    down = crop.resize((nw, nh), Image.Resampling.LANCZOS)
    rgb = down.convert("RGB").filter(ImageFilter.UnsharpMask(radius=0.8, percent=85, threshold=2))
    rgb = ImageEnhance.Contrast(rgb).enhance(1.14)
    rgba = rgb.convert("RGBA")
    rgba.putalpha(down.getchannel("A"))
    q = quantize_neutral_tint(rgba) if palette is None else quantize_to_palette(rgba, palette, alpha_cut=100)
    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    canvas.alpha_composite(q, ((target_w - nw) // 2, (target_h - nh) // 2))
    return canvas


def build_textured_ring_fill() -> Image.Image:
    """Clean textured pixel radial danger disc for expanding Slam/Rain interior fill."""
    S = 192
    arr = np.zeros((S, S, 4), dtype=np.uint8)
    c = S // 2
    ys, xs = np.mgrid[0:S, 0:S]
    dist = np.sqrt((xs - c) ** 2 + (ys - c) ** 2)
    bayer = ((xs % 2) * 2 + (ys % 2)) / 4.0
    in_disc = dist <= 84
    arr[(dist >= 76) & in_disc] = (255, 139, 38, 235)
    arr[(dist >= 54) & (dist < 76) & (bayer < 0.72)] = (223, 34, 66, 195)
    arr[(dist < 54) & (bayer < 0.45)] = (184, 23, 58, 155)
    out = Image.fromarray(arr, mode="RGBA")
    d = ImageDraw.Draw(out)
    d.ellipse([c - 84, c - 84, c + 84, c + 84], outline=(255, 223, 53, 255), width=2)
    return out


def pack_clips(clips: dict[str, tuple[int, list[Image.Image]]], atlas_name: str) -> tuple[Image.Image, dict[str, Any], list[list[int]]]:
    atlas = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    cols = (1024 - GUTTER) // (SZ + GUTTER)
    rects_all: list[list[int]] = []
    meta: dict[str, Any] = {}
    idx = 0
    for cname, (fps, flist) in clips.items():
        f_meta = []
        for fr in flist:
            ox = GUTTER + (idx % cols) * (SZ + GUTTER)
            oy = GUTTER + (idx // cols) * (SZ + GUTTER)
            atlas.alpha_composite(fr, (ox, oy))
            rects_all.append([ox, oy, SZ, SZ])
            f_meta.append({"offset": [ox, oy], "size": [SZ, SZ]})
            idx += 1
        meta[cname] = {
            "atlas": atlas_name,
            "fps": fps,
            "loop": False,
            "flipXAllowed": True,
            "cellSize": [SZ, SZ],
            "frames": f_meta,
        }
    return atlas, meta, rects_all


def verify_gutters(atlas: Image.Image, rects: list[list[int]], name: str) -> None:
    arr = np.array(atlas)
    aw, ah = atlas.size
    for i, (ox, oy, fw, fh) in enumerate(rects):
        assert ox >= 1 and oy >= 1 and ox + fw < aw and oy + fh < ah, f"{name}[{i}] out of bounds"
        if np.any(arr[oy - 1, ox : ox + fw, 3] != 0):
            raise AssertionError(f"{name}[{i}] top gutter bleed")
        if np.any(arr[oy + fh, ox : ox + fw, 3] != 0):
            raise AssertionError(f"{name}[{i}] bottom gutter bleed")
        if np.any(arr[oy : oy + fh, ox - 1, 3] != 0):
            raise AssertionError(f"{name}[{i}] left gutter bleed")
        if np.any(arr[oy : oy + fh, ox + fw, 3] != 0):
            raise AssertionError(f"{name}[{i}] right gutter bleed")


def main() -> None:
    palette = extract_palette(COMBAT01_WARDEN)

    # 1. Combat skill VFX atlas (36 frames <= 49)
    skills_clips = {
        "vfx_crimson_cleave": (18, normalize_vfx_frames(split_sheet(RAW_DIR / "01_vfx_crimson_cleave.png", 4, 2), palette, "center", pad=4)),
        "vfx_slam_eruption": (16, normalize_vfx_frames(split_sheet(RAW_DIR / "02_vfx_slam_eruption.png", 4, 2), palette, "bottom", pad=4, bottom_y=118)),
        "vfx_charge_spearwave": (20, normalize_vfx_frames(split_sheet(RAW_DIR / "03_vfx_charge_spearwave.png", 4, 2), palette, "center", pad=4)),
        "vfx_charge_skid": (14, normalize_vfx_frames(split_sheet(RAW_DIR / "04_vfx_charge_skid.png", 4, 1), palette, "bottom", pad=4, bottom_y=116)),
        "vfx_blood_meteor": (
            14,
            normalize_vfx_frames(
                split_sheet(RAW_DIR / "05_vfx_blood_meteor.png", 4, 2),
                palette,
                "bottom",
                pad=2,
                bottom_y=118,
                preserve_layout=True,
            ),
        ),
    }
    skills_atlas, skills_meta, skills_rects = pack_clips(skills_clips, "atlas_vfx_boss_skills.png")
    verify_gutters(skills_atlas, skills_rects, "atlas_vfx_boss_skills.png")
    skills_atlas.save(PKG_A_DIR / "atlas_vfx_boss_skills.png")

    # 2. Cinematic Boss VFX atlas (24 frames <= 49)
    cine_clips = {
        "vfx_solar_pillar": (14, normalize_vfx_frames(split_sheet(RAW_DIR / "06_vfx_solar_pillar.png", 4, 2), palette, "bottom", pad=2, bottom_y=124)),
        "vfx_eclipse_burst": (16, normalize_vfx_frames(split_sheet(RAW_DIR / "07_vfx_eclipse_burst.png", 4, 2), palette, "center", pad=4)),
        "vfx_boss_ash_burst": (12, normalize_vfx_frames(split_sheet(RAW_DIR / "08_vfx_boss_ash_burst.png", 4, 2), palette, "bottom", pad=4, bottom_y=118)),
    }
    cine_atlas, cine_meta, cine_rects = pack_clips(cine_clips, "atlas_vfx_boss_cinematics.png")
    verify_gutters(cine_atlas, cine_rects, "atlas_vfx_boss_cinematics.png")
    cine_atlas.save(PKG_A_DIR / "atlas_vfx_boss_cinematics.png")

    # 3. Floor decals atlas (1024x512, 7 decals with strict 1px gutter)
    decals = {
        "telegraph_ring_outer": (normalize_decal(RAW_DIR / "09_telegraph_ring_outer.png", 192, 192, palette, pad=2), (1, 1)),
        "decal_slam_crater": (normalize_decal(RAW_DIR / "10_decal_slam_crater.png", 192, 192, palette, pad=2), (194, 1)),
        "decal_shockwave_ring": (normalize_decal(RAW_DIR / "11_decal_shockwave_ring.png", 192, 192, None, pad=2), (387, 1)),
        "decal_rain_sigil": (normalize_decal(RAW_DIR / "12_decal_rain_sigil.png", 192, 192, palette, pad=2), (580, 1)),
        "decal_boss_aura": (normalize_decal(RAW_DIR / "14_decal_boss_aura.png", 192, 192, palette, pad=2), (773, 1)),
        "telegraph_ring_fill": (build_textured_ring_fill(), (1, 194)),
        "telegraph_charge_lane": (normalize_decal(RAW_DIR / "13_telegraph_charge_lane.png", 128, 256, palette, pad=2, stretch=True), (194, 194)),
    }
    floor_atlas = Image.new("RGBA", (1024, 512), (0, 0, 0, 0))
    floor_rects: list[list[int]] = []
    floor_meta: dict[str, Any] = {}
    for dname, (dim, (ox, oy)) in decals.items():
        floor_atlas.alpha_composite(dim, (ox, oy))
        floor_rects.append([ox, oy, dim.width, dim.height])
        floor_meta[dname] = {
            "atlas": "atlas_vfx_boss_floor.png",
            "fps": 1,
            "loop": False,
            "flipXAllowed": False,
            "cellSize": [dim.width, dim.height],
            "frames": [{"offset": [ox, oy], "size": [dim.width, dim.height]}],
        }
    verify_gutters(floor_atlas, floor_rects, "atlas_vfx_boss_floor.png")
    floor_atlas.save(PKG_A_DIR / "atlas_vfx_boss_floor.png")

    # 4. Update atlas_manifest.json (combine both skills & cinematics under vfx_boss_skills entity!)
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    manifest["atlases"]["atlas_vfx_boss_skills.png"] = {"size": [1024, 1024], "frameCount": len(skills_rects), "emptyFrames": []}
    manifest["atlases"]["atlas_vfx_boss_cinematics.png"] = {"size": [1024, 1024], "frameCount": len(cine_rects), "emptyFrames": []}
    manifest["atlases"]["atlas_vfx_boss_floor.png"] = {"size": [1024, 512], "frameCount": len(floor_rects), "emptyFrames": []}
    combined_clips = {}
    combined_clips.update(skills_meta)
    combined_clips.update(cine_meta)
    manifest["entities"]["vfx_boss_skills"] = {
        "cellSize": [SZ, SZ],
        "feetAnchorPx": [64, 116],
        "recommendedDisplayScale": 1.0,
        "clips": combined_clips,
    }
    manifest["entities"]["vfx_boss_floor"] = {"clips": floor_meta}
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2), encoding="utf-8")

    # 5. Render crisp #1C2130 contact sheet PNG
    all_clips = {}
    all_clips.update(skills_clips)
    all_clips.update(cine_clips)
    panel_w = 1480
    total_h = 64 + len(all_clips) * 168 + 318
    sheet = Image.new("RGBA", (panel_w, total_h), (28, 33, 48, 255))
    draw = ImageDraw.Draw(sheet)
    draw.text(
        (20, 18),
        "VOXEL DAWN PR #30 - Real Nano Banana 3 Boss VFX (60f, exact 20-color Warden lock) + 7 Floor Decals (#1C2130)",
        fill=(255, 226, 126, 255),
    )
    y = 54
    for cname, (fps, flist) in all_clips.items():
        draw.rectangle([14, y, panel_w - 14, y + 160], outline=(62, 70, 96, 255))
        draw.text((24, y + 8), f"{cname} ({len(flist)}f @ {fps}fps)", fill=(214, 222, 240, 255))
        x = 24
        for i, fr in enumerate(flist):
            sheet.alpha_composite(fr, (x, y + 26))
            draw.text((x + 4, y + 28), f"F{i + 1}", fill=(180, 192, 220, 255))
            x += 132
        y += 168

    draw.rectangle([14, y, panel_w - 14, y + 306], outline=(62, 70, 96, 255))
    draw.text((24, y + 8), "TOP-DOWN FLOOR DECALS & TELEGRAPHS (atlas_vfx_boss_floor.png)", fill=(214, 222, 240, 255))
    x = 24
    for dname, (dim, _) in decals.items():
        sheet.alpha_composite(dim, (x, y + 26))
        draw.text((x + 4, y + 26 + dim.height + 4), dname, fill=(180, 192, 220, 255))
        x += dim.width + 12

    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(PREVIEW_PATH)
    sheet.save(ARTIFACT_PREVIEW_PATH)
    print(f"OK Nano Banana Boss VFX packed: skills={len(skills_rects)}f, cinematics={len(cine_rects)}f, floor={len(floor_rects)} decals -> {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
