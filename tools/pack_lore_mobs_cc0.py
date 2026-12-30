#!/usr/bin/env python3
"""Pack pro-drawn CC0-1.0 Duelyst lore-fitting monsters with crisp 1px #0A0812 rim outlines.

Selected from open-duelyst/duelyst (CC0-1.0 Public Domain):
  * mob_walker — f3_curseddervish (Hành Hương Nhật Thực):
      Upright cursed solar-temple acolyte w/ gold eclipse halo, sandstone robes & cyan face.
      Enhanced with crisp 1px #0A0812 outer silhouette rim for instant swarm separation.
  * mob_runner — f6_spiritwolf (Sói Nhật Thực):
      Low horizontal predatory spirit wolf w/ floating eclipse orbs & luminous silver-white fur.
      Recolored orb glints to fiery amber-crimson + crisp 1px #0A0812 outer rim for 0.05s read!

Preserves exact atlas filenames (atlas_walker_nightfiend.png, atlas_runner_crawler.png)
and clip names (idle, run, attack, hit, death) so PixelSpriteRenderer.luau & PixelAssetIds.luau
require zero breaking changes.
"""

from __future__ import annotations

import json
import plistlib
import re
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ATLAS_DIR = ROOT / "assets/sprites/package_a"
MANIFEST_PATH = ATLAS_DIR / "atlas_manifest.json"
PREVIEW_PATH = ROOT / "docs/assets/preview_clean_mobs.png"

DEFAULT_CANDIDATES = Path(
    r"C:\Users\lyle3\.gemini\antigravity\brain\c3dc1d38-f7d8-4fc4-8bc9-3f4d4bfeb1b2\scratch\duelyst_mob_candidates"
)

OUTLINE = (10, 8, 18, 255)   # #0A0812 crisp dark rim
ARENA_BG = (28, 33, 48, 255) # #1C2130
GUTTER = 1


def parse_ints(s: str) -> list[int]:
    return [int(x) for x in re.findall(r"-?\d+", s)]


def rel_lum(r: int, g: int, b: int) -> float:
    def ch(c: int) -> float:
        cf = c / 255.0
        return cf / 12.92 if cf <= 0.03928 else ((cf + 0.055) / 1.055) ** 2.4

    return 0.2126 * ch(r) + 0.7152 * ch(g) + 0.0722 * ch(b)


def measure_contrast(
    frames: list[Image.Image],
    bg_rgb=(28, 33, 48),
    min_ratio=2.0,
) -> tuple[float, float]:
    bg_l = rel_lum(*bg_rgb)
    body_tot = body_pass = 0
    all_tot = all_pass = 0
    for fr in frames:
        raw = fr.tobytes()
        for i in range(0, len(raw), 4):
            a = raw[i + 3]
            if a >= 200:
                r, g, b = raw[i], raw[i + 1], raw[i + 2]
                l = rel_lum(r, g, b)
                ok = (max(l, bg_l) + 0.05) / (min(l, bg_l) + 0.05) >= min_ratio
                all_tot += 1
                if ok:
                    all_pass += 1
                if (r, g, b) != OUTLINE[:3]:
                    body_tot += 1
                    if ok:
                        body_pass += 1
    return (
        (100.0 * body_pass / body_tot) if body_tot else 0.0,
        (100.0 * all_pass / all_tot) if all_tot else 0.0,
    )


def load_plist_clips(base_path: Path) -> tuple[dict[str, list[Image.Image]], tuple[int, int]]:
    png_path = base_path.with_suffix(".png")
    plist_path = base_path.with_suffix(".plist")
    sheet = Image.open(png_path).convert("RGBA")
    with plist_path.open("rb") as f:
        data = plistlib.load(f)

    grouped: dict[str, list[tuple[int, dict[str, Any]]]] = {}
    for key, meta in data.get("frames", {}).items():
        m = re.match(r"(.+?)_(\d+)\.png$", key)
        if m:
            group, idx = m.group(1), int(m.group(2))
        else:
            group, idx = key.removesuffix(".png"), 0
        grouped.setdefault(group, []).append((idx, meta))

    clips: dict[str, list[Image.Image]] = {}
    src_size = (0, 0)
    for group, items in sorted(grouped.items()):
        items.sort(key=lambda x: x[0])
        # Simplify suffix: e.g. f3_curseddervish_breathing -> breathing
        short = group.split("_")[-1]
        imgs: list[Image.Image] = []
        for _, meta in items:
            fx, fy, fw, fh = parse_ints(meta["frame"])
            sw, sh = parse_ints(meta["sourceSize"])
            src_size = (sw, sh)
            rotated = bool(meta.get("rotated", False))
            if rotated:
                crop = sheet.crop((fx, fy, fx + fh, fy + fw)).rotate(90, expand=True)
            else:
                crop = sheet.crop((fx, fy, fx + fw, fy + fh))
            sx, sy, _, _ = parse_ints(meta.get("sourceColorRect", f"{{0,0}},{{{fw},{fh}}}"))
            full = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
            full.alpha_composite(crop, (sx, sy))
            imgs.append(full)
        clips[short] = imgs
    return clips, src_size


def add_dark_outline(im: Image.Image) -> Image.Image:
    """Add crisp 1px #0A0812 outline around opaque pixels for instant swarm separation."""
    out = im.copy()
    spx = im.load()
    dpx = out.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if spx[x, y][3] < 40:
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and spx[nx, ny][3] > 175:
                        dpx[x, y] = OUTLINE
                        break
    return out


def harmonize_dervish(im: Image.Image) -> Image.Image:
    """Lift muted sandstone/gold highlights subtly so Dervish pops cleanly on #1C2130."""
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a < 40:
                continue
            # Gently lift dark midtones while preserving deep robe shadows
            if r + g + b > 100:
                r = min(255, int(r * 1.12))
                g = min(255, int(g * 1.10))
                b = min(255, int(b * 1.08))
            px[x, y] = (r, g, b, a)
    return add_dark_outline(out)


def harmonize_wolf(im: Image.Image) -> Image.Image:
    """Keep Spirit Wolf's iconic luminous silver-white fur, shift dark teal orbs to warm crimson-amber."""
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a < 40:
                continue
            # Brighten luminous silver-white fur slightly for crisp pop
            if r > 140 and g > 140 and b > 155:
                r = min(255, int(r * 1.06))
                g = min(255, int(g * 1.04))
                b = min(255, int(b * 1.04))
            # Shift floating cyan/blue eclipse orbs to fiery amber-coral (distinct from Walker cyan!)
            elif b > r + 28 and b > 90 and r < 140:
                nr = min(255, int(b * 1.08))
                ng = min(255, int(g * 0.52 + 28))
                nb = max(24, int(r * 0.65))
                r, g, b = nr, ng, nb
            px[x, y] = (r, g, b, a)
    return add_dark_outline(out)


def pack_unit(
    src_base: Path,
    atlas_path: Path,
    harmonize_fn,
    target_atlas_size: tuple[int, int],
    clip_map: list[tuple[str, str, int, int, bool]],  # (out_name, src_key, max_frames, fps, loop)
    target_display_height_px: int,
    native_body_height_px: int,
) -> tuple[dict[str, Any], dict[str, list[Image.Image]]]:
    raw_clips, _ = load_plist_clips(src_base)
    selected: dict[str, list[Image.Image]] = {}
    for out_name, src_key, max_f, _, _ in clip_map:
        seq = raw_clips.get(src_key) or []
        if not seq:
            raise RuntimeError(f"Missing clip '{src_key}' in {src_base.name}: {list(raw_clips.keys())}")
        # Uniformly sample up to max_f frames while preserving first & last impact beats
        if len(seq) > max_f:
            if max_f == 1:
                picked = [seq[0]]
            else:
                picked = [seq[round(i * (len(seq) - 1) / (max_f - 1))] for i in range(max_f)]
        else:
            picked = list(seq)
        selected[out_name] = [harmonize_fn(fr) for fr in picked]

    # Shared opaque union bbox across selected clips so feet never drift!
    all_imgs = [im for seq in selected.values() for im in seq]
    bbs = [im.getbbox() for im in all_imgs if im.getbbox() is not None]
    min_x = max(0, min(b[0] for b in bbs) - 1)
    min_y = max(0, min(b[1] for b in bbs) - 1)
    max_x = min(all_imgs[0].width, max(b[2] for b in bbs) + 1)
    max_y = min(all_imgs[0].height, max(b[3] for b in bbs) + 1)
    cw, ch = max_x - min_x, max_y - min_y

    # Measure feet X/Y from idle[0] cropped
    idle0 = selected["idle"][0].crop((min_x, min_y, max_x, max_y))
    ib = idle0.getbbox() or (0, 0, cw, ch)
    feet_x = (ib[0] + ib[2]) // 2
    feet_y = ib[3]

    aw, ah = target_atlas_size
    canvas = Image.new("RGBA", (aw, ah), (0, 0, 0, 0))
    cropped_clips: dict[str, list[Image.Image]] = {}
    clips_meta: dict[str, Any] = {}
    x, y = GUTTER, GUTTER
    total_frames = 0

    for out_name, _, _, fps, loop in clip_map:
        rects = []
        c_imgs = []
        for im in selected[out_name]:
            crop = im.crop((min_x, min_y, max_x, max_y))
            if x + cw + GUTTER > aw:
                x = GUTTER
                y += ch + GUTTER
            if y + ch + GUTTER > ah:
                raise RuntimeError(
                    f"Atlas {atlas_path.name} ({aw}x{ah}) overflowed packing {out_name} (cell {cw}x{ch})"
                )
            canvas.alpha_composite(crop, (x, y))
            rects.append({"offset": [x, y], "size": [cw, ch]})
            c_imgs.append(crop)
            x += cw + GUTTER
            total_frames += 1
        cropped_clips[out_name] = c_imgs
        clips_meta[out_name] = {
            "atlas": atlas_path.name,
            "fps": fps,
            "loop": loop,
            "flipXAllowed": True,
            "frames": rects,
        }

    canvas.save(atlas_path, optimize=True)
    body_pct, all_pct = measure_contrast(cropped_clips["run"])
    scale = round(target_display_height_px / native_body_height_px, 2)
    meta = {
        "cellSize": [cw, ch],
        "feetAnchorPx": [feet_x, feet_y],
        "nativeBodyHeightPx": native_body_height_px,
        "targetDisplayHeightPx": target_display_height_px,
        "recommendedDisplayScale": scale,
        "recommendedWorldHeightStuds": round(target_display_height_px / 12.0, 2),
        "runBodyContrastPctAt2to1OnArenaBg": round(body_pct, 1),
        "runContrastPctAt2to1OnArenaBg": round(all_pct, 1),
        "frameCount": total_frames,
        "clips": clips_meta,
    }
    return meta, cropped_clips


def build_preview(
    w_clips: dict[str, list[Image.Image]],
    r_clips: dict[str, list[Image.Image]],
    w_meta: dict[str, Any],
    r_meta: dict[str, Any],
) -> None:
    W, H = 980, 560
    sheet = Image.new("RGBA", (W, H), (18, 22, 34, 255))
    d = ImageDraw.Draw(sheet)
    d.text((20, 12), "Pro-Drawn CC0-1.0 Duelyst Lore Monsters + Crisp 1px #0A0812 Silhouette Rim", fill=(238, 242, 252, 255))

    def draw_row(label: str, color, clips: dict[str, list[Image.Image]], y_top: int):
        d.text((20, y_top), label, fill=color)
        x = 20
        for cname, idxs in [("idle", [0]), ("run", [0, 2, 4]), ("attack", [2, 4]), ("hit", [0]), ("death", [2, 5])]:
            for idx in idxs:
                fr = clips[cname][min(idx, len(clips[cname]) - 1)]
                bb = fr.getbbox()
                if bb:
                    fr = fr.crop(bb)
                z = fr.resize((fr.width, fr.height), Image.Resampling.NEAREST)
                bx_w = max(54, z.width + 12)
                d.rectangle((x, y_top + 20, x + bx_w, y_top + 100), fill=ARENA_BG, outline=(58, 70, 98, 255))
                sheet.alpha_composite(z, (x + (bx_w - z.width) // 2, y_top + 96 - z.height))
                x += bx_w + 8
            d.text((x - 52, y_top + 104), cname, fill=(176, 194, 222, 255))

    draw_row(
        f"WALKER — f3_curseddervish (Hanh Huong Nhat Thuc) · {w_meta['recommendedDisplayScale']}x ({w_meta['targetDisplayHeightPx']}px)",
        (246, 206, 118, 255),
        w_clips,
        36,
    )
    draw_row(
        f"RUNNER — f6_spiritwolf (Soi Nhat Thuc) · {r_meta['recommendedDisplayScale']}x ({r_meta['targetDisplayHeightPx']}px)",
        (255, 162, 134, 255),
        r_clips,
        162,
    )

    # Bottom: Simulated 12-mob swarm on real indigo temple stone tiles
    d.text((20, 294), "Simulated 12-Mob Swarm on Temple Stone Tiles (True Display Scale, 12 px/stud):", fill=(238, 242, 252, 255))
    bx, by, sw, sh = 20, 316, 580, 224
    d.rectangle((bx, by, bx + sw, by + sh), fill=ARENA_BG, outline=(72, 84, 118, 255))
    env_atlas = ATLAS_DIR / "atlas_env_package_a.png"
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    if env_atlas.exists():
        env = Image.open(env_atlas).convert("RGBA")
        r = manifest["entities"]["env_arena_pack"]["clips"]["stone_0"]["frames"][0]
        tile = env.crop((r["offset"][0], r["offset"][1], r["offset"][0] + r["size"][0], r["offset"][1] + r["size"][1]))
        for ty in range(by, by + sh, 64):
            for tx in range(bx, bx + sw, 64):
                sheet.alpha_composite(tile.crop((0, 0, min(64, bx + sw - tx), min(64, by + sh - ty))), (tx, ty))

    def scaled_frame(im: Image.Image, scale: float) -> Image.Image:
        bb = im.getbbox()
        c = im.crop(bb) if bb else im
        return c.resize((max(1, round(c.width * scale)), max(1, round(c.height * scale))), Image.Resampling.NEAREST)

    spots = [
        ("W", 56, 36, False), ("W", 142, 46, False), ("R", 204, 124, False),
        ("W", 248, 30, False), ("R", 312, 66, True), ("W", 386, 42, True),
        ("R", 98, 134, False), ("W", 282, 138, True), ("W", 464, 52, True),
        ("R", 408, 132, True), ("R", 478, 146, True), ("W", 182, 110, False),
    ]
    spots.sort(key=lambda s: s[2])
    for kind, sx, sy, flip in spots:
        raw = w_clips["run"][0] if kind == "W" else r_clips["run"][0]
        sc = w_meta["recommendedDisplayScale"] if kind == "W" else r_meta["recommendedDisplayScale"]
        fr = scaled_frame(raw, sc)
        if flip:
            fr = fr.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        d.ellipse((bx + sx + 4, by + sy + fr.height - 8, bx + sx + fr.width - 4, by + sy + fr.height + 2), fill=(8, 10, 16, 155))
        sheet.alpha_composite(fr, (bx + sx, by + sy))

    tx = 622
    d.rectangle((tx, 316, tx + 338, 540), fill=(22, 26, 40, 255), outline=(72, 84, 118, 255))
    lines = [
        "Quality & Readability Metrics:",
        f"• Walker body >=2:1: {w_meta['runBodyContrastPctAt2to1OnArenaBg']}% (all {w_meta['runContrastPctAt2to1OnArenaBg']}%)",
        f"• Runner body >=2:1: {r_meta['runBodyContrastPctAt2to1OnArenaBg']}% (all {r_meta['runContrastPctAt2to1OnArenaBg']}%)",
        f"• Walker atlas: {w_meta['frameCount']}f ({w_meta['cellSize'][0]}x{w_meta['cellSize'][1]} cell)",
        f"• Runner atlas: {r_meta['frameCount']}f ({r_meta['cellSize'][0]}x{r_meta['cellSize'][1]} cell)",
        "",
        "Pro Art + Juice Combo:",
        "• Real CC0-1.0 Duelyst hand-drawn shading",
        "• 1px #0A0812 rim separates overlapping mobs",
        "• Tall Gold-Halo Acolyte vs Low White Wolf",
        "• Amber-crimson wolf orbs pop on #1C2130",
        "• 60 FPS squash-and-stretch 'nhun nhun' hop",
    ]
    ly = 332
    for ln in lines:
        d.text((tx + 14, ly), ln, fill=(226, 232, 248, 255))
        ly += 16

    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(PREVIEW_PATH)


def main() -> None:
    w_path = ATLAS_DIR / "atlas_walker_nightfiend.png"
    r_path = ATLAS_DIR / "atlas_runner_crawler.png"

    w_meta, w_clips = pack_unit(
        DEFAULT_CANDIDATES / "f3_curseddervish",
        w_path,
        harmonize_dervish,
        (1024, 512),
        [
            ("idle", "breathing", 10, 8, True),
            ("run", "run", 8, 12, True),
            ("attack", "attack", 10, 14, False),
            ("hit", "hit", 3, 12, False),
            ("death", "death", 8, 10, False),
        ],
        target_display_height_px=48,
        native_body_height_px=59,
    )
    r_meta, r_clips = pack_unit(
        DEFAULT_CANDIDATES / "f6_spiritwolf",
        r_path,
        harmonize_wolf,
        (1024, 512),
        [
            ("idle", "breathing", 10, 8, True),
            ("run", "run", 8, 14, True),
            ("attack", "attack", 10, 15, False),
            ("hit", "hit", 3, 12, False),
            ("death", "death", 8, 10, False),
        ],
        target_display_height_px=34,
        native_body_height_px=32,
    )

    print(f"Walker (f3_curseddervish): {w_meta['frameCount']}f body={w_meta['runBodyContrastPctAt2to1OnArenaBg']}% scale={w_meta['recommendedDisplayScale']}x -> {w_path.stat().st_size} B")
    print(f"Runner (f6_spiritwolf):    {r_meta['frameCount']}f body={r_meta['runBodyContrastPctAt2to1OnArenaBg']}% scale={r_meta['recommendedDisplayScale']}x -> {r_path.stat().st_size} B")
    assert w_meta["runBodyContrastPctAt2to1OnArenaBg"] >= 60.0
    assert r_meta["runBodyContrastPctAt2to1OnArenaBg"] >= 60.0

    build_preview(w_clips, r_clips, w_meta, r_meta)

    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    manifest["version"] = "1.4.0"
    manifest["atlases"]["atlas_walker_nightfiend.png"] = {
        "size": [1024, 512],
        "frameCount": w_meta.pop("frameCount"),
        "emptyFrames": [],
    }
    manifest["atlases"]["atlas_runner_crawler.png"] = {
        "size": [1024, 512],
        "frameCount": r_meta.pop("frameCount"),
        "emptyFrames": [],
    }
    w_meta["sourceSheet"] = "units_f3_curseddervish"
    w_meta["note"] = "Hanh Huong Nhat Thuc (CC0-1.0 Duelyst f3_curseddervish) w/ lifted gold/ivory contrast & 1px #0A0812 rim outline."
    r_meta["sourceSheet"] = "units_f6_spiritwolf"
    r_meta["note"] = "Soi Nhat Thuc (CC0-1.0 Duelyst f6_spiritwolf) w/ luminous silver-white fur, amber-crimson orbs & 1px #0A0812 rim outline."
    manifest["entities"]["mob_walker"] = w_meta
    manifest["entities"]["mob_runner"] = r_meta
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"OK {PREVIEW_PATH} ({PREVIEW_PATH.stat().st_size} B)")


if __name__ == "__main__":
    main()
