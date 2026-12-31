"""Generate organic Emberfall V8.6 ground_west.png & ground_east.png (16 px/stud).

Breaks the rigid V8.5 crossroad (+) into:
  - Layered twilight emerald-slate meadow grass (NO diagonal grid hatch!)
  - Organic warm sandstone cobble plaza linking Hearth, Spawn & Lower Stair foot
    (preserving a >=10-stud clear north axis toward Sun Gate)
  - Tapering curved footpaths with worn packed-dirt shoulders & doorstep slabs
  - 3 large hand-crafted transition clusters:
      1. Gnarled Amber Tree roots lifting cracked sandstone slabs (-16, -8)
      2. Broken mossy threshold steps at the Lower Stair foot (x in [-7.2, 7.2], z ~ -9.5)
      3. Encroaching grass tongues & loose stray stepping stones along curved edges

Also writes a stitched preview PNG to the artifact directory if specified via --preview.
"""
from __future__ import annotations

import argparse
import math
from pathlib import Path
import random
from PIL import Image, ImageDraw

W_HALF = 800   # 50 studs * 16 px/stud
W_FULL = 1600  # X in [-50, 50]
H_FULL = 768   # Z in [-28, 20] (48 studs * 16 px/stud)

# Palette anchored strictly to emberfall.png
GRASS_DEEP = (32, 54, 54)
GRASS_BASE = (42, 69, 64)
GRASS_MID = (53, 86, 74)
GRASS_HI = (70, 106, 86)
GRASS_TIP = (92, 128, 98)

MOSS_DARK = (46, 78, 56)
MOSS_MID = (66, 106, 68)
MOSS_HI = (94, 134, 82)

DIRT_DARK = (68, 58, 56)
DIRT_MID = (92, 78, 70)
DIRT_WARM = (116, 98, 82)

# V8.7 Quiet Value Budget (60-30-10): restful ground V 26%-44%, soft low-contrast mortar
# so Hero (V 55%-90%), NPCs, and Hearth fire pop effortlessly in Grayscale Squint Test!
MORTAR = (96, 89, 102)
OUTLINE = (54, 52, 66)
STONE_PALETTE = [
    (124, 114, 112),  # muted taupe-buff
    (116, 108, 110),  # soft twilight mauve-grey
    (108, 102, 112),  # cool slate
    (132, 122, 116),  # gentle warm buff
    (100, 96, 108),   # deeper slate
]
STONE_WARM_HEARTH = [
    (154, 136, 114),
    (144, 128, 110),
    (134, 118, 106),
    (162, 144, 120),
]
ROOT_DARK = (64, 42, 30)
ROOT_MID = (98, 64, 42)
ROOT_HI = (132, 88, 54)
LEAF_COLS = [(196, 106, 38), (224, 154, 52), (148, 72, 34), (238, 184, 78)]


def px_to_world(px: float, py: float) -> tuple[float, float]:
    return (px / 16.0 - 50.0, py / 16.0 - 28.0)


def world_to_px(x: float, z: float) -> tuple[int, int]:
    return (int(round((x + 50.0) * 16.0)), int(round((z + 28.0) * 16.0)))


def _hash2(ix: int, iy: int, seed: int = 0) -> float:
    n = (ix * 374761393 + iy * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFFFF) / float(0x1000000)


def _vnoise(x: float, y: float, scale: float, seed: int = 0) -> float:
    sx, sy = x / scale, y / scale
    ix, iy = math.floor(sx), math.floor(sy)
    fx, fy = sx - ix, sy - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)
    a = _hash2(ix, iy, seed)
    b = _hash2(ix + 1, iy, seed)
    c = _hash2(ix, iy + 1, seed)
    d = _hash2(ix + 1, iy + 1, seed)
    return a + (b - a) * ux + (c - a) * uy + (a - b - c + d) * ux * uy


def _fbm(x: float, y: float, seed: int = 0) -> float:
    return (
        _vnoise(x, y, 7.5, seed) * 0.52
        + _vnoise(x, y, 3.2, seed + 17) * 0.30
        + _vnoise(x, y, 1.4, seed + 39) * 0.18
    )


def _dist_seg(x: float, y: float, ax: float, ay: float, bx: float, by: float) -> tuple[float, float]:
    abx, aby = bx - ax, by - ay
    denom = abx * abx + aby * aby
    if denom < 1e-6:
        return math.hypot(x - ax, y - ay), 0.0
    t = max(0.0, min(1.0, ((x - ax) * abx + (y - ay) * aby) / denom))
    cx, cy = ax + abx * t, ay + aby * t
    return math.hypot(x - cx, y - cy), t


def _dist_polyline(x: float, y: float, pts: list[tuple[float, float, float]]) -> float:
    """Signed distance to tapered polyline [(x, z, half_width), ...]. Positive = inside."""
    best = -999.0
    for i in range(len(pts) - 1):
        ax, ay, aw = pts[i]
        bx, by, bw = pts[i + 1]
        d, t = _dist_seg(x, y, ax, ay, bx, by)
        w = aw + (bw - aw) * t
        margin = w - d
        if margin > best:
            best = margin
    return best


def _smax(a: float, b: float, k: float = 1.6) -> float:
    h = max(k - abs(a - b), 0.0) / k
    return max(a, b) + h * h * k * 0.25


def path_field(x: float, z: float) -> tuple[float, float]:
    """Return (cobble_margin, dirt_margin). Positive = inside region."""
    # Organic central plaza uniting Hearth (-11,-4), Spawn (-2.5,3.2), and Lower Stair foot (0,-10)
    # Keep wide >=10-stud corridor straight up the Gate axis!
    n_axis = _dist_polyline(x, z, [(0.0, -10.8, 6.9), (0.0, -5.2, 6.6), (-1.2, 0.5, 6.4), (-2.6, 3.6, 5.4)])
    hearth_lobe = 7.4 - math.hypot((x + 9.2) / 1.18, (z + 3.2) / 0.96)
    plaza = _smax(n_axis, hearth_lobe, 2.2)

    # Organic tapering side footpaths (NO rigid 90-degree crossroads!)
    # 1. West curving trail to Forge steps (-33, -4)
    forge_trail = _dist_polyline(
        x, z,
        [(-14.5, -2.0, 2.8), (-21.0, -0.4, 2.3), (-27.0, -1.2, 2.0), (-31.5, -2.8, 2.2), (-33.0, -4.4, 3.8)],
    )
    # 2. SW gentle trail from west bend toward Training Yard (-34, 6)
    train_trail = _dist_polyline(
        x, z,
        [(-20.0, 1.2, 1.8), (-24.5, 3.8, 1.6), (-29.5, 5.6, 1.8), (-33.5, 6.2, 2.6)],
    )
    # 3. NE curving lane to Guild Hall doorway (25, -12)
    guild_trail = _dist_polyline(
        x, z,
        [(4.2, -2.2, 2.8), (11.5, -3.4, 2.2), (18.2, -6.4, 2.0), (23.0, -9.8, 2.4), (25.6, -12.0, 3.5)],
    )
    # 4. East/SE curving lane to Outfitter (20, 6) and Footbridge (34, 8)
    outfitter_trail = _dist_polyline(
        x, z,
        [(4.0, 2.2, 2.4), (11.0, 4.8, 1.9), (17.2, 6.8, 2.2), (21.5, 6.8, 2.6)],
    )
    bridge_trail = _dist_polyline(
        x, z,
        [(21.5, 6.8, 1.9), (27.6, 7.6, 1.8), (33.5, 8.0, 2.4), (36.8, 8.0, 2.5)],
    )
    # 5. South gentle S-curve trail down to Dock steps (-3, 18)
    dock_trail = _dist_polyline(
        x, z,
        [(-2.4, 4.0, 3.2), (-0.6, 8.2, 2.3), (-1.4, 12.6, 2.1), (-2.8, 16.5, 2.8), (-3.0, 18.6, 3.8)],
    )

    cobble = plaza
    for tr in (forge_trail, train_trail, guild_trail, outfitter_trail, bridge_trail, dock_trail):
        cobble = _smax(cobble, tr, 1.4)

    # Noise breakup on borders so edges feel naturally encroached by grass!
    edge_n = (_fbm(x + 12.3, z - 4.7, 101) - 0.5) * 2.1 + (_vnoise(x, z, 1.1, 202) - 0.5) * 0.9
    cobble_wobbly = cobble + edge_n

    # Dirt margins & worn aprons (Training circle + Forge-to-Training haul track + Guild/Outfitter/Dock aprons)
    train_yard = 1.0 - math.hypot((x + 34.4) / 7.2, (z - 6.2) / 5.4)
    dirt_train = train_yard * 6.0 + (_fbm(x, z, 303) - 0.5) * 1.4
    # Worn haul track with subtle dual cart ruts linking Forge steps (-33,-4) -> Training Yard (-34,6)
    haul_track = _dist_polyline(
        x, z,
        [(-33.0, -4.4, 2.5), (-32.4, -0.5, 2.1), (-33.2, 3.0, 2.3), (-34.2, 5.8, 3.0)],
    )
    guild_apron = 3.6 - math.hypot((x - 25.8) / 1.45, (z + 11.4) / 0.85)
    outfitter_apron = 3.8 - math.hypot((x - 19.6) / 1.55, (z - 7.8) / 0.90)
    dock_apron = 3.6 - math.hypot((x + 3.0) / 1.55, (z - 17.8) / 0.85)
    forge_collar = _dist_polyline(x, z, [(-42.5, -7.8, 1.4), (-23.5, -7.8, 1.4)])
    dirt = max(cobble_wobbly + 1.05, dirt_train, haul_track, guild_apron, outfitter_apron, dock_apron, forge_collar)
    # Keep Training Yard and Forge-to-Training haul track authentic packed earth!
    if (dirt_train > 1.2 and x < -27.5 and z > 1.2) or (haul_track > 0.35 and x < -30.5 and z > -3.5 and z < 4.5):
        cobble_wobbly = min(cobble_wobbly, -0.5)

    return cobble_wobbly, dirt


def generate_voronoi_stones(seed: int = 8601):
    """Build calm larger rounded flagstones (V8.7 low high-frequency noise)."""
    rng = random.Random(seed)
    cell = 13  # ~0.81 studs calmer flagstone scale (less noisy than V8.6 cell=10)
    cols = W_FULL // cell + 3
    rows = H_FULL // cell + 3
    pts: list[list[tuple[float, float, int, int]]] = []
    for r in range(rows):
        row = []
        for c in range(cols):
            # Subtle brickwork stagger per row for storybook hand-laid RPG stone feel
            stagger = 0.45 if (r % 2 == 1) else 0.0
            px = (c + stagger + rng.uniform(0.16, 0.84)) * cell
            py = (r + rng.uniform(0.18, 0.82)) * cell
            tone = rng.randint(0, len(STONE_PALETTE) - 1)
            warm_tone = rng.randint(0, len(STONE_WARM_HEARTH) - 1)
            row.append((px, py, tone, warm_tone))
        pts.append(row)
    return cell, pts


def _draw_slab(draw: ImageDraw.ImageDraw, cx: int, cy: int, w: int, h: int, angle: float,
               base_col: tuple[int, int, int], hi_col: tuple[int, int, int], moss: bool = False) -> None:
    ca, sa = math.cos(angle), math.sin(angle)
    hw, hh = w * 0.5, h * 0.5
    corners = [(-hw, -hh), (hw, -hh), (hw, hh), (-hw, hh)]
    poly = [(cx + ux * ca - uy * sa, cy + ux * sa + uy * ca) for ux, uy in corners]
    # Dark contact shadow offset SE
    sh_poly = [(px + 2, py + 2) for px, py in poly]
    draw.polygon(sh_poly, fill=(28, 30, 42))
    draw.polygon(poly, fill=base_col, outline=OUTLINE)
    # Top sunlit bevel edge
    draw.line([poly[0], poly[1]], fill=hi_col, width=2)
    draw.line([poly[0], poly[3]], fill=hi_col, width=1)
    if moss:
        mx, my = (poly[0][0] + poly[3][0]) * 0.5, (poly[0][1] + poly[3][1]) * 0.5
        draw.ellipse([mx - 3, my - 2, mx + 4, my + 3], fill=MOSS_MID)
        draw.point((int(mx), int(my - 1)), fill=MOSS_HI)


def draw_transition_clusters(img: Image.Image) -> None:
    """Bake 3 signature large transition clusters directly onto the 16 px/stud ground."""
    rng = random.Random(862026)
    dw = ImageDraw.Draw(img)

    # 1. TREE ROOTS LIFTING STONE around Amber Tree (-16, -8)
    tx, ty = world_to_px(-16.0, -7.8)
    # First place tilted lifted sandstone slabs around root fan
    lifted_slabs = [
        (-13.6, -6.2, 22, 13, 0.24, True),
        (-15.0, -5.6, 18, 12, -0.18, True),
        (-17.4, -5.8, 19, 12, 0.30, True),
        (-18.2, -7.4, 16, 11, -0.22, False),
        (-13.0, -7.8, 17, 11, 0.14, True),
        (-16.2, -5.1, 14, 9, -0.10, True),
    ]
    for wx, wz, sw, sh, ang, has_moss in lifted_slabs:
        sx, sy = world_to_px(wx, wz)
        _draw_slab(dw, sx, sy, sw, sh, ang, (176, 158, 140), (214, 196, 168), moss=has_moss)

    # Thick gnarled organic tree roots radiating outward over the stones
    root_paths = [
        [(-16.0, -7.9), (-14.7, -7.3), (-13.4, -6.3), (-12.5, -5.8)],
        [(-16.0, -7.9), (-15.3, -6.7), (-14.8, -5.5), (-14.4, -4.9)],
        [(-16.0, -7.9), (-16.6, -6.8), (-17.5, -5.8), (-18.1, -5.2)],
        [(-16.0, -7.9), (-17.2, -7.6), (-18.4, -7.1), (-19.1, -6.7)],
        [(-16.0, -7.9), (-14.8, -8.2), (-13.2, -8.0), (-12.2, -7.6)],
    ]
    for pts in root_paths:
        ppts = [world_to_px(a, b) for a, b in pts]
        for i in range(len(ppts) - 1):
            w = max(3, 10 - i * 3)
            # Shadow below root
            dw.line([(ppts[i][0] + 1, ppts[i][1] + 3), (ppts[i + 1][0] + 1, ppts[i + 1][1] + 3)],
                    fill=(24, 28, 38), width=w + 1)
            # Dark bark body
            dw.line([ppts[i], ppts[i + 1]], fill=ROOT_DARK, width=w + 1)
            dw.line([ppts[i], ppts[i + 1]], fill=ROOT_MID, width=max(2, w - 2))
            # Warm sunlit top bark ridge
            dw.line([(ppts[i][0], ppts[i][1] - 1), (ppts[i + 1][0], ppts[i + 1][1] - 1)],
                    fill=ROOT_HI, width=max(1, w // 3))

    # Scattered moss tufts & fallen amber leaves tucked between roots and stones
    for _ in range(38):
        ox = rng.uniform(-19.2, -12.2)
        oz = rng.uniform(-8.8, -4.8)
        lx, ly = world_to_px(ox, oz)
        if rng.random() < 0.45:
            dw.ellipse([lx - 2, ly - 1, lx + 2, ly + 1], fill=MOSS_MID)
            dw.point((lx, ly - 1), fill=MOSS_HI)
        else:
            col = rng.choice(LEAF_COLS)
            dw.rectangle([lx, ly, lx + rng.randint(1, 3), ly + rng.randint(1, 2)], fill=col)

    # 2. BROKEN MOSSY THRESHOLD STEPS at Lower Stair foot (x in [-6.8, 6.8], z in [-10.4, -8.5])
    threshold_slabs = [
        (-5.6, -9.8, 28, 12, -0.05, True),
        (-3.4, -9.6, 30, 12, 0.04, True),
        (-1.1, -9.7, 26, 13, -0.02, False),
        (1.0, -9.6, 28, 12, 0.03, False),
        (3.3, -9.7, 29, 12, -0.04, True),
        (5.5, -9.8, 27, 11, 0.06, True),
        (-4.5, -8.9, 20, 10, 0.09, True),
        (4.6, -8.9, 21, 10, -0.08, True),
        (-2.1, -8.8, 18, 9, -0.04, False),
        (2.1, -8.8, 19, 9, 0.05, False),
    ]
    for wx, wz, sw, sh, ang, has_moss in threshold_slabs:
        sx, sy = world_to_px(wx, wz)
        _draw_slab(dw, sx, sy, sw, sh, ang, (148, 146, 158), (194, 192, 204), moss=has_moss)
    # Extra moss wedges tucked into cracked threshold joints
    for mx, mz in [(-6.1, -9.4), (-4.1, -9.3), (-2.3, -9.8), (2.4, -9.9), (4.2, -9.2), (6.0, -9.5)]:
        px, py = world_to_px(mx, mz)
        dw.ellipse([px - 5, py - 3, px + 5, py + 3], fill=MOSS_DARK)
        dw.ellipse([px - 3, py - 2, px + 3, py + 2], fill=MOSS_MID)
        dw.point((px - 1, py - 1), fill=MOSS_HI)

    # 3. LOOSE STRAY STEPPING STONES & ENCROACHING GRASS TUFTS along curved path shoulders
    stray_stones = [
        (-8.6, 2.2), (-7.4, 5.2), (-6.8, 7.6), (4.2, 7.4), (5.8, 5.0),
        (8.6, -4.4), (13.4, -1.6), (17.2, -3.8), (20.8, -6.2),
        (-17.8, 0.4), (-22.6, 2.2), (-25.8, 1.2), (-29.2, -0.8),
        (10.2, 6.2), (14.2, 8.2), (24.6, 9.0), (28.8, 6.2),
        (1.6, 10.6), (-3.8, 12.2), (0.8, 14.8), (-4.6, 15.6),
    ]
    for wx, wz in stray_stones:
        sx, sy = world_to_px(wx, wz)
        sw = rng.randint(10, 16)
        sh = rng.randint(7, 11)
        _draw_slab(dw, sx, sy, sw, sh, rng.uniform(-0.28, 0.28),
                   rng.choice(STONE_PALETTE[:3]), (196, 182, 164), moss=(rng.random() < 0.45))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", type=str, default="", help="Optional preview PNG path")
    args = ap.parse_args()

    here = Path(__file__).resolve().parent
    out_w = here / "art/wave2/ground_west.png"
    out_e = here / "art/wave2/ground_east.png"

    img = Image.new("RGB", (W_FULL, H_FULL), GRASS_BASE)
    px = img.load()

    cell, pts = generate_voronoi_stones(8601)
    rows = len(pts)
    cols = len(pts[0])

    # Precompute hearth radial warm factor for subtle stone warmth around (-11, -4.5)
    for py in range(H_FULL):
        wz = py / 16.0 - 28.0
        for pxx in range(W_FULL):
            wx = pxx / 16.0 - 50.0
            cobble_m, dirt_m = path_field(wx, wz)

            if cobble_m > 0.0:
                # Voronoi organic rounded sandstone cobbles
                gc = int(pxx // cell)
                gr = int(py // cell)
                d1, d2 = 1e9, 1e9
                tone, warm_tone = 0, 0
                best_dx, best_dy = 0.0, 0.0
                for rr in range(max(0, gr - 1), min(rows, gr + 2)):
                    row_pts = pts[rr]
                    for cc in range(max(0, gc - 1), min(cols, gc + 2)):
                        sx, sy, st, swt = row_pts[cc]
                        dx = pxx - sx
                        dy = py - sy
                        # Slightly wider horizontally for 2.5D top-down foreshortening
                        dd = math.sqrt((dx * 0.90) ** 2 + (dy * 1.18) ** 2)
                        if dd < d1:
                            d2 = d1
                            d1 = dd
                            tone, warm_tone = st, swt
                            best_dx, best_dy = dx, dy
                        elif dd < d2:
                            d2 = dd

                edge = d2 - d1
                hearth_d = math.hypot((wx + 10.6) / 1.08, (wz + 4.2) / 0.94)
                warm_t = max(0.0, min(1.0, (11.2 - hearth_d) / 5.4))
                # Soft organic transition between warm hearth stones and cool twilight stones
                warm_noise = _hash2(gc, gr, 91) * 0.55 + _fbm(wx, wz, 131) * 0.45
                near_hearth = warm_t > warm_noise

                if edge < 1.15:
                    # Soft low-contrast mortar seam (no harsh dark grid competing with Hero!)
                    if cobble_m < 0.75 and _hash2(pxx, py, 7) > 0.42:
                        px[pxx, py] = MOSS_DARK
                    else:
                        px[pxx, py] = MORTAR
                else:
                    base = STONE_WARM_HEARTH[warm_tone] if near_hearth else STONE_PALETTE[tone]
                    r, g, b = base
                    # Gentle subtle bevel highlight & shadow (calmed from +18/-22 -> +9/-10)
                    if best_dy < -2.2 or (edge < 2.15 and best_dx < 0 and best_dy < 0):
                        r = min(255, r + 9)
                        g = min(255, g + 8)
                        b = min(255, b + 6)
                    elif edge < 2.05 and (best_dy > 0.6 or best_dx > 0.9):
                        r = max(0, r - 10)
                        g = max(0, g - 9)
                        b = max(0, b - 8)
                    # Subtle micro-grain
                    sp = _hash2(pxx, py, 19)
                    if sp > 0.92:
                        r, g, b = min(255, r + 5), min(255, g + 4), min(255, b + 3)
                    elif sp < 0.08:
                        r, g, b = max(0, r - 6), max(0, g - 6), max(0, b - 5)
                    # Soft moss encroachment right at outer stone rim
                    if cobble_m < 0.45 and _fbm(wx, wz, 55) > 0.54:
                        px[pxx, py] = MOSS_MID if sp > 0.4 else MOSS_DARK
                    else:
                        px[pxx, py] = (r, g, b)
            elif dirt_m > 0.0:
                # Packed warm earth shoulder / training yard
                dn = _fbm(wx, wz, 33)
                sp = _hash2(pxx, py, 29)
                if dn > 0.62:
                    px[pxx, py] = DIRT_WARM
                elif dn > 0.34:
                    px[pxx, py] = DIRT_MID
                else:
                    px[pxx, py] = DIRT_DARK
                if sp > 0.94:
                    r, g, b = px[pxx, py]
                    px[pxx, py] = (r + 12, g + 10, b + 8)
                elif dirt_m < 0.42 and sp > 0.52:
                    px[pxx, py] = GRASS_MID
            else:
                # Layered organic twilight emerald-slate meadow grass (zero grid hatching!)
                gn = _fbm(wx, wz, 11)
                mn = _vnoise(wx, wz, 2.2, 41)
                if gn < 0.34:
                    col = GRASS_DEEP
                elif gn < 0.56:
                    col = GRASS_BASE
                elif gn < 0.74:
                    col = GRASS_MID
                else:
                    col = GRASS_HI
                # Occasional subtle organic grass blade micro-clusters
                h = _hash2(pxx // 2, py // 2, 73)
                if h > 0.93 and (pxx % 2 == 0) and mn > 0.45:
                    col = GRASS_TIP if py % 2 == 0 else GRASS_HI
                elif h < 0.06 and mn < 0.52:
                    col = GRASS_DEEP
                px[pxx, py] = col

    draw_transition_clusters(img)

    # Save exact 800x768 west & east halves
    img.crop((0, 0, W_HALF, H_FULL)).save(out_w, "PNG")
    img.crop((W_HALF, 0, W_FULL, H_FULL)).save(out_e, "PNG")
    if args.preview:
        prev = Path(args.preview)
        prev.parent.mkdir(parents=True, exist_ok=True)
        img.save(prev, "PNG")
        print(f"Saved preview -> {prev}")
    print(f"Generated V8.6 ground: {out_w.name} ({W_HALF}x{H_FULL}), {out_e.name} ({W_HALF}x{H_FULL})")


if __name__ == "__main__":
    main()
