"""Generate all Voxel Dawn Demo v0.1 starter assets (3D voxel OBJs, retro WAV SFX, 64x64 UI icons)."""

from __future__ import annotations

from pathlib import Path

from generate_sfx import generate_all_sfx
from generate_ui_icons import generate_all_icons
from generate_voxel_models import generate_all_models


def main() -> None:
    root = Path(__file__).resolve().parent.parent
    print("=== 3D Voxel Models (assets/models/) ===")
    models = generate_all_models(root)
    for name, tris, dims in models:
        print(f"  {name:24s} | {tris:4d} tris | {dims[0]:.1f} x {dims[1]:.1f} x {dims[2]:.1f} studs")

    print("\n=== Retro SFX (assets/audio/) ===")
    sfx = generate_all_sfx(root)
    for name, dur, size in sfx:
        print(f"  {name:24s} | {dur:.2f}s | {size:6d} bytes")

    print("\n=== Pixel UI Icons (assets/ui/) ===")
    icons = generate_all_icons(root)
    for name, size in icons:
        print(f"  {name:24s} | 64x64 | {size:5d} bytes")

    print(f"\nDone: {len(models)} models, {len(sfx)} SFX, {len(icons)} UI icons.")


if __name__ == "__main__":
    main()
