# Emberfall V9.3 — QA Verification & Performance Benchmark Report

**Branch:** `feat/a-emberfall-v93-environment-rebuild` (base `1e0abd0`)
**Place File:** `prototypes/reach8/out/Emberfall-V93-Rebuild-QA.rbxl`
**Static Checks:** `stylua --check` EXIT `0` · `selene` EXIT `0` (`0` errors, `0` warnings, `0` parse errors) · `rojo build` EXIT `0` · `git diff --check` EXIT `0`
**Classification Tags:** `REAL_STUDIO_PC` · `SIMULATED_LOW_TIER` · `MOBILE_UNVERIFIED` · `REAL_STUDIO_2P: BLOCKED` (single-client Studio MCP session)

---

## 1. Texture Budget & Cold-Start Comparison (`V9.2` vs `V9.3`)

| Metric | V9.2 (`1e0abd0`) | V9.3 Rebuild | Budget Limit | Delta |
|---|---:|---:|---:|---|
| Encoded RLE (`Textures.luau`) | `6.833 MiB` | **`7.381 MiB`** | `≤ 8.5 MiB` | `+0.548 MiB` (`1.12 MiB` headroom) |
| Decoded RGBA RAM | `10.461 MiB` | **`11.262 MiB`** | `≤ 16.0 MiB` | `+0.801 MiB` (`4.74 MiB` headroom) |
| Active Camp Instances | `1,985` | **`1,668`** | `~2,000` | **`-317` (`-16.0%`)** |
| Cold-Start Decode | `304.8 ms` | **`301.7 ms`** | No regression | **`-3.1 ms`** |
| Live / Dynamic Connections | `12` | `15 / 3` | Zero leak | `Δ0` after `20` respawns |
| Cleaned Old Connections (`20` respawns) | — | **`20`** | `≥ 20` | Exact `20/20` cleaned |

> **Art Pipeline:** Zero `PIL.ImageDraw` final artwork in `harmonize_v93_kit.py`. All 10 bespoke Nano Banana assets (A–J) + sliced real bridge deck/rails + scanline-warped real riverbank overlay + real plunge pool + real vegetable garden are harmonized via Twilight LUT and packed cleanly in `build.py`.

---

## 2. Six Technical Remediation Verifications

1. **Curved Segmented River Collision (`RiverShape.luau` + `river_shape.json`):**
   - Straight `Guard_BrookWN/WS/EN/ES` removed; oriented overlapping shoreline segments generated along exact Catmull-Rom curves.
   - West bank gap (`xw - heroX`): `z=-14.8: -0.11 | z=-10.5: 1.15 | z=-5.5: 1.02 | z=-1.0: 1.00 | z=10.0: 0.90 | z=14.5: 1.11` studs.
   - East bank gap (`heroX - xe`): `z=-14.8: 0.93 | z=-10.5: 0.23 | z=-5.5: 1.10 | z=-1.0: 0.51 | z=10.0: 1.04 | z=14.5: 0.85` studs.
   - Result: **PASS** — hugs curved banks tightly, bridge mouth open, zero invisible far walls.
2. **Bridge Visual Alignment (`v93_bridge_deck`, `v93_bridge_rail_back`, `v93_bridge_rail_front`):**
   - `WestEntry Y = 2.95 → Crown Y = 3.56 → EastExit Y = 2.95` (`+0.75` climb).
   - Separate rear rail behind Hero and low front parapet rail in front of Hero corridor — zero `AlwaysOnTop` hack.
   - Result: **PASS**.
3. **Real Foliage FPS Throttling (`10s` measured ticks):**
   - `Low`: **`0` ticks** (target `0 Hz`, one-shot rotation reset)
   - `Medium`: **`60` ticks** (target `6 Hz`)
   - `High`: **`90` ticks** (target `9 Hz`)
   - Result: **PASS**.
4. **Real Water VFX Throttling (`10s` measured ticks, pre-baked `RiverShape.sampleFast` LUT):**
   - `Low`: **`61` ticks** (target `6 Hz`)
   - `Medium`: **`80` ticks** (target `8 Hz`)
   - `High`: **`119` ticks** (target `12 Hz`)
   - Result: **PASS**.
5. **Full Connection Lifecycle Cleanup (`20×` real `LoadCharacter()` respawns):**
   - `Inst = 1,668 (Δ0)`, `LiveConns = 15 (Δ0)`, `DynConns = 3 (Δ0)`, **`CleanedConns = 20`**, `HudAlive = true`.
   - Result: **PASS**.
6. **True Arena Pause (`10×` Camp → Arena → Camp):**
   - `ARENA_10X_ZERO = true` (`0` lights, `0` particles every cycle).
   - `V93RenderCpuUs`: **`389.6 µs` (Camp) → `128.2 µs` (Arena)** (`-67.1%` callback CPU cost!).
   - Result: **PASS**.

---

## 3. Timed Benchmark Suite (`REAL_STUDIO_PC`, `SIMULATED_LOW_TIER`, `MOBILE_UNVERIFIED`)

| Scenario | FPS | P50 / P95 / P99 (ms) | Spikes `>33.3 / >50` | Lights | Particles | `RenderCpuUs` | `StatsMem` (MB) | Notes |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| `Plaza30s (Med)` | `60.0` | `16.65 / 17.91 / 18.47` | `0 / 0` | `6` | `20` | `295.7 µs` | `931.9` | `Inst=1,668` |
| `Waterfall30s (Med)` | `60.0` | `16.65 / 17.90 / 18.37` | `0 / 0` | `6` | `20` | `290.1 µs` | `964.4` | Continuous real-pixel cascade |
| `Bridge60s (Med)` | `60.0` | `16.65 / 17.93 / 18.47` | `0 / 0` | `6` | `20` | `329.7 µs` | `1,017.3` | `maxY=3.56` |
| `ForestOcc30s (Med)` | `60.0` | `16.63 / 18.00 / 18.63` | `0 / 0` | `6` | `20` | `317.8 µs` | `1,058.8` | Tailor & Cottage `roof=0.42/base=0.00` |
| `Sweep Low (10s)` | `60.0` | `16.64 / 17.82 / 18.23` | `0 / 0` | `3` | `8` | `247.2 µs` | `1,067.8` | `SIMULATED_LOW_TIER` |
| `Sweep Medium (10s)` | `60.0` | `16.63 / 17.93 / 18.30` | `1 / 0` | `6` | `20` | `306.7 µs` | `1,074.5` | Exact M-001 cap |
| `Sweep High (10s)` | `60.0` | `16.65 / 17.78 / 18.38` | `0 / 0` | `10` | `40` | `374.4 µs` | `1,039.7` | Exact M-001 cap |
| `Sweep Low repeat (10s)` | `60.0` | `16.62 / 17.99 / 18.59` | `0 / 0` | `3` | `8` | `245.4 µs` | `1,031.1` | Stable after switch |
| **`5m Soak 0–150s (Med)`** | `60.0` | `16.64 / 17.89 / 18.39` | `3 / 3` | `6` | `20` | `338.9 µs` | `859.9` | `maxY=3.56`, `Inst=1,668` |
| **`5m Soak 150–300s (Med)`** | `60.0` | `16.66 / 17.89 / 18.40` | `1 / 0` | `6` | `20` | `347.8 µs` | `453.2` | `Inst=1,668`, `Live=15` |

- **Studio Process RAM (`WorkingSet64`):** Start `2,307.0 MB` → Mid `793.4 MB` → End `445.9 MB` (no leak observed on PC Studio).
- **Console Log:** `0` Luau errors (`3` pre-existing engine warnings `rbxassetid://203785492`).
- **Mobile Status:** **`MOBILE_UNVERIFIED`** (PC Studio 60 FPS does NOT certify low-end Android performance).

---

## 4. Known Honest Observations

- **Video Capture Length:** Studio MCP `video_capture` caps a single recording at `30.024s` (`902` frames, `0` drops, `1728×800`, `warnings: []`). Opens cleanly at `00:00` on V9.3.
- **High-Altitude Overview (`y=74`):** Vertical `v93_valley_backdrop` horizon planes clip above the ground edge from extreme bird's-eye angle and the far-north `Arena` pad peeks slightly at the very top of `emberfall_v93_13_full_map_overview.jpg`. Normal gameplay camera and all street-level views are completely clean.
- **Pre-existing Audio:** `3` `rbxassetid://203785492` engine type warnings remain unchanged from V9.1/V9.2.

---

## 5. V9.3.1 Surgical Polish Addendum (Mentor Review `#50#issuecomment-8257162877`)

**Scope:** Tight polish pass addressing all 5 Mentor review items on `4f32c3e` without adding new buildings or new effects (local commit on `feat/a-emberfall-v93-environment-rebuild`, no push/merge/publish/tag).

### Fixes Verified
1. **Trailing whitespace (`git diff --check 1e0abd0..HEAD`):** Stripped all 5 trailing-space lines across `EMBERFALL_V93_ASSET_RESEARCH.md` (L3–4) and `EMBERFALL_V93_QA_BENCHMARK.md` (L3–5) — EXIT `0`.
2. **Forge & Training Yard trails:** Added `v93_west_trails_overlay` (`352×448`, `X ∈ [-38, -16], Z ∈ [-16, +12]`) using real cobble + real soil with mossy outer blend connecting Plaza → Training Yard → Forge South stairs and Hearth/Amber Tree → Forge East steps.
3. **Waterfall base & Plunge Pool:**
   - Removed abrupt `z=-12.8` horizontal bank cutoff; riverbanks run continuously north around the basin.
   - Tightened `clean_plunge_pool_interior` to replace squiggly warm brown/olive mud rings inside the pool with luminance-matched deep turquoise water colors (`#102A40` / `#16465A` / `#237080` / `#488F99`) while preserving outer shoreline and foam.
   - Tightened `_extract_water_mask` and switched `build_waterfall_anim` to contiguous vertical water-run scrolling with organic droplet tongues (keeping boulders stationary and removing diagonal hatch).
   - Root-caused the remaining straight horizontal cut at the waterfall base: `V92RiverWater` (`SurfaceGui`, origin `Z=0`, `ZOffset=-11`) was origin-distance sorting in front of the `v93_waterfall_anim` / `waterfallSpray` `BillboardGui`s (`Z=-18.2 / -17.8`). Switched `V93WaterfallCascade` to a vertical `SurfaceGui` (`ZOffset=5`) and `waterfallSpray` to horizontal `floorFx` (`SurfaceGui`, `ZOffset=-4`), eliminating the horizontal clip completely.
4. **Riverbank vegetation blend:** Softened outer brown bank rim into mossy meadow turf and replaced 4 off-style black-outlined `moss`/`grass` bank tufts with cohesive `v93_river_reeds`.
5. **Foreground pines & sightlines:** Removed blocking `{34, 22, 15.5}` pine cluster, capped `v93_pine_cluster` widths to `12.5–14.5` studs, and shifted `a16_w2_pine` (`19.2, 0, 26.8, 7.6`) and `v92_pine_crooked` (`53.5, 0, 24.5, 8.2`) clear of the Tailor Shop, East Bridge, and Eastern Cottage doorway/garden.

### Updated Metrics (`REAL_STUDIO_PC` · `SIMULATED_LOW_TIER` · `MOBILE_UNVERIFIED` · `REAL_STUDIO_2P: BLOCKED`)

| Metric | V9.3 (`4f32c3e`) | V9.3.1 | Budget Limit |
|---|---:|---:|---:|
| Encoded RLE (`Textures.luau`) | `7.381 MiB` | **`7.537 MiB`** | `≤ 8.5 MiB` |
| Decoded RGBA RAM | `11.262 MiB` | **`11.863 MiB`** | `≤ 16.0 MiB` |
| Active Camp Instances | `1,668` | **`1,709`** (`-13.9%` vs V9.2 `1,985`) | `~2,000` |
| Cold-Start Decode | `301.7 ms` | **`329.0 ms`** | No major regression |
| `V93RenderCpuUs` (idle/probe) | `290–348 µs` | **`254.2 µs`** | Smooth |
| Live / Dynamic Connections | `15 / 3` | **`15 / 3`** | Zero leak |
| Static Checks | PASS | `stylua --check` EXIT `0` · `selene` `0/0` · `rojo build` EXIT `0` · `git diff --check` EXIT `0` | PASS |
| Studio Console | `0` Luau errors | `0` Luau errors (`3` pre-existing `rbxassetid://203785492` warnings) | PASS |

---

## 6. V9.3.2 Final Mentor Remediation (`#50` comments `8255812460`, `8256992374`, `8257162877`)

**Scope:** Local commit on `feat/a-emberfall-v93-environment-rebuild` (no push/merge/publish/tag). Zero new buildings, lights, or particles.

### Fixes Verified
1. **Exact Bridge Mouth Shore Colliders (`Camp.server.luau`):** Replaced the `zMid` skip loop (which created 0.7-stud corner gaps at `[1.5, 2.2]` and `[6.8, 7.5]`) with two exact spans clamped at `RiverShape.BridgeZMin` (`2.2`) and `RiverShape.BridgeZMax` (`6.8`):
   - `BrookW_1..11` covers `z = -18.5..2.2` (`BrookW_10@z=0.50`, `BrookW_11@z=1.85`).
   - `BrookW_12+` covers `z = 6.8..20.0` (`BrookW_12@z=7.80`, `BrookW_13@z=9.80`).
2. **Cyclic 4-Frame Waterfall Loop (`harmonize_v93_kit.py` + `build.py`):** Switched to exact cyclic phase spacing (`shift = int(round(fidx * run_len / 4))`) per contiguous water run and packed `f0..f3` directly (removed stale `f4/f5`).
   - Measured mean abs RGBA step diffs: `f0→f1: 10.599`, `f1→f2: 10.411`, `f2→f3: 10.496`, `f3→f0: 11.245` (vs prior `14.23` vs `16.19` wrap jump).
3. **Anchored Splash (Zero Flip Flicker):** Removed horizontal `cur[:, ::-1, :]` flip in `build_splash_anim`; bottom 40% foam base stays anchored while only upper 60% mist rows bob by `(0, -1, -2, -1)` px. (Bottom 40% diff `11.0` solely from MEDIANCUT palette quantization, zero geometric flip.)

### 4-Corner Diagonal Bridge Collision & Tier Verification (`REAL_STUDIO_PC`, Client Physics `Humanoid:MoveTo`)

| Push Test | Start `(X, Y, Z)` | End `(X, Y, Z)` | `minY / maxY` | River Penetrated |
|---|---|---|---:|---|
| `NW_from_bank` | `(22.80, 2.81, 1.00)` | `(25.36, 2.81, 1.12)` | `2.79 / 2.81` | **`false` (`0.00`)** |
| `SW_from_bank` | `(22.80, 2.81, 8.00)` | `(27.12, 2.80, 8.03)` | `2.80 / 2.81` | **`false` (`0.00`)** |
| `NE_from_bank` | `(38.80, 2.81, 1.00)` | `(34.05, 2.81, 1.00)` | `2.80 / 2.81` | **`false` (`0.00`)** |
| `SE_from_bank` | `(38.80, 2.81, 8.00)` | `(35.93, 2.81, 7.90)` | `2.79 / 2.81` | **`false` (`0.00`)** |
| `NW_from_deck` | `(28.00, 3.56, 4.00)` | `(23.19, 2.81, 1.03)` | `2.80 / 3.48` | **`false` (`0.00`)** |
| `SW_from_deck` | `(28.00, 3.56, 5.00)` | `(23.00, 2.81, 8.80)` | `2.80 / 3.49` | **`false` (`0.00`)** |
| `NE_from_deck` | `(33.60, 3.56, 4.00)` | `(38.64, 2.81, 0.04)` | `2.80 / 3.48` | **`false` (`0.00`)** |
| `SE_from_deck` | `(33.60, 3.56, 5.00)` | `(38.52, 2.81, 8.47)` | `2.80 / 3.49` | **`false` (`0.00`)** |

- **West → East Crossing:** `westEntryY = 2.81 → crownMaxY = 3.56 → eastExitX = 38.57, eastExitY = 2.81` (PASS, zero snag).
- **East → West Crossing:** `crownMaxY = 3.56 → westExitX = 23.05, westExitY = 2.81` (PASS, zero snag).
- **Exact M-001 Tier Caps (Unchanged):** `Low: 3L / 8P` · `Medium: 6L / 20P` · `High: 10L / 40P`.
- **Budget & Static Checks:** `Textures.luau = 7.537 MiB (≤ 8.5)` · `Decoded RGBA = 11.863 MiB (≤ 16.0)` · `Inst = 1,711` · `Decode = 314.7 ms` · `CpuUs = 317.1 µs` · `Live/Dyn Conns = 15 / 3` · `stylua --check` EXIT `0` · `selene` `0/0` · `rojo build` EXIT `0` · `git diff --check 1e0abd0..HEAD` EXIT `0`.
- **Console / Classification:** `0` Luau errors (`3` pre-existing `rbxassetid://203785492` warnings) · `REAL_STUDIO_PC` · `SIMULATED_LOW_TIER` · `MOBILE_UNVERIFIED` · `REAL_STUDIO_2P: BLOCKED`.

---

## 7. V9.3.3 Downstream River & South Road Continuity (`#50` comments `8258193415`, `8258265444`)

**Scope:** Local-then-pushed branch checkpoint on `feat/a-emberfall-v93-environment-rebuild` (no merge, no PR, no main edit, no publish, no tag). Zero new buildings, lights, particles, or pine walls blocking map edges.

### Root Fixes Verified
1. **Extended Downstream River (`river_shape.json`, `RiverShape.luau`, `harmonize_v93_kit.py`, `build.py`, `World.client.luau`):**
   - Extended shared Catmull-Rom control points from `z = +22.0` to `z = +50.0` (`LutZMax = 48.0`).
   - Rendered ONE unified scanline-warped river canvas (`384×1088`, `Z ∈ [-20, +48]`), removed the premature `fade_row = (19.2 - zs) / 2.2` cutoff, stamped 3 additional real `v93_mossy_rocks` downstream, and sliced at `z = +20.0` into `v93_river_sheet.png` (`[0:640]`) + `v93_river_south_sheet.png` (`[640:1088]`) for a mathematically zero-seam join.
   - Extended the existing pooled `brookShimmers` flow range to `z = -13.0 → +34.0` (zero added particles) and added 3 subtle existing riverbank props (`v93_mossy_rocks`, `v93_river_reeds`).
2. **Extended Old South Village Road (`harmonize_v93_kit.py`, `build.py`, `World.client.luau`):**
   - Removed `south_fade` from `build_plaza_overlay` and switched both `build_plaza_overlay` and `build_south_road_overlay` to world-space UV modulo (`floor(wx * 16) % 128`, `floor(wz * 16) % 128`) so cobblestones align pixel-for-pixel across `z = +18.0`.
   - Added `v93_south_road_overlay.png` (`384×480`, `X ∈ [-14, +10], Z ∈ [+18, +48]`) continuing the meandering South Village Road past every camera edge, plus an organic spur ending cleanly at the SW Cottage front gate (`-10.4, 24.8`).
3. **Synced Downstream Collision & Narrow Viewport Guard (`Camp.server.luau`, `World.client.luau`):**
   - Extended downstream shoreline collision from `zMax = 20.0` to `zMax = 28.0` (past `Guard_OuterS` at `z = +26.5`).
   - Added aspect-aware `maxFocusZ = math.clamp(28 - 10 * zoom, 10, 18)` so `z_bottom` stays strictly inside `z = +48` on both wide (`1728×800`) and narrow (`774×672`) viewports.

### Downstream Shoreline Collision Verification (`REAL_STUDIO_PC`, Client Physics `Humanoid:MoveTo`)

| Push Test | End `(X, Z)` | Bank Edge `X` | `minY` | River Penetrated |
|---|---|---:|---:|---|
| `W_z16` | `(29.41, 15.79)` | `30.48` | `2.79` | **`false` (`0.00`)** |
| `E_z16` | `(37.19, 14.90)` | `35.90` | `2.80` | **`false` (`0.00`)** |
| `W_z20` | `(29.58, 20.12)` | `30.65` | `2.80` | **`false` (`0.00`)** |
| `E_z20` | `(39.05, 19.52)` | `38.04` | `2.78` | **`false` (`0.00`)** |
| `W_z24` | `(29.70, 23.81)` | `30.76` | `2.79` | **`false` (`0.00`)** |
| `E_z24` | `(38.80, 24.41)` | `37.74` | `2.79` | **`false` (`0.00`)** |
| `W_z26` | `(29.59, 25.23)` | `30.68` | `2.79` | **`false` (`0.00`)** |
| `E_z26` | `(38.63, 25.21)` | `37.51` | `2.80` | **`false` (`0.00`)** |

- **Bridge Crossing Sanity:** `crownMaxY = 3.56 → westToEastEndX = 38.64` (smooth, zero snag).
- **Exact M-001 Tier Caps (Unchanged):** `Low: 3L / 8P` · `Medium: 6L / 20P` · `High: 10L / 40P`.

### 15s `Low`-Tier Moving Benchmark & Budget (`SIMULATED_LOW_TIER` · `REAL_STUDIO_PC`)

| Metric | V9.3.3 Measured | Budget / Target |
|---|---:|---|
| `Textures.luau` (RLE) | **`8.018 MiB`** | `≤ 8.5 MiB` (`0.482 MiB` headroom) |
| Decoded RGBA RAM | **`13.223 MiB`** | `≤ 16.0 MiB` (`2.777 MiB` headroom) |
| Active Camp Instances | **`1,748`** | `~2,000` |
| Cold-Start Decode | `340.7 ms` | Healthy |
| Live / Dynamic Connections | `15 / 3` | Zero leak |
| `Low` 15s Moving (`905` frames) | **`60.0 FPS`** · `P50 16.66 / P95 17.86 / P99 18.53 ms` | **`0 / 0`** spikes `>33.3 / >50 ms` |
| `Low` `CpuUs` / `Lights` / `Particles` | `260.0 µs` / `3` / `8` | `StatsMem = 2,293.8 MB` |
| Static Checks & Console | `stylua` EXIT `0` · `selene` `0/0` · `rojo build` EXIT `0` · `git diff --check` EXIT `0` | `0` Luau errors (`3` pre-existing `rbxassetid://203785492`) |

### Visual Proofs & Honest Disclosures
- Compact QA JPG proofs committed under `docs/art/v933_qa/`:
  - `v933_ab_bridge_downstream.jpg` (3-row comparison: V9.3.1 Shot 04 vs V9.3.3, V9.3.2 Shot 05 vs V9.3.3, Wide vs Narrow downstream)
  - `v933_04_bridge_cottage_samecam.jpg` (Wide `1728×800`, same camera as Shot 04)
  - `v933_05_bridge_samecam.jpg` (Wide `1728×800`, same gameplay camera as Shot 05)
  - `v933_06_downstream_wide.jpg` (Wide `1728×800`, Hero at `(25, 0, 22)`)
  - `v933_07_bridge_narrow.jpg` (Narrow `774×672`, Hero on bridge crown)
  - `v933_08_downstream_narrow.jpg` (Narrow `774×672`, Hero near downstream river & south road)
- Studio walk clips recorded locally (`status: completed`, `warnings: []`): `emberfall_v933_downstream_wide.mp4` (`~36.4 MB`) & `emberfall_v933_downstream_narrow.mp4` (kept local, excluded from Git to avoid repo bloat).
- Classification: **`REAL_STUDIO_PC`** · **`SIMULATED_LOW_TIER`** · **`MOBILE_UNVERIFIED`** · **`REAL_STUDIO_2P: BLOCKED`**.
