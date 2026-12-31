# Emberfall Village · V8.2 (World & Experience Polish)

Self-contained Pixel 2.5D (`16 px/stud`) hub prototype built on top of `origin/main` (`13ae601`), preserving all **7 exact `Layout.luau` sites** (`Gate`, `Fire`, `Wardrobe`, `Range`, `Guild`, `Workshop`, `Dock`) and keeping visual state strictly decoupled from gate logic (the client reads only replicated attributes `Count`, `Total`, `Deadline`, `Start`, `Mask`).

## Reproducible Build (Zero Sibling Worktree Paths)

Requires Python 3 + Pillow (`pip install pillow`) and `rojo` (via `rokit`). Run from the repo root:

```powershell
python prototypes/reach8/build.py
rojo build prototypes/reach8/generated.project.json -o prototypes/reach8/out/Emberfall-V82-QA.rbxl
```

`build.py` reads strictly relative repository inputs:
- `prototypes/reach/{atlas.png,sprites.png,rects.json,tiles.json}`
- `prototypes/reach8/art/*.png` (16 Wave 1 A-016 PNGs)
- `prototypes/reach8/art/wave2/*.png` (8 Wave 2 sprites + `ground_west.png` + `ground_east.png`)
- `assets/sprites/hero_marksman_female/chuan_80px/marksman_{front,back,front_hat,back_hat}.png`
- `tools/build_sprite_preview.py` (RLE `EditableImage` decoder)

Generated build outputs (`out/`, `generated.project.json`, `*.rbxl`, `*.rbxl.lock`, `*.zip`) are gitignored.

## V8.2 Changes & Studio Verification Summary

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
