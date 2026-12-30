#!/usr/bin/env python3
"""Enhance CRIMSON WARDEN visual presence, armor contrast & molten flame vibrancy in-place.

Strictly preserves every frame rect (ImageRectOffset/ImageRectSize), 1px transparent
atlas gutter, and attack impact markers (cleaveImpactFrame=19, pillarImpactFrame=27).
"""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ATLAS_DIR = ROOT / "assets/sprites/package_a"
MANIFEST_PATH = ATLAS_DIR / "atlas_manifest.json"
PREVIEW_PATH = ROOT / "docs/assets/preview_boss_presence.png"

OUTLINE = (10, 8, 18, 255)    # #0A0812 crisp dark silhouette rim
RIM_CRIM = (255, 118, 108)    # subtle warm crimson-coral rim glow on upper exposed edges
ARENA_BG = (28, 33, 48, 255)  # #1C2130


def rel_lum(r: int, g: int, b: int) -> float:
    def ch(c: int) -> float:
        cf = c / 255.0
        return cf / 12.92 if cf <= 0.03928 else ((cf + 0.055) / 1.055) ** 2.4

    return 0.2126 * ch(r) + 0.7152 * ch(g) + 0.0722 * ch(b)


def measure_body_contrast(img: Image.Image, rects: list[tuple[int, int, int, int]]) -> float:
    bg_l = rel_lum(*ARENA_BG[:3])
    tot = passing = 0
    px = img.load()
    for ox, oy, fw, fh in rects:
        for y in range(oy, oy + fh):
            for x in range(ox, ox + fw):
                r, g, b, a = px[x, y]
                if a >= 200 and (r, g, b) != OUTLINE[:3]:
                    tot += 1
                    l = rel_lum(r, g, b)
                    if (max(l, bg_l) + 0.05) / (min(l, bg_l) + 0.05) >= 2.0:
                        passing += 1
    return (100.0 * passing / tot) if tot else 0.0


def enhance_cell(cell: Image.Image) -> Image.Image:
    """Lift armor midtones, boost crimson/flame punch, add top rim-light & crisp 1px dark rim."""
    w, h = cell.size
    src = cell.copy()
    spx = src.load()
    out = cell.copy()
    dpx = out.load()

    for y in range(h):
        for x in range(w):
            r, g, b, a = spx[x, y]
            if a < 40:
                continue

            # Identify top-facing silhouette edge for dramatic crimson eclipse rim light
            top_exposed = y > 0 and spx[x, y - 1][3] < 60
            is_flame_or_red = (r > g + 22 and r > b + 16 and r > 80) or (r > 150 and g > 70 and r > b + 40)

            if is_flame_or_red:
                # Blaze crimson scythe, cloak & shoulder flames like molten embers
                nr = min(255, int(r * 1.24 + 28))
                ng = min(255, int(g * 1.12 + (14 if r > 180 else 0)))
                nb = min(255, int(b * 0.94))
            else:
                # Lift gothic iron-slate armor midtones cleanly while keeping rich obsidian depth
                lum = (r + g + b) / 3.0
                if lum > 28:
                    boost = 1.38 if lum > 60 else 1.30
                    nr = min(255, int(r * boost + 18))
                    ng = min(255, int(g * boost + 14))
                    nb = min(255, int(b * boost + 22))
                else:
                    # Keep darkest joints crisp & slightly purple-tinted
                    nr = min(255, r + 14)
                    ng = min(255, g + 10)
                    nb = min(255, b + 18)

            if top_exposed and a > 160 and not is_flame_or_red:
                # Subtle molten crimson rim highlight along Boss's crown, shoulders & pauldrons
                nr = min(255, int(nr * 0.48 + RIM_CRIM[0] * 0.52))
                ng = min(255, int(ng * 0.48 + RIM_CRIM[1] * 0.52))
                nb = min(255, int(nb * 0.48 + RIM_CRIM[2] * 0.52))

            dpx[x, y] = (nr, ng, nb, a)

    # Crisp 1px #0A0812 outer rim strictly INSIDE cell bounds (never touches 1px atlas gutter!)
    rim_src = out.copy()
    rpx = rim_src.load()
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if rpx[x, y][3] < 40:
                if any(rpx[x + dx, y + dy][3] > 180 for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))):
                    dpx[x, y] = OUTLINE
    return out


def verify_zero_gutter_bleed(img: Image.Image, rects: list[tuple[int, int, int, int]]) -> None:
    px = img.load()
    w, h = img.size
    for ox, oy, fw, fh in rects:
        # Check immediate 1px border outside each cell (where within atlas bounds)
        for x in range(max(0, ox - 1), min(w, ox + fw + 1)):
            for y in (oy - 1, oy + fh):
                if 0 <= y < h and px[x, y][3] != 0:
                    raise RuntimeError(f"Gutter bleed at ({x},{y}) around cell {(ox, oy, fw, fh)}")
        for y in range(max(0, oy - 1), min(h, oy + fh + 1)):
            for x in (ox - 1, ox + fw):
                if 0 <= x < w and px[x, y][3] != 0:
                    raise RuntimeError(f"Gutter bleed at ({x},{y}) around cell {(ox, oy, fw, fh)}")


def main() -> None:
    manifest: dict[str, Any] = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    boss = manifest["entities"]["mob_boss_crimson_warden"]

    rects_by_atlas: dict[str, list[tuple[int, int, int, int]]] = {}
    for clip in boss["clips"].values():
        aname = clip["atlas"]
        for fr in clip["frames"]:
            ox, oy = fr["offset"]
            fw, fh = fr["size"]
            rects_by_atlas.setdefault(aname, []).append((ox, oy, fw, fh))

    before_sample: Image.Image | None = None
    after_sample: Image.Image | None = None
    sample_rect = boss["clips"]["idle"]["frames"][0]
    sox, soy = sample_rect["offset"]
    sfw, sfh = sample_rect["size"]
    sample_atlas = boss["clips"]["idle"]["atlas"]

    stats: dict[str, tuple[float, float]] = {}
    for aname, rects in rects_by_atlas.items():
        apath = ATLAS_DIR / aname
        img = Image.open(apath).convert("RGBA")
        # Deduplicate rects just in case
        uniq_rects = list(dict.fromkeys(rects))
        before_c = measure_body_contrast(img, uniq_rects)

        if aname == sample_atlas and before_sample is None:
            before_sample = img.crop((sox, soy, sox + sfw, soy + sfh))

        for ox, oy, fw, fh in uniq_rects:
            cell = img.crop((ox, oy, ox + fw, oy + fh))
            enhanced = enhance_cell(cell)
            img.paste(enhanced, (ox, oy))

        verify_zero_gutter_bleed(img, uniq_rects)
        after_c = measure_body_contrast(img, uniq_rects)
        stats[aname] = (before_c, after_c)
        if aname == sample_atlas:
            after_sample = img.crop((sox, soy, sox + sfw, soy + sfh))

        img.save(apath, optimize=True)
        print(f"OK {aname}: body WCAG >=2:1 {before_c:.1f}% -> {after_c:.1f}% (0 gutter bleed, {apath.stat().st_size} B)")

    # Update recommendedDisplayScale 1.53 -> 1.65 (~114px / 9.5 studs)
    manifest["version"] = "1.4.1"
    boss["recommendedDisplayScale"] = 1.65
    boss["targetDisplayHeightPx"] = 114
    boss["recommendedWorldHeightStuds"] = 9.5
    boss["runContrastPctAt2to1OnArenaBg"] = round(
        sum(a for _, a in stats.values()) / max(1, len(stats)), 1
    )
    if "studioComparisonScales" in boss and "default" in boss["studioComparisonScales"]:
        boss["studioComparisonScales"]["default"]["scale"] = 1.65
        boss["studioComparisonScales"]["default"]["displayHeightPx"] = 113.85
        boss["studioComparisonScales"]["default"]["worldHeightStuds"] = 9.49
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

    # Side-by-side preview on #1C2130 temple stone
    if before_sample and after_sample:
        W, H = 760, 320
        sheet = Image.new("RGBA", (W, H), (18, 22, 34, 255))
        d = ImageDraw.Draw(sheet)
        d.text((20, 12), "CRIMSON WARDEN — Presence & Contrast Enhancement (Before vs After on #1C2130)", fill=(238, 242, 252, 255))

        env_path = ATLAS_DIR / "atlas_env_package_a.png"
        env_tile = None
        if env_path.exists():
            env = Image.open(env_path).convert("RGBA")
            r = manifest["entities"]["env_arena_pack"]["clips"]["stone_0"]["frames"][0]
            env_tile = env.crop((r["offset"][0], r["offset"][1], r["offset"][0] + r["size"][0], r["offset"][1] + r["size"][1]))

        def paste_panel(px_x: int, title: str, spr: Image.Image, sub: str, col):
            d.rectangle((px_x, 38, px_x + 340, 294), fill=ARENA_BG, outline=(72, 84, 118, 255))
            if env_tile:
                for ty in range(38, 294, 64):
                    for tx in range(px_x, px_x + 340, 64):
                        sheet.alpha_composite(env_tile.crop((0, 0, min(64, px_x + 340 - tx), min(64, 294 - ty))), (tx, ty))
            bb = spr.getbbox()
            c = spr.crop(bb) if bb else spr
            z = c.resize((round(c.width * 1.65), round(c.height * 1.65)), Image.Resampling.NEAREST)
            # Subtle glowing aura preview beneath After boss
            if "AFTER" in title:
                d.ellipse((px_x + 95, 212, px_x + 245, 266), fill=(210, 42, 62, 58), outline=(255, 86, 102, 180))
            sheet.alpha_composite(z, (px_x + (340 - z.width) // 2, 252 - z.height))
            d.text((px_x + 12, 46), title, fill=col)
            d.text((px_x + 12, 272), sub, fill=(224, 232, 248, 255))

        sb, sa = stats[sample_atlas]
        paste_panel(20, "BEFORE (1.53x)", before_sample, f"Body WCAG >=2:1: {sb:.1f}%", (196, 206, 224, 255))
        paste_panel(400, "AFTER (1.65x + rim + molten flames + aura)", after_sample, f"Body WCAG >=2:1: {sa:.1f}%", (255, 196, 108, 255))

        PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
        sheet.save(PREVIEW_PATH)
        print(f"OK {PREVIEW_PATH} ({PREVIEW_PATH.stat().st_size} B)")


if __name__ == "__main__":
    main()
