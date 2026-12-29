"""Pure-Python 3D Voxel OBJ/MTL/Palette generator for Voxel Dawn (hidden-face culled)."""

from __future__ import annotations

from pathlib import Path

from png_writer import RGBA, write_png_rgba

PALETTE_GRID = 16  # 16x16 logical swatch grid
SWATCH_PX = 8  # 8x8 px per swatch -> 128x128 PNG (prevents bilinear bleeding!)
PALETTE_SIZE = PALETTE_GRID * SWATCH_PX

# Shared color palette index -> RGB
PALETTE: dict[str, tuple[int, int, int]] = {
    "black": (20, 22, 30),
    "dark_slate": (38, 44, 58),
    "slate": (60, 68, 86),
    "mid_grey": (96, 106, 126),
    "light_grey": (154, 166, 186),
    "white": (238, 242, 248),
    "skin": (236, 200, 170),
    "skin_shadow": (204, 164, 134),
    "wood_dark": (78, 52, 36),
    "wood": (122, 82, 52),
    "wood_light": (164, 114, 72),
    "navy": (36, 52, 82),
    "blue": (56, 92, 146),
    "cyan": (76, 212, 255),
    "cyan_dim": (42, 146, 194),
    "amber": (255, 196, 68),
    "amber_dim": (214, 142, 42),
    "orange": (244, 120, 48),
    "crimson": (168, 32, 48),
    "crimson_dark": (92, 22, 34),
    "red_bright": (255, 68, 72),
    "zombie_green": (94, 132, 84),
    "zombie_dark": (66, 94, 62),
    "runner_skin": (144, 86, 102),
    "runner_dark": (98, 56, 72),
    "purple_dark": (54, 44, 82),
    "purple": (86, 68, 128),
    "purple_bright": (168, 128, 255),
    "gold_glow": (255, 228, 108),
    "yellow": (244, 208, 66),
    "brown_boot": (48, 36, 32),
    "iron": (72, 78, 92),
    "stone": (108, 112, 122),
    "stone_dark": (68, 72, 82),
}

COLOR_NAMES = list(PALETTE.keys())
COLOR_TO_IDX = {name: i for i, name in enumerate(COLOR_NAMES)}


def write_palette_png(path: Path) -> None:
    pixels: list[list[RGBA]] = [[(0, 0, 0, 255) for _ in range(PALETTE_SIZE)] for _ in range(PALETTE_SIZE)]
    for i, name in enumerate(COLOR_NAMES):
        r, g, b = PALETTE[name]
        gx = (i % PALETTE_GRID) * SWATCH_PX
        gy = (i // PALETTE_GRID) * SWATCH_PX
        for dy in range(SWATCH_PX):
            for dx in range(SWATCH_PX):
                pixels[gy + dy][gx + dx] = (r, g, b, 255)
    write_png_rgba(path, PALETTE_SIZE, PALETTE_SIZE, pixels)


def color_uv(color_name: str) -> tuple[float, float]:
    idx = COLOR_TO_IDX[color_name]
    gx = idx % PALETTE_GRID
    gy = idx // PALETTE_GRID
    # Sample exact center of the 8x8 swatch; OBJ V origin is bottom-left while PNG row 0 is top
    u = (gx * SWATCH_PX + SWATCH_PX * 0.5) / PALETTE_SIZE
    v = 1.0 - (gy * SWATCH_PX + SWATCH_PX * 0.5) / PALETTE_SIZE
    return (u, v)


# Right-handed outward CCW quad definitions + normals
FACES: list[tuple[tuple[int, int, int], list[tuple[int, int, int]]]] = [
    ((1, 0, 0), [(1, 0, 1), (1, 0, 0), (1, 1, 0), (1, 1, 1)]),
    ((-1, 0, 0), [(0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)]),
    ((0, 1, 0), [(0, 1, 1), (1, 1, 1), (1, 1, 0), (0, 1, 0)]),
    ((0, -1, 0), [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)]),
    ((0, 0, 1), [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)]),
    ((0, 0, -1), [(1, 0, 0), (0, 0, 0), (0, 1, 0), (1, 1, 0)]),
]


class VoxelGrid:
    def __init__(self, voxel_size: float) -> None:
        self.voxel_size = voxel_size
        self.voxels: dict[tuple[int, int, int], str] = {}

    def set(self, x: int, y: int, z: int, color: str) -> None:
        self.voxels[(x, y, z)] = color

    def erase(self, x: int, y: int, z: int) -> None:
        self.voxels.pop((x, y, z), None)

    def box(self, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, color: str) -> None:
        """Fill inclusive axis-aligned box."""
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                for z in range(z0, z1 + 1):
                    self.voxels[(x, y, z)] = color

    def mirror_box(self, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, color: str) -> None:
        """Fill box and its X-mirrored counterpart around X=0."""
        self.box(x0, y0, z0, x1, y1, z1, color)
        self.box(-x1, y0, z0, -x0, y1, z1, color)

    def export_obj(self, model_dir: Path, name: str) -> tuple[int, tuple[float, float, float]]:
        model_dir.mkdir(parents=True, exist_ok=True)
        palette_path = model_dir / "voxel_palette.png"
        write_palette_png(palette_path)

        mtl_path = model_dir / f"{name}.mtl"
        mtl_path.write_text(
            "newmtl VoxelPalette\n"
            "Ka 1.0 1.0 1.0\n"
            "Kd 1.0 1.0 1.0\n"
            "Ks 0.05 0.05 0.05\n"
            "Ns 10.0\n"
            "map_Kd voxel_palette.png\n",
            encoding="utf-8",
        )

        xs = [p[0] for p in self.voxels]
        ys = [p[1] for p in self.voxels]
        zs = [p[2] for p in self.voxels]
        min_x, max_x = min(xs), max(xs)
        min_y, max_y = min(ys), max(ys)
        min_z, max_z = min(zs), max(zs)

        center_x = (min_x + max_x + 1) * 0.5
        center_z = (min_z + max_z + 1) * 0.5
        base_y = float(min_y)
        s = self.voxel_size

        vertices: list[tuple[float, float, float]] = []
        v_map: dict[tuple[float, float, float], int] = {}
        uvs: list[tuple[float, float]] = []
        uv_map: dict[str, int] = {}
        faces_lines: list[str] = []

        normals_lines = [f"vn {n[0]} {n[1]} {n[2]}" for n, _ in FACES]
        tri_count = 0

        # T-junction-free rectilinear axis-cut merging (preserves exact voxel look & watertight topology)
        xs_set = {min_x, max_x + 1}
        ys_set = {min_y, max_y + 1}
        zs_set = {min_z, max_z + 1}
        for x in range(min_x + 1, max_x + 1):
            if any(
                self.voxels.get((x - 1, y, z)) != self.voxels.get((x, y, z))
                for y in range(min_y, max_y + 1)
                for z in range(min_z, max_z + 1)
            ):
                xs_set.add(x)
        for y in range(min_y + 1, max_y + 1):
            if any(
                self.voxels.get((x, y - 1, z)) != self.voxels.get((x, y, z))
                for x in range(min_x, max_x + 1)
                for z in range(min_z, max_z + 1)
            ):
                ys_set.add(y)
        for z in range(min_z + 1, max_z + 1):
            if any(
                self.voxels.get((x, y, z - 1)) != self.voxels.get((x, y, z))
                for x in range(min_x, max_x + 1)
                for y in range(min_y, max_y + 1)
            ):
                zs_set.add(z)

        xs_cuts = sorted(xs_set)
        ys_cuts = sorted(ys_set)
        zs_cuts = sorted(zs_set)

        cells: dict[tuple[int, int, int], str] = {}
        for ix in range(len(xs_cuts) - 1):
            sx = xs_cuts[ix]
            for iy in range(len(ys_cuts) - 1):
                sy = ys_cuts[iy]
                for iz in range(len(zs_cuts) - 1):
                    color = self.voxels.get((sx, sy, zs_cuts[iz]))
                    if color is not None:
                        cells[(ix, iy, iz)] = color

        for (ix, iy, iz), color in cells.items():
            if color not in uv_map:
                uvs.append(color_uv(color))
                uv_map[color] = len(uvs)
            vt_idx = uv_map[color]

            for ni, (normal, corners) in enumerate(FACES, start=1):
                nx, ny, nz = ix + normal[0], iy + normal[1], iz + normal[2]
                if (nx, ny, nz) in cells:
                    continue  # Hidden-face culling!
                idxs: list[int] = []
                for cx, cy, cz in corners:
                    wx = xs_cuts[ix + cx]
                    wy = ys_cuts[iy + cy]
                    wz = zs_cuts[iz + cz]
                    world_v = (
                        round((wx - center_x) * s, 4),
                        round((wy - base_y) * s, 4),
                        round((wz - center_z) * s, 4),
                    )
                    vi = v_map.get(world_v)
                    if vi is None:
                        vertices.append(world_v)
                        vi = len(vertices)
                        v_map[world_v] = vi
                    idxs.append(vi)
                # Split quad into 2 triangles
                faces_lines.append(f"f {idxs[0]}/{vt_idx}/{ni} {idxs[1]}/{vt_idx}/{ni} {idxs[2]}/{vt_idx}/{ni}")
                faces_lines.append(f"f {idxs[0]}/{vt_idx}/{ni} {idxs[2]}/{vt_idx}/{ni} {idxs[3]}/{vt_idx}/{ni}")
                tri_count += 2

        lines = [
            f"# Voxel Dawn — {name} ({len(self.voxels)} voxels, {tri_count} tris)",
            f"mtllib {name}.mtl",
            f"o {name}",
        ]
        lines.extend(f"v {v[0]} {v[1]} {v[2]}" for v in vertices)
        lines.extend(f"vt {uv[0]:.5f} {uv[1]:.5f}" for uv in uvs)
        lines.extend(normals_lines)
        lines.append("usemtl VoxelPalette")
        lines.extend(faces_lines)

        obj_path = model_dir / f"{name}.obj"
        obj_path.write_text("\n".join(lines) + "\n", encoding="utf-8")

        dims = (
            round((max_x - min_x + 1) * s, 2),
            round((max_y - min_y + 1) * s, 2),
            round((max_z - min_z + 1) * s, 2),
        )
        return tri_count, dims


# ---------- 11 Stylized Voxel Models (front faces -Z) ----------

def make_mob_walker() -> VoxelGrid:
    g = VoxelGrid(0.45)  # 11 high -> ~5.0 studs
    # Legs & boots
    g.mirror_box(1, 0, -1, 2, 0, 1, "brown_boot")
    g.mirror_box(1, 1, 0, 2, 3, 1, "dark_slate")
    # Torso (tattered slate jacket + exposed olive chest)
    g.box(-2, 4, -1, 2, 7, 1, "slate")
    g.box(-1, 5, -1, 1, 7, -1, "zombie_green")
    g.box(-2, 4, -1, 2, 4, 1, "dark_slate")
    # Outstretched zombie arms (-Z)
    g.mirror_box(3, 6, -3, 3, 7, 0, "zombie_green")
    g.mirror_box(3, 6, 0, 3, 7, 0, "slate")
    # Head + red glowing eyes (-Z)
    g.box(-2, 8, -2, 2, 10, 1, "zombie_green")
    g.box(-2, 10, -2, 2, 10, 1, "zombie_dark")
    g.set(-1, 9, -2, "red_bright")
    g.set(1, 9, -2, "red_bright")
    return g


def make_mob_runner() -> VoxelGrid:
    g = VoxelGrid(0.44)  # 10 high -> ~4.4 studs, lean hunched sprint
    g.mirror_box(1, 0, 0, 1, 0, 2, "black")
    g.mirror_box(1, 1, 0, 1, 3, 1, "runner_dark")
    # Lean hunched torso
    g.box(-1, 4, -1, 1, 6, 0, "runner_dark")
    g.box(-1, 5, -1, 1, 6, -1, "runner_skin")
    # Forward-slashing arms
    g.mirror_box(2, 5, -3, 2, 6, -1, "runner_skin")
    # Forward-leaning head + gold eyes
    g.box(-1, 7, -2, 1, 9, 0, "runner_skin")
    g.box(-1, 9, -2, 1, 9, 0, "crimson_dark")
    g.set(-1, 8, -2, "amber")
    g.set(1, 8, -2, "amber")
    return g


def make_mob_boss_crimson_warden() -> VoxelGrid:
    g = VoxelGrid(0.62)  # 17 high -> ~10.5 studs towering boss
    # Heavy armored legs
    g.mirror_box(1, 0, -1, 3, 1, 2, "black")
    g.mirror_box(1, 2, -1, 3, 5, 1, "crimson_dark")
    g.mirror_box(2, 3, -1, 2, 4, -1, "crimson")
    # Broad torso + glowing molten core
    g.box(-4, 6, -2, 4, 11, 2, "crimson_dark")
    g.box(-3, 7, -2, 3, 10, -2, "crimson")
    g.box(-1, 8, -2, 1, 9, -2, "gold_glow")
    g.box(-4, 6, -2, 4, 6, 2, "black")
    # Massive spiked pauldrons
    g.mirror_box(4, 10, -2, 6, 12, 2, "black")
    g.mirror_box(5, 13, -1, 5, 13, 1, "red_bright")
    # Huge clawed arms
    g.mirror_box(5, 6, -3, 6, 9, 0, "crimson")
    g.mirror_box(5, 5, -4, 6, 6, -2, "black")
    # Horned crown head
    g.box(-2, 12, -2, 2, 14, 1, "crimson_dark")
    g.set(-1, 13, -2, "gold_glow")
    g.set(1, 13, -2, "gold_glow")
    g.mirror_box(2, 15, -1, 3, 16, 0, "black")
    g.mirror_box(3, 16, -1, 3, 16, 0, "amber")
    return g


def make_hero_marksman() -> VoxelGrid:
    g = VoxelGrid(0.42)  # 12 high -> ~5.0 studs
    g.mirror_box(1, 0, -1, 2, 0, 1, "brown_boot")
    g.mirror_box(1, 1, 0, 2, 3, 1, "dark_slate")
    # Navy coat + belt
    g.box(-2, 4, -1, 2, 7, 1, "navy")
    g.box(-2, 4, -1, 2, 4, 1, "wood_dark")
    g.set(0, 4, -1, "amber")
    # Crimson scarf + short back cape
    g.box(-2, 7, -1, 2, 7, 1, "crimson")
    g.box(-1, 4, 2, 1, 6, 2, "crimson")
    # Arms (right arm slightly forward for weapon)
    g.box(-3, 4, 0, -3, 7, 0, "blue")
    g.box(3, 6, -2, 3, 7, 0, "blue")
    # Head + hood + glowing cyan visor
    g.box(-2, 8, -1, 2, 10, 1, "skin")
    g.box(-2, 10, -2, 2, 11, 2, "navy")
    g.box(-2, 8, 2, 2, 10, 2, "navy")
    g.box(-1, 9, -1, 1, 9, -1, "cyan")
    return g


def make_hero_engineer() -> VoxelGrid:
    g = VoxelGrid(0.42)
    g.mirror_box(1, 0, -1, 2, 0, 1, "brown_boot")
    g.mirror_box(1, 1, 0, 2, 3, 1, "dark_slate")
    # Slate armor + amber utility belt
    g.box(-2, 4, -1, 2, 7, 1, "slate")
    g.box(-2, 4, -1, 2, 4, 1, "amber_dim")
    # Metal backpack with glowing amber energy core
    g.box(-2, 5, 2, 2, 7, 3, "iron")
    g.box(0, 6, 3, 0, 6, 3, "amber")
    g.box(-3, 4, 0, -3, 7, 0, "slate")
    g.box(3, 6, -2, 3, 7, 0, "slate")
    # Head + yellow hard hat + glowing visor
    g.box(-2, 8, -1, 2, 10, 1, "skin")
    g.box(-1, 9, -1, 1, 9, -1, "amber")
    g.box(-2, 10, -2, 2, 11, 2, "yellow")
    g.box(-2, 10, -2, 2, 10, -2, "amber_dim")
    return g


def make_hero_mech_gunner() -> VoxelGrid:
    g = VoxelGrid(0.43)
    g.mirror_box(1, 0, -1, 2, 0, 1, "black")
    g.mirror_box(1, 1, 0, 2, 3, 1, "purple_dark")
    # Armored torso + glowing violet reactor core
    g.box(-2, 4, -1, 2, 7, 1, "purple")
    g.box(0, 5, -1, 0, 6, -1, "purple_bright")
    # Heavy orange armored shoulders
    g.mirror_box(3, 6, -1, 4, 8, 1, "orange")
    g.box(-3, 4, 0, -3, 5, 0, "iron")
    g.box(3, 5, -2, 3, 6, 0, "iron")
    # Full mech helmet + cyan visor
    g.box(-2, 8, -1, 2, 11, 1, "purple_dark")
    g.box(-1, 9, -1, 1, 9, -1, "cyan")
    g.box(0, 11, -1, 0, 11, 1, "orange")
    return g


def make_wpn_voxel_rifle() -> VoxelGrid:
    g = VoxelGrid(0.28)  # 13 long -> ~3.6 studs
    # Wooden stock (+Z)
    g.box(0, 1, 3, 0, 2, 5, "wood")
    g.box(0, 0, 5, 0, 1, 5, "wood_dark")
    # Receiver
    g.box(0, 1, -2, 0, 2, 2, "dark_slate")
    g.box(0, 3, -1, 0, 3, 2, "iron")
    # Cyan glowing rail strip
    g.box(0, 2, -2, 0, 2, 1, "cyan")
    # Pistol grip & magazine
    g.box(0, -1, 1, 0, 0, 1, "black")
    g.box(0, -1, -1, 0, 0, -1, "slate")
    # Barrel & muzzle brake (-Z)
    g.box(0, 2, -6, 0, 2, -3, "iron")
    g.box(0, 2, -7, 0, 2, -7, "black")
    return g


def make_wpn_pixel_shotgun() -> VoxelGrid:
    g = VoxelGrid(0.28)  # 10 long -> ~2.8 studs
    # Timber stock
    g.box(0, 0, 3, 0, 2, 4, "wood")
    g.box(0, 0, 2, 0, 1, 2, "wood_dark")
    # Heavy receiver
    g.box(-1, 1, -1, 1, 2, 1, "iron")
    g.box(-1, 2, -1, 1, 2, 0, "orange")
    # Chunky double barrel (-Z)
    g.box(-1, 2, -5, -1, 2, -2, "dark_slate")
    g.box(1, 2, -5, 1, 2, -2, "dark_slate")
    g.box(0, 1, -4, 0, 1, -2, "wood_light")  # pump grip
    return g


def make_turret_sentry() -> VoxelGrid:
    g = VoxelGrid(0.4)  # 9 high -> ~3.6 studs
    # 4-corner tripod base
    g.box(-2, 0, -2, 2, 0, 2, "black")
    g.box(-1, 1, -1, 1, 2, 1, "dark_slate")
    g.box(-1, 3, -1, 1, 3, 1, "iron")
    # Swivel armored turret head
    g.box(-2, 4, -2, 2, 6, 2, "slate")
    g.box(-1, 7, -1, 1, 7, 1, "iron")
    # Glowing cyan sensor eye
    g.box(0, 5, -2, 0, 6, -2, "cyan")
    # Twin barrels facing -Z
    g.mirror_box(2, 5, -5, 2, 5, -2, "black")
    g.mirror_box(2, 5, -5, 2, 5, -5, "cyan_dim")
    return g


def make_dawn_beacon() -> VoxelGrid:
    g = VoxelGrid(0.48)  # 13 high -> ~6.2 studs
    # Stepped pedestal
    g.box(-3, 0, -3, 3, 1, 3, "stone_dark")
    g.box(-2, 2, -2, 2, 3, 2, "stone")
    # 4 corner brace ribs
    g.set(-2, 4, -2, "iron")
    g.set(2, 4, -2, "iron")
    g.set(-2, 4, 2, "iron")
    g.set(2, 4, 2, "iron")
    # Floating glowing amber Dawn crystal
    g.box(-1, 5, -1, 1, 10, 1, "amber")
    g.box(0, 6, -1, 0, 9, 1, "gold_glow")
    g.box(0, 11, 0, 0, 11, 0, "gold_glow")
    g.box(0, 4, 0, 0, 4, 0, "orange")
    # Crown ring cap
    g.box(-2, 12, -2, 2, 12, 2, "iron")
    g.box(-1, 12, -1, 1, 12, 1, "gold_glow")
    return g


def make_env_prop_crate() -> VoxelGrid:
    g = VoxelGrid(0.5)  # 11x8x11 -> exact 5.5 x 4.0 x 5.5 studs matching ArenaBootstrap CoverCrate
    # Solid wooden core
    g.box(-5, 0, -5, 5, 7, 5, "wood")
    # Lighter plank highlights on all 4 vertical faces & top slats (readable from Top-Down)
    for y in (2, 5):
        g.box(-4, y, -5, 4, y, -5, "wood_light")
        g.box(-4, y, 5, 4, y, 5, "wood_light")
        g.box(-5, y, -4, -5, y, 4, "wood_light")
        g.box(5, y, -4, 5, y, 4, "wood_light")
    for z in (-3, 0, 3):
        g.box(-4, 7, z, 4, 7, z, "wood_light")
    # Dark wood vertical corner posts
    for x in (-5, 5):
        for z in (-5, 5):
            g.box(x, 1, z, x, 6, z, "wood_dark")
    # Full top & bottom iron perimeter framing
    for y in (0, 7):
        g.box(-5, y, -5, 5, y, -5, "iron")
        g.box(-5, y, 5, 5, y, 5, "iron")
        g.box(-5, y, -5, -5, y, 5, "iron")
        g.box(5, y, -5, 5, y, 5, "iron")
    return g


PACKAGE_A_MODELS = {
    "mob_walker": make_mob_walker,
    "mob_runner": make_mob_runner,
    "mob_boss_crimson_warden": make_mob_boss_crimson_warden,
    "dawn_beacon": make_dawn_beacon,
    "env_prop_crate": make_env_prop_crate,
}

PACKAGE_B_MODELS = {
    "hero_marksman": make_hero_marksman,
    "hero_engineer": make_hero_engineer,
    "hero_mech_gunner": make_hero_mech_gunner,
    "wpn_voxel_rifle": make_wpn_voxel_rifle,
    "wpn_pixel_shotgun": make_wpn_pixel_shotgun,
    "turret_sentry": make_turret_sentry,
}

MODEL_BUILDERS = {**PACKAGE_A_MODELS, **PACKAGE_B_MODELS}


def generate_all_models(
    root_dir: Path, include_all: bool = False
) -> list[tuple[str, int, tuple[float, float, float]]]:
    models_root = root_dir / "assets" / "models"
    selected = MODEL_BUILDERS if include_all else PACKAGE_A_MODELS
    results: list[tuple[str, int, tuple[float, float, float]]] = []
    for name, builder in selected.items():
        grid = builder()
        tris, dims = grid.export_obj(models_root / name, name)
        results.append((name, tris, dims))
    return results


if __name__ == "__main__":
    import sys

    base = Path(__file__).resolve().parent.parent
    include_all = "--all" in sys.argv[1:]
    for model_name, tris, dims in generate_all_models(base, include_all=include_all):
        print(f"{model_name:24s} | {tris:4d} tris | size {dims[0]:.1f} x {dims[1]:.1f} x {dims[2]:.1f} studs")
