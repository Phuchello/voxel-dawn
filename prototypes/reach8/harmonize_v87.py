"""Self-contained Twilight LUT Harmonizer & QA Sheet module for Emberfall V8.7.

Implements Law 4 of docs/DESIGN_CONSTITUTION_25D.md:
  - Flat #FF00FF chroma-key + 1px despill
  - Bottom-center locked resize to exact 16 px/stud
  - Twilight ambient indigo LUT (#1B2238) + selective outline (#1B2030)
  - Protects warm fire/gold emissives while clamping harsh daylight glare (> 232 lum)
  - Generates 4-panel QA sheets (RAW, HARMONIZED, SQUINT RAW, SQUINT HARM) on #2E4E48
"""
from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

AMBIENT_SHADOW = (27, 34, 56)         # #1B2238 twilight indigo ambient
SELECTIVE_OUTLINE = (27, 32, 48)      # #1B2030 cohesive dark outline
MID_AIR_TINT = (168, 180, 214)        # cool periwinkle air veil
EMBERFALL_GROUND = (46, 78, 72, 255)  # #2E4E48 preview backdrop


def _lum(r: int, g: int, b: int) -> float:
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def _is_warm_emissive(r: int, g: int, b: int) -> bool:
    return r > 175 and g > 110 and (r - b) > 55


def key_magenta(img: Image.Image) -> Image.Image:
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
    # Remove isolated stray magenta specks in transparent areas
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if px[x, y][3] == 0:
                continue
            n_trans = sum(
                1 for dy in (-1, 0, 1) for dx in (-1, 0, 1)
                if (dx or dy) and px[x + dx, y + dy][3] == 0
            )
            if n_trans >= 6:
                r, g, b, _ = px[x, y]
                if min(r, b) - g > 20:
                    px[x, y] = (0, 0, 0, 0)
    return rgba


def resize_locked(rgba: Image.Image, target_w: int, target_h: int, pad_bottom: int = 1) -> Image.Image:
    bbox = rgba.getbbox()
    if not bbox:
        return Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    crop = rgba.crop(bbox)
    scale = min(max(1, target_w - 2) / crop.width, max(1, target_h - pad_bottom - 1) / crop.height)
    nw = max(1, int(round(crop.width * scale)))
    nh = max(1, int(round(crop.height * scale)))
    resized = crop.resize((nw, nh), Image.Resampling.BOX)
    rpx = resized.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = rpx[x, y]
            rpx[x, y] = (r, g, b, 255) if a >= 120 else (0, 0, 0, 0)
    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    canvas.paste(resized, ((target_w - nw) // 2, target_h - pad_bottom - nh), resized)
    return canvas


def crisp_quantize(img: Image.Image, max_colors: int = 40) -> Image.Image:
    rgba = img.convert("RGBA")
    alpha = rgba.split()[3]
    rgb = rgba.convert("RGB")
    q = rgb.quantize(colors=max_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
    q.putalpha(alpha.point(lambda v: 255 if v >= 128 else 0))
    return q


def harmonize_rgba(rgba: Image.Image, mode: str = "structure", strength: float = 0.25) -> Image.Image:
    out = rgba.convert("RGBA").copy()
    px = out.load()
    w, h = out.size
    mode_mult = {
        "ground": 1.15,
        "structure": 0.90,
        "prop": 1.00,
        "character": 0.55,
    }[mode]
    s = max(0.0, min(1.0, strength * mode_mult))

    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 16:
                continue
            l = _lum(r, g, b)

            # Selective outline normalization (#000000 -> #1B2030)
            if l < 28 and mode != "ground":
                blend = min(1.0, s * 1.4)
                nr = int(r * (1.0 - blend) + SELECTIVE_OUTLINE[0] * blend)
                ng = int(g * (1.0 - blend) + SELECTIVE_OUTLINE[1] * blend)
                nb = int(b * (1.0 - blend) + SELECTIVE_OUTLINE[2] * blend)
                px[x, y] = (nr, ng, nb, a)
                continue

            # Protect warm fire / dawn-gold emissives
            if _is_warm_emissive(r, g, b) and l > 140:
                px[x, y] = (r, g, max(0, int(b * 0.96)), a)
                continue

            if mode == "ground":
                target_l = 66.0 + (l / 255.0) * 48.0
                sc = target_l / max(1.0, l)
                r = int(max(0, min(255, r * (1.0 - s) + (r * sc) * s)))
                g = int(max(0, min(255, g * (1.0 - s) + (g * sc) * s)))
                b = int(max(0, min(255, b * (1.0 - s) + (b * sc) * s)))

            shadow_w = max(0.0, min(1.0, (128.0 - l) / 128.0)) * s * 0.75
            air_w = max(0.0, min(1.0, (l - 40.0) / 190.0)) * s * 0.28
            rr = r * (1.0 - shadow_w - air_w) + AMBIENT_SHADOW[0] * shadow_w + MID_AIR_TINT[0] * air_w
            gg = g * (1.0 - shadow_w - air_w) + AMBIENT_SHADOW[1] * shadow_w + MID_AIR_TINT[1] * air_w
            bb = b * (1.0 - shadow_w - air_w) + AMBIENT_SHADOW[2] * shadow_w + MID_AIR_TINT[2] * air_w

            nl = _lum(int(rr), int(gg), int(bb))
            if nl > 232.0:
                cap = 232.0 / nl
                rr, gg, bb = rr * cap, gg * cap, bb * cap

            px[x, y] = (int(max(0, min(255, rr))), int(max(0, min(255, gg))), int(max(0, min(255, bb))), a)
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


def make_batch_qa_sheet(entries: list[tuple[str, Image.Image, Image.Image, str]], out_path: Path) -> None:
    """Stack 4-panel QA rows (RAW, HARMONIZED, SQUINT RAW, SQUINT HARM) on #2E4E48."""
    pad = 16
    row_imgs: list[Image.Image] = []
    max_w = 0
    for name, raw, harm, note in entries:
        sr, sh = measure_stats(raw), measure_stats(harm)
        w, h = harm.size
        scale = 2 if max(w, h) <= 130 else 1
        pw, ph = w * scale, h * scale
        rw = 4 * (pw + pad) + pad
        rh = ph + 56
        row = Image.new("RGBA", (rw, rh), (22, 28, 44, 255))
        dw = ImageDraw.Draw(row)

        def squint(im: Image.Image) -> Image.Image:
            bg = Image.new("RGBA", im.size, EMBERFALL_GROUND)
            bg.paste(im, (0, 0), im)
            return bg.convert("L").filter(ImageFilter.GaussianBlur(radius=1.8)).convert("RGBA")

        panels = [
            (f"{name} RAW @{scale}x", raw, f"V={sr['mean_pct']:.1f}% g={sr['glare_pct']:.2f}%"),
            (f"HARMONIZED ({note})", harm, f"V={sh['mean_pct']:.1f}% g={sh['glare_pct']:.2f}%"),
            ("SQUINT RAW", squint(raw), f"p90={sr['p90_pct']:.1f}%"),
            ("SQUINT HARM", squint(harm), f"p90={sh['p90_pct']:.1f}%"),
        ]
        for col, (title, im, sub) in enumerate(panels):
            x0 = pad + col * (pw + pad)
            y0 = 26
            dw.rectangle([x0 - 1, y0 - 1, x0 + pw, y0 + ph], fill=EMBERFALL_GROUND, outline=(86, 102, 134, 255))
            up = im.resize((pw, ph), Image.Resampling.NEAREST)
            row.paste(up, (x0, y0), up)
            dw.text((x0, 7), title, fill=(242, 224, 174, 255))
            dw.text((x0, y0 + ph + 6), sub, fill=(186, 202, 228, 255))
        row_imgs.append(row)
        max_w = max(max_w, rw)

    total_h = sum(r.height for r in row_imgs) + pad * (len(row_imgs) + 1)
    sheet = Image.new("RGBA", (max_w, total_h), (18, 22, 34, 255))
    cy = pad
    for r in row_imgs:
        sheet.paste(r, (0, cy))
        cy += r.height + pad
    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path, "PNG")
