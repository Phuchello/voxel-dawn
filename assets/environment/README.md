# Voxel Dawn · Solar sanctuary

![Ember Camp layout study](camp-preview.gif)

The 60 normalized PNGs originate from the project owner's Gemini environment batch. The SHA-256 field in [sources.json](sources.json) identifies each original. The originals stay outside Git. These images have separate provenance from the older CC0 sheets. The legacy glow_pool is retained from the prior arena atlas.

| Folder | Count | Use |
| --- | ---: | --- |
| camp | 20 | Gate, Ready sockets, hearth, paving and camp structures |
| arena | 14 | Slate variations, dial, cover, beacon, brazier and ruins |
| details | 14 | Props, decals, spark and vegetation |
| stations | 8 | Class and workshop references for B |
| horizon | 4 | Background layers |

[Frame map](atlas.json) · [Runtime PNG](../sprites/package_a/atlas_env_package_a.png) · [Loop preview](motion.gif)

The 1024 × 1024 atlas contains 60 base cells, one reused glow, five composite paving cells and seven eight-frame loops at 8 FPS. Frames have transparent gutters. PNGs use 12 logical pixels per stud. Floor decals pivot at the center, props at the base. Use the frame map for new scenery. The GIFs are review files.

The arena uses the paving, solar dial, intact crate, pillar, burning bowl and two Beacon states. Damage art is reserved for breakable cover. The 576 × 456 camp composition illustrates the proposed 48 × 38 stud layout. Lobby flow, interaction prompts and the station logic are outside this art change.

## Rebuild from the repository root

```sh
npm ci --prefix tools/environment --ignore-scripts
npm run build --prefix tools/environment
node tools/environment/check.cjs
python tools/export_atlas_luau.py
stylua src/shared/Config/PixelAtlasData.luau
python tools/build_sprite_preview.py
```

The last command needs Pillow and Rojo. Open `build/VD-PixelQA.rbxlx` in Studio. Use `--wave5` for a separate Boss preview. The offline places embed images and are for local review. For a published experience upload the new environment atlas and set its ID alongside the other production sheets. The old environment ID uses different rectangles.
