"""Voxel Dawn 2.5D Pixel Asset Harmonizer & QA Sheet Generator.

Implements Law 4 of docs/DESIGN_CONSTITUTION_25D.md so raw AI or external PNG/JPG
assets NEVER get pasted straight into the game with mismatched lighting, harsh
black outlines, magenta halos, or inconsistent pixel scales.

Pipeline:
  1. Optional flat #FF00FF magenta chroma-key + 1px spill cleanup
  2. Optional crisp downsample to exact 16 px/stud target size (locked bottom-center)
  3. Twilight ambient LUT & hue-shift harmonization:
       - Pulls shadows gently toward ambient twilight indigo (#1B2238)
       - Normalizes near-black outlines toward selective deep indigo (#1B2030)
       - Softens non-emissive daylight glare (> 235 lum) while preserving fire/gold glows
       - Optionally dampens ground tile internal contrast (--mode ground) for 60-30-10 readability
  4. Emits an inspection QA sheet comparing Raw vs Harmonized at 1x & 2x on real
     Emberfall meadow slate (#2E4E48), plus a blurred Grayscale Squint Test and stats.

Usage:
  python tools/harmonize_pixel_asset.py --input raw.png --output out.png ^
      --mode structure --strength 0.30 --key-magenta --qa-sheet qa.png
"""
from __future__ import annotations

import argparse
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

AMBIENT_SHADOW = (27, 34, 56)      # #1B2238 twilight indigo ambient
SELECTIVE_OUTLINE = (27, 32, 48)   # #1B2030 cohesive dark outline
MID_AIR_TINT = (168, 180, 214)     # cool periwinkle air veil
EMBERFALL_GROUND = (46, 78, 72, 255)  # #2E4E48 preview backdrop


def _lum(r: int, g: int, b: int) -> float:
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def key_magenta(img: Image.Image) -> Image.Image:
    """Remove flat #FF00FF magenta background and despill 1px edge fringe."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    is_bg = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 16:
                is_bg[y][x] = True
                px[x, y] = (0, 0, 0, 0)
                continue
            mag = min(r, b) - g
            if (mag > 72 and r > 145 and b > 135 and g < 125) or (r > 195 and b > 180 and g < 95):
                is_bg[y][x] = True
                px[x, y] = (0, 0, 0, 0)

    for y in range(h):
        for x in range(w):
            if is_bg[y][x]:
                continue
            adj = False
            for dy in (-1, 0, 1):
                ny = y + dy
                if 0 <= ny < h:
                    for dx in (-1, 0, 1):
                        nx = x + dx
                        if 0 <= nx < w and is_bg[ny][nx]:
                            adj = True
                            break
                if adj:
                    break
            if adj:
                r, g, b, _ = px[x, y]
                mag = min(r, b) - g
                if mag > 45 and g < 110:
                    px[x, y] = (0, 0, 0, 0)
                elif mag > 16:
                    excess = int(mag * 0.72)
                    px[x, y] = (max(0, r - excess), g, max(0, b - excess), 255)
    return rgba


def resize_locked(rgba: Image.Image, target_w: int, target_h: int) -> Image.Image:
    """Scale preserving aspect ratio, bottom-center anchored, binary alpha crisp."""
    bbox = rgba.getbbox()
    if not bbox:
        return Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    crop = rgba.crop(bbox)
    usable_w = max(1, target_w - 2)
    usable_h = max(1, target_h - 2)
    scale = min(usable_w / crop.width, usable_h / crop.height)
    nw = max(1, int(round(crop.width * scale)))
    nh = max(1, int(round(crop.height * scale)))
    resized = crop.resize((nw, nh), Image.Resampling.BOX)
    rpx = resized.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = rpx[x, y]
            rpx[x, y] = (r, g, b, 255) if a >= 120 else (0, 0, 0, 0)
    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    canvas.paste(resized, ((target_w - nw) // 2, target_h - 1 - nh), resized)
    return canvas


def _is_warm_emissive(r: int, g: int, b: int) -> bool:
    """Protect genuine firelight, candle amber, and glowing gold runes from cooling."""
    return r > 175 and g > 110 and (r - b) > 55


def harmonize(rgba: Image.Image, mode: str, strength: float) -> Image.Image:
    """Apply twilight ambient LUT hue-shift, selective outline polish, and glare clamp."""
    out = rgba.convert("RGBA").copy()
    px = out.load()
    w, h = out.size

    # Mode defaults tune how strongly each visual layer sits in the 60-30-10 budget
    mode_mult = {
        "ground": 1.15,
        "structure": 0.90,
        "prop": 1.00,
        "character": 0.55,  # Keep heroes & NPCs slightly crisper and brighter!
    }[mode]
    s = max(0.0, min(1.0, strength * mode_mult))

    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128:
                px[x, y] = (0, 0, 0, 0)
                continue
            l = _lum(r, g, b)

            # 1. Pure black outlines -> cohesive twilight deep indigo (#1B2030)
            if l < 28 and mode != "ground":
                nr = int(r * (1.0 - s * 1.4) + SELECTIVE_OUTLINE[0] * (s * 1.4)) if s < 0.7 else SELECTIVE_OUTLINE[0]
                ng = int(g * (1.0 - s * 1.4) + SELECTIVE_OUTLINE[1] * (s * 1.4)) if s < 0.7 else SELECTIVE_OUTLINE[1]
                nb = int(b * (1.0 - s * 1.4) + SELECTIVE_OUTLINE[2] * (s * 1.4)) if s < 0.7 else SELECTIVE_OUTLINE[2]
                px[x, y] = (max(0, min(255, nr)), max(0, min(255, ng)), max(0, min(255, nb)), 255)
                continue

            # 2. Protect authentic warm fire/lantern/gold highlights
            if _is_warm_emissive(r, g, b) and l > 140:
                # Subtle warmth balance without cooling away emotional firelight
                px[x, y] = (min(255, r), min(255, g), max(0, int(b * 0.96)), 255)
                continue

            # 3. Ground mode: compress high-frequency contrast into restful Value band (26%-44%)
            if mode == "ground":
                target_l = 66.0 + (l / 255.0) * 48.0  # roughly 26%-45% luminance
                scale = (target_l / max(1.0, l))
                rr = r * (1.0 - s) + (r * scale) * s
                gg = g * (1.0 - s) + (g * scale) * s
                bb = b * (1.0 - s) + (b * scale) * s
                r, g, b = int(max(0, min(255, rr))), int(max(0, min(255, gg))), int(max(0, min(255, bb)))

            # 4. Hue-shift shadows into ambient twilight indigo (#1B2238)
            shadow_w = max(0.0, min(1.0, (128.0 - l) / 128.0)) * s * 0.75
            air_w = max(0.0, min(1.0, (l - 40.0) / 190.0)) * s * 0.28
            rr = r * (1.0 - shadow_w - air_w) + AMBIENT_SHADOW[0] * shadow_w + MID_AIR_TINT[0] * air_w
            gg = g * (1.0 - shadow_w - air_w) + AMBIENT_SHADOW[1] * shadow_w + MID_AIR_TINT[1] * air_w
            bb = b * (1.0 - shadow_w - air_w) + AMBIENT_SHADOW[2] * shadow_w + MID_AIR_TINT[2] * air_w

            # 5. Clamp non-emissive harsh daylight glare (> 235 luminance)
            nl = _lum(int(rr), int(gg), int(bb))
            if nl > 232.0:
                cap = 232.0 / nl
                rr, gg, bb = rr * cap, gg * cap, bb * cap

            px[x, y] = (int(max(0, min(255, rr))), int(max(0, min(255, gg))), int(max(0, min(255, bb))), 255)
    return out


def measure_stats(rgba: Image.Image) -> dict[str, float]:
    px = rgba.load()
    w, h = rgba.size
    lums: list[float] = []
    glare = 0
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a >= 128:
                l = _lum(r, g, b)
                lums.append(l)
                if l > 235.0:
                    glare += 1
    if not lums:
        return {"mean_pct": 0.0, "p90_pct": 0.0, "glare_pct": 0.0, "opaque": 0}
    lums.sort()
    n = len(lums)
    return {
        "mean_pct": (sum(lums) / n) / 2.55,
        "p90_pct": lums[int(n * 0.90)] / 2.55,
        "glare_pct": (glare / n) * 100.0,
        "opaque": n,
    }


def make_qa_sheet(raw: Image.Image, harm: Image.Image, out_path: Path, mode: str, strength: float) -> None:
    s_raw = measure_stats(raw)
    s_harm = measure_stats(harm)

    # Show 1x side-by-side + blurred Grayscale Squint Test on Emberfall meadow slate (#2E4E48)
    w, h = harm.size
    scale = 2 if max(w, h) <= 180 else 1
    pw, ph = w * scale, h * scale
    pad = 18
    cols = 4
    sheet_w = cols * (pw + pad) + pad
    sheet_h = ph + 92
    sheet = Image.new("RGBA", (sheet_w, sheet_h), (22, 28, 44, 255))
    dw = ImageDraw.Draw(sheet)

    def place(col: int, title: str, im: Image.Image, subtitle: str = "") -> None:
        x0 = pad + col * (pw + pad)
        y0 = 32
        dw.rectangle([x0 - 2, y0 - 2, x0 + pw + 1, y0 + ph + 1], fill=EMBERFALL_GROUND, outline=(86, 102, 134, 255))
        up = im.resize((pw, ph), Image.Resampling.NEAREST)
        sheet.paste(up, (x0, y0), up)
        dw.text((x0, 10), title, fill=(242, 224, 174, 255))
        if subtitle:
            dw.text((x0, y0 + ph + 8), subtitle, fill=(186, 202, 228, 255))

    def squint_gray(im: Image.Image) -> Image.Image:
        bg = Image.new("RGBA", im.size, EMBERFALL_GROUND)
        bg.paste(im, (0, 0), im)
        return bg.convert("L").filter(ImageFilter.GaussianBlur(radius=1.8)).convert("RGBA")

    place(0, f"1. RAW ({w}x{h} @{scale}x)", raw, f"V avg={s_raw['mean_pct']:.1f}% glare={s_raw['glare_pct']:.2f}%")
    place(1, f"2. HARMONIZED ({mode})", harm, f"V avg={s_harm['mean_pct']:.1f}% glare={s_harm['glare_pct']:.2f}%")
    place(2, "3. SQUINT RAW (Gray)", squint_gray(raw), f"p90={s_raw['p90_pct']:.1f}%")
    place(3, "4. SQUINT HARM (Gray)", squint_gray(harm), f"p90={s_harm['p90_pct']:.1f}% s={strength:.2f}")

    dw.text(
        (pad, sheet_h - 24),
        f"Backdrop=#2E4E48 | ShadowLUT=#1B2238 | Outline=#1B2030 | OpaquePx={s_harm['opaque']}",
        fill=(146, 166, 198, 255),
    )
    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path, "PNG")


def main() -> None:
    ap = argparse.ArgumentParser(description="Harmonize 2.5D pixel-art assets to Voxel Dawn Emberfall rules.")
    ap.add_argument("--input", required=True, type=Path)
    ap.add_argument("--output", required=True, type=Path)
    ap.add_argument("--mode", choices=("structure", "prop", "character", "ground"), default="structure")
    ap.add_argument("--strength", type=float, default=0.30, help="LUT harmonization strength (0.0 - 1.0)")
    ap.add_argument("--key-magenta", action="store_true", help="Remove flat #FF00FF magenta background")
    ap.add_argument("--target-size", type=str, default="", help="Optional WxH (e.g. 96x80) locked bottom-center")
    ap.add_argument("--qa-sheet", type=Path, default=None, help="Optional side-by-side QA comparison PNG")
    args = ap.parse_args()

    with Image.open(args.input) as im:
        src = im.convert("RGBA")
    if args.key_magenta:
        src = key_magenta(src)
    if args.target_size:
        tw, th = (int(v) for v in args.target_size.lower().split("x"))
        src = resize_locked(src, tw, th)

    harm = harmonize(src, args.mode, args.strength)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    harm.save(args.output, "PNG")

    if args.qa_sheet:
        make_qa_sheet(src, harm, args.qa_sheet, args.mode, args.strength)

    rs, hs = measure_stats(src), measure_stats(harm)
    print(
        f"Harmonized {args.input.name} -> {args.output.name} ({harm.width}x{harm.height}, mode={args.mode}, s={args.strength:.2f}) | "
        f"V_avg {rs['mean_pct']:.1f}%->{hs['mean_pct']:.1f}% | p90 {rs['p90_pct']:.1f}%->{hs['p90_pct']:.1f}% | "
        f"glare {rs['glare_pct']:.2f}%->{hs['glare_pct']:.2f}%"
    )


if __name__ == "__main__":
    main()
