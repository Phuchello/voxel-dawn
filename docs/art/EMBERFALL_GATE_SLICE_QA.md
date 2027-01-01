# Emberfall — Sun Gate → Waterfall Headwaters Art Slice QA

- **Branch:** `feat/a-gate-waterfall-art-slice` (branched from untouched baseline `a70ce0b` on `feat/a-emberfall-v93-environment-rebuild`)
- **Scope:** Sun Gate → Waterfall Headwaters slice per Mentor directive `#50#issuecomment-8270282481`. Zero edits to `src/`, Package B files, Claude QA v6, Arena camera, Codex pine clusters, or `v86_warm_bounce` lines.
- **Verification tags:** `REAL_STUDIO_PC` (`1734×804`, 1 client Playtest), `SIMULATED_LOW_TIER` (`VDGraphicsTier = "Low"` on PC), `MOBILE_UNVERIFIED`, `REAL_STUDIO_2P: BLOCKED`.

## 1. Root-Cause A/B Findings

### A. Flat backdrop behind Sun Gate (`v93_valley_backdrop`, `v86_valley_vista`) & disappearing NW ruin (`dr2`)
- **Atlas rect & PNG alpha verified clean:**
  - `v93_valley_backdrop` (`v93_valley_backdrop` atlas): `[0, 0, 512, 160]`, PNG `512×160`, alpha `min=0, max=255, mean=206.6`, opaque bbox `(18, 0, 495, 159)`.
  - `v86_valley_vista` (`v9_structures` atlas): `[583, 243, 320, 160]`, PNG `320×160`, alpha `min=0, max=255, mean=185.2`, opaque bbox `(4, 3, 315, 159)`.
  - Live raycast from Gate camera confirmed `bgMid = CLEAR`, `gv = CLEAR`, `dr1 = CLEAR`; `dr2` hit only invisible `Guard_OuterN_W` (`Transparency = 1`).
- **True root cause — Roblox 3D-GUI transparent sort depth vs `ValleyFloor`:**
  - `ValleyFloor` (`pos=(0, -1, 260)`, `size=(230, 2, 190)`) used `SurfaceGui.ZOffset = -20`.
  - At Gate `(1, 6.81, 232)` (`cam=(1, 71.81, 294.01)`, `camFwd=(0, -0.73896, -0.67375)`), `ValleyFloor` effective sort depth is `75.97 - (-20) = 95.97` studs.
  - Every 3D GUI north of `Z ≈ -34` sorted **behind** `ValleyFloor` and disappeared behind meadow grass:

| Element | World Pos (x, y, z) | Gui / ZOffset | Effective Depth (studs) | vs `ValleyFloor` (`95.97`) |
| --- | --- | --- | ---: | --- |
| `dr1` (new cliff crest) | `(34.5, 7.79, 235.2)` | Billboard / `0` | `86.93` | Visible |
| `dr2` (old meadow) | `(-34.0, 4.19, 226.0)` | Billboard / `0` | `95.79` | Barely visible (`0.18` margin) |
| `dr2` (new NW terrace) | `(-15.5, 3.79, 222.8)` | Billboard / `0` | `98.24` | Occluded (hidden) |
| `V93ValleyBackdrop` (probe) | `(0, 11.25, 216.5)` | Surface / `0` | `96.97` | Occluded (hidden) |
| `V86GateVista` (probe) | `(1.5, 7.5, 218.5)` | Surface / `+1` | `97.40` | Occluded (hidden) |
| `v93_valley_backdrop` (old `a70ce0b`) | `(0, 0.19, 216.0)` | Billboard / `0` | `105.48` | Occluded (hidden) |

- **Fix:** Set `ValleyFloor.SurfaceGui.ZOffset = -120` (pushes effective sort depth to `195.97`), converted `valleyBgs` and `gateVista` to vertical `SurfaceGui` (`Face = Enum.NormalId.Back`, exact PNG aspect ratios):
  - `V93ValleyBackdrop` ×3: `bx = -64, 0, 64`, `y = 11.25`, `z = -43.5`, `Size = 72×22.5×0.06` (`3.2:1` exact), `CanvasSize = 512×160`, `ZOffset = -25`. Static-visible on `Low`; parallax (`-camOffX * 0.08`) on `Medium`/`High` with `>0.02` move guard.
  - `V86GateVista`: `x = 1.5, y = 7.5, z = -41.5`, `Size = 30×15×0.06` (`2:1` exact), `CanvasSize = 320×160`, `ZOffset = -18`.
  - Both hidden in `pauseCampForArena()` and restored in `resumeCampFromArena()`.
  - Note: an intermediate test at `z = -40.5` revealed a small dark shape peeking above the top edge (`sy = 0..22 px`); reverting to `z = -43.5` / `-41.5` eliminated it completely.

### B. Protruding horizontal stone curbs (`Forge`, `GateCourt`)
- **Cause:** `stoneCurbH`/`stoneCurbV` used `0.65`-stud thickness (`10.4 px`), hitting `math.max(16, ...)` in `floorArt` without `ClipsDescendants`, stretching the rotated `Frame` by `1.54×` outside deck edges.
- **Fix:** Added `gui.ClipsDescendants = true` in `floorArt`, standardized curb thickness to `1.0` stud (`16 px` exact), and trimmed Forge/GateCourt curb positions flush inside deck bounds (`Forge`: `x in [-39, -20], z in [-21, -7]`; `GateCourt`: `x in [-12.5, 19.0], z in [-38, -24]`).

### C. Stair cheeks cutting across `burning_bowl` flames
- **Cause:** `stairCheek` used rectangular `Part`s standing tall right beside the `burning_bowl` braziers (`bx = -7.0 / 4.2`, `z = -10.5`, width `2.8` studs).
- **Fix:** Replaced `Part` with sloped `WedgePart` aligned to `rampN` (`CFrame.Angles(0, math.pi, 0)`), and moved lower stair braziers + glows + lights outward to `bx = -7.8 / 4.8`, `z = -10.1`.

### D. `SunGateSign` covering golden Sun Emblem & duplicating idle HUD
- **Cause:** `gateSignAnchor` sat at `(1.5, 20.5, -30.9)` (directly atop the golden cracked Sun Emblem) and enabled whenever `v.Z < -12`, repeating top-left `SUN GATE / READY 0 OF 1`.
- **Fix:** Moved anchor down to `(1.5, 4.7, -26.8)`, shrank GUI to `(5.2, 0.90)`, and changed visibility to `not hideHud and not arena and (n > 0 or deadline > 0 or start > 0)`.

### E. Detached ruins & GateCourt East Wing → Waterfall Cliff gap
- **Fix:** Anchored `dr1` atop waterfall cliff crest at `(34.5, 7.0, -24.5)` (`13.5×8.6`) and `dr2` onto NW Gate terrace shoulder at `(-15.5, 3.6, -37.2)` (`13.0×8.2`). Added rocky shoulder bridging `GateCourtWing` → Waterfall Cliff using existing atlas assets (`v93_terrain_ledge` ×2, `v93_mossy_rocks` ×2, `rubble` ×1). Added zero trees near East Bridge or Eastern Cottage (`(34, 3.47, 265)` sightline preserved).

## 2. `Grove.patch` Compatibility Check
- Reference patch tested (read-only): `build/mentor-camp/prototypes/reach8/out/Grove.patch`
- Result of `git apply --check`: `EXIT 1` — `error: patch failed: prototypes/reach8/World.client.luau:976`.
- **Exact scope:** Codex's pine cluster additions (`939..970`) and all `v86_warm_bounce` lines (`1071`, etc.) were **not** touched. The single mismatch is the context block at line 976 where `burning_bowl` moved from `(-7.0 / 4.2, -10.5)` to `(-7.8 / 4.8, -10.1)` to clear the sloped `stairCheek`. Since Codex's inserted `floorFx("v86_warm_bounce", bx, ...)` already uses `bx`, rebasing that hunk is a 1-line context update.

## 3. Budget, Static Checks & Studio Runtime Metrics

### Static & Build Checks
| Check | Command / Source | Result |
| --- | --- | --- |
| Atlas build | `python prototypes/reach8/build.py` | `EXIT 0` (`7.772 MiB` / `13.223 MiB`, +0 bytes) |
| Format | `stylua --check prototypes/reach8/World.client.luau` | `EXIT 0` |
| Lint | `selene prototypes/reach8/World.client.luau` | `EXIT 0` (`0 errors, 0 warnings, 0 parse errors`) |
| Place build | `rojo build prototypes/reach8/generated.project.json -o prototypes/reach8/out/Emberfall-GateSlice-QA.rbxl` | `EXIT 0` |
| Console errors | Studio `get_console_output` (`Emberfall-GateSlice-QA.rbxl`) | `0` Luau errors (`3` pre-existing `rbxassetid://203785492` engine type warnings) |

### Texture & Runtime Budget (`REAL_STUDIO_PC` / `SIMULATED_LOW_TIER`, `1734×804`)
| Metric | Budget Limit | High (Gate / Spawn / Bridge) | Low (Gate / Spawn / Bridge) | Status |
| --- | ---: | --- | --- | --- |
| `Textures.luau` (encoded) | `<= 8.5 MiB` | `7.772 MiB` | `7.772 MiB` | PASS |
| Decoded RGBA | `<= 16.0 MiB` | `13.223 MiB` | `13.223 MiB` | PASS |
| Instances (`EmberReach`) | `<= 1,850` | `1,828` | `1,828` | PASS |
| Active PointLights | `Low <= 3` / `High <= 10` | `10` / `10` / `10` | `3` / `3` / `3` | PASS |
| Active Particles | `Low <= 8` / `High <= 40` | `39` / `40` / `40` | `8` / `8` / `8` | PASS |
| RenderStep CPU (µs) | — | `404.6` / `427.7` / `456.1` | `267.5` / `311.9` / `317.9` | PASS |
| Cold-start decode (`ms`) | — | `535.4` | `535.4` | PASS |
| Live connections | — | `14` | `14` | PASS |
| `SunGateSign.Enabled` (idle `0/1`) | `false` | `false` | `false` | PASS |

## 4. Before / After Evidence Collages (`<= 300 KB`)
- `docs/art/gate_slice_qa/gate_slice_ab_gate_low_high.jpg` — 2×2 Gate `(1, 6.81, 232)` Before (`a70ce0b`) vs After on both `High` and `Low`.
- `docs/art/gate_slice_qa/gate_slice_ab_spawn_bridge_low_high.jpg` — 2×3 Spawn `(-2.5, 3.0, 265.5)` & East Bridge `(34, 3.47, 265)` Before (`High`) vs After (`High` & `Low`).
- **Not verified in this pass:** `MOBILE_UNVERIFIED` (no real phone run), `REAL_STUDIO_2P: BLOCKED` (1-client QA place only), no PR/merge/publish performed.
