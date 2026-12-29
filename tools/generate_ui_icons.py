"""Pure-Python 16x16 -> 64x64 crisp pixel-art UI icon generator for Voxel Dawn."""

from __future__ import annotations

from pathlib import Path

from png_writer import RGBA, upscale_nearest, write_png_rgba

COLORS: dict[str, RGBA] = {
    ".": (0, 0, 0, 0),
    "K": (18, 20, 28, 255),  # crisp dark outline
    "W": (244, 248, 255, 255),
    "C": (86, 218, 255, 255),
    "B": (42, 146, 212, 255),
    "D": (24, 88, 152, 255),
    "G": (106, 118, 140, 255),
    "S": (58, 66, 84, 255),
    "N": (146, 94, 58, 255),
    "U": (96, 62, 38, 255),
    "Y": (255, 224, 90, 255),
    "A": (255, 178, 56, 255),
    "O": (238, 108, 42, 255),
    "R": (228, 52, 68, 255),
    "M": (128, 24, 42, 255),
    "P": (182, 132, 255, 255),
}

SPRITES: dict[str, list[str]] = {
    "ui_diamond": [
        "................",
        "......KKKK......",
        ".....KCCCCK.....",
        "....KCCWWCCK....",
        "...KCCWWWWCCK...",
        "..KCCWWCCBBCCK..",
        "..KCCBBBBBBCCK..",
        "..KCBBBDDDBBCK..",
        "...KBBDDDDDBK...",
        "....KBDDDDBK....",
        ".....KBDDBK.....",
        "......KBBK......",
        ".......KK.......",
        "................",
        "................",
        "................",
    ],
    "ui_rifle": [
        "................",
        "................",
        "................",
        "..........KKKK..",
        "....KKKKKKKKCKK.",
        "..KKUUSSCCCCSSK.",
        ".KNNUUSSSSSSKK..",
        ".KNNUKKKGGKK....",
        "..KKKK.KGGK.....",
        ".......KSSK.....",
        "........KK......",
        "................",
        "................",
        "................",
        "................",
        "................",
    ],
    "ui_shotgun": [
        "................",
        "................",
        "................",
        "................",
        ".......KKKKKKKK.",
        "..KKKKKKGGSSOOK.",
        ".KNNNNNGGGGGKKK.",
        ".KNNUUKKAAKKKK..",
        "..KKKK..KK......",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ],
    "ui_turret": [
        "................",
        "......KKKK......",
        ".....KGGGGK.....",
        "....KGGCCGGK....",
        "....KGGWWGGKKKK.",
        "....KGGGGGGSSSK.",
        ".....KSSSSSKKK..",
        "......KSSK......",
        ".....KSSSSK.....",
        "....KSSKKSSK....",
        "...KSSK..KSSK...",
        "..KKKK....KKKK..",
        "................",
        "................",
        "................",
        "................",
    ],
    "ui_beacon": [
        ".......KK.......",
        "......KYYK......",
        ".....KAWWAK.....",
        ".....KAWWAK.....",
        ".....KYYYYK.....",
        ".....KAAAASK....",
        "....KKOOSSKK....",
        "....KSSGGSSK....",
        "...KGGGGGGGGK...",
        "...KSSSSSSSSK...",
        "..KGGGGGGGGGGK..",
        "..KKKKKKKKKKKK..",
        "................",
        "................",
        "................",
        "................",
    ],
    "ui_boss_skull": [
        "....KKKKKKKK....",
        "...KMMMMMMMMK...",
        "..KMMMRRRRMMMK..",
        ".KMMRRRRRRRRMMK.",
        ".KMRRRKMMKRRRMK.",
        ".KMRRKYYKKYYRMK.",
        ".KMRRKYYKKYYRMK.",
        "..KMRRMMMMRRMK..",
        "...KMRRKKRRMK...",
        "...KMMWKKWMMK...",
        "...KMWWWWWWMK...",
        "....KMWKWWKM....",
        "....KKKKKKKK....",
        "................",
        "................",
        "................",
    ],
    "ui_fate_split": [
        "................",
        "..........KKKK..",
        ".........KCCCK..",
        "........KCCWWK..",
        ".......KCCCKK...",
        ".KKKKKKCCCK.....",
        ".KWWWWCCCKKKKK..",
        ".KYYYYYYYYYWWK..",
        ".KWWWWCCCKKKKK..",
        ".KKKKKKCCCK.....",
        ".......KCCCKK...",
        "........KCCWWK..",
        ".........KCCCK..",
        "..........KKKK..",
        "................",
        "................",
    ],
    "ui_fate_blast": [
        ".......KK.......",
        "......KYYK..KK..",
        "..KK..KYYK.KAAK.",
        ".KAAK.KAAKKAAK..",
        "..KAAKKWWAKAK...",
        "...KAOOWWWWK....",
        ".KKKAOOWWWWAOOO.",
        "KYYYOOWWWWWAYYYK",
        ".KKKAOOWWWWAOOO.",
        "...KAOOWWWWK....",
        "..KAAKKWWAKAK...",
        ".KAAK.KAAKKAAK..",
        "..KK..KYYK.KAAK.",
        "......KYYK..KK..",
        ".......KK.......",
        "................",
    ],
}


PACKAGE_A_ICON_NAMES = ("ui_beacon", "ui_boss_skull")


def generate_all_icons(root_dir: Path, include_all: bool = False) -> list[tuple[str, int]]:
    ui_dir = root_dir / "assets" / "ui"
    selected_items = (
        SPRITES.items()
        if include_all
        else ((name, SPRITES[name]) for name in PACKAGE_A_ICON_NAMES)
    )
    results: list[tuple[str, int]] = []
    for name, rows in selected_items:
        grid: list[list[RGBA]] = []
        for r_idx in range(16):
            row_str = rows[r_idx]
            assert len(row_str) == 16, f"{name} row {r_idx} length is {len(row_str)}"
            grid.append([COLORS[ch] for ch in row_str])
        upscaled = upscale_nearest(grid, 4)  # 64x64 crisp pixel art
        path = ui_dir / f"{name}.png"
        write_png_rgba(path, 64, 64, upscaled)
        results.append((path.name, path.stat().st_size))
    return results


if __name__ == "__main__":
    import sys

    base = Path(__file__).resolve().parent.parent
    include_all = "--all" in sys.argv[1:]
    for fname, size in generate_all_icons(base, include_all=include_all):
        print(f"{fname:24s} | 64x64 | {size:5d} bytes")
