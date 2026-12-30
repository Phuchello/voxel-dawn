#!/usr/bin/env python3
"""Generate ultra-readable, lore-faithful Act I minions for Voxel Dawn (Package A).

Per Story Bible Section 3.3 (Crimson Warden / Outer Sundial):
  * mob_walker — Hành Hương Nhật Thực (Hollow Eclipse Pilgrim):
      Upright pointed moonlit ivory hood, antique gold temple stole, hollow dark face
      with pale-mint soul eyes, glowing spectral lantern. 4-5 flat cel tones + 2px #0A0812 outline.
  * mob_runner — Kẻ Mất Mắt (Eyeless Eclipse Stalker):
      Low crouched horizontal coral-crimson stalker, cracked bone-ivory eclipse crown,
      void face with one blazing golden fissure eye, sweeping bone-gold claws.
      100% distinct silhouette & warm/cool color split vs Walker!

Preserves exact atlas filenames & clip names (idle, run, attack, hit, death) so
PixelSpriteRenderer.luau and PixelAssetIds.luau require zero breaking changes.
"""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ATLAS_DIR = ROOT / "assets/sprites/package_a"
MANIFEST_PATH = ATLAS_DIR / "atlas_manifest.json"
PREVIEW_PATH = ROOT / "docs/assets/preview_clean_mobs.png"

OUTLINE = (10, 8, 18, 255)   # #0A0812 crisp dark outer rim
ARENA_BG = (28, 33, 48, 255) # #1C2130

# Walker: Hành Hương Nhật Thực (Cool moonlit bone-ivory + antique gold + cyan lantern)
WALKER_PAL: dict[str, tuple[int, int, int, int]] = {
    "H": (235, 240, 250, 255), # moonlit parchment highlight
    "M": (180, 194, 220, 255), # ivory-slate mid robe
    "S": (99, 115, 153, 255),  # cool slate fold shadow
    "V": (18, 14, 30, 255),    # hollow hood void face
    "E": (118, 255, 224, 255), # spectral mint-cyan soul eyes & lantern flame
    "W": (244, 255, 252, 255), # bright glint
    "G": (242, 201, 107, 255), # antique gold temple stole / eclipse trim
    "D": (166, 120, 48, 255),  # gold trim shadow
    "L": (92, 74, 62, 255),    # brass lantern cage / staff
}

# Runner: Kẻ Mất Mắt (Warm blazing coral-crimson + bone-ivory crown + golden fissure eye)
RUNNER_PAL: dict[str, tuple[int, int, int, int]] = {
    "H": (255, 166, 134, 255), # vivid coral highlight
    "R": (246, 86, 98, 255),   # crimson-coral shroud mid
    "D": (178, 42, 68, 255),   # rich ruby shadow (keeps crisp contrast on #1C2130)
    "B": (252, 233, 204, 255), # cracked bone-ivory eclipse crown / claws
    "C": (212, 178, 138, 255), # bone shadow
    "V": (18, 8, 20, 255),     # void face where eyes were burned away
    "E": (255, 228, 77, 255),  # blazing golden-amber eclipse fissure eye
    "W": (255, 254, 232, 255), # white-hot eye core / slash glint
    "A": (255, 184, 96, 255),  # warm gold-orange slash smear
}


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
    """Return (body_fill_pct_excl_outline, total_opaque_pct_incl_outline)."""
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


def render_matrix(
    grid: list[str],
    pal: dict[str, tuple[int, int, int, int]],
    cell_size: tuple[int, int],
    scale: int = 2,
    feet_y_from_bottom: int = 2,
    outline_px: int = 2,
    x_shift: int = 0,
    y_shift: int = 0,
    flash: bool = False,
    fade_alpha: float = 1.0,
) -> Image.Image:
    gh = len(grid)
    gw = max(len(r) for r in grid)
    base = Image.new("RGBA", (gw, gh), (0, 0, 0, 0))
    bpx = base.load()
    for y, row in enumerate(grid):
        for x, ch in enumerate(row):
            if ch in pal:
                col = pal[ch]
                if flash:
                    col = (
                        min(255, int(col[0] * 0.22 + 255 * 0.78)),
                        min(255, int(col[1] * 0.22 + 255 * 0.78)),
                        min(255, int(col[2] * 0.22 + 255 * 0.78)),
                        255,
                    )
                bpx[x, y] = col

    up = base.resize((gw * scale, gh * scale), Image.Resampling.NEAREST)
    cw, ch = cell_size
    out = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ox = (cw - up.width) // 2 + x_shift
    oy = ch - feet_y_from_bottom - up.height + y_shift
    out.alpha_composite(up, (ox, oy))

    cur = out
    for _ in range(outline_px):
        src = cur.copy()
        spx = src.load()
        dpx = cur.load()
        for y in range(ch):
            for x in range(cw):
                if spx[x, y][3] == 0:
                    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < cw and 0 <= ny < ch and spx[nx, ny][3] > 200:
                            dpx[x, y] = OUTLINE
                            break

    if fade_alpha < 1.0:
        px = cur.load()
        for y in range(ch):
            for x in range(cw):
                r, g, b, a = px[x, y]
                if a > 0:
                    px[x, y] = (r, g, b, int(a * fade_alpha))
    return cur


# ==============================================================================
# MOB 1: Hành Hương Nhật Thực (Hollow Eclipse Pilgrim — 20x21 native -> 40x42)
# Tall pointed hooded cultist robe, gold eclipse stole, spectral cyan lantern
# Facing RIGHT (+X)
# ==============================================================================
PILGRIM_IDLE_A = [
    "....................",
    ".......H............",
    "......HHM...........",
    ".....HHMMM..........",
    "....HHMMMMM.........",
    "....HMVVVVVM........",
    "...HMVVEWVEVM.......",
    "...HMVVVVVVVM.......",
    "...SMMGGGGMMS.......",
    "...SMMGDDGMMS...L...",
    "...SMMGHHGMMS..LGL..",
    "..SHMMGDDGMMH..EWE..",
    "..SMMMGGGGMMMS..EL..",
    "..SMMMGDDGMMMS..L...",
    "..SMMMGGGGMMMS......",
    "..SSMMGDDGMMSS......",
    "..SHMMGGGGMMHS......",
    "..SMMMMMMMMMMS......",
    "..SGGGGGGGGGGS......",
    "...SS.SSS..SS.......",
    "....................",
]

PILGRIM_IDLE_B = [
    "....................",
    "....................",
    ".......H............",
    "......HHM...........",
    ".....HHMMM..........",
    "....HHMMMMM.........",
    "....HMVVVVVM........",
    "...HMVVEWVEVM.......",
    "...HMVVVVVVVM.......",
    "...SMMGGGGMMS...L...",
    "...SMMGDDGMMS..LGL..",
    "..SHMMGHHGMMH..EWE..",
    "..SMMMGDDGMMMS..EL..",
    "..SMMMGGGGMMMS..L...",
    "..SMMMGDDGMMMS......",
    "..SSMMGGGGMMSS......",
    "..SHMMGDDGMMHS......",
    "..SMMMMMMMMMMS......",
    "..SGGGGGGGGGGS......",
    "...SS.SSS..SS.......",
    "....................",
]

PILGRIM_RUN_1 = [
    "....................",
    "........H...........",
    ".......HHM..........",
    "......HHMMM.........",
    ".....HHMMMMM........",
    ".....HMVVVVVM.......",
    "....HMVVEWVEVM......",
    "....HMVVVVVVVM..L...",
    "....SMMGGGGMMS.LGL..",
    "....SMMGDDGMMS.EWE..",
    "...SHMMGHHGMMH..EL..",
    "...SMMMGDDGMMMS..L..",
    "...SMMMGGGGMMMS.....",
    "..SSMMMGDDGMMSS.....",
    "..SHMMMGGGGMMHS.....",
    "..SSMMMGDDGMMMS.....",
    "...SMMMMMMMMMMS.....",
    "...SGGGGGGGGGGS.....",
    "..SS..SS...SSS......",
    "....................",
    "....................",
]

PILGRIM_RUN_2 = [
    "....................",
    "....................",
    "........H...........",
    ".......HHM..........",
    "......HHMMM.........",
    ".....HHMMMMM........",
    ".....HMVVVVVM.......",
    "....HMVVEWVEVM......",
    "....HMVVVVVVVM......",
    "....SMMGGGGMMS...L..",
    "....SMMGDDGMMS..LGL.",
    "...SHMMGHHGMMH..EWE.",
    "...SMMMGDDGMMMS..EL.",
    "...SMMMGGGGMMMS..L..",
    "..SSMMMGDDGMMSS.....",
    "..SMMMMGGGGMMHS.....",
    "..SMMMMGDDGMMMS.....",
    "...SMMMMMMMMMMS.....",
    "...SGGGGGGGGGGS.....",
    "....SS...SSS........",
    "....................",
]

PILGRIM_ATK_WIND = [
    "....................",
    "......H.............",
    ".....HHM............",
    "....HHMMM...........",
    "...HHMMMMM..........",
    "...HMVVVVVM.........",
    "..HMVVEWVEVM........",
    "..HMVVVVVVVM........",
    "..L.SMMGGGGMMS......",
    ".LGLSMMGDDGMMS......",
    ".EWESMMGHHGMMS......",
    "..ELSMMGDDGMMS......",
    "...L.SMGGGGMMS......",
    "....SMMGDDGMMS......",
    "...SSMMGGGGMMSS.....",
    "...SHMMGDDGMMHS.....",
    "...SMMMMMMMMMMS.....",
    "...SGGGGGGGGGGS.....",
    "...SS..SSS..SS......",
    "....................",
    "....................",
]

PILGRIM_ATK_SLAM = [
    "....................",
    ".........H.......W..",
    "........HHM.....EE..",
    ".......HHMMM...EWE..",
    "......HHMMMMM..EEL..",
    "......HMVVVVVM.EEL..",
    ".....HMVVEWVEVM.E...",
    ".....HMVVVVVVVM.EW..",
    ".....SMMGGGGMMSEWE..",
    ".....SMMGDDGMMSEEL..",
    "....SHMMGHHGMMH.EE..",
    "....SMMMGDDGMMMSWW..",
    "....SMMMGGGGMMMS.L..",
    "...SSMMMGDDGMMSS....",
    "...SHMMMGGGGMMHS....",
    "...SMMMMGDDGMMMS....",
    "...SMMMMMMMMMMS.....",
    "...SGGGGGGGGGGS.....",
    "..SS..SS...SSS......",
    "....................",
    "....................",
]

PILGRIM_DEATH_1 = [
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    ".......H............",
    "......HHM...........",
    ".....HHMMM..........",
    "....HMVVVVVM........",
    "...HMVVEWVEVM.......",
    "...SMMGGGGMMS.......",
    "..SHMMGDDGMMH..LGL..",
    "..SMMMGGGGMMMS..EL..",
    "..SSMMGDDGMMSS......",
    "...SGGGGGGGGGS......",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
]

PILGRIM_DEATH_2 = [
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....HHMMMMMGGH......",
    "...HMVVEWVVMMGGL....",
    "..SSMMMGGGGMMMMGE...",
    "...SSSSDDDDSSSSS....",
    "....................",
    "....................",
    "....................",
    "....................",
]

PILGRIM_ASH = [
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    ".....E..............",
    "............G.......",
    "........H...........",
    "...M........E...H...",
    "......G..W....M.....",
    "....H...S...G...D...",
    "..S...M...H...S...G.",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
]

# ==============================================================================
# MOB 2: Kẻ Mất Mắt (Eyeless Eclipse Stalker — 22x14 native -> 44x28)
# Low crouched wide coral predator, cracked ivory crown, blazing golden fissure eye
# Facing RIGHT (+X)
# ==============================================================================
STALKER_IDLE_A = [
    "......................",
    ".............B..B.B...",
    "......HH....BBBBBBBB..",
    "....HHHRRHHHBVVVVVVB..",
    "...DRRRRRRRHBVVWEVVB..",
    "..DRRRHRRRRHBVVEEVVB..",
    "..DRRRRRRRRHBBVVVVBB..",
    ".DDRRRDRRRRDDBBCCCCB..",
    ".DRR...DDRR..DRRBB.B..",
    ".DCC...DDCC..DDCC..B..",
    ".BBC...BBCB..BBCB..B..",
    "..BB....BB....BB......",
]

STALKER_IDLE_B = [
    "......................",
    "......................",
    ".............B..B.B...",
    "......HH....BBBBBBBB..",
    "....HHHRRHHHBVVVVVVB..",
    "...DRRRRRRRHBVVWEVVB..",
    "..DRRRHRRRRHBVVEEVVB..",
    "..DRRRRRRRRHBBVVVVBB..",
    ".DDRRRDRRRRDDBBCCCCB..",
    ".DRR...DDRR..DRRBB.B..",
    ".BBC...BBCB..BBCB..B..",
    "..BB....BB....BB......",
]

STALKER_RUN_1 = [
    "......................",
    "..............B..B.B..",
    ".......HHH...BBBBBBBB.",
    ".....HHRRRRHHBVVVVVVB.",
    "...DRRRRRRRRRBVVWEVVB.",
    "..DRRHRRRRRRRBVVEEVVB.",
    ".BDRR..RRRRRHBBVVVVBB.",
    ".BBC...DDRR..DDCCCCB..",
    "..B....BBC...DRRBB.B..",
    "..............BB...B..",
    "......................",
    "......................",
]

STALKER_RUN_2 = [
    "......................",
    "......................",
    "............B..B.B....",
    ".....HHH...BBBBBBBB...",
    "...HHRRRRHHBVVVVVVB...",
    "..DRRRRRRRRBVVWEVVB...",
    "..DRRRHRRRRBVVEEVVB...",
    "...DRR..DRRBBBVVVVBB..",
    "...DCC..DDCDDDCCCCBB..",
    "...BBC...BB..BB..B....",
    "......................",
    "......................",
]

STALKER_ATK_LUNGE = [
    "...................W..",
    ".............B..B.AWW.",
    "......HHH...BBBBBBAAW.",
    "....HHRRRRHHBVVVVVAAW.",
    "...DRRRRRRRRBVVWEVAA..",
    "..DRRRHRRRRRBVVEEVW...",
    ".BDRR..DRRRRBBVVVVW...",
    ".BBC...DDCDDDDCCBBW...",
    "..B....BB..BB...B.W...",
    "......................",
    "......................",
    "......................",
]

STALKER_DEATH_1 = [
    "......................",
    "......................",
    "......................",
    "......................",
    ".............B..B.....",
    ".....HHRRHHBBBBBBBB...",
    "...DRRRRRRRBVVWEVVB...",
    "..DRRRHRRRRBBVVVVBB...",
    ".BBC..DDRR..DCCCCBB...",
    "......................",
    "......................",
    "......................",
]

STALKER_ASH = [
    "......................",
    "......................",
    "......................",
    ".......E..............",
    "............B.........",
    "...R...A.......R......",
    ".....B...H...A...B....",
    "..D...R...W...D...R...",
    "....C...B...R...D.....",
    "......................",
    "......................",
    "......................",
]


def pack_atlas(
    clips_imgs: dict[str, list[Image.Image]],
    cell_size: tuple[int, int],
    atlas_size: tuple[int, int],
    gutter: int = 1,
) -> tuple[Image.Image, dict[str, list[dict[str, Any]]]]:
    aw, ah = atlas_size
    cw, ch = cell_size
    canvas = Image.new("RGBA", (aw, ah), (0, 0, 0, 0))
    rects: dict[str, list[dict[str, Any]]] = {}
    x, y = gutter, gutter
    for clip_name, frames in clips_imgs.items():
        list_r: list[dict[str, Any]] = []
        for fr in frames:
            if x + cw + gutter > aw:
                x = gutter
                y += ch + gutter
            if y + ch + gutter > ah:
                raise RuntimeError(f"Atlas {atlas_size} overflowed packing {clip_name}")
            canvas.alpha_composite(fr, (x, y))
            list_r.append({"offset": [x, y], "size": [cw, ch]})
            x += cw + gutter
        rects[clip_name] = list_r
    return canvas, rects


def build_preview(
    walker_clips: dict[str, list[Image.Image]],
    runner_clips: dict[str, list[Image.Image]],
) -> None:
    W, H = 980, 520
    sheet = Image.new("RGBA", (W, H), (18, 22, 34, 255))
    d = ImageDraw.Draw(sheet)

    d.text((20, 12), "Act I Lore-Faithful Minions — Clean Chunky Pixel (Hollow Knight x Soul Knight Readability)", fill=(238, 242, 252, 255))

    d.text((20, 40), "WALKER — Hanh Huong Nhat Thuc (Upright Ivory Hood, Gold Stole, Spectral Lantern, 48x52)", fill=(180, 232, 248, 255))
    wx = 20
    for cname, frs in [("idle", walker_clips["idle"][:2]), ("run", walker_clips["run"][:4]), ("attack", walker_clips["attack"][1:3]), ("hit", walker_clips["hit"][:1]), ("death", walker_clips["death"][2:5])]:
        for fr in frs:
            d.rectangle((wx - 2, 62, wx + fr.width + 2, 62 + fr.height + 4), fill=ARENA_BG, outline=(52, 66, 92, 255))
            sheet.alpha_composite(fr, (wx, 64))
            wx += fr.width + 10
        d.text((wx - 50, 122), cname, fill=(176, 194, 222, 255))

    d.text((20, 152), "RUNNER — Ke Mat Mat (Low Crouched Coral Shroud, Bone Crown, Gold Fissure Eye, 52x40)", fill=(255, 164, 134, 255))
    rx = 20
    for cname, frs in [("idle", runner_clips["idle"][:2]), ("run", runner_clips["run"][:4]), ("attack", runner_clips["attack"][1:3]), ("hit", runner_clips["hit"][:1]), ("death", runner_clips["death"][2:5])]:
        for fr in frs:
            d.rectangle((rx - 2, 174, rx + fr.width + 2, 174 + fr.height + 4), fill=ARENA_BG, outline=(72, 54, 72, 255))
            sheet.alpha_composite(fr, (rx, 176))
            rx += fr.width + 10
        d.text((rx - 52, 222), cname, fill=(214, 184, 192, 255))

    # Bottom: Simulated 14-mob swarm on real indigo stone floor!
    d.text((20, 258), "Simulated 14-Mob Swarm Readability (True 1:1 scale on temple stone tiles):", fill=(238, 242, 252, 255))
    env_atlas = ATLAS_DIR / "atlas_env_package_a.png"
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    bx, by = 20, 282
    sw, sh = 560, 210
    d.rectangle((bx, by, bx + sw, by + sh), fill=ARENA_BG, outline=(72, 84, 118, 255))
    if env_atlas.exists():
        env = Image.open(env_atlas).convert("RGBA")
        r = manifest["entities"]["env_arena_pack"]["clips"]["stone_0"]["frames"][0]
        tile = env.crop((r["offset"][0], r["offset"][1], r["offset"][0] + r["size"][0], r["offset"][1] + r["size"][1]))
        for ty in range(by, by + sh, 64):
            for tx in range(bx, bx + sw, 64):
                crop_t = tile.crop((0, 0, min(64, bx + sw - tx), min(64, by + sh - ty)))
                sheet.alpha_composite(crop_t, (tx, ty))

    spots = [
        ("W", 70, 38, False), ("W", 145, 58, False), ("R", 198, 122, False),
        ("W", 242, 34, False), ("R", 304, 62, True), ("W", 362, 46, True),
        ("R", 118, 134, False), ("W", 216, 144, False), ("W", 316, 136, True),
        ("R", 398, 116, True), ("W", 454, 52, True), ("R", 476, 140, True),
        ("W", 54, 118, False), ("R", 268, 96, False),
    ]
    spots.sort(key=lambda s: s[2])
    for kind, sx, sy, flip in spots:
        fr = walker_clips["run"][0] if kind == "W" else runner_clips["run"][0]
        if flip:
            fr = fr.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        d.ellipse((bx + sx + 4, by + sy + fr.height - 8, bx + sx + fr.width - 4, by + sy + fr.height + 2), fill=(8, 10, 16, 150))
        sheet.alpha_composite(fr, (bx + sx, by + sy))

    wb, wa = measure_contrast(walker_clips["run"])
    rb, ra = measure_contrast(runner_clips["run"])
    tx = 610
    d.rectangle((tx, 282, tx + 340, 492), fill=(22, 26, 40, 255), outline=(72, 84, 118, 255))
    lines = [
        f"Walker fill contrast >=2:1: {wb:.1f}% (total {wa:.1f}%)",
        f"Runner fill contrast >=2:1: {rb:.1f}% (total {ra:.1f}%)",
        "",
        "Lore & Visual Split:",
        "• Walker = Tall pointed ivory hood + gold stole",
        "• Runner = Low coral stalker + bone crown + gold eye",
        "• Cool Ivory vs Warm Coral = instant 0.1s read",
        "• 2px solid #0A0812 outline separates swarms",
        "",
        "Atlas Specs:",
        "• atlas_walker_nightfiend.png (512x256, 21f)",
        "• atlas_runner_crawler.png (512x256, 21f)",
        "• Display scale = 1.0x (12 px/stud)",
    ]
    ly = 298
    for ln in lines:
        d.text((tx + 14, ly), ln, fill=(226, 232, 248, 255))
        ly += 14

    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(PREVIEW_PATH)


def main() -> None:
    w_cell = (48, 52)
    r_cell = (52, 40)

    walker_clips = {
        "idle": [
            render_matrix(PILGRIM_IDLE_A, WALKER_PAL, w_cell, scale=2, y_shift=0),
            render_matrix(PILGRIM_IDLE_B, WALKER_PAL, w_cell, scale=2, y_shift=0),
            render_matrix(PILGRIM_IDLE_A, WALKER_PAL, w_cell, scale=2, y_shift=-1),
            render_matrix(PILGRIM_IDLE_B, WALKER_PAL, w_cell, scale=2, y_shift=0),
        ],
        "run": [
            render_matrix(PILGRIM_RUN_1, WALKER_PAL, w_cell, scale=2, y_shift=0),
            render_matrix(PILGRIM_RUN_2, WALKER_PAL, w_cell, scale=2, y_shift=-2),
            render_matrix(PILGRIM_RUN_1, WALKER_PAL, w_cell, scale=2, y_shift=-1),
            render_matrix(PILGRIM_RUN_2, WALKER_PAL, w_cell, scale=2, y_shift=0),
            render_matrix(PILGRIM_RUN_1, WALKER_PAL, w_cell, scale=2, y_shift=-2),
            render_matrix(PILGRIM_RUN_2, WALKER_PAL, w_cell, scale=2, y_shift=-1),
        ],
        "attack": [
            render_matrix(PILGRIM_ATK_WIND, WALKER_PAL, w_cell, scale=2, x_shift=-2),
            render_matrix(PILGRIM_ATK_SLAM, WALKER_PAL, w_cell, scale=2, x_shift=2),
            render_matrix(PILGRIM_ATK_SLAM, WALKER_PAL, w_cell, scale=2, x_shift=1),
            render_matrix(PILGRIM_IDLE_A, WALKER_PAL, w_cell, scale=2),
        ],
        "hit": [
            render_matrix(PILGRIM_ATK_WIND, WALKER_PAL, w_cell, scale=2, x_shift=-2, flash=True),
            render_matrix(PILGRIM_IDLE_B, WALKER_PAL, w_cell, scale=2, x_shift=-1),
        ],
        "death": [
            render_matrix(PILGRIM_ATK_WIND, WALKER_PAL, w_cell, scale=2, flash=True),
            render_matrix(PILGRIM_DEATH_1, WALKER_PAL, w_cell, scale=2),
            render_matrix(PILGRIM_DEATH_2, WALKER_PAL, w_cell, scale=2),
            render_matrix(PILGRIM_ASH, WALKER_PAL, w_cell, scale=2, fade_alpha=0.85),
            render_matrix(PILGRIM_ASH, WALKER_PAL, w_cell, scale=2, fade_alpha=0.35),
        ],
    }

    runner_clips = {
        "idle": [
            render_matrix(STALKER_IDLE_A, RUNNER_PAL, r_cell, scale=2, y_shift=0),
            render_matrix(STALKER_IDLE_B, RUNNER_PAL, r_cell, scale=2, y_shift=0),
            render_matrix(STALKER_IDLE_A, RUNNER_PAL, r_cell, scale=2, y_shift=-1),
            render_matrix(STALKER_IDLE_B, RUNNER_PAL, r_cell, scale=2, y_shift=0),
        ],
        "run": [
            render_matrix(STALKER_RUN_1, RUNNER_PAL, r_cell, scale=2, y_shift=-1),
            render_matrix(STALKER_RUN_2, RUNNER_PAL, r_cell, scale=2, y_shift=0),
            render_matrix(STALKER_RUN_1, RUNNER_PAL, r_cell, scale=2, y_shift=-3),
            render_matrix(STALKER_RUN_2, RUNNER_PAL, r_cell, scale=2, y_shift=0),
            render_matrix(STALKER_RUN_1, RUNNER_PAL, r_cell, scale=2, y_shift=-2),
            render_matrix(STALKER_RUN_2, RUNNER_PAL, r_cell, scale=2, y_shift=-1),
        ],
        "attack": [
            render_matrix(STALKER_IDLE_B, RUNNER_PAL, r_cell, scale=2, x_shift=-2),
            render_matrix(STALKER_ATK_LUNGE, RUNNER_PAL, r_cell, scale=2, x_shift=2, y_shift=-2),
            render_matrix(STALKER_ATK_LUNGE, RUNNER_PAL, r_cell, scale=2, x_shift=1, y_shift=-1),
            render_matrix(STALKER_IDLE_A, RUNNER_PAL, r_cell, scale=2),
        ],
        "hit": [
            render_matrix(STALKER_IDLE_B, RUNNER_PAL, r_cell, scale=2, x_shift=-2, flash=True),
            render_matrix(STALKER_IDLE_A, RUNNER_PAL, r_cell, scale=2, x_shift=-1),
        ],
        "death": [
            render_matrix(STALKER_IDLE_B, RUNNER_PAL, r_cell, scale=2, flash=True),
            render_matrix(STALKER_DEATH_1, RUNNER_PAL, r_cell, scale=2),
            render_matrix(STALKER_ASH, RUNNER_PAL, r_cell, scale=2, fade_alpha=0.90),
            render_matrix(STALKER_ASH, RUNNER_PAL, r_cell, scale=2, fade_alpha=0.50),
            render_matrix(STALKER_ASH, RUNNER_PAL, r_cell, scale=2, fade_alpha=0.22),
        ],
    }

    wb, wa = measure_contrast(walker_clips["run"])
    rb, ra = measure_contrast(runner_clips["run"])
    print(f"Walker run WCAG >=2:1: body={wb:.1f}% total={wa:.1f}%")
    print(f"Runner run WCAG >=2:1: body={rb:.1f}% total={ra:.1f}%")
    assert wb >= 75.0, f"Walker body contrast too low: {wb:.1f}%"
    assert rb >= 75.0, f"Runner body contrast too low: {rb:.1f}%"
    assert wa >= 48.0, f"Walker total contrast too low: {wa:.1f}%"
    assert ra >= 48.0, f"Runner total contrast too low: {ra:.1f}%"

    w_atlas, w_rects = pack_atlas(walker_clips, w_cell, (512, 256), gutter=1)
    r_atlas, r_rects = pack_atlas(runner_clips, r_cell, (512, 256), gutter=1)

    w_path = ATLAS_DIR / "atlas_walker_nightfiend.png"
    r_path = ATLAS_DIR / "atlas_runner_crawler.png"
    w_atlas.save(w_path, optimize=True)
    r_atlas.save(r_path, optimize=True)

    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    manifest["version"] = "1.3.0"
    manifest["atlases"]["atlas_walker_nightfiend.png"] = {
        "size": [512, 256],
        "frameCount": sum(len(v) for v in w_rects.values()),
        "emptyFrames": [],
    }
    manifest["atlases"]["atlas_runner_crawler.png"] = {
        "size": [512, 256],
        "frameCount": sum(len(v) for v in r_rects.values()),
        "emptyFrames": [],
    }

    def clip_meta(atlas_name: str, rects: list[dict[str, Any]], fps: int, loop: bool) -> dict[str, Any]:
        return {
            "atlas": atlas_name,
            "fps": fps,
            "loop": loop,
            "flipXAllowed": True,
            "frames": rects,
        }

    manifest["entities"]["mob_walker"] = {
        "sourceSheet": "original_eclipse_pilgrim",
        "cellSize": list(w_cell),
        "feetAnchorPx": [w_cell[0] // 2, w_cell[1] - 2],
        "nativeBodyHeightPx": 40,
        "targetDisplayHeightPx": 44,
        "recommendedDisplayScale": 1.0,
        "recommendedWorldHeightStuds": 3.67,
        "runBodyContrastPctAt2to1OnArenaBg": round(wb, 1),
        "runContrastPctAt2to1OnArenaBg": round(wa, 1),
        "note": "Hanh Huong Nhat Thuc — upright ivory hooded pilgrim w/ gold temple stole & cyan soul lantern (2px #0A0812 outline).",
        "clips": {
            "idle": clip_meta("atlas_walker_nightfiend.png", w_rects["idle"], 6, True),
            "run": clip_meta("atlas_walker_nightfiend.png", w_rects["run"], 10, True),
            "attack": clip_meta("atlas_walker_nightfiend.png", w_rects["attack"], 10, False),
            "hit": clip_meta("atlas_walker_nightfiend.png", w_rects["hit"], 12, False),
            "death": clip_meta("atlas_walker_nightfiend.png", w_rects["death"], 10, False),
        },
    }
    manifest["entities"]["mob_runner"] = {
        "sourceSheet": "original_eyeless_stalker",
        "cellSize": list(r_cell),
        "feetAnchorPx": [r_cell[0] // 2, r_cell[1] - 2],
        "nativeBodyHeightPx": 26,
        "targetDisplayHeightPx": 30,
        "recommendedDisplayScale": 1.0,
        "recommendedWorldHeightStuds": 2.5,
        "runBodyContrastPctAt2to1OnArenaBg": round(rb, 1),
        "runContrastPctAt2to1OnArenaBg": round(ra, 1),
        "note": "Ke Mat Mat — low crouched coral-crimson stalker w/ bone eclipse crown, gold fissure eye & sweeping claws (2px #0A0812 outline).",
        "clips": {
            "idle": clip_meta("atlas_runner_crawler.png", r_rects["idle"], 7, True),
            "run": clip_meta("atlas_runner_crawler.png", r_rects["run"], 13, True),
            "attack": clip_meta("atlas_runner_crawler.png", r_rects["attack"], 12, False),
            "hit": clip_meta("atlas_runner_crawler.png", r_rects["hit"], 12, False),
            "death": clip_meta("atlas_runner_crawler.png", r_rects["death"], 10, False),
        },
    }
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    build_preview(walker_clips, runner_clips)
    print(f"OK {w_path} ({w_path.stat().st_size} B)")
    print(f"OK {r_path} ({r_path.stat().st_size} B)")
    print(f"OK {PREVIEW_PATH} ({PREVIEW_PATH.stat().st_size} B)")


if __name__ == "__main__":
    main()
