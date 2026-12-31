# Emberfall Village · V8.5 (Veo Pixel Flipbooks & Architectural Shadow Audit)

Self-contained Pixel 2.5D (`16 px/stud`) hub prototype built on top of `origin/main` (`13ae601`), preserving all **7 exact `Layout.luau` sites** (`Gate`, `Fire`, `Wardrobe`, `Range`, `Guild`, `Workshop`, `Dock`) and keeping visual state strictly decoupled from gate logic (the client reads only replicated attributes `Count`, `Total`, `Deadline`, `Start`, `Mask`).

## Reproducible Build (Zero Sibling Worktree Paths)

Requires Python 3 + Pillow (`pip install pillow`) and `rojo` (via `rokit`). Run from the repo root:

```powershell
python prototypes/reach8/build.py
rojo build prototypes/reach8/generated.project.json -o prototypes/reach8/out/Emberfall-V85-QA.rbxl
```

`build.py` reads strictly relative repository inputs:
- `prototypes/reach/{atlas.png,sprites.png,rects.json,tiles.json}`
- `prototypes/reach8/art/*.png` (16 Wave 1 A-016 PNGs)
- `prototypes/reach8/art/wave2/*.png` (8 Wave 2 sprites + `ground_west.png` + `ground_east.png`)
- `prototypes/reach8/art/video_loops/{waterfall,sun_gate,amber_tree}/frame_00..07.png` (3x8-frame Gemini Veo pixel flipbooks extracted by `prototypes/reach8/extract_veo_loops.py`)
- `assets/sprites/hero_marksman_female/chuan_80px/marksman_{front,back,front_hat,back_hat}.png`
- `tools/build_sprite_preview.py` (RLE `EditableImage` decoder)
- Packed V8.5 atlases: `a16_v83` (`16f`, `maxY=293` including `v85_stone_curb_v`, `v85_stone_curb_h`, `v85_ao_east`, `v85_cast_shadow`, `v85_waterline`), `a16_loops_env` (`16f`, `maxY=549`), and `a16_loops_gate` (`8f`, `maxY=483`).

Generated build outputs (`out/`, `generated.project.json`, `*.rbxl`, `*.rbxl.lock`, `*.zip`) and raw `.mp4` sources are excluded from git.

## V8.5 Veo Pixel Flipbooks & Architectural Shadow Audit (Verified in Studio)

- **3 Gemini Veo 8-frame pixel flipbooks (`extract_veo_loops.py`):**
  - `waterfall` (`112x192`, `10 FPS`): Rock and moss locked verbatim to `east_waterfall.png`; only turquoise cascades and splash foam animate.
  - `sun_gate` (`224x240`, `10 FPS`): Golden portal shimmer and rising dust motes layered behind crisp verbatim `sun_gate_stone` + `sun_gate_gold`.
  - `amber_tree` (`192x176`, `8 FPS`): Swaying golden canopy and falling leaves with trunk masked out so `a16_tree_trunk` stays rock-solid (`alpha=0.000`) while canopy keeps smooth occlusion fade (`alpha=0.450`).
- **Micro-detail architectural & directional shadow pass:**
  - Bevelled stone coping curbs (`v85_stone_curb_v`, `v85_stone_curb_h`) framing `Forge`, `GateCourt`, and `Landing` edges so raw brick faces never cut flat into grass.
  - Flanking stone stair cheeks on `ForgeStep`, `Lower`, and `Upper` staircases.
  - Eastward elevation drop-shadows (`v85_ao_east`) cast onto `y=0` grass, plus consistent SE directional cast shadows (`v85_cast_shadow`) under buildings, props, `Footbridge`, and `Dock`.
  - Delicate animated waterline foam (`v85_waterline`), `camp_tent` shifted SE clear of the `Forge` wall (`-24.0, -0.15, -1.6`), and `EastBank` cliff extended to `z=34` to seal east/south seams.
- Verified live in Studio Play: `0` Luau errors (only unrelated Roblox default sound `203785492`), all 3 flipbooks advancing frames live, and Amber Tree canopy occlusion confirmed (`a16_tree_trunk=0.000`, `v85_loop_amber_tree=0.450`).

## V8.4 Enclosed Valley & Authentic Palette Upgrades (Verified in Studio)

- **Restored `emberfall.png` palette:** Removed `EmberfallBloom` and giant V8.3 neon floor puddles; set soft twilight periwinkle fog (`36, 46, 78`), gentle `ColorCorrection` (`Contrast=0.04`, `Saturation=0.06`, `Brightness=0.01`), natural ground tint (`224, 226, 238`), and tight low-alpha `v84_soft_glow` warmth at Hearth, Forge, lanterns, and Sun Gate.
- **Animated crystalline turquoise creek:** Replaced dark navy `r_water` with a 4-frame scrolling pixel-art creek (`v84_creek_water`, `#2A769E` → `#3EA0C6` → `#6ACAE2` → `#C4F2FA`) running through a narrow channel bordered cleanly by mossy cliffs.
- **100% enclosed 4 borders (zero exposed voids):** Added tiled `16 px/stud` `meadowBank` surrounds (`NorthHillside`, `WestForestShelf`, `EastBank`, `SouthBank`, `NorthEastGorgeCover`) with dense staggered pine forests, foreground corner pine silhouettes, sealed Meadow east step corners, and Footbridge landing solidly onto the wooded East Bank.
- **Tightened camera bounds:** `(0, 68, 62)` (`FOV=23`) clamped to `X ∈ [-20, 20]`, `Z ∈ [-26.5, 10]` so no walkable tile reveals any map border.
- Verified `0` Luau errors in Studio Play console output (only unrelated Roblox default sound `203785492`).

## V8.3 Depth, Lighting & Color Upgrades (Superseded by V8.4)

- **Vibrant color grading & perspective:** `ColorCorrectionEffect` (`Contrast=0.14`, `Saturation=0.26`, `Brightness=0.03`), `BloomEffect` (`Intensity=0.28`, `Size=22`, `Threshold=0.92`), lower `42.3°` camera `(0, 60, 66)` revealing vertical cliff relief, deeper nocturnal emerald-slate ground (`168, 184, 214`), warmer `GateCourt` slate / `Forge` mahogany terraces, and midnight-teal river.
- **Layered atmospheric depth:** Cool progressive backdrop tints (`r_pine` → `r_skyline` → `r_ridge`), 7 drifting twilight valley mist ribbons (`v83_mist_band`), and dark indigo AO elevation drop-shadows (`v83_ao_strip`) beneath `GateCourt`, `Landing`, `Forge`, south cliffs, and `Dock`.
- **Dramatic ground light pools & god-rays:** Bayer-dithered warm/dawn/turquoise `SurfaceGui` light pools (`hearth`, `forge`, `stairs`, `Sun Gate`, `Outfitter`, `Guild`, `Training`, `East Waterfall`, tightened `Footbridge` abutments) + 2 diagonal volumetric dawn god-rays (`v83_godray`) streaming through the Sun Gate arch (intensifying dynamically on `Count`/`Deadline`).
- **Living water & botanical richness:** Shimmering golden lantern water reflections (`v83_water_reflect`), turquoise-white shoreline foam (`v83_shore_foam`), 6 autumn leaf carpets (`v83_leaf_carpet`), 14 gold & cyan wildflower clusters (`v83_flowers_gold`/`v83_flowers_cyan`), and 18 drifting dusk fireflies (`v83_firefly`).
- Verified `0` Luau errors in Studio Play console output (only unrelated Roblox default sound `203785492`).

## V8.2 Base Changes & Studio Verification Summary

- **Terrain, stairs & collision (`Camp.server.luau`):**
  - Kept visual stepped pixel risers (`CanCollide = false`) and added 4 seamless invisible `WedgePart` ramps (`LowerRamp`, `UpperRamp`, `ForgeRamp`, `DockRamp`).
  - Split Sun Gate collision into `GatePillarL`, `GatePillarR`, and `GateThresholdBack`, leaving the exact `6.0`-stud central archway cleanly walkable.
  - Added invisible perimeter guard rails along `GateCourt`, `Landing`, `Forge`, `Dock`, `Footbridge`, and `Meadow` shoreline edges (preserving stair & bridge mouths).
  - Verified live in Studio Play: raycast slopes exact (`Lower 0.05->1.95`, `Upper 2.05->3.95`, `Forge 0.05->1.95`, `Dock -0.05->-1.95`), `ArchCenterHit=CLEAR`, and real Humanoid `MoveTo` walked cleanly `Spawn -> Hearth -> StairFoot -> Landing -> GateCourt -> GateArch`.
- **Lighting, occlusion, env animation & Sun Gate (`World.client.luau`):**
  - Removed the flat-cut `r_ridge` sprite behind `east_waterfall` and added animated turquoise foam/spray motes flanked by pine trees.
  - Moved `a16_w2_dock_bell` to `(-4.6, -2.1, 24.0)` with `fade = false` (verified `bellAlpha=0.000`, `bellRot=2.11`), plus water ripple ring at `(-3, -3.32, 31.2)` south of the pier.
  - Added grounded contact shadows under major structures (`forge_pavilion`, `guild_hall`, `camp_tent`, `sun_gate`, `dock_bell`, `footbridge` abutments).
  - Added warm `PointLight` pools (`Shadows = false`) for Hearth, Sun Gate, Forge, braziers, lanterns, Guild windows, and Footbridge, synced to interactive `Fire` / `Workshop` / gate states.
  - Upgraded occlusion to smooth terrace-aware lerp (`math.abs(v.Y - y) < 3.5`), matching manifest alphas (verified `canopyAlpha=0.450`, `trunkAlpha=0.000`).
  - Added breeze sway on tree canopies & banners, forge ember motes, and training dummy shake/flash/sparks.
  - Added **4-Rune Ready Circle** on `GateCourt`, dynamic breach glow/motes inside the archway, and diegetic `SunGateSign` floating cleanly above the golden solar crown (`y = 25.0`, zero ray overlap).
  - Verified `0` Luau errors in Studio Play console output (only unrelated Roblox default sound `203785492`).

## Scope & Next Steps

- Does **not** modify `src/`, `default.project.json`, or any Package B files.
- Ready for Codex/Claude integration alongside the `prototypes/emberfall-gate/` server-side lobby-to-arena bridge.
- Next Package A step after hub sign-off: Arena, mobs, and Boss polish pass.
