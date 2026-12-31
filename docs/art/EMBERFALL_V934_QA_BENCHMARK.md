# Emberfall V9.3.4 — World Polish & Mobile Hardening QA Report

**Branch:** `feat/a-emberfall-v93-environment-rebuild` (baseline `7aeebd9`)
**QA Place File:** `prototypes/reach8/out/Emberfall-V934-WorldPolish-QA.rbxl` (`Emberfall-V93-Rebuild-QA.rbxl` preserved untouched)
**Static Checks:** `stylua --check` EXIT `0` · `selene` EXIT `0` (`0` errors, `0` warnings, `0` parse errors) · `rojo build` EXIT `0` · `git diff --check` EXIT `0`
**Classification Tags:** `REAL_STUDIO_PC` · `REAL_STUDIO_WINDOW` · `SIMULATED_VIEWPORT_SOLVER` · `SIMULATED_LOW_TIER` · `MOBILE_UNVERIFIED` · `REAL_STUDIO_2P: BLOCKED`

---

## 1. Scope & Changed Files

- **Changed source files (Anti Emberfall prototype only — zero edits to `src/`, Package B, or Claude Gate/Roster/QA v6):**
  - `prototypes/reach8/harmonize_v93_kit.py` — Bridge cast shadow onto water (`X ∈ [25.6..36.0], Z ∈ [2.2..6.8]`, cool navy `(0.58, 0.62, 0.72)`), 4 submerged rocks + real cropped downstream foam wisps, worn soil doorsteps (Guild Hall, Tailor, SW Homestead), Forge South haul wheel-rut tracks, meadow macro tile quantized to `colors=18` (`run2=True`) reclaiming `-0.246 MiB` RLE.
  - `prototypes/reach8/build.py` — zero-byte atlas sub-rect splits (`_canopy` top `72%`, `_trunk` bottom `28%`) for tall trees (`v93_pine_cluster`, `a16_w2_pine`, `v92_pine_crooked`, `pine`).
  - `prototypes/reach8/World.client.luau` — exact 3D frustum corner ray-ground-plane Camp camera (Arena camera untouched), `BillboardGui` `UpVector`/`RightVector` 2D screen-space selective occlusion + smooth multi-layer trunk fade, rooted canopy-only staggered sway, 5 purposeful reused-kit storytelling props, staggered `reedsSway` phases, skipped redundant `PointLight.Brightness` writes.
  - `docs/art/v934_qa/*.jpg` — 4 compact visual QA proof collages (`≤ 300 KB` each).
  - `docs/art/EMBERFALL_V934_QA_BENCHMARK.md` — this report.
- **Screen Orientation Audit:** `git grep -n "ScreenOrientation" -- src/ prototypes/` returned no lock in source — therefore **both portrait and landscape orientations are supported**, and the Camp camera is hardened accordingly.

---

## 2. P0 — 10-Viewport Responsive Camera Matrix (Ray–Ground-Plane Clamped)

Camera computes exact 3D frustum corner ray intersections with `Y = 0` (`FOV = 23°`, `CAM_BASE_OFFSET = (0, 68, 62)`), caps `zoom = clamp(1.26 * H / W, 1.0, 1.55)` for portrait legibility, and re-clamps `camAt` post-lerp inside `[-108..+108] × [-88..+47]` so lag, resize, or rotation never exposes a map border.

| Viewport | Purpose | Verification Tag | `zoom` | `hitZMin` | `hitZMax` (`≤ 47.5`) | `hitXMin / hitXMax` | Hero `screenY` | Status |
|---|---|---|---:|---:|---:|---:|---:|---|
| `360×640` | Portrait phone | `SIMULATED_VIEWPORT_SOLVER` | `1.550` | `-73.48` | **`46.98`** | `-52.00 / 54.00` | `0.396–0.666` | **PASS** |
| `390×844` | Tall portrait phone | `SIMULATED_VIEWPORT_SOLVER` | `1.550` | `-73.48` | **`47.00`** | `-48.43 / 50.43` | `0.397–0.625` | **PASS** |
| `360×340` | Ultra-narrow | `SIMULATED_VIEWPORT_SOLVER` | `1.190` | `-62.28` | **`43.55`** | `-60.89 / 62.89` | `0.367–0.587` | **PASS** |
| `640×360` | Landscape phone | `SIMULATED_VIEWPORT_SOLVER` | `1.000` | `-56.37` | **`39.49`** | `-72.75 / 74.75` | `0.348–0.605` | **PASS** |
| `844×390` | Tall landscape phone | `SIMULATED_VIEWPORT_SOLVER` | `1.000` | `-56.37` | **`39.49`** | `-81.61 / 83.60` | `0.350–0.605` | **PASS** |
| `774×672` | V9.3.3 narrow ref | `SIMULATED_VIEWPORT_SOLVER` + `REAL_STUDIO_WINDOW` (`774×652`) | `1.094` | `-59.29` | **`41.49`** | `-60.89 / 62.89` | `0.353–0.595` | **PASS** |
| `1024×768` | Tablet | `SIMULATED_VIEWPORT_SOLVER` | `1.000` | `-56.37` | **`39.49`** | `-62.56 / 64.56` | `0.351–0.605` | **PASS** |
| `1366×768` | Laptop | `SIMULATED_VIEWPORT_SOLVER` + `REAL_STUDIO_WINDOW` (`1350×588`) | `1.000` | `-56.37` | **`39.49`** | `-72.77 / 74.77` | `0.346–0.605` | **PASS** |
| `1728×800` | V9.3.3 wide ref | `SIMULATED_VIEWPORT_SOLVER` | `1.000` | `-56.37` | **`39.49`** | `-81.51 / 83.51` | `0.341–0.605` | **PASS** |
| `2560×1080` | Ultrawide | `SIMULATED_VIEWPORT_SOLVER` | `1.000` | `-56.37` | **`39.49`** | `-86.33 / 88.33` | `0.363–0.605` | **PASS** |
| `454×652` | Real Studio Portrait (`H>W`) | **`REAL_STUDIO_WINDOW`** | `1.550` | — | **`46.98`** | Inside bounds | Centered safe | **PASS** |

> Tested across all 5 extreme coordinates (`South (25, 26)`, `SW (-42, 26)`, `SE (48, 26)`, `NW (-42, -35)`, `NE (48, -35)`). Proof: `docs/art/v934_qa/v934_camera_portrait_wide_narrow.jpg`.

---

## 3. P0 — Screen-Space Selective Occlusion & Multi-Layer Stacking

- **Two real defects caught & fixed during visual QA:**
  1. Switched screen-space AABB projection from world `Vector3.yAxis` to **true `BillboardGui` `cam.CFrame.UpVector` / `RightVector`** (with `12%` horizontal edge inset) so camera-facing pine clusters directly in front of Hero actually trigger fade accurately at oblique pitch.
  2. Added **smooth lower-bough/trunk fade** (`trunkRatio = 0.90` on multi-tree `v93_pine_cluster`, `0.72` on single-trunk pines) to eliminate the sharp horizontal cut line above lower branches seen in early portrait testing while keeping trunks static (zero sway).
- **A/B/C Transparency Decision (`docs/art/v934_qa/v934_occlusion_ab_compare.jpg`):**
  - `0.65` (stacked `0.76`): readable head, chest/boots slightly dimmed by dark pine texture.
  - **`0.75` single / `0.86` stacked (DEFAULT SELECTED):** razor-sharp Hero face, coat, boots & foot ring while retaining a subtle, readable ghost silhouette of the pine canopy.
  - `0.82` (stacked `0.90`): canopy almost vanishes into grass.
- **Automated Multi-Tree Stacking & Restore Check (`(18.0, 22.0) → (-2.5, 5.5)`):**
  - `fadedLayers = 4` (`v93_pine_cluster: 0.77 / 0.86`, `a16_w2_pine: 0.62 / 0.86`), **`maxFade = 0.858`**, **`stuckAfter = 0`** (full restore to solid `0.00` upon leaving).
- **7 Locations Verified:** South Pines (`(18, 22)`), Stacked Pine Cluster (`(18, 22)` + Portrait `(20, 25)`), Amber Tree (`(-15.5, -10.5)` canopy fades, trunk solid), Tailor Shop (`(13.5, 4.4)` roof fades, front solid), Eastern Cottage (`(44.5, 7.6)` roof fades, walls solid), Guild Hall (`(18.0, -17.0)` roof fades, front solid), East Bridge approaches (`(30.8, 4.5)` wide/narrow clear). Proof: `docs/art/v934_qa/v934_occlusion_locations.jpg`.
- **No `AlwaysOnTop = true` on Hero and zero neon outlines added.**

---

## 4. P0 — 3×60s Full-Route Benchmarks (`REAL_STUDIO_PC` · `SIMULATED_LOW_TIER`)

Route looped continuously for `60.0s` per tier: `Spawn (-2.5, 5.5) → Plaza (-8, -4) → Forge (-29, -12) → Sun Gate (1.5, -27) → Waterfall (24, -14) → Bridge (30.8, 4.5) → Downstream (25, 22) → South Road (1, 23) → Spawn`.

| Tier | Frames | Avg FPS | `P50 / P95 / P99` (ms) | Spikes `>33.3 / >50` | `CpuUs` | `StatsMem` (MB) | `maxL / maxP` (Cap) | `Inst` |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **V9.3.3 `Low` 15s** (ref) | `905` | `60.0` | `16.66 / 17.86 / 18.53` | `0 / 0` | `260.0 µs` | `2,293.8` | `3 / 8` (`≤ 3/8`) | `1,748` |
| **V9.3.4 `Low` 60s** | **`3,601`** | **`59.9`** | `16.65 / 17.87 / 18.46` | `2 / 1` | `335.1 µs` | `1,015.0` | **`3 / 8`** (`≤ 3/8`) | `1,802` |
| **V9.3.4 `Medium` 60s** | **`3,605`** | **`60.0`** | `16.67 / 17.87 / 18.25` | **`0 / 0`** | `376.8 µs` | `1,053.3` | **`6 / 20`** (`≤ 6/20`) | `1,802` |
| **V9.3.4 `High` 60s** | **`3,605`** | **`60.0`** | `16.67 / 17.84 / 18.33` | **`0 / 0`** | `430.6 µs` | **`994.7`** | **`10 / 40`** (`≤ 10/40`) | `1,802` |

- `StatsMem` remained flat/declining across 3 full minutes of route looping (`1,015 → 1,053 → 995 MB`, zero leak). `Live / Dyn Connections = 15 / 3`.

---

## 5. Texture Budget & Static Checks

| Metric | V9.3.3 (`7aeebd9`) | V9.3.4 | Budget Limit | Delta |
|---|---:|---:|---:|---|
| Encoded RLE (`Textures.luau`) | `8.018 MiB` | **`7.772 MiB`** | `≤ 8.5 MiB` | **`-0.246 MiB`** (`0.728 MiB` headroom) |
| Decoded RGBA RAM | `13.223 MiB` | **`13.223 MiB`** | `≤ 16.0 MiB` | `0.000 MiB` (`2.777 MiB` headroom) |
| Active Camp Instances | `1,748` | **`1,802`** | `≤ 1,850` | `+54` (split trees + 5 props) |
| Cold-Start Decode | `340.7 ms` | **`311.6 ms`** | Healthy | **`-29.1 ms`** |
| `stylua --check` / `selene` / `rojo build` / `git diff --check` | PASS | **PASS** | EXIT `0` / `0` errors | `selene`: `0` errors, `0` warnings |
| Studio Console | `0` Luau errors | **`0` Luau errors** | `0` errors | `3` pre-existing `rbxassetid://203785492` |

---

## 6. Visual Proofs & Unresolved / Untested Items

- **Committed compact QA collages (`docs/art/v934_qa/`):**
  - `v934_occlusion_ab_compare.jpg` — V9.3.3 vs `0.65` vs `0.75` (default) vs `0.82`.
  - `v934_occlusion_locations.jpg` — Amber Tree, Tailor Shop, Eastern Cottage, Guild Hall.
  - `v934_camera_portrait_wide_narrow.jpg` — Real Studio Portrait (`454×652`), Narrow (`774×652`), Wide (`1350×588`).
  - `v934_village_polish_ab.jpg` — V9.3.3 vs V9.3.4 Bridge shadow/submerged rocks/foam + Forge haul ruts/staging/doorsteps.
- **Unresolved / Explicitly Disclosed:**
  - **`MOBILE_UNVERIFIED`** — PC Studio 60 FPS does NOT certify real low-end Android hardware performance.
  - **`REAL_STUDIO_2P: BLOCKED`** — single-client Studio MCP session.
  - **Pre-existing Audio Warnings:** `3` engine warnings for `rbxassetid://203785492` (unchanged since V9.1).
  - **Local Walkthrough Video:** `emberfall_v934_walkthrough.mp4` recorded cleanly (`status: completed`, `warnings: []`), kept local and excluded from Git to avoid bloating the repository.
