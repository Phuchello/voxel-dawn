# Shared Modular Base Hero (`A-009` Paper-Doll 6-layer)

One shared base model built for maximum customization from a single `288×240` atlas (`6×5` cells of `48×48`, Hero height `42 px` `y=4..45`, foot anchor `(24, 46)`, rifle muzzle locked at `(44, 34)`).

![1 Shared Modular Base Hero showcase](modular_hero_showcase.png)

## Files

- `hero_base_modular_atlas.png` — `288×240` transparent PNG atlas (`6×5` cells of `48×48`).
- `modular_hero_manifest.json` — exact `ImageRectOffset` / `ImageRectSize` rects, `ZIndex` orders, foot anchor, head-bob range, muzzle coordinate, and `< 500 bytes` DataStore schema summary.
- `modular_hero_showcase.png` — 5 base bodies (`Neutral`, `Shoot`, `Hit`, `Victory`, `North`), 15 raw modular slots, and 8 live `ImageColor3`-tinted combos on the `83cef39` Night (`2×`) and Blood Moon (`1×`) arena next to `Eclipse Pilgrim` and `Eclipse Wolf` (`61×34`).
- `../wardrobe/s5_before_after_scene.png` — Sample 5 Before (`6620900`) vs After comparison at the same position and lighting (`1×`, grayscale, and `4×`).
- `../wardrobe/s5_layers_compare.png` — `3×` layer-by-layer Before vs After diff.
- `../wardrobe/s5_after_layers.png` — standalone `288×48` Sample 5 After layers (`Body`, `Outfit`, `Hair`, `Back`, `Headgear`, `Weapon`).

## Layer Order (`A-009`)

- **South (front):** `Back (1)` → `Body (2)` → `Outfit (3)` → `Hair (4)` → `Headgear (5)` → `Weapon (6)`.
- **North (back):** `Weapon (1)` → `Body (2)` → `Outfit (3)` → `Back (4)` → `Hair (5)` → `Headgear (6)`.

## Customization via Roblox `ImageColor3`

`Hair`, `Outfit`, `Back`, and `Headgear` are authored as neutral grayscale ramps with dark indigo ink outlines so Roblox can multiply-tint them to arbitrary RGB values without uploading additional PNGs:

- **Body:** 4 expressions (`Neutral`, `Shoot`, `Hit`, `Victory`) + `North` (back, no eyes). Boots use lifted warm leather/taupe rims to stay legible on dark slate floors.
- **Hair:** `Short`, `Long`, `Capped` (crown-masked for hat clearance), `North`.
- **Outfit:** `Short Jacket`, `Long Coat`, `Armor Vest`.
- **Back:** None + `Scarf Tail`, `Cape`, `Dual Pack` (rendered behind `Body` in South view so outfits stay unobstructed).
- **Headgear:** None + `Scout Cap`, `Hard Hat`, `Warden Horns` (mini Boss trophy preview).
- **Weapon:** `Voxel Rifle`, `Pixel Shotgun` (shared grip, muted gunmetal/walnut palette, muzzle locked at `(44, 34)`).

Shape combinations before RGB tinting: `3 Hair × 3 Outfit × 4 Back × 4 Headgear × 2 Weapons = 288` per expression (`1,152` across 4 expressions).

## Measured Sample 5 Visibility & Contrast

| Check | Before (`6620900`) | After (Back in front) | After (`A-009` Back behind) |
| :--- | ---: | ---: | ---: |
| Rifle muzzle (`x, y`) | `44, [33..37]` | `44, [34]` | `44, [34]` |
| Outfit visible pixels | `124 / 422` (`29.4%`) | `187 / 334` (`56.0%`) | **`250 / 334` (`74.9%`)** |
| Hidden by Weapon alone | `229 px` | `80 px` | `80 px` |
| Boots WCAG `≥ 2:1` (Night `#1E273A`) | `20.9%` (`2.04:1`) | **`84.6%` (`2.58:1`)** | **`84.6%` (`2.58:1`)** |
| Full body WCAG `≥ 2:1` (Night `#1E273A`) | `45.7%` (`4.30:1`) | **`74.8%` (`4.92:1`)** | — |

Static PNG review only. No runtime Roblox code, raycasts, or upload IDs changed in this PR.
