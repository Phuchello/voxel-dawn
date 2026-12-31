"""Self-contained Emberfall V8.2 atlas packer (Python 3 + Pillow).
Reads ONLY relative repo paths (no sibling worktree paths) and generates:
  - prototypes/reach8/out/Textures.luau
  - prototypes/reach8/out/tiles.json
  - prototypes/reach8/generated.project.json
Usage: python prototypes/reach8/build.py
"""
from __future__ import annotations

from itertools import groupby
import json
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
REACH_DIR = HERE.parent / "reach"
ART_DIR = HERE / "art"
ART_W2_DIR = ART_DIR / "wave2"
HERO_DIR = ROOT / "assets/sprites/hero_marksman_female/chuan_80px"
DECODER_SRC = ROOT / "tools/build_sprite_preview.py"
OUT_DIR = HERE / "out"

WORLD_ATLAS_KEYS = (
    "gate shutter ridge skyline pine dial hall records furnace spire bell bridge "
    "pier desk water slate brick drop wall bank awning trickle pavilion post hoist steps"
).split()

WORLD_SPRITE_KEYS = (
    "sack wardrobe camp_step camp_parapet sun_mosaic rubble gate_light pine grass ivy moss "
    "barrel camp_banner camp_tent camp_bench tool_rack anvil lamp_light fire hearth_base "
    "burning_bowl supply_crate books training_dummy ready_ring ready_lit shade blue warm "
    "cloud_bank ember_spark beacon_dark beacon_pulse forge_light"
).split()

A16_MAP = {
    "a16_tree_trunk": "amber_tree_trunk",
    "a16_tree_canopy": "amber_tree_canopy",
    "a16_gate_glow": "sun_gate_glow",
    "a16_gate_stone": "sun_gate_stone",
    "a16_gate_gold": "sun_gate_gold",
    "a16_cliff_stair_l": "cliff_stair_corner_l",
    "a16_cliff_stair_s": "cliff_stair_straight",
    "a16_cliff_stair_r": "cliff_stair_corner_r",
    "a16_cliff_forge_l": "cliff_forge_corner_l",
    "a16_cliff_forge_s": "cliff_forge_straight",
    "a16_cliff_forge_r": "cliff_forge_corner_r",
    "a16_cliff_creek_l": "cliff_creek_corner_l",
    "a16_cliff_creek_s": "cliff_creek_straight",
    "a16_cliff_creek_r": "cliff_creek_corner_r",
    "a16_outfitter_posts": "outfitter_counter_posts",
    "a16_outfitter_awning": "outfitter_awning_canopy",
}

A16_W2_MAP = {
    "a16_w2_forge_pavilion": "forge_pavilion",
    "a16_w2_guild_hall": "guild_hall",
    "a16_w2_dock_bell": "dock_bell_hoist",
    "a16_w2_footbridge": "footbridge_east",
    "a16_w2_waterfall": "east_waterfall",
    "a16_w2_camp_tent": "camp_tent",
    "a16_w2_pine": "pine_tree_hero",
    "a16_w2_cliff_east": "cliff_side_east",
}


def pack_frames(frames: list[dict], out_size: int = 1024) -> tuple[Image.Image, dict, int]:
    atlas = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    tiles: dict[str, list[list[int] | None]] = {}
    x, y, line = 1, 1, 0
    for item in sorted(frames, key=lambda f: f["h"], reverse=True):
        w, h = item["w"], item["h"]
        if x + w >= out_size:
            x = 1
            y += line + 2
            line = 0
        if y + h >= out_size:
            raise RuntimeError(f"Atlas overflow while packing {item['key']} ({w}x{h} at y={y})")
        crop = item["image"].crop((item["x"], item["y"], item["x"] + w, item["y"] + h))
        atlas.paste(crop, (x, y))
        bucket = tiles.setdefault(item["key"], [])
        while len(bucket) <= item["index"]:
            bucket.append(None)
        bucket[item["index"]] = [x, y, w, h]
        line = max(line, h)
        x += w + 2
    return atlas, tiles, y + line


def encode_rle(img: Image.Image) -> str:
    raw = img.convert("RGBA").tobytes()
    values = (int.from_bytes(raw[i : i + 4], "little") for i in range(0, len(raw), 4))
    return "".join(f"{sum(1 for _ in seq):x}:{val:x};" for val, seq in groupby(values))


def main() -> None:
    world_frames: list[dict] = []

    with Image.open(REACH_DIR / "atlas.png") as im:
        atlas_img = im.convert("RGBA")
    rects = json.loads((REACH_DIR / "rects.json").read_text(encoding="utf-8"))
    for key in WORLD_ATLAS_KEYS:
        for idx, (rx, ry, rw, rh) in enumerate(rects[key]):
            world_frames.append(
                {"key": f"r_{key}", "index": idx, "image": atlas_img, "x": rx, "y": ry, "w": rw, "h": rh}
            )

    with Image.open(REACH_DIR / "sprites.png") as im:
        sprites_img = im.convert("RGBA")
    sprite_rects = json.loads((REACH_DIR / "tiles.json").read_text(encoding="utf-8"))
    for key in WORLD_SPRITE_KEYS:
        for idx, (rx, ry, rw, rh) in enumerate(sprite_rects[key]):
            world_frames.append(
                {"key": key, "index": idx, "image": sprites_img, "x": rx, "y": ry, "w": rw, "h": rh}
            )

    for key in ("front", "back", "front_hat", "back_hat"):
        with Image.open(HERO_DIR / f"marksman_{key}.png") as im:
            h_img = im.convert("RGBA")
        world_frames.append(
            {"key": key, "index": 0, "image": h_img, "x": 0, "y": 0, "w": h_img.width, "h": h_img.height}
        )

    world_atlas, world_tiles, world_h = pack_frames(world_frames, 1024)

    a16_frames: list[dict] = []
    for key, fname in A16_MAP.items():
        with Image.open(ART_DIR / f"{fname}.png") as im:
            img = im.convert("RGBA")
        a16_frames.append({"key": key, "index": 0, "image": img, "x": 0, "y": 0, "w": img.width, "h": img.height})
    a16_atlas, a16_tiles, a16_h = pack_frames(a16_frames, 1024)

    a16_w2_frames: list[dict] = []
    for key, fname in A16_W2_MAP.items():
        with Image.open(ART_W2_DIR / f"{fname}.png") as im:
            img = im.convert("RGBA")
        a16_w2_frames.append({"key": key, "index": 0, "image": img, "x": 0, "y": 0, "w": img.width, "h": img.height})
    a16_w2_atlas, a16_w2_tiles, a16_w2_h = pack_frames(a16_w2_frames, 1024)

    with Image.open(ART_W2_DIR / "ground_west.png") as im:
        gw = im.convert("RGBA")
    with Image.open(ART_W2_DIR / "ground_east.png") as im:
        ge = im.convert("RGBA")

    assert gw.width <= 1024 and gw.height <= 1024, "ground_west exceeds EditableImage limit"
    assert ge.width <= 1024 and ge.height <= 1024, "ground_east exceeds EditableImage limit"

    decoder = DECODER_SRC.read_text(encoding="utf-8").split('DECODER = """')[1].split('"""')[0]
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    textures_luau = (
        decoder
        + f'\nadd("world",1024,1024,"{encode_rle(world_atlas)}")\n'
        + f'add("a16",1024,1024,"{encode_rle(a16_atlas)}")\n'
        + f'add("a16_w2",1024,1024,"{encode_rle(a16_w2_atlas)}")\n'
        + f'add("ground_w",{gw.width},{gw.height},"{encode_rle(gw)}")\n'
        + f'add("ground_e",{ge.width},{ge.height},"{encode_rle(ge)}")\n'
        + "return images\n"
    )
    (OUT_DIR / "Textures.luau").write_text(textures_luau, encoding="utf-8")

    all_tiles = {**world_tiles, **a16_tiles, **a16_w2_tiles}
    (OUT_DIR / "tiles.json").write_text(json.dumps(all_tiles, separators=(",", ":")), encoding="utf-8")

    project = json.loads((HERE / "reach8.project.json").read_text(encoding="utf-8"))
    project["tree"]["StarterPlayer"]["StarterPlayerScripts"]["World"]["Rects"]["$properties"]["Value"] = json.dumps(
        all_tiles, separators=(",", ":")
    )
    (HERE / "generated.project.json").write_text(json.dumps(project, indent=2), encoding="utf-8")

    print(
        f"Emberfall V8.2 build OK | world={len(world_frames)}f maxY={world_h} "
        f"| a16={len(a16_frames)}f maxY={a16_h} "
        f"| a16_w2={len(a16_w2_frames)}f maxY={a16_w2_h} "
        f"| ground_w={gw.width}x{gw.height} ground_e={ge.width}x{ge.height} "
        f"| Textures.luau={len(textures_luau) / 1_048_576:.2f} MB"
    )


if __name__ == "__main__":
    main()
