"""Generate Voxel Dawn starter assets (defaults to Package A scope; pass --all for A+B)."""

from __future__ import annotations

import argparse
from pathlib import Path

from generate_sfx import generate_all_sfx
from generate_ui_icons import generate_all_icons
from generate_voxel_models import generate_all_models


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate Voxel Dawn starter assets.")
    parser.add_argument(
        "--all",
        action="store_true",
        help="Also generate optional Package B reference assets (hero_*, wpn_*, turret_*, B SFX/icons).",
    )
    args = parser.parse_args()

    root = Path(__file__).resolve().parent.parent
    scope_label = "ALL (Package A + optional Package B reference)" if args.all else "Package A only"
    print(f"Scope: {scope_label}\n")

    print("=== 3D Voxel Models (assets/models/) ===")
    models = generate_all_models(root, include_all=args.all)
    for name, tris, dims in models:
        print(f"  {name:24s} | {tris:4d} tris | {dims[0]:.1f} x {dims[1]:.1f} x {dims[2]:.1f} studs")

    print("\n=== Retro SFX (assets/audio/) ===")
    sfx = generate_all_sfx(root, include_all=args.all)
    for name, dur, size in sfx:
        print(f"  {name:24s} | {dur:.2f}s | {size:6d} bytes")

    print("\n=== Pixel UI Icons (assets/ui/) ===")
    icons = generate_all_icons(root, include_all=args.all)
    for name, size in icons:
        print(f"  {name:24s} | 64x64 | {size:5d} bytes")

    print(f"\nDone ({scope_label}): {len(models)} models, {len(sfx)} SFX, {len(icons)} UI icons.")


if __name__ == "__main__":
    main()
