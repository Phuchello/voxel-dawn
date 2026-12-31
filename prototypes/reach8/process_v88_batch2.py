"""Process & harmonize Emberfall Batch 2 (V8.8) assets using ONLY relative/CLI paths.

ZERO hardcoded personal machine paths! Pass --raw-dir or set env VD_RAW_ASSET_DIR.
Processes whichever raw Batch 2 files exist in --raw-dir into prototypes/reach8/art/v88/
and updates prototypes/reach8/art/manifest.json + optional 4-panel QA sheet.

Supported raw filename prefixes (matches *.jpg / *.png):
  - ef_bldg_outfitter_shop_v01*   -> ef_bldg_outfitter_shop_v01.png (176x144)
  - ef_prop_training_kit_v01*     -> ef_prop_target_dummy_v01.png (48x56),
                                     ef_prop_backstop_v01.png (64x48),
                                     ef_prop_fence_v01.png (56x36)
  - ef_npc_trainee_v01*           -> ef_npc_trainee_v01_f00..03.png (64x72 x 4)
  - ef_npc_merchant_v01*          -> ef_npc_merchant_v01_f00..03.png (64x72 x 4)
  - ef_prop_rowboat_v01*          -> ef_prop_rowboat_v01.png (80x48)
  - ef_prop_gate_ruins_kit_v01*   -> ef_prop_ruin_ivy_v01.png, ef_prop_ruin_blocks_v01.png,
                                     ef_prop_ruin_stele_v01.png, ef_prop_ruin_moss_v01.png
  - ef_floor_plaza_emblem_v01*    -> ef_floor_plaza_emblem_v01_{dim,lit}.png (192x112)
"""
from __future__ import annotations

import argparse
import json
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
OUT_DIR = HERE / "art/v88"


def find_raw(raw_dir: Path, prefix: str) -> Path | None:
    matches = sorted(
        list(raw_dir.glob(f"{prefix}*.jpg")) + list(raw_dir.glob(f"{prefix}*.png"))
    )
    return matches[-1] if matches else None


def split_horizontal(rgba: Image.Image, expected: int, min_w: int = 24) -> list[tuple[int, int, int, int]]:
    w, h = rgba.size
    apx = rgba.split()[3].load()
    col_has = [sum(1 for y in range(h) if apx[x, y] > 128) >= 6 for x in range(w)]
    spans: list[tuple[int, int]] = []
    in_s, sx = False, 0
    for x in range(w):
        if col_has[x] and not in_s:
            sx = x
            in_s = True
        elif not col_has[x] and in_s:
            if x - sx >= min_w:
                spans.append((sx, x))
            in_s = False
    if in_s and w - sx >= min_w:
        spans.append((sx, w))
    while len(spans) > expected:
        bi = min(range(len(spans) - 1), key=lambda i: spans[i + 1][0] - spans[i][1])
        spans[bi : bi + 2] = [(spans[bi][0], spans[bi + 1][1])]
    if len(spans) != expected:
        raise RuntimeError(f"Expected {expected} horizontal objects, got {len(spans)}: {spans}")
    boxes = []
    for x0, x1 in spans:
        y0, y1 = h, 0
        for y in range(h):
            for x in range(x0, x1):
                if apx[x, y] > 128:
                    y0 = min(y0, y)
                    y1 = max(y1, y + 1)
        boxes.append((x0, y0, x1, y1))
    return boxes


def fit_shared_frames(rgba: Image.Image, boxes: list[tuple[int, int, int, int]], tw: int, th: int, pad_b: int = 2) -> list[Image.Image]:
    max_w = max(b[2] - b[0] for b in boxes)
    max_h = max(b[3] - b[1] for b in boxes)
    scale = min(max(1, tw - 4) / max_w, max(1, th - pad_b - 2) / max_h)
    shared_y1 = max(b[3] for b in boxes)
    out: list[Image.Image] = []
    for x0, y0, x1, _ in boxes:
        crop = rgba.crop((x0, y0, x1, shared_y1))
        nw = max(1, int(round(crop.width * scale)))
        nh = max(1, int(round(crop.height * scale)))
        res = crop.resize((nw, nh), Image.Resampling.BOX)
        rpx = res.load()
        for yy in range(nh):
            for xx in range(nw):
                r, g, b, a = rpx[xx, yy]
                rpx[xx, yy] = (r, g, b, 255) if a >= 120 else (0, 0, 0, 0)
        canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
        canvas.paste(res, ((tw - nw) // 2, th - pad_b - nh), res)
        out.append(canvas)
    return out


def split_two_vertical(rgba: Image.Image) -> tuple[Image.Image, Image.Image]:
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
        raise RuntimeError(f"Expected 2 vertical states, got {len(spans)}: {spans}")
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


def main() -> None:
    ap = argparse.ArgumentParser(description="Harmonize Emberfall Batch 2 assets.")
    ap.add_argument("--raw-dir", type=str, default=os.environ.get("VD_RAW_ASSET_DIR", ""))
    ap.add_argument("--qa-sheet", type=str, default="")
    args = ap.parse_args()
    if not args.raw_dir:
        raise SystemExit("ERROR: pass --raw-dir <folder> or set VD_RAW_ASSET_DIR.")
    raw_dir = Path(args.raw_dir)
    if not raw_dir.is_dir():
        raise SystemExit(f"ERROR: raw dir not found: {raw_dir}")

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    qa: list[tuple[str, Image.Image, Image.Image, str]] = []
    records: list[dict] = []

    def rec(aid: str, fname: str, mode: str, strength: float, proj: str, im: Image.Image) -> None:
        st = measure_stats(im)
        records.append({
            "id": aid,
            "path": f"art/v88/{fname}",
            "size": [im.width, im.height],
            "projection": proj,
            "texel_density": 16,
            "source": "image-generator",
            "harmonizer_mode": mode,
            "harmonizer_strength": strength,
            "stats": {k: round(v, 2) if isinstance(v, float) else v for k, v in st.items()},
            "status": "harmonized",
        })

    # 1. Outfitter Shop (176x144)
    p = find_raw(raw_dir, "ef_bldg_outfitter_shop_v01")
    if p:
        with Image.open(p) as im:
            raw = crisp_quantize(resize_locked(key_magenta(im), 176, 144, pad_bottom=1), 44)
        harm = harmonize_rgba(raw, mode="structure", strength=0.28)
        harm.save(OUT_DIR / "ef_bldg_outfitter_shop_v01.png", "PNG")
        qa.append(("outfitter_shop", raw, harm, "structure 0.28"))
        rec("ef_bldg_outfitter_shop_v01", "ef_bldg_outfitter_shop_v01.png", "structure", 0.28, "3/4-front-0deg", harm)

    # 2. Training Kit (3 objects: target dummy, backstop, low fence)
    p = find_raw(raw_dir, "ef_prop_training_kit_v01")
    if p:
        with Image.open(p) as im:
            kd = key_magenta(im)
        boxes = split_horizontal(kd, 3)
        specs = [
            ("ef_prop_target_dummy_v01", 48, 56),
            ("ef_prop_backstop_v01", 64, 48),
            ("ef_prop_fence_v01", 56, 36),
        ]
        for (aid, tw, th), box in zip(specs, boxes):
            crop = kd.crop(box)
            raw = crisp_quantize(resize_locked(crop, tw, th, pad_bottom=1), 36)
            harm = harmonize_rgba(raw, mode="prop", strength=0.28)
            harm.save(OUT_DIR / f"{aid}.png", "PNG")
            qa.append((aid.replace("ef_prop_", "").replace("_v01", ""), raw, harm, "prop 0.28"))
            rec(aid, f"{aid}.png", "prop", 0.28, "3/4-front-0deg", harm)

    # 3. NPC sheets (trainee & merchant, 4f x 64x72)
    for prefix in ("ef_npc_trainee_v01", "ef_npc_merchant_v01"):
        p = find_raw(raw_dir, prefix)
        if p:
            with Image.open(p) as im:
                kd = key_magenta(im)
            boxes = split_horizontal(kd, 4)
            frames = fit_shared_frames(kd, boxes, 64, 72, pad_b=2)
            for i, fr in enumerate(frames):
                raw = crisp_quantize(fr, 38)
                harm = harmonize_rgba(raw, mode="character", strength=0.16)
                fn = f"{prefix}_f{i:02d}.png"
                harm.save(OUT_DIR / fn, "PNG")
                if i in (0, 1):
                    qa.append((f"{prefix[7:12]}_f{i}", raw, harm, "char 0.16"))
                rec(f"{prefix}_f{i:02d}", fn, "character", 0.16, "3/4-front-0deg", harm)

    # 4. Rowboat (80x48)
    p = find_raw(raw_dir, "ef_prop_rowboat_v01")
    if p:
        with Image.open(p) as im:
            raw = crisp_quantize(resize_locked(key_magenta(im), 80, 48, pad_bottom=1), 36)
        harm = harmonize_rgba(raw, mode="prop", strength=0.28)
        harm.save(OUT_DIR / "ef_prop_rowboat_v01.png", "PNG")
        qa.append(("rowboat", raw, harm, "prop 0.28"))
        rec("ef_prop_rowboat_v01", "ef_prop_rowboat_v01.png", "prop", 0.28, "3/4-front-0deg", harm)

    # 5. Gate Ruins Kit (4 objects)
    p = find_raw(raw_dir, "ef_prop_gate_ruins_kit_v01")
    if p:
        with Image.open(p) as im:
            kd = key_magenta(im)
        boxes = split_horizontal(kd, 4)
        specs = [
            ("ef_prop_ruin_ivy_v01", 32, 64),
            ("ef_prop_ruin_blocks_v01", 64, 48),
            ("ef_prop_ruin_stele_v01", 40, 64),
            ("ef_prop_ruin_moss_v01", 40, 28),
        ]
        for (aid, tw, th), box in zip(specs, boxes):
            crop = kd.crop(box)
            raw = crisp_quantize(resize_locked(crop, tw, th, pad_bottom=1), 34)
            harm = harmonize_rgba(raw, mode="structure", strength=0.24)
            harm.save(OUT_DIR / f"{aid}.png", "PNG")
            qa.append((aid.replace("ef_prop_", "").replace("_v01", ""), raw, harm, "struct 0.24"))
            rec(aid, f"{aid}.png", "structure", 0.24, "3/4-front-0deg", harm)

    # 6. Plaza Emblem (192x112 dim & lit)
    p = find_raw(raw_dir, "ef_floor_plaza_emblem_v01")
    if p:
        with Image.open(p) as im:
            kd = key_magenta(im)
        cd, cl = split_two_vertical(kd)
        for tag, cimg, st in (("dim", cd, 0.24), ("lit", cl, 0.14)):
            res = cimg.resize((190, 110), Image.Resampling.BOX)
            canvas = Image.new("RGBA", (192, 112), (0, 0, 0, 0))
            canvas.paste(res, (1, 1), res)
            raw = crisp_quantize(canvas, 36)
            harm = harmonize_rgba(raw, mode="prop", strength=st)
            fn = f"ef_floor_plaza_emblem_v01_{tag}.png"
            harm.save(OUT_DIR / fn, "PNG")
            qa.append((f"plaza_{tag}", raw, harm, f"prop {st:.2f}"))
            rec(f"ef_floor_plaza_emblem_v01_{tag}", fn, "prop", st, "top-down-ellipse", harm)

    if args.qa_sheet and qa:
        make_batch_qa_sheet(qa, Path(args.qa_sheet))
        print(f"Saved Batch 2 QA sheet -> {args.qa_sheet}")

    manifest_path = HERE / "art/manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8")) if manifest_path.is_file() else {}
    manifest["batch2_assets"] = records
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"Processed {len(records)} Batch 2 harmonized PNGs into {OUT_DIR}")


if __name__ == "__main__":
    main()
