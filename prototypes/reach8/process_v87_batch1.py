"""Process & harmonize ALL 6 approved Batch 1 assets into prototypes/reach8/art/v87/
and emit:
  - preview_v87_batch1_qa.png (4-panel RAW/HARMONIZED/SQUINT QA sheet on #2E4E48)
  - prototypes/reach8/art/manifest.json (full asset metadata & Gate 0-2 tracking)
"""
from __future__ import annotations

import argparse
import json
import math
import os
from pathlib import Path
from PIL import Image

from harmonize_v87 import (
    crisp_quantize,
    harmonize_rgba,
    key_magenta,
    make_batch_qa_sheet,
    measure_stats,
    resize_locked,
)

HERE = Path(__file__).resolve().parent
OUT_DIR = HERE / "art/v87"


def _find_latest(raw_dir: Path, prefix: str) -> Path:
    hits = sorted(list(raw_dir.glob(f"{prefix}*.jpg")) + list(raw_dir.glob(f"{prefix}*.png")))
    if not hits:
        raise SystemExit(f"ERROR: missing raw asset matching '{prefix}*' in {raw_dir}")
    return hits[-1]


def split_two_vertical(rgba: Image.Image) -> tuple[Image.Image, Image.Image]:
    """Split two vertically stacked objects cleanly by alpha row projection."""
    w, h = rgba.size
    apx = rgba.split()[3].load()
    row_has = [sum(1 for x in range(w) if apx[x, y] > 128) >= 8 for y in range(h)]
    spans: list[tuple[int, int]] = []
    in_s, sy = False, 0
    for y in range(h):
        if row_has[y] and not in_s:
            sy = y
            in_s = True
        elif not row_has[y] and in_s:
            if y - sy >= 20:
                spans.append((sy, y))
            in_s = False
    if in_s and h - sy >= 20:
        spans.append((sy, h))
    if len(spans) != 2:
        raise RuntimeError(f"Expected 2 vertical states, found {len(spans)}: {spans}")
    crops = []
    for y0, y1 in spans:
        x0, x1 = w, 0
        for y in range(y0, y1):
            for x in range(w):
                if apx[x, y] > 128:
                    x0 = min(x0, x)
                    x1 = max(x1, x + 1)
        crops.append(rgba.crop((x0, y0, x1, y1)))
    return crops[0], crops[1]


def fit_stretch_inlay(crop: Image.Image, tw: int, th: int) -> Image.Image:
    """Fit a flat ground inlay cleanly to exact target ellipse/strip footprint (binary alpha)."""
    resized = crop.resize((tw - 2, th - 2), Image.Resampling.BOX)
    rpx = resized.load()
    for y in range(resized.height):
        for x in range(resized.width):
            r, g, b, a = rpx[x, y]
            rpx[x, y] = (r, g, b, 255) if a >= 120 else (0, 0, 0, 0)
    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    canvas.paste(resized, (1, 1), resized)
    return canvas


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--raw-dir", type=str, default=os.environ.get("VD_RAW_ASSET_DIR", ""))
    ap.add_argument("--qa-sheet", type=str, default="")
    args = ap.parse_args()
    if not args.raw_dir:
        raise SystemExit("ERROR: pass --raw-dir <folder> or set VD_RAW_ASSET_DIR.")
    raw_dir = Path(args.raw_dir)
    raw_cottage = _find_latest(raw_dir, "ef_bldg_cottage_distant_v01")
    raw_coal_cart = _find_latest(raw_dir, "ef_prop_coal_cart_v01")
    raw_firewood = _find_latest(raw_dir, "ef_prop_firewood_stack_v01")
    raw_sun_inlay = _find_latest(raw_dir, "ef_floor_cracked_sun_inlay_v01")
    raw_stair_glyph = _find_latest(raw_dir, "ef_floor_stair_glyph_v01")
    raw_vista = _find_latest(raw_dir, "ef_bg_valley_vista_v01")

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    qa_entries: list[tuple[str, Image.Image, Image.Image, str]] = []
    manifest_items: list[dict] = []

    def record(aid: str, fname: str, mode: str, strength: float, proj: str, src: str, im: Image.Image) -> None:
        st = measure_stats(im)
        manifest_items.append({
            "id": aid,
            "path": f"art/v87/{fname}",
            "size": [im.width, im.height],
            "projection": proj,
            "texel_density": 16,
            "source": src,
            "harmonizer_mode": mode,
            "harmonizer_strength": strength,
            "stats": {k: round(v, 2) if isinstance(v, float) else v for k, v in st.items()},
            "status": "harmonized",
        })

    # 1. Front-facing 0° Distant Cottage (112x96)
    with Image.open(raw_cottage) as im:
        raw_c = crisp_quantize(resize_locked(key_magenta(im), 112, 96, pad_bottom=1), 40)
    harm_c = harmonize_rgba(raw_c, mode="structure", strength=0.32)
    harm_c.save(OUT_DIR / "ef_bldg_cottage_distant_v01.png", "PNG")
    qa_entries.append(("cottage_0deg", raw_c, harm_c, "structure 0.32"))
    record("ef_bldg_cottage_distant_v01", "ef_bldg_cottage_distant_v01.png", "structure", 0.32, "3/4-front-0deg", "image-generator", harm_c)

    # 2. Coal Cart (64x48)
    with Image.open(raw_coal_cart) as im:
        raw_cc = crisp_quantize(resize_locked(key_magenta(im), 64, 48, pad_bottom=1), 38)
    harm_cc = harmonize_rgba(raw_cc, mode="prop", strength=0.32)
    harm_cc.save(OUT_DIR / "ef_prop_coal_cart_v01.png", "PNG")
    qa_entries.append(("coal_cart", raw_cc, harm_cc, "prop 0.32"))
    record("ef_prop_coal_cart_v01", "ef_prop_coal_cart_v01.png", "prop", 0.32, "3/4-front-0deg", "image-generator", harm_cc)

    # 3. Firewood Stack (48x32)
    with Image.open(raw_firewood) as im:
        raw_fw = crisp_quantize(resize_locked(key_magenta(im), 48, 32, pad_bottom=1), 32)
    harm_fw = harmonize_rgba(raw_fw, mode="prop", strength=0.32)
    harm_fw.save(OUT_DIR / "ef_prop_firewood_stack_v01.png", "PNG")
    qa_entries.append(("firewood", raw_fw, harm_fw, "prop 0.32"))
    record("ef_prop_firewood_stack_v01", "ef_prop_firewood_stack_v01.png", "prop", 0.32, "3/4-front-0deg", "image-generator", harm_fw)

    # 4. Cracked-Sun Medallion (160x80 dim & lit) — exact 2:1 foreshortened landing ellipse
    with Image.open(raw_sun_inlay) as im:
        kd_sun = key_magenta(im)
    sun_dim_c, sun_lit_c = split_two_vertical(kd_sun)
    raw_sd = crisp_quantize(fit_stretch_inlay(sun_dim_c, 160, 80), 36)
    raw_sl = crisp_quantize(fit_stretch_inlay(sun_lit_c, 160, 80), 40)
    harm_sd = harmonize_rgba(raw_sd, mode="prop", strength=0.22)
    harm_sl = harmonize_rgba(raw_sl, mode="prop", strength=0.14)  # keep molten dawn-gold bright!
    harm_sd.save(OUT_DIR / "ef_floor_cracked_sun_inlay_v01_dim.png", "PNG")
    harm_sl.save(OUT_DIR / "ef_floor_cracked_sun_inlay_v01_lit.png", "PNG")
    qa_entries.append(("sun_inlay_dim", raw_sd, harm_sd, "prop 0.22"))
    qa_entries.append(("sun_inlay_lit", raw_sl, harm_sl, "prop 0.14"))
    record("ef_floor_cracked_sun_inlay_v01_dim", "ef_floor_cracked_sun_inlay_v01_dim.png", "prop", 0.22, "top-down-2to1", "image-generator", harm_sd)
    record("ef_floor_cracked_sun_inlay_v01_lit", "ef_floor_cracked_sun_inlay_v01_lit.png", "prop", 0.14, "top-down-2to1", "image-generator", harm_sl)

    # 5. Stair Threshold Glyph (112x32 dim & lit)
    with Image.open(raw_stair_glyph) as im:
        kd_gl = key_magenta(im)
    gl_dim_c, gl_lit_c = split_two_vertical(kd_gl)
    raw_gd = crisp_quantize(fit_stretch_inlay(gl_dim_c, 112, 32), 32)
    raw_gl = crisp_quantize(fit_stretch_inlay(gl_lit_c, 112, 32), 36)
    harm_gd = harmonize_rgba(raw_gd, mode="prop", strength=0.22)
    harm_gl = harmonize_rgba(raw_gl, mode="prop", strength=0.14)
    harm_gd.save(OUT_DIR / "ef_floor_stair_glyph_v01_dim.png", "PNG")
    harm_gl.save(OUT_DIR / "ef_floor_stair_glyph_v01_lit.png", "PNG")
    qa_entries.append(("stair_glyph_lit", raw_gl, harm_gl, "prop 0.14"))
    record("ef_floor_stair_glyph_v01_dim", "ef_floor_stair_glyph_v01_dim.png", "prop", 0.22, "top-down-strip", "image-generator", harm_gd)
    record("ef_floor_stair_glyph_v01_lit", "ef_floor_stair_glyph_v01_lit.png", "prop", 0.14, "top-down-strip", "image-generator", harm_gl)

    # 6. Twilight Valley Vista (320x160) with soft feathered top/left/right edges (ZERO hard box!)
    with Image.open(raw_vista) as im:
        vw, vh = 320, 160
        raw_v = im.convert("RGB").resize((vw, vh), Image.Resampling.BOX)
        raw_v = raw_v.quantize(colors=42, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
    harm_v = harmonize_rgba(raw_v, mode="structure", strength=0.20)
    vp = harm_v.load()
    for y in range(vh):
        fy = min(1.0, y / 38.0)
        for x in range(vw):
            fx = min(1.0, x / 54.0, (vw - 1 - x) / 54.0)
            fade = fx * fy
            if fade < 1.0:
                r, g, b, a = vp[x, y]
                vp[x, y] = (r, g, b, int(a * fade))
    harm_v.save(OUT_DIR / "ef_bg_valley_vista_v01.png", "PNG")
    qa_entries.append(("valley_vista", raw_v, harm_v, "structure 0.20"))
    record("ef_bg_valley_vista_v01", "ef_bg_valley_vista_v01.png", "structure", 0.20, "far-horizon-elevation", "image-generator", harm_v)

    if args.qa_sheet:
        make_batch_qa_sheet(qa_entries, Path(args.qa_sheet))
        print(f"Saved Batch 1 QA sheet -> {args.qa_sheet}")

    manifest_path = HERE / "art/manifest.json"
    manifest = {
        "schema": "emberfall-art-manifest-v1",
        "constitution_ref": "docs/DESIGN_CONSTITUTION_25D.md@4bf1e96",
        "texel_density_px_per_stud": 16,
        "projection": "3/4-front-facing-oblique-0deg",
        "shadow_lut": "#1B2238",
        "outline_hex": "#1B2030",
        "batch1_assets": manifest_items,
        "keep_harmonized_on_pack": {
            "a16_w2_structures": {"strength": 0.22, "mode": "structure"},
            "v86_ruins_and_npcs": {"strength": 0.16, "mode": "character"},
        },
    }
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"Wrote {manifest_path} ({len(manifest_items)} harmonized Batch 1 assets)")


if __name__ == "__main__":
    main()
