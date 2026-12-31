"""Extract 3 crisp 8-frame looping pixel-art flipbooks from Gemini Veo MP4s.

Reads raw MP4s from scratch/v85-veo-raw/ (never committed to git) and writes:
  - prototypes/reach8/art/video_loops/waterfall/frame_00..07.png  (112x192)
  - prototypes/reach8/art/video_loops/sun_gate/frame_00..07.png   (224x240)
  - prototypes/reach8/art/video_loops/amber_tree/frame_00..07.png (192x176)
Also writes a dark-backed visual QA contact sheet:
  - preview_v85_veo_loops.png
"""
from __future__ import annotations

import argparse
import os
from pathlib import Path
import cv2
import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
ART_DIR = HERE / "art"
OUT_LOOPS = ART_DIR / "video_loops"
RAW_DIR = Path(".")


def read_video_frames(mp4_path: Path, start: int = 24, end: int = 192, step: int = 3) -> list[np.ndarray]:
    cap = cv2.VideoCapture(str(mp4_path))
    assert cap.isOpened(), f"Cannot open {mp4_path}"
    frames: list[np.ndarray] = []
    idx = 0
    while idx <= end:
        ok, bgr = cap.read()
        if not ok:
            break
        if idx >= start and (idx - start) % step == 0:
            frames.append(cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB))
        idx += 1
    cap.release()
    assert len(frames) >= 16, f"Too few frames in {mp4_path}: {len(frames)}"
    return frames


def pick_best_loop_window(
    frames: list[np.ndarray], count: int, roi: tuple[int, int, int, int]
) -> list[np.ndarray]:
    """Select `count` evenly spaced frames whose end wraps closest to start."""
    x0, y0, x1, y1 = roi
    # Use small crops for fast L1 loop scoring
    thumbs = [f[y0:y1:4, x0:x1:4].astype(np.int16) for f in frames]
    best_score = 1e18
    best_indices = list(range(count))
    n = len(frames)
    # Try spans covering ~25..45 sampled frames (approx 3..5.5s at step=3/24fps)
    for span in (24, 32, 40, 48):
        if span >= n:
            continue
        for s in range(0, n - span):
            idxs = [s + round(k * span / count) for k in range(count)]
            if idxs[-1] >= n:
                continue
            # Ensure motion actually exists AND end->start wraps closely
            step_motion = float(np.mean(np.abs(thumbs[idxs[0]] - thumbs[idxs[count // 2]])))
            if step_motion < 0.8:
                continue
            wrap = float(np.mean(np.abs(thumbs[idxs[-1]] - thumbs[idxs[0]])))
            score = wrap - min(step_motion, 6.0) * 0.08
            if score < best_score:
                best_score = score
                best_indices = idxs
    print(f"  Selected loop indices: {best_indices} (score={best_score:.2f})")
    return [frames[i] for i in best_indices]


def crop_align_downsample(
    rgb: np.ndarray,
    box: tuple[int, int, int, int],
    scale: int,
    ref_rgba: np.ndarray,
    search_radius: int = 8,
) -> np.ndarray:
    """Align crop by small integer shift vs reference alpha/RGB, then downsample via median."""
    x0, y0, x1, y1 = box
    H, W, _ = rgb.shape
    tw, th = ref_rgba.shape[1], ref_rgba.shape[0]
    ref_mask = ref_rgba[:, :, 3] > 128

    best_err = 1e18
    best_shift = (0, 0)
    # Coarse alignment using stride-2 subsampling
    ref_fg_rgb = ref_rgba[:, :, :3].astype(np.int16)
    for dy in range(-search_radius, search_radius + 1, 2):
        for dx in range(-search_radius, search_radius + 1, 2):
            sx0, sy0 = max(0, x0 + dx), max(0, y0 + dy)
            sx1, sy1 = min(W, x1 + dx), min(H, y1 + dy)
            if (sx1 - sx0) != (x1 - x0) or (sy1 - sy0) != (y1 - y0):
                continue
            sub = rgb[sy0:sy1:scale, sx0:sx1:scale].astype(np.int16)
            if sub.shape[:2] != (th, tw):
                continue
            # Compare foreground mask overlap (non-magenta in video vs ref alpha)
            vid_mag = (sub[:, :, 0] - sub[:, :, 1] > 55) & (sub[:, :, 2] - sub[:, :, 1] > 55)
            vid_fg = ~vid_mag
            mask_diff = float(np.mean(vid_fg != ref_mask))
            col_diff = float(np.mean(np.abs(sub[ref_mask] - ref_fg_rgb[ref_mask]))) / 255.0
            err = mask_diff * 2.5 + col_diff
            if err < best_err:
                best_err = err
                best_shift = (dx, dy)

    dx, dy = best_shift
    # Refine ±1 px
    for rdy in (-1, 0, 1):
        for rdx in (-1, 0, 1):
            tx, ty = dx + rdx, dy + rdy
            sx0, sy0 = x0 + tx, y0 + ty
            sx1, sy1 = x1 + tx, y1 + ty
            if sx0 < 0 or sy0 < 0 or sx1 > W or sy1 > H:
                continue
            sub = rgb[sy0:sy1:scale, sx0:sx1:scale].astype(np.int16)
            if sub.shape[:2] != (th, tw):
                continue
            vid_mag = (sub[:, :, 0] - sub[:, :, 1] > 55) & (sub[:, :, 2] - sub[:, :, 1] > 55)
            mask_diff = float(np.mean((~vid_mag) != ref_mask))
            col_diff = float(np.mean(np.abs(sub[ref_mask] - ref_fg_rgb[ref_mask]))) / 255.0
            err = mask_diff * 2.5 + col_diff
            if err < best_err:
                best_err = err
                best_shift = (tx, ty)

    dx, dy = best_shift
    patch = rgb[y0 + dy : y1 + dy, x0 + dx : x1 + dx]
    # Median block downsample preserves crisp pixel colors and rejects edge blend artifacts
    blocks = patch.reshape(th, scale, tw, scale, 3)
    down = np.median(blocks, axis=(1, 3)).astype(np.uint8)
    return down


def magenta_key_defringe(rgb: np.ndarray, hard_thresh: int = 55, fringe_thresh: int = 34) -> np.ndarray:
    r = rgb[:, :, 0].astype(np.int16)
    g = rgb[:, :, 1].astype(np.int16)
    b = rgb[:, :, 2].astype(np.int16)
    is_bg = (r - g > hard_thresh) & (b - g > hard_thresh)
    alpha = np.where(is_bg, 0, 255).astype(np.uint8)

    # Strip 1px pink/purple halo hugging the alpha boundary
    kernel = np.ones((3, 3), dtype=np.uint8)
    eroded = cv2.erode(alpha, kernel, iterations=1)
    border = (alpha > 0) & (eroded == 0)
    magenta_spill = ((r + b) * 0.5 - g) > fringe_thresh
    alpha[border & magenta_spill] = 0

    # Clamp residual magenta tint on remaining edge pixels
    eroded2 = cv2.erode(alpha, kernel, iterations=1)
    edge2 = (alpha > 0) & (eroded2 == 0)
    out = rgb.copy()
    hi_spill = edge2 & (((r + b) * 0.5 - g) > 18)
    out[:, :, 0] = np.where(hi_spill, np.minimum(r, g + 10), r).clip(0, 255).astype(np.uint8)
    out[:, :, 2] = np.where(hi_spill, np.minimum(b, g + 12), b).clip(0, 255).astype(np.uint8)
    return np.dstack([out, alpha])


def quantize_to_palette(rgb: np.ndarray, palette: np.ndarray) -> np.ndarray:
    """Nearest-color quantization in RGB space to keep authentic 16 px/stud pixel palette."""
    flat = rgb.reshape(-1, 3).astype(np.int32)
    pal = palette.astype(np.int32)
    # Chunk to keep RAM low
    out = np.empty_like(flat)
    step = 4096
    for i in range(0, len(flat), step):
        chunk = flat[i : i + step]
        d2 = np.sum((chunk[:, None, :] - pal[None, :, :]) ** 2, axis=2)
        out[i : i + step] = pal[np.argmin(d2, axis=1)]
    return out.reshape(rgb.shape).astype(np.uint8)


def extract_waterfall() -> list[Image.Image]:
    print("[1/3] Extracting waterfall...")
    ref_rgba = np.array(Image.open(ART_DIR / "wave2/east_waterfall.png").convert("RGBA"))
    frames = read_video_frames(RAW_DIR / "waterfall.mp4", start=20, end=200, step=3)
    box = (472, 60, 808, 636)
    picked = pick_best_loop_window(frames, 8, box)

    # Identify static cliff rock & moss vs flowing water/foam using ref colors
    rr = ref_rgba[:, :, 0].astype(np.int16)
    rg = ref_rgba[:, :, 1].astype(np.int16)
    rb = ref_rgba[:, :, 2].astype(np.int16)
    ra = ref_rgba[:, :, 3]
    is_water_ref = (ra > 128) & (rb >= rg - 18) & (rb >= rr + 18) & (rb > 95)
    # Expand water mask slightly so splashing foam/waves can breathe smoothly
    water_zone = cv2.dilate(is_water_ref.astype(np.uint8) * 255, np.ones((5, 5), np.uint8), iterations=1) > 0
    # Preserve lower splash basin edge where video animates foam
    splash_zone = np.zeros_like(water_zone)
    splash_zone[152:192, 22:90] = True
    anim_zone = water_zone | splash_zone

    # Build authentic water/foam palette strictly from original waterfall water pixels
    water_colors = ref_rgba[is_water_ref][:, :3]
    uniq = np.unique(water_colors, axis=0)
    # Include crisp white foam & bright turquoise highlights if sparse
    extra = np.array([[220, 250, 255], [164, 232, 244], [92, 194, 218], [46, 134, 168]], dtype=np.uint8)
    water_pal = np.unique(np.vstack([uniq, extra]), axis=0)

    out_dir = OUT_LOOPS / "waterfall"
    out_dir.mkdir(parents=True, exist_ok=True)
    result: list[Image.Image] = []

    for i, f in enumerate(picked):
        down = crop_align_downsample(f, box, 3, ref_rgba, search_radius=6)
        keyed = magenta_key_defringe(down, hard_thresh=55, fringe_thresh=30)

        # Start from pristine original rock/moss sprite
        comp = ref_rgba.copy()

        # Inside anim_zone, update pixels with crisp palette-quantized animated water from Veo
        vr = keyed[:, :, 0].astype(np.int16)
        vg = keyed[:, :, 1].astype(np.int16)
        vb = keyed[:, :, 2].astype(np.int16)
        va = keyed[:, :, 3]
        vid_is_water = (va > 128) & (vb >= vr + 10) & (vb > 90)
        q_water = quantize_to_palette(keyed[:, :, :3], water_pal)

        replace_mask = anim_zone & vid_is_water
        # Also allow original water pixels to show flowing ripples even if slightly shifted
        comp[replace_mask, :3] = q_water[replace_mask]
        comp[replace_mask, 3] = 255

        # Inside lower splash basin outside original rock, allow white-cyan splashes cleanly
        extra_splash = splash_zone & (ra <= 128) & (va > 128) & vid_is_water
        comp[extra_splash, :3] = q_water[extra_splash]
        comp[extra_splash, 3] = 255

        img = Image.fromarray(comp, "RGBA")
        img.save(out_dir / f"frame_{i:02d}.png")
        result.append(img)
    print(f"  Saved 8 frames to {out_dir}")
    return result


def extract_sun_gate() -> list[Image.Image]:
    print("[2/3] Extracting sun_gate portal glow...")
    stone = np.array(Image.open(ART_DIR / "sun_gate_stone.png").convert("RGBA"))
    gold = np.array(Image.open(ART_DIR / "sun_gate_gold.png").convert("RGBA"))
    base_glow = np.array(Image.open(ART_DIR / "sun_gate_glow.png").convert("RGBA"))
    solid_mask = (stone[:, :, 3] > 128) | (gold[:, :, 3] > 128)

    comp_ref = Image.fromarray(base_glow.copy(), "RGBA")
    comp_ref.alpha_composite(Image.fromarray(stone, "RGBA"))
    comp_ref.alpha_composite(Image.fromarray(gold, "RGBA"))
    ref_rgba = np.array(comp_ref)

    frames = read_video_frames(RAW_DIR / "sun_gate.mp4", start=20, end=200, step=3)
    box = (416, 120, 864, 600)
    picked = pick_best_loop_window(frames, 8, box)

    # Interior archway portal mask (behind stone arch, strictly inside pillars & below crown)
    H, W = stone.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W]
    portal_zone = (xx >= 56) & (xx <= 168) & (yy >= 72) & (yy <= 236) & (~solid_mask)
    # Soft vignette fade near bottom and sides so portal glow never makes a hard box edge
    dx = np.abs(xx - 112.0) / 52.0
    dy = np.clip((yy - 72.0) / 164.0, 0.0, 1.0)
    edge_weight = np.clip(1.0 - np.maximum(0.0, dx - 0.55) / 0.45, 0.0, 1.0)
    top_weight = np.clip(dy * 3.0, 0.0, 1.0)
    bot_weight = np.clip((1.0 - dy) * 2.4, 0.0, 1.0)
    vignette = edge_weight * (0.4 + 0.6 * top_weight) * (0.35 + 0.65 * bot_weight)

    out_dir = OUT_LOOPS / "sun_gate"
    out_dir.mkdir(parents=True, exist_ok=True)
    result: list[Image.Image] = []

    for i, f in enumerate(picked):
        down = crop_align_downsample(f, box, 2, ref_rgba, search_radius=6)
        r = down[:, :, 0].astype(np.float32)
        g = down[:, :, 1].astype(np.float32)
        b = down[:, :, 2].astype(np.float32)

        # Estimate golden shimmer energy as distance from magenta bg toward warm gold
        # Magenta has high R, low G, high B. Warm gold motes raise G relative to B!
        gold_signal = np.clip((g - np.minimum(b, 200.0) * 0.25) / 145.0, 0.0, 1.0)
        # Stronger detection for bright dust motes (high R & G, lower B)
        mote_signal = np.clip(((r + g) * 0.5 - b) / 120.0, 0.0, 1.0)
        energy = np.maximum(gold_signal * 0.72, mote_signal)

        # Blend subtly with original soft base_glow for continuous arch radiance
        base_a = base_glow[:, :, 3].astype(np.float32) / 255.0
        combined_a = np.clip(np.maximum(base_a * 0.78, energy * vignette), 0.0, 0.92)
        # Zero everything outside portal_zone so magenta bg never leaks
        combined_a = np.where(portal_zone, combined_a, base_a * 0.45 * (~solid_mask))

        out = np.zeros((H, W, 4), dtype=np.uint8)
        # Warm pale-gold portal palette matching sun_gate_gold
        bright = np.clip(energy * 1.15, 0.0, 1.0)
        out[:, :, 0] = np.clip(245 + bright * 10, 0, 255).astype(np.uint8)
        out[:, :, 1] = np.clip(198 + bright * 48, 0, 255).astype(np.uint8)
        out[:, :, 2] = np.clip(106 + bright * 98, 0, 255).astype(np.uint8)
        out[:, :, 3] = (combined_a * 255.0).clip(0, 255).astype(np.uint8)

        img = Image.fromarray(out, "RGBA")
        img.save(out_dir / f"frame_{i:02d}.png")
        result.append(img)
    print(f"  Saved 8 frames to {out_dir}")
    return result


def extract_amber_tree() -> list[Image.Image]:
    print("[3/3] Extracting amber_tree canopy...")
    trunk = np.array(Image.open(ART_DIR / "amber_tree_trunk.png").convert("RGBA"))
    canopy = np.array(Image.open(ART_DIR / "amber_tree_canopy.png").convert("RGBA"))

    comp_ref = Image.fromarray(trunk.copy(), "RGBA")
    comp_ref.alpha_composite(Image.fromarray(canopy, "RGBA"))
    ref_rgba = np.array(comp_ref)

    frames = read_video_frames(RAW_DIR / "amber_tree.mp4", start=20, end=200, step=3)
    box = (352, 96, 928, 624)
    picked = pick_best_loop_window(frames, 8, box)

    # Build authentic autumn leaf palette strictly from original canopy
    canopy_fg = canopy[:, :, 3] > 128
    leaf_pal = np.unique(canopy[canopy_fg][:, :3], axis=0)
    # Exclude lower trunk region so static trunk never doubles in canopy layer
    trunk_fg = trunk[:, :, 3] > 128
    H, W = canopy.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W]
    trunk_exclude = trunk_fg & (yy > 92)

    out_dir = OUT_LOOPS / "amber_tree"
    out_dir.mkdir(parents=True, exist_ok=True)
    result: list[Image.Image] = []

    for i, f in enumerate(picked):
        down = crop_align_downsample(f, box, 3, ref_rgba, search_radius=6)
        keyed = magenta_key_defringe(down, hard_thresh=55, fringe_thresh=30)

        va = keyed[:, :, 3]
        vr = keyed[:, :, 0].astype(np.int16)
        vg = keyed[:, :, 1].astype(np.int16)
        vb = keyed[:, :, 2].astype(np.int16)
        # Keep foliage pixels (warm golden/orange/rust, reject magenta remnants)
        is_leaf_hue = (va > 128) & (vr > vb + 25) & (vg > vb - 5)
        keep = is_leaf_hue & (~trunk_exclude)

        q_leaf = quantize_to_palette(keyed[:, :, :3], leaf_pal)
        out = np.zeros((H, W, 4), dtype=np.uint8)
        out[keep, :3] = q_leaf[keep]
        out[keep, 3] = 255

        img = Image.fromarray(out, "RGBA")
        img.save(out_dir / f"frame_{i:02d}.png")
        result.append(img)
    print(f"  Saved 8 frames to {out_dir}")
    return result


def build_contact_sheet(
    wf: list[Image.Image], sg: list[Image.Image], at: list[Image.Image], preview_path: Path
) -> None:
    stone = Image.open(ART_DIR / "sun_gate_stone.png").convert("RGBA")
    gold = Image.open(ART_DIR / "sun_gate_gold.png").convert("RGBA")
    trunk = Image.open(ART_DIR / "amber_tree_trunk.png").convert("RGBA")

    cols = [0, 2, 4, 6]
    bg = (28, 33, 48, 255)  # #1C2130
    cell_w, cell_h = 240, 256
    sheet = Image.new("RGBA", (cell_w * len(cols) + 20, cell_h * 3 + 60), bg)
    draw = ImageDraw.Draw(sheet)

    for ci, fi in enumerate(cols):
        cx = 10 + ci * cell_w
        # Row 0: Waterfall
        sheet.alpha_composite(wf[fi], (cx + (cell_w - wf[fi].width) // 2, 30 + (cell_h - wf[fi].height) // 2))
        draw.text((cx + 8, 8), f"Waterfall F{fi}", fill=(200, 235, 255, 255))

        # Row 1: Sun Gate composited
        sg_comp = sg[fi].copy()
        sg_comp.alpha_composite(stone)
        sg_comp.alpha_composite(gold)
        sheet.alpha_composite(
            sg_comp, (cx + (cell_w - sg_comp.width) // 2, 30 + cell_h + (cell_h - sg_comp.height) // 2)
        )
        draw.text((cx + 8, 24 + cell_h), f"SunGate F{fi}", fill=(255, 224, 148, 255))

        # Row 2: Amber Tree composited
        at_comp = trunk.copy()
        at_comp.alpha_composite(at[fi])
        sheet.alpha_composite(
            at_comp, (cx + (cell_w - at_comp.width) // 2, 30 + cell_h * 2 + (cell_h - at_comp.height) // 2)
        )
        draw.text((cx + 8, 24 + cell_h * 2), f"AmberTree F{fi}", fill=(255, 196, 110, 255))

    sheet.convert("RGB").save(preview_path, "PNG")
    print(f"WROTE contact sheet: {preview_path}")


def main() -> None:
    global RAW_DIR
    ap = argparse.ArgumentParser()
    ap.add_argument("--raw-dir", type=str, default=os.environ.get("VD_RAW_VIDEO_DIR", ""))
    ap.add_argument("--preview", type=str, default="")
    args = ap.parse_args()
    if not args.raw_dir:
        raise SystemExit("ERROR: pass --raw-dir <folder> or set VD_RAW_VIDEO_DIR.")
    RAW_DIR = Path(args.raw_dir)
    wf = extract_waterfall()
    sg = extract_sun_gate()
    at = extract_amber_tree()
    if args.preview:
        build_contact_sheet(wf, sg, at, Path(args.preview))


if __name__ == "__main__":
    main()
