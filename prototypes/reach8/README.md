# Emberfall Village · V8.8 (Batch 2 Part 1, Living Training/Shop & Adaptive Graphics `#62`)

Self-contained Pixel 2.5D (`16 px/stud`) hub prototype built on top of `origin/main` (`13ae601`), preserving all **7 exact `Layout.luau` sites** (`Gate`, `Fire`, `Wardrobe`, `Range`, `Guild`, `Workshop`, `Dock`) and keeping visual state strictly decoupled from gate logic (the client reads only replicated attributes `Count`, `Total`, `Deadline`, `Start`, `Mask`). Keeps commits `0b0b88d` (V8.5), `9deb587` (V8.6), and `a82fdd0` (V8.7) intact in history.

## Reproducible Build (Zero Hardcoded Personal Paths)

All Python scripts now use `--raw-dir` / env `VD_RAW_ASSET_DIR` (zero `C:\Users\...` paths). Building from committed PNGs requires only Python 3 + Pillow (`pip install pillow`) and `rojo`:

```powershell
python prototypes/reach8/generate_v86_ground.py
python prototypes/reach8/build.py
rojo build prototypes/reach8/generated.project.json -o prototypes/reach8/out/Emberfall-V88-QA.rbxl
```

To ingest the remaining 4 quota-blocked Batch 2 raw sheets with zero code changes:

```powershell
python prototypes/reach8/process_v88_batch2.py --raw-dir <folder_with_raw_images>
python prototypes/reach8/build.py
```

Packed V8.8 atlases: `world` (`106f`, `maxY=819`), `a16` (`16f`, `maxY=461`), `a16_w2` (`8f`, `maxY=355`), `a16_v83` (`16f`, `maxY=293`), `a16_v86` (`31f`, `maxY=317` — zero new atlas added!), `loops_env` (`16f`, `maxY=549`), and `loops_gate` (`8f`, `maxY=483`). `Textures.luau` totals **`14.15 MB`** (under the `15.5 MB` cap).

## V8.8 Living Village Upgrades & Adaptive Graphics `#62` (`M-001`)

- **Shipped & harmonized Batch 2 assets (`art/v88/`, `glare = 0.00%`):**
  - `ef_bldg_outfitter_shop_v01.png` (`176x144`, strict `0-deg` front-facing tailor shop with back room, cloaks, fabric bolts & warm amber window)
  - `ef_prop_training_kit_v01` → `ef_prop_target_dummy_v01.png` (`48x56`), `ef_prop_backstop_v01.png` (`64x48`), `ef_prop_fence_v01.png` (`56x36`)
  - `ef_npc_trainee_v01_f00..03.png` (`64x72 x 4f`, practices bow left and cleanly steps back when Hero enters `Range`)
- **Zero-code drop-in hooks ready for quota-blocked Batch 2 items (NO `PIL.ImageDraw` placeholders):** `ef_npc_merchant_v01`, `ef_prop_rowboat_v01`, `ef_prop_gate_ruins_kit_v01`, `ef_floor_plaza_emblem_v01`.
- **Architecture, terrain & forest polish:**
  - Packed-earth haul track linking Forge stairs `(-33,-4)` into Training Yard `(-34,6)` with barrel, coal sack & seam-breaker moss.
  - Asymmetric `GateCourt` (left ivy/rubble, right collapsed rubble + ceremonial lantern beside right Dawn Sentinel).
  - Organic **3-size pine forest clusters** (*Giant `11.5-13.0` · Mid `8.0-9.5` · Sapling `4.8-6.0`*) opening clean sightlines to Sun Gate and both `0-deg` distant cottages.
  - Staggered shoreline moss flanking South Dock pier.
- **Adaptive Graphics `#62` (`M-001` read-only contract):**
  - Reads `LocalPlayer:GetAttribute("VDGraphicsTier") or "Medium"` and listens to changes locally (never writes tier, never sends to server, zero parallel FPS monitors).
  - `LocationZone = "Arena"` pause verified live: **`Lights=0, Motes=0`** (including `forgeImpactLight` & `gateMotes`).

## V8.7 Baseline vs V8.8 Benchmark (`4s` warmup + `12s` sample, `1350x588`)

| Build | Spot | Tier | FPS | Mean ms | P95 ms | Studio MB | Lights | Motes |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| V8.7 (`a82fdd0`) | Spawn | Default | 60.0 | 16.67 | 17.71 | 1197 | 14 | 38 |
| V8.7 (`a82fdd0`) | GateCourt | Default | 59.9 | 16.69 | 17.94 | 999 | 14 | 39 |
| V8.8 | Spawn | High | 60.0 | 16.67 | 17.70 | 1903 | 15 | 40 |
| V8.8 | Spawn | Medium | 60.0 | 16.67 | 17.73 | 1843 | 15 | 26 |
| V8.8 | Spawn | Low | 60.0 | 16.67 | 18.01 | 1698 | 14 | 11 |
| V8.8 | GateCourt | High | 60.0 | 16.67 | 17.94 | 722 | 15 | 38 |
| V8.8 | GateCourt | Medium | 59.8 | 16.71 | 17.92 | 681 | 14 | 25 |
| V8.8 | GateCourt | Low | 60.0 | 16.67 | 17.85 | 664 | 13 | 12 |

*(Studio Play verified `0` Luau errors, `0` new sound errors — only unrelated default Roblox `203785492`.)*

## V8.7 Gate 0–2 Harmonized Batch 1 (Verified in Studio)

Strictly implements `docs/DESIGN_CONSTITUTION_25D.md` (`4bf1e96`) and the approved Emberfall Gate 0 Blueprint:

- **Zero `PIL.ImageDraw` placeholders:** Replaced all 6 temporary primitives with harmonized pixel art in `art/v87/` (`manifest.json`, `glare = 0.00%` across all 8 PNGs):
  - `ef_bldg_cottage_distant_v01.png` (`112x96`, strict `0-deg` front-facing roof & facade — zero isometric 45-deg twist!)
  - `ef_prop_coal_cart_v01.png` (`64x48`) & `ef_prop_firewood_stack_v01.png` (`48x32`)
  - `ef_floor_cracked_sun_inlay_v01_{dim,lit}.png` (`160x80`) & `ef_floor_stair_glyph_v01_{dim,lit}.png` (`112x32`)
  - `ef_bg_valley_vista_v01.png` (`320x160`, feathered top/left/right alpha — zero hard rectangular border!)
- **Twilight LUT Harmonization (`harmonize_v87.py`):** Pulls shadows toward `#1B2238`, normalizes near-black outlines to `#1B2030`, protects warm fire/gold emissives, and runs across `a16_w2` structures (`0.22`), `v86` ruins (`0.22`), and `v86` NPCs (`0.16`).
- **Quiet Value-Budget Ground (`V 26-44%`):** Larger calmer flagstones (`cell=13`), soft mauve-slate mortar `(96, 89, 102)`, gentle bevels (`+9/-10`) so Hero, NPCs, and Hearth fire separate cleanly in the Grayscale Squint Test.
- **3-Part Grounding Kit:** Added moss/grass seam-breakers around `distant_cottage`, `ruin_arch_l/r`, `guild_hall`, and `v86_traveler`.
- Verified live in Studio Play (`Emberfall-V87-QA.rbxl`): `stylua --check` exit `0`, `0` Luau errors, `0` new sound errors (only unrelated default Roblox `203785492`), 5 crisp `1350x588` screenshots + V8.6 vs V8.7 Color & Grayscale Squint A/B proof.

## V8.6 Hero Vertical Slice Redesign (Verified in Studio)

Directly addresses `claude/EMBERFALL-V85-ART-REVIEW.md` (items 1-6) on the primary axis `Spawn -> Amber Tree -> Hearth -> Stairs -> Sun Gate` plus adjacent Forge activity:

1. **Framing & Spawn North-Bias (`Camp.server.luau`, `World.client.luau`):** Deterministic default Spawn moved to `(-1.5, 0.1, 3.2)` slightly off-axis with subtle idle north-bias (`-4.8`) keeping identical Hero pixel scale (`FOV=23`). Toggle `DisableSpawnBias = true` for exact 1:1 V8.5 A/B comparisons.
2. **Organic Ground & 3 Transition Clusters (`generate_v86_ground.py`):** Replaced rigid `+` crossroad with warm sandstone cobble plaza, feathered hearth-to-twilight stone warmth, tapering curved side trails, layered twilight meadow grass, and 3 baked transition clusters: gnarled Amber Tree roots lifting slabs, broken mossy threshold steps, and encroaching grass/stray stepping stones. Keeps a `>=10`-stud clear north axis.
3. **Hearth Gathering Activity:** Animated hooded `v86_traveler` (`4f`) warming hands on a mossy log bench beside the campfire (clear of tree trunk), 2 swaying `v86_hanging_lantern` bough lanterns, and motivated `v86_warm_bounce` lighting.
4. **Forge Activity & Supply Lane:** Animated `v86_blacksmith` (`4f`) on a synchronized `2.0s` cycle (`raise -> strike -> white-gold flash + 6 sparks + 3D spatial clang`), relocated `camp_tent` cleanly into the west meadow pocket, and grouped `tool_rack`, `v86_coal_cart`, `v86_firewood`, and `sack` on the west supply lane.
5. **5 Depth Layers, Lore & Sequential Ready Cascade:** Ancient mossy `v86_ruin_arch_l/r`, 2 standing `v86_gate_guard` Dawn Sentinels, 2 warm-lit distant cottages (`v86_distant_cottage`), feathered Layer-5 `v86_valley_vista` behind the open Sun Gate arch, carved cracked-sun Landing medallion & stair glyphs driven sequentially (`Foot -> Landing -> Upper -> Sun Gate`) on real server `Count`/`Deadline` state (reversing cleanly on Cancel).
6. **Readable Wayfinding & Clean HUD:** Subtle cyan/ivory `v86_hero_ring` under local and teammate feet, permanent bottom `guide` bar removed, and `HideHud = true` support for pure diegetic captures.
7. **East Bank Seam Fix:** Tiled `a16_w2_cliff_east` in clean `4`-stud segments from `z=-10` to `34.6` with zero horizontal stretch.
- Verified live in Studio Play (`Emberfall-V86-QA.rbxl`): `0` Luau errors, `0` new sound errors (only unrelated default Roblox `203785492`), crisp `1350x588` A/B & vertical-axis stills, and `30.44 MB` non-black gameplay clip.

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
