#!/usr/bin/env python3
"""Build Milestone 1 Part A PNG deliverables from user-provided Nano Banana 3 concepts.

Inputs (read-only from main repo build/VD-A-01):
  - Eclipse_Pilgrim.png   (Walker lore concept)
  - Eclipse_Wolf.png      (Runner lore concept)
  - Crimson_Warden.png    (Act I Boss lore concept)
  - Ember_Brazier.png     (Ember Camp hub centerpiece prop concept)

Outputs inside current repo:
  - assets/sprites/package_a/v01_concepts/
      eclipse_pilgrim_concept_48px.png   (body height = 48px at 12 px/stud)
      eclipse_wolf_concept_34px.png      (body height = 34px at 12 px/stud)
      crimson_warden_concept_69px.png    (native 69px body matching manifest)
      crimson_warden_concept_114px.png   (1.65x gameplay display height)
      ember_brazier_concept_52px.png     (Ember Camp prop reference)
  - docs/assets/handoff_b28/
      backdrop_night_empty_12px.png
      backdrop_night_populated_12px.png
      backdrop_bloodmoon_empty_12px.png
      backdrop_bloodmoon_populated_12px.png
  - docs/assets/preview_v01_lore_contrast_comparison.png

PNG ONLY — no GIFs generated.
"""

from __future__ import annotations

import json
import math
import os
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
CONCEPT_SRC = Path(
    os.environ.get("VOXEL_DAWN_CONCEPT_SRC", str(ROOT / "build" / "VD-A-01"))
)
ATLAS_DIR = ROOT / "assets/sprites/package_a"
CONCEPT_OUT = ATLAS_DIR / "v01_concepts"
HANDOFF_DIR = ROOT / "docs/assets/handoff_b28"
COMPARE_OUT = ROOT / "docs/assets/preview_v01_lore_contrast_comparison.png"

OUTLINE_COLOR = (10, 8, 18, 255)
NIGHT_BG = (28, 33, 48)
BLOOD_BG = (42, 20, 30)


def _srgb_lin(c: float) -> float:
    x = c / 255.0
    return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4


def _rel_lum(rgb: tuple[int, int, int]) -> float:
    return 0.2126 * _srgb_lin(rgb[0]) + 0.7152 * _srgb_lin(rgb[1]) + 0.0722 * _srgb_lin(rgb[2])


def _wcag_ratio(c1: tuple[int, int, int], c2: tuple[int, int, int]) -> float:
    l1, l2 = _rel_lum(c1), _rel_lum(c2)
    hi, lo = max(l1, l2), min(l1, l2)
    return (hi + 0.05) / (lo + 0.05)


def body_contrast_pct(img: Image.Image, bg: tuple[int, int, int], threshold: float = 2.0) -> float:
    px = img.convert("RGBA").getdata()
    total = 0
    passed = 0
    for r, g, b, a in px:
        if a < 200:
            continue
        # Exclude pure near-black outline pixels from body contrast score
        if r < 22 and g < 20 and b < 30:
            continue
        total += 1
        if _wcag_ratio((r, g, b), bg) >= threshold:
            passed += 1
    return (100.0 * passed / total) if total > 0 else 0.0


def add_crisp_outline(img: Image.Image, color: tuple[int, int, int, int] = OUTLINE_COLOR) -> Image.Image:
    w, h = img.size
    canvas = Image.new("RGBA", (w + 2, h + 2), (0, 0, 0, 0))
    canvas.alpha_composite(img, (1, 1))
    src = canvas.load()
    out = canvas.copy()
    dst = out.load()
    for y in range(1, h + 1):
        for x in range(1, w + 1):
            if src[x, y][3] >= 128:
                continue
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if src[nx, ny][3] >= 128:
                    dst[x, y] = color
                    break
    return out


def normalize_concept(
    src_path: Path,
    target_height: int,
    add_outline: bool = True,
    max_colors: int = 40,
) -> Image.Image:
    raw = Image.open(src_path).convert("RGBA")
    bbox = raw.getbbox()
    if bbox:
        raw = raw.crop(bbox)
    # Two-stage downsample: crisp area-preserving shrink to target, then hard alpha threshold
    # so pixel silhouettes stay sharp with zero mushy anti-aliased fringe.
    aspect = raw.width / raw.height
    tw = max(1, round(target_height * aspect))
    resized = raw.resize((tw, target_height), Image.Resampling.LANCZOS)

    # Hard alpha + clean RGB preservation before palette quantization
    rgba_bytes = list(resized.getdata())
    clean = Image.new("RGBA", (tw, target_height), (0, 0, 0, 0))
    clean_px = []
    for r, g, b, a in rgba_bytes:
        if a < 110:
            clean_px.append((0, 0, 0, 0))
        else:
            clean_px.append((r, g, b, 255))
    clean.putdata(clean_px)

    # Quantize opaque RGB to keep pixel-art cohesion
    rgb_only = clean.convert("RGB")
    q_rgb = rgb_only.quantize(colors=max_colors, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).convert("RGB")
    q_data = q_rgb.getdata()
    final_px = []
    for (r, g, b), (_, _, _, a) in zip(q_data, clean_px):
        final_px.append((r, g, b, a))
    clean.putdata(final_px)

    if add_outline:
        # Remove double-thick outer edges by only adding 1px outline around non-transparent silhouette
        clean = add_crisp_outline(clean)
    return clean


def crop_manifest_frame(manifest: dict, entity_id: str, clip_name: str, frame_idx: int = 0) -> Image.Image:
    clip = manifest["entities"][entity_id]["clips"][clip_name]
    atlas = Image.open(ATLAS_DIR / clip["atlas"]).convert("RGBA")
    f = clip["frames"][frame_idx]
    ox, oy = f["offset"]
    fw, fh = f["size"]
    return atlas.crop((ox, oy, ox + fw, oy + fh))


def tight_crop(img: Image.Image) -> Image.Image:
    b = img.getbbox()
    return img.crop(b) if b else img


def scale_sprite(img: Image.Image, scale: float) -> Image.Image:
    nw = max(1, round(img.width * scale))
    nh = max(1, round(img.height * scale))
    return img.resize((nw, nh), Image.Resampling.NEAREST)


def tint_image(img: Image.Image, rgb: tuple[int, int, int], alpha_mult: float = 1.0) -> Image.Image:
    r_m, g_m, b_m = rgb[0] / 255.0, rgb[1] / 255.0, rgb[2] / 255.0
    out = img.copy()
    px = [
        (int(r * r_m), int(g * g_m), int(b * b_m), int(a * alpha_mult))
        for r, g, b, a in out.convert("RGBA").getdata()
    ]
    out.putdata(px)
    return out


def draw_contact_shadow(floor: Image.Image, cx: int, fy: int, rx: int, ry: int, alpha: int = 128) -> None:
    layer = Image.new("RGBA", floor.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.ellipse((cx - rx, fy - ry, cx + rx, fy + ry), fill=(8, 10, 16, alpha))
    floor.alpha_composite(layer)


def build_backdrop(
    manifest: dict,
    is_bloodmoon: bool,
    populated: bool,
    pilgrim: Image.Image,
    wolf: Image.Image,
    warden: Image.Image,
) -> Image.Image:
    w, h = 640, 420
    tile_sz = 64  # 12 px/stud floor tiles from atlas_env_package_a.png
    floor = Image.new("RGBA", (w, h), (28, 33, 48, 255))

    stone_tiles = [crop_manifest_frame(manifest, "env_arena_pack", f"stone_{i}", 0) for i in range(4)]
    border_tile = crop_manifest_frame(manifest, "env_arena_pack", "border", 0)
    seal_raw = crop_manifest_frame(manifest, "env_arena_pack", "sundial_seal", 0)
    crate = crop_manifest_frame(manifest, "env_prop_crate", "idle", 0)
    glow_raw = crop_manifest_frame(manifest, "env_arena_pack", "glow_pool", 0)

    cols = math.ceil(w / tile_sz)
    rows = math.ceil(h / tile_sz)
    for ry in range(rows):
        for rx in range(cols):
            is_edge = ry == 0 or ry == rows - 1 or rx == 0 or rx == cols - 1
            tile = border_tile if is_edge else stone_tiles[(rx * 7 + ry * 13) % 4]
            if is_bloodmoon:
                tile = tint_image(tile, (238, 198, 204))
            else:
                tile = tint_image(tile, (214, 222, 240))
            floor.alpha_composite(tile, (rx * tile_sz, ry * tile_sz))

    # Central Dong Son x Duelyst Sundial Seal flattened softly onto top-down floor
    seal_sz = 270
    seal = seal_raw.resize((seal_sz, round(seal_sz * 0.72)), Image.Resampling.NEAREST)
    if is_bloodmoon:
        seal = tint_image(seal, (235, 58, 72), 0.70)
        glow = tint_image(glow_raw.resize((340, 240), Image.Resampling.NEAREST), (210, 32, 48), 0.42)
    else:
        seal = tint_image(seal, (112, 136, 188), 0.48)
        glow = tint_image(glow_raw.resize((320, 220), Image.Resampling.NEAREST), (76, 108, 182), 0.30)

    cx, cy = w // 2, 252
    floor.alpha_composite(glow, (cx - glow.width // 2, cy - glow.height // 2))
    floor.alpha_composite(seal, (cx - seal.width // 2, cy - seal.height // 2))

    # Subtle ambient crimson/indigo vignette border
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    if is_bloodmoon:
        od.rectangle((0, 0, w - 1, h - 1), outline=(186, 34, 52, 95), width=12)
        od.rectangle((0, 0, w - 1, h - 1), fill=(42, 10, 18, 28))
    else:
        od.rectangle((0, 0, w - 1, h - 1), outline=(12, 18, 34, 95), width=12)
        od.rectangle((0, 0, w - 1, h - 1), fill=(16, 22, 40, 22))
    floor.alpha_composite(overlay)

    # Two symmetrical Reliquary crates flanking rear corners for scale parity
    crate_s = tint_image(crate, (232, 198, 204) if is_bloodmoon else (218, 224, 240))
    for cr_x, cr_y in ((76, 104), (w - 76 - crate_s.width, 104)):
        draw_contact_shadow(floor, cr_x + crate_s.width // 2, cr_y + crate_s.height - 2, 34, 8, 135)
        floor.alpha_composite(crate_s, (cr_x, cr_y))

    # Shared feet baseline reference (y = 310)
    feet_y = 310
    draw = ImageDraw.Draw(floor, "RGBA")
    draw.line((36, feet_y, w - 36, feet_y), fill=(255, 222, 128, 80), width=1)
    font = _load_font(12)
    draw.text(
        (14, 12),
        f"VOXEL DAWN | {'BLOOD MOON' if is_bloodmoon else 'NIGHT'} | 12 px/stud | FEET BASELINE y={feet_y}",
        fill=(255, 232, 196, 225),
        font=font,
    )

    if populated:
        # Left: 42px Marksman Hero placement slot (for Package B #28)
        hero_x = 132
        hero_h = 42
        hero_w = 34
        for y in range(feet_y - hero_h, feet_y, 6):
            draw.line((hero_x - hero_w // 2, y, hero_x - hero_w // 2, min(feet_y, y + 3)), fill=(96, 234, 255, 220), width=1)
            draw.line((hero_x + hero_w // 2, y, hero_x + hero_w // 2, min(feet_y, y + 3)), fill=(96, 234, 255, 220), width=1)
        for x in range(hero_x - hero_w // 2, hero_x + hero_w // 2, 6):
            draw.line((x, feet_y - hero_h, min(hero_x + hero_w // 2, x + 3), feet_y - hero_h), fill=(96, 234, 255, 220), width=1)
            draw.line((x, feet_y, min(hero_x + hero_w // 2, x + 3), feet_y), fill=(96, 234, 255, 220), width=1)
        draw.text((hero_x - 36, feet_y - hero_h - 18), "HERO 42px", fill=(120, 238, 255, 235), font=font)
        draw.text((hero_x - 30, feet_y + 6), "(B slot)", fill=(160, 220, 240, 200), font=font)

        # Center-left: Eclipse Wolf (34px)
        wx = 236
        draw_contact_shadow(floor, wx, feet_y + 1, 22, 6, 145)
        floor.alpha_composite(wolf, (wx - wolf.width // 2, feet_y - wolf.height))
        draw = ImageDraw.Draw(floor, "RGBA")
        draw.text((wx - 28, feet_y + 6), "Wolf 34px", fill=(244, 232, 206, 235), font=font)

        # Center: Eclipse Pilgrim (48px)
        px = 338
        draw_contact_shadow(floor, px, feet_y + 1, 20, 6, 145)
        floor.alpha_composite(pilgrim, (px - pilgrim.width // 2, feet_y - pilgrim.height))
        draw = ImageDraw.Draw(floor, "RGBA")
        draw.text((px - 36, feet_y + 6), "Pilgrim 48px", fill=(244, 232, 206, 235), font=font)

        # Right: Crimson Warden (1.65x ~114px)
        bx = 492
        draw_contact_shadow(floor, bx, feet_y + 2, 46, 11, 165)
        floor.alpha_composite(warden, (bx - warden.width // 2, feet_y - warden.height))
        draw = ImageDraw.Draw(floor, "RGBA")
        draw.text((bx - 48, feet_y + 6), "Warden 1.65x (114px)", fill=(255, 178, 176, 240), font=font)
    else:
        draw.text((220, feet_y + 10), "EMPTY STAGE FOR PACKAGE B (#28) COMPOSITE", fill=(182, 194, 220, 155), font=font)

    return floor


def _load_font(size: int) -> ImageFont.ImageFont:
    for path in (
        r"C:\Windows\Fonts\consola.ttf",
        r"C:\Windows\Fonts\lucon.ttf",
        r"C:\Windows\Fonts\arial.ttf",
    ):
        if Path(path).exists():
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def build_comparison_sheet(
    old_pilgrim: Image.Image,
    old_wolf: Image.Image,
    old_warden: Image.Image,
    new_pilgrim: Image.Image,
    new_wolf: Image.Image,
    new_warden: Image.Image,
) -> dict[str, dict[str, float]]:
    sheet_w, sheet_h = 1040, 640
    sheet = Image.new("RGB", (sheet_w, sheet_h), (18, 22, 32))
    draw = ImageDraw.Draw(sheet)
    f_title = _load_font(18)
    f_med = _load_font(13)
    f_sm = _load_font(11)

    draw.text((24, 16), "Voxel Dawn v0.1 Lore Art Comparison - Old Duelyst vs New Nano Banana 3 (Real Scale 12 px/stud)", fill=(255, 224, 146), font=f_title)
    draw.text((24, 42), "PNG ONLY | Same feet baseline | Color + Pure Grayscale (WCAG >= 2:1 body contrast excluding near-black outline)", fill=(184, 198, 226), font=f_sm)

    panels = [
        ("NIGHT (#1C2130) - COLOR", NIGHT_BG, False, 24, 72),
        ("NIGHT (#1C2130) - GRAYSCALE", NIGHT_BG, True, 532, 72),
        ("BLOOD MOON (#2A141E) - COLOR", BLOOD_BG, False, 24, 356),
        ("BLOOD MOON (#2A141E) - GRAYSCALE", BLOOD_BG, True, 532, 356),
    ]

    metrics: dict[str, dict[str, float]] = {}
    items = [
        ("Pilgrim", old_pilgrim, new_pilgrim, 76),
        ("Wolf", old_wolf, new_wolf, 188),
        ("Warden", old_warden, new_warden, 356),
    ]

    for name, old_sp, new_sp, _ in items:
        metrics[name] = {
            "old_night": round(body_contrast_pct(old_sp, NIGHT_BG), 1),
            "new_night": round(body_contrast_pct(new_sp, NIGHT_BG), 1),
            "old_blood": round(body_contrast_pct(old_sp, BLOOD_BG), 1),
            "new_blood": round(body_contrast_pct(new_sp, BLOOD_BG), 1),
        }

    for title, bg, is_gray, px, py in panels:
        pw, ph = 484, 264
        panel = Image.new("RGBA", (pw, ph), (*bg, 255))
        pd = ImageDraw.Draw(panel, "RGBA")
        pd.rectangle((0, 0, pw - 1, ph - 1), outline=(72, 86, 120, 255), width=2)
        pd.text((12, 8), title, fill=(255, 220, 148), font=f_med)

        # Two horizontal sub-rows inside each panel: OLD (top), NEW (bottom)
        old_fy = 132
        new_fy = 246
        pd.line((10, old_fy, pw - 10, old_fy), fill=(255, 255, 255, 42), width=1)
        pd.line((10, new_fy, pw - 10, new_fy), fill=(255, 224, 128, 72), width=1)
        pd.text((12, 34), "OLD (Duelyst)", fill=(168, 182, 210), font=f_sm)
        pd.text((12, 148), "NEW (Nano Banana 3)", fill=(138, 240, 178), font=f_sm)

        for name, old_sp, new_sp, cx in items:
            # Show small 100% real-scale sprites centered on cx
            o_pos = (cx - old_sp.width // 2, old_fy - old_sp.height)
            n_pos = (cx - new_sp.width // 2, new_fy - new_sp.height)
            # Clip tall Warden cleanly if it reaches title bar
            panel.alpha_composite(old_sp, o_pos)
            panel.alpha_composite(new_sp, n_pos)

            key = "night" if bg == NIGHT_BG else "blood"
            pd.text((cx - 32, old_fy + 3), f"{metrics[name]['old_' + key]:.1f}%", fill=(198, 206, 224), font=f_sm)
            pd.text((cx - 32, new_fy + 3), f"{metrics[name]['new_' + key]:.1f}%", fill=(154, 244, 178), font=f_sm)

        if is_gray:
            panel_rgb = ImageOps.grayscale(panel.convert("RGB")).convert("RGB")
        else:
            panel_rgb = panel.convert("RGB")
        sheet.paste(panel_rgb, (px, py))

    sheet.save(COMPARE_OUT)
    return metrics


def main() -> None:
    CONCEPT_OUT.mkdir(parents=True, exist_ok=True)
    HANDOFF_DIR.mkdir(parents=True, exist_ok=True)

    manifest = json.loads((ATLAS_DIR / "atlas_manifest.json").read_text(encoding="utf-8"))

    # Normalize the 4 real Nano Banana 3 concept PNGs to 12 px/stud pixel scale
    pilgrim_48 = normalize_concept(CONCEPT_SRC / "Eclipse_Pilgrim.png", target_height=54, add_outline=False, max_colors=32)
    # Trim excess top/bottom halo margins while keeping body height ~48px
    pilgrim_48.save(CONCEPT_OUT / "eclipse_pilgrim_concept_48px.png")

    wolf_34 = normalize_concept(CONCEPT_SRC / "Eclipse_Wolf.png", target_height=34, add_outline=False, max_colors=32)
    wolf_34.save(CONCEPT_OUT / "eclipse_wolf_concept_34px.png")

    warden_69 = normalize_concept(CONCEPT_SRC / "Crimson_Warden.png", target_height=69, add_outline=False, max_colors=48)
    warden_69.save(CONCEPT_OUT / "crimson_warden_concept_69px.png")

    warden_114 = normalize_concept(CONCEPT_SRC / "Crimson_Warden.png", target_height=114, add_outline=False, max_colors=48)
    warden_114.save(CONCEPT_OUT / "crimson_warden_concept_114px.png")

    brazier_52 = normalize_concept(CONCEPT_SRC / "Ember_Brazier.png", target_height=52, add_outline=False, max_colors=36)
    brazier_52.save(CONCEPT_OUT / "ember_brazier_concept_52px.png")

    # Old Duelyst display-scaled frames for exact apples-to-apples comparison
    old_pilgrim = scale_sprite(tight_crop(crop_manifest_frame(manifest, "mob_walker", "run", 0)), 0.81)
    old_wolf = scale_sprite(tight_crop(crop_manifest_frame(manifest, "mob_runner", "run", 0)), 1.06)
    old_warden = scale_sprite(tight_crop(crop_manifest_frame(manifest, "mob_boss_crimson_warden", "idle", 0)), 1.15)
    # Ensure both Boss frames fit cleanly inside top/bottom comparison sub-rows (~108px display box)
    new_warden_cmp = normalize_concept(CONCEPT_SRC / "Crimson_Warden.png", target_height=100, add_outline=False, max_colors=48)
    old_warden_cmp = old_warden if old_warden.height <= 96 else scale_sprite(old_warden, 96 / old_warden.height)

    # 4 Night / Blood Moon backdrop PNGs for Package B (#28)
    for is_bm, name_bm in ((False, "night"), (True, "bloodmoon")):
        for pop, name_pop in ((False, "empty"), (True, "populated")):
            bd = build_backdrop(manifest, is_bm, pop, pilgrim_48, wolf_34, warden_114)
            out_p = HANDOFF_DIR / f"backdrop_{name_bm}_{name_pop}_12px.png"
            bd.save(out_p)
            print(f"Wrote {out_p.relative_to(ROOT)} ({bd.size[0]}x{bd.size[1]})")

    # Old vs New Color & Grayscale comparison sheet
    metrics = build_comparison_sheet(old_pilgrim, old_wolf, old_warden_cmp, pilgrim_48, wolf_34, new_warden_cmp)
    print(f"Wrote {COMPARE_OUT.relative_to(ROOT)}")
    print("CONTRAST_JSON=" + json.dumps(metrics))
    print(
        f"SIZES: pilgrim={pilgrim_48.size} wolf={wolf_34.size} "
        f"warden_69={warden_69.size} warden_114={warden_114.size} brazier={brazier_52.size}"
    )


if __name__ == "__main__":
    main()
