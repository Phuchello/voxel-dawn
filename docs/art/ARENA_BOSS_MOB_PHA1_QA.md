# Voxel Dawn — Arena, Mob & Boss Polish (Pha 1 QA Report)

- **Branch:** `feat/a-arena-boss-mob-polish`
- **Base Commit:** `55065e1` (`Merge pull request #62 from Phuchello/feat/adaptive-quality-bench`)
- **Scope:** Package A client-only polish (`src/client/BossTelegraphVFX.luau`, `src/client/PixelSpriteRenderer.luau`, `src/client/PixelArenaRenderer.luau`)
- **Status:** Pha 1 complete (pending Mentor review; no PR, merge, upload, publish, or tag)

## 1. Untouched Hard Boundaries

- **All 11 `PixelAssetIds.luau` entries:** Untouched.
- **Arena `96×96` server colliders (`ArenaBootstrap`):** Untouched (pixel layers ride strictly on client-only visual plates with `CanCollide = false`, `CanQuery = false`, `CanTouch = false`).
- **Combat gameplay / AI / hitboxes / damage / timing:** Zero changes (`src/server/` and `src/shared/` untouched).
- **Package B, Claude worktrees, `main` (`55065e1`), `wt-emberfall-v93`, `wt-gate-slice`, Emberfall Grove:** Untouched.
- **Python procedural artwork:** Zero new artwork drawn by Python. All visual changes reuse existing clips inside `atlas_env_package_a.png`.

## 2. Summary of Pha 1 Changes

### 2.1 Combat Readability & Color Hierarchy
- **Danger Red (`#FF4048`) telegraphs preserved on all tiers:** `BossTelegraphVFX.luau` and `WolfPounceTelegraph` keep full `#FF4048` border clarity and `SurfaceGui` Charge fills across `Low / Medium / High` and even when `HideSecondaryVFX` is active.
- **Boss silhouette declutter (Eclipse Gold / Deep Violet):** Removed the 4 `BossOrbitShard` Neon cubes and their Trails in `PixelSpriteRenderer.luau`; reduced behind-body rings to `1` idle / `2` skill-P2 Eclipse Gold & Deep Violet layers; shrunk floor aura (`10.5` / `12.0`). The crimson cape, flaming scythe, and armor silhouette now separate cleanly from the floor.
- **Zero `Material.Neon` parts in `BossTelegraphVFX`:** Eliminated all Neon slab/ring flashes in favor of crisp ground fissures and crater decals (`SlamGroundFissure`, `FloorDecal_decal_slam_crater`).
- **Mob readability & hierarchy:**
  - **Pilgrims:** Capped `PilgrimHaloImg` rendering to the closest `6` + actively casting units when `> 8` Pilgrims are alive.
  - **EclipseOrb:** Removed per-orb `PointLight`s, softened Deep Violet core, disabled `Trail` on `Low`.
  - **Wolves:** Muted Deep Violet afterimages and kept Danger Red pounce lines crisp against the stone floor.

### 2.2 Arena Art Direction — Fallen Solar Sanctuary
- **Hidden raw 3D curbs:** `Curb*` and `Lip*` parts (previously untextured brown/red 3D bars framing the arena) are locally hidden and dressed with pixel-art `camp_parapet` strips along all four borders.
- **Low-contrast playable center:** Floor tint lowered (`V 26–44%`) to match Emberfall twilight blue-gray stone so hero, enemies, and telegraphs pop clearly. Outer rim breaks `12×12` repetition with `arena_worn` and `arena_crack`.
- **3-layer depth (L0 / L1 / L4):** Outer silhouette uses `distant_ruin`, `pine`, `broken_column`, `fallen_arch`, `banner_torn`, `camp_banner`, and slowly drifting `cloud_bank` billboards around the perimeter.
- **Asymmetric wear:** Varied crate tints/wear decals and subtle battle scars while keeping the center combat zone calm around the sundial seal.

### 2.3 M-001 Performance Remediation
- **Single shared `BossTelegraphVFX` scheduler:** Consolidated into one `RunService.RenderStepped` loop (`VDBossVfxConnections = 1`, active task count exposed via `VDBossVfxTasks`).
- **Unified Arena Light & Emitter Budget (`PixelArenaRenderer.luau` + `PixelSpriteRenderer.luau`):**
  - Client `PointLight` cap enforced per tier: **`Low = 3`**, **`Medium = 6`**, **`High = 10`**, **`Camp = 0`**.
  - `Shadows = false` on `Low` and `Medium`.
  - `BossBodyLight` tagged `VDArenaLightPriority = 1` so Boss remains lit on `Low`.
  - `BeaconFlameEmitter` (4 beacons) is already gated by `PixelSpriteRenderer.luau` (`Enabled = not inCamp`), shutting off cleanly in Camp alongside all 8 Arena brazier emitters and `ParallaxMotes`.
- **Accessibility respected:** `ReduceFlashes` scales down secondary brightness/rates without dimming Danger Red telegraphs; `ReduceCameraShake` remains untouched.

## 3. Visual QA Evidence

- **Sanctuary & Mixed Mobs (Before vs After High / Low):** [`arena_pha1_qa/arena_pha1_ab_sanctuary_mobs.jpg`](arena_pha1_qa/arena_pha1_ab_sanctuary_mobs.jpg) (`271.8 KB`, `1952×710`, all 6 panels inspected)
- **Boss P1 & P2 Silhouette / Telegraphs (Before vs After High / Low):** [`arena_pha1_qa/arena_pha1_ab_boss_p1_p2.jpg`](arena_pha1_qa/arena_pha1_ab_boss_p1_p2.jpg) (`291.0 KB`, `1952×710`, all 6 panels inspected)
- **Continuous Combat Demo Video (local artifact outside Git):** `arena_pha1_combat_demo.mp4` (`48.1 MB`, Phase 1 → Phase 2 transition + Danger Red telegraphs)

## 4. Before (`55065e1`) vs After (`feat/a-arena-boss-mob-polish`) Resource Audit

| Scenario | Before Lights | After Lights | Before Emitters | After Emitters | Before Neon Parts | After Neon Parts |
|---|---:|---:|---:|---:|---:|---:|
| Empty Arena (`High`) | 8 | 8 | 13 | 9 (`13` w/ 4 beacons) | — | 0 (VFX) |
| Empty Arena (`Low`) | — | 3 | — | 8 (`12` w/ 4 beacons) | — | 0 (VFX) |
| Boss P2 Dense (`High`) | 13 | 9 | 17 | 17 | 15 | 0 |
| Boss P2 Dense (`Low`) | 8 | 3 | 13 | 12 | 9 | 0 |
| **Camp (`LocationZone="Camp"`)** | **8 (leak)** | **0** | **8 (leak)** | **0** | — | **0** |

## 5. Automated Benchmark (`QACmd="Bench"`, Disposable QA Place)

- **Environment Tags:** `REAL_STUDIO_PC` (1734×804 Studio viewport), `SIMULATED_LOW_TIER` (`QAForceTier` override), `MOBILE_UNVERIFIED`, `REAL_STUDIO_2P: BLOCKED` (current MCP Studio harness runs single-client playtest only; do NOT extrapolate mobile FPS from Studio PC).
- **Console errors during runtime:** `0` Luau errors (`3` pre-existing harmless engine `rbxassetid://203785492` asset-type warnings).
- **Harness:** Disposable `VD-ArenaPha1-After.rbxl` built via `build_arena_pha1_qa.py` (`DEMO_MAX_ACTIVE_ENEMIES = 100` in temp build only; production `src/` unchanged).

### 5.1 Entity & Tier Sweep (24 / 24 Stages)

| Stage | Tier | FPS | Mean (ms) | P95 (ms) | P99 (ms) | >33.3 ms | >50 ms | AI (ms) | Lights Max | Emitters Max | VFX Conns | VFX Tasks | Mem (MB) |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| W10 | Low | 60.0 | 16.67 | 18.22 | 18.70 | 0 | 0 | 0.58 | 3 | 12 | 1 | 0 | 1541 |
| W25 | Low | 60.0 | 16.67 | 18.75 | 19.26 | 0 | 0 | 1.30 | 3 | 12 | 1 | 0 | 1532 |
| W40 | Low | 60.0 | 16.67 | 19.45 | 20.40 | 0 | 0 | 2.05 | 3 | 12 | 1 | 0 | 1532 |
| W60 | Low | 60.0 | 16.67 | 20.21 | 20.87 | 0 | 0 | 3.35 | 3 | 12 | 1 | 0 | 1525 |
| W100 | Low | 59.9 | 16.70 | 22.97 | 25.92 | 0 | 0 | 5.56 | 3 | 12 | 1 | 0 | 1481 |
| Mixed_P20_W10 | Low | 60.0 | 16.66 | 18.89 | 19.55 | 0 | 0 | 1.89 | 3 | 12 | 1 | 0 | 1226 |
| BossP1_16 | Low | 60.0 | 16.67 | 18.33 | 19.26 | 0 | 0 | 0.84 | 3 | 12 | 1 | 1 | 1216 |
| BossP2_18 | Low | 60.0 | 16.67 | 18.50 | 18.97 | 0 | 0 | 1.09 | 3 | 12 | 1 | 1 | 1217 |
| W10 | Medium | 60.0 | 16.66 | 18.33 | 19.18 | 0 | 0 | 0.58 | 6 | 13 | 1 | 0 | 1218 |
| W25 | Medium | 60.0 | 16.67 | 18.76 | 19.51 | 0 | 0 | 1.32 | 6 | 13 | 1 | 0 | 1206 |
| W40 | Medium | 59.5 | 16.81 | 19.60 | 20.12 | 1 | 1 | 2.16 | 6 | 13 | 1 | 0 | 1172 |
| W60 | Medium | 60.0 | 16.66 | 20.49 | 21.09 | 0 | 0 | 3.66 | 6 | 13 | 1 | 0 | 1112 |
| W100 | Medium | 60.0 | 16.67 | 22.50 | 23.96 | 0 | 0 | 5.28 | 6 | 13 | 1 | 0 | 1069 |
| Mixed_P20_W10 | Medium | 60.0 | 16.67 | 18.97 | 19.55 | 0 | 0 | 1.87 | 6 | 13 | 1 | 0 | 1038 |
| BossP1_16 | Medium | 60.0 | 16.66 | 18.36 | 19.04 | 0 | 0 | 0.90 | 6 | 17 | 1 | 1 | 1023 |
| BossP2_18 | Medium | 60.0 | 16.66 | 18.35 | 19.12 | 0 | 0 | 0.98 | 6 | 17 | 1 | 4 | 1021 |
| W10 | High | 60.0 | 16.67 | 18.25 | 18.62 | 0 | 0 | 0.57 | 8 | 13 | 1 | 0 | 1021 |
| W25 | High | 60.0 | 16.67 | 19.11 | 20.74 | 0 | 0 | 1.35 | 8 | 13 | 1 | 0 | 1018 |
| W40 | High | 60.0 | 16.67 | 19.75 | 20.45 | 0 | 0 | 2.11 | 8 | 13 | 1 | 0 | 992 |
| W60 | High | 60.0 | 16.66 | 20.24 | 21.23 | 0 | 0 | 3.04 | 8 | 13 | 1 | 0 | 974 |
| W100 | High | 60.0 | 16.67 | 22.06 | 23.44 | 0 | 0 | 5.18 | 8 | 13 | 1 | 0 | 956 |
| Mixed_P20_W10 | High | 60.0 | 16.67 | 19.10 | 19.67 | 0 | 0 | 1.89 | 8 | 13 | 1 | 0 | 927 |
| BossP1_16 | High | 60.0 | 16.67 | 18.40 | 18.94 | 0 | 0 | 0.89 | 9 | 17 | 1 | 4 | 891 |
| BossP2_18 | High | 60.0 | 16.66 | 18.45 | 19.49 | 0 | 0 | 0.95 | 9 | 17 | 1 | 4 | 860 |

*Note:* Initial Studio memory (`1541 MB` at `W10_Low`) declined and stabilized at `~860 MB` during steady-state playtesting. `Low` cap `<= 3`, `Medium` cap `<= 6`, `High` cap `<= 10`, and `vfxConns = 1` passed across all 24 stages.

### 5.2 Zone Lifecycle (`Camp → Arena → Camp ×5`, `High`)

| Step | Lights | Emitters | VFX Conns | VFX Tasks | Mem (MB) |
|---|---:|---:|---:|---:|---:|
| CycleStart_Arena | 9 | 16 | 1 | 6 | 860 |
| Cycle1_Camp | 0 | 0 | 1 | 0 | 856 |
| Cycle1_Arena | 9 | 17 | 1 | 0 | 852 |
| Cycle2_Camp | 0 | 0 | 1 | 0 | 853 |
| Cycle2_Arena | 9 | 17 | 1 | 0 | 853 |
| Cycle3_Camp | 0 | 0 | 1 | 0 | 854 |
| Cycle3_Arena | 9 | 17 | 1 | 0 | 856 |
| Cycle4_Camp | 0 | 0 | 1 | 0 | 859 |
| Cycle4_Arena | 9 | 17 | 1 | 0 | 861 |
| Cycle5_Camp | 0 | 0 | 1 | 0 | 861 |
| Cycle5_Arena | 9 | 17 | 1 | 1 | 862 |
| CycleEnd_Camp | 0 | 0 | 1 | 0 | 862 |

Every `Camp` step drops cleanly to `lights=0, emitters=0, vfxTasks=0`, and every `Arena` step restores cleanly with zero leak across 5 cycles.

## 6. Pha 2 Asset Gap List (Zero Python Procedural Art)

For Pha 2 visual polish, replace remaining geometric/blocky elements using verified CC0/permissive packs (license check in Pha 2 Gate A) and targeted Nano Banana assets:

### 6.1 Candidate CC0 / Permissive Packs to Evaluate in Pha 2 Gate A
- **Kenney (CC0):** `https://kenney.nl/assets` — base ruined stone / RPG dungeon trim references (verify exact pixel density before any adaptation).
- **OpenGameArt (CC0 / CC-BY check per pack):** `https://opengameart.org/` — search `32x32 pixel art dungeon ruined wall`, `mossy stone pillar top down`, `pixel art fire brazier`.
- **itch.io (license check per pack):** `https://itch.io/game-assets/tag-pixel-art` — `Cainos` (`Pixel Art Top Down - Basic` / check commercial/Roblox redistribution terms before committing), `Pixel Frog`.

### 6.2 Nano Banana Prompt Specs (Generate Individually, `12 px/stud` Arena Spec)

All prompts append the Voxel Dawn Master Style base: *handcrafted 2.5D top-down oblique pixel art, crisp square pixel grid, selective dark outlines, moonlit twilight navy/slate palette matching Emberfall, no anti-aliasing, no 3D render, no isometric diamond projection, isolated on transparent padding, nearest-neighbor cleanable.*

1. **Weathered Sanctuary Parapet & Broken Wall Corners** *(replaces blocky east/west cliff pillar overlays visible in `after_arena_high`)*
   - Target canvas: `192×64` straight modular strip + `96×96` broken corner piece.
   - Subject: Eroded blue-gray temple balustrade with cracked blocks, recessed sun-glyph relief, moss in joints, irregular top silhouette. Low contrast so combat pops in front.
2. **Twilight Valley / Abyss Horizon Backdrop Strip** *(replaces pure black sky outside distant ruins)*
   - Target canvas: `512×128` tileable horizontal strip.
   - Subject: Layered moonlit mountain ridges, collapsed aqueduct silhouettes, sparse pine treelines, deep indigo twilight haze (`#0B1020 → #192238`). Very low contrast, zero bright stars competing with projectiles.
3. **Fractured Solar Floor Tile Variants & Battle-Scar Decals**
   - Target canvas: `4×` `96×96` floor slabs + `3×` `64×64` decals.
   - Subject: Chipped slate temple flags with subtle fallen embers, arrow scuffs, dried ash smudges, and hairline cracks aligned to the `12 px/stud` grid (`V 26–44%`).
4. **Boss Phase 2 Eclipse Cleave & Crater VFX Flipbook**
   - Target canvas: `4-frame` `128×128` impact arc + `96×96` scorched crater decal.
   - Subject: High-craft Eclipse Gold edge flash dissolving into Deep Violet smoke shards (purely secondary accent; Danger Red `#FF4048` telegraph border stays crisp underneath).
5. **Wolf & Pilgrim Hit-React / Telegraph Accent Tiles**
   - Target canvas: `2×` `48×48` dust/pounce skid marks + `1×` `48×48` muted violet cast sigil.
   - Subject: Directional floor skid burst for Wolf pounce launch and subtle rune ring for Pilgrim orb casts.

## 7. Static Checks & Build Results

- `stylua --check src`: `PASS` (`EXIT 0`)
- `selene src`: `PASS` (`EXIT 0`, `0 errors, 0 warnings, 0 parse errors`)
- `rojo build default.project.json -o VoxelDawn-Pha1-ProdCheck.rbxl`: `PASS` (`EXIT 0`)
- `git diff --check`: verified before commit & after commit (`EXIT 0`)

## 8. Remaining Issues & Next Steps

1. **Real mobile device testing (`MOBILE_UNVERIFIED`):** Studio PC benchmarks cannot certify low-end Android/iOS GPU fill-rate or RAM.
2. **2-client co-op soak (`REAL_STUDIO_2P: BLOCKED`):** Current MCP Studio harness supports 1 client; real 2–4 player test needed during integration QA.
3. **Outer sky & east/west cliff overlays:** Pure black sky beyond distant ruins and blocky vertical cliff cuts flanking the east/west interior perimeter are logged for Pha 2 replacement via Section 6.2 prompts.
4. **Single `W40_Medium` transient spike (`sp33=1, sp50=1`):** Isolated 1-frame GC/Studio spike during stage switch; all other 23 stages recorded `0` spikes.
5. **11 Roblox Asset IDs:** Untouched and pending final production upload decision by project owner.
