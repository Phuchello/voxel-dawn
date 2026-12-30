# A-010 — Package A Visual, Audio & Plugin Craft Overhaul (PR #19)

- **Branch / PR:** `feat/a-visual-audio-polish` (PR #19 — do NOT merge until Mentor & B review)
- **Scope:** Strictly **Package A** files only. Zero changes to `CombatHUD`, `CombatVFX`, `WeaponController`, `WeaponService`, `Classes`, `Weapons`, `Fatebounds`, or `B.md`.

## 1. What Changed (and Why)

Comparing the earlier live 2D capture (`pr19_2d_studio_live.jpg`) showed three visual clashes:
1. Sci-fi orange deck stripes (`PixelFloor`) clashing with raw 3D red `Neon` Sundial rings.
2. Blocky 16×16 `Frame`-built crates clashing with hand-drawn *Duelyst* `CRIMSON WARDEN` / `Walker` / `Runner` sprites.
3. Top-mounted `BossBarContainer` overlapping the Boss's head under the `FOV = 9` 2D top-down camera.

### Upgrades Included in PR #19
- **Environment & UI Atlases (`tools/pack_env_ui_atlases.py`, `atlas_manifest.json` v1.2.0):**
  - `assets/sprites/package_a/atlas_env_package_a.png` (`512×512`, `18.4 KB`): 4 seamless `64×64` indigo temple stone tiles, carved bronze-riveted border tile, `192×192` white-alpha Dong Son × Duelyst (`f3_runes` + `f4_runes`) Ritual Sundial Seal (tints dynamically Night → Blood Moon → Dawn), `66×48` ironbound Reliquary Cover Crate (`12 px/stud` exact collider parity, zero mixels), and quantized pixel glow pools (`decals/glow`).
  - `assets/sprites/package_a/atlas_ui_package_a.png` (`512×256`, `9.7 KB`): CC0 Duelyst crimson flanking brackets (`ui/bracket_enemy`), Boss shield crest (`ui/icon_hp`), `vs_crest`, harmonized dark-gold diamond badge, and `16×16` gold-crimson filigree corners.
  - Contact sheet QA: [`docs/assets/preview_env_ui_package_a.png`](../../../assets/preview_env_ui_package_a.png).
- **`src/client/PixelArenaRenderer.luau`:**
  - Mounts tiled pixel stone floor (`SurfaceGui`, `ZOffset = -200`, `LightInfluence = 0`), rotating Ritual Sundial Seal (`ZOffset = -150`), deduplicated brazier/beacon pixel glow pools (`ZOffset = -160`, 1 per unique base), and all 4 `CoverCrate_1..4` billboard sprites (`66×48 px` → `5.5×4.0` studs, `MaxDistance = 0`, parented directly to `cratePart`).
  - Hides legacy wireframe `SundialRing*`, `SundialSpoke*`, `GridLine*`, and 3D box crates locally while keeping ALL server colliders & raycasts untouched.
  - Detects initial Blood Moon state via `Lighting.ClockTime < 0.25` for late joiners / Wave 5 QA starts.
- **`src/client/BossHUD.luau` + Flipbook 2.9.0 Story (`src/client/Stories/BossHUD.story.luau`):**
  - Repositioned `BossBarContainer` to compact bottom-center (`404×46 px`, `y = 1, -134`) directly above `CombatHUD`, symmetrically framed between the southern Reliquary Crates and 100% clear of the Boss's head.
  - Refactored `BossHUD.Mount(parent)` for both live runtime and isolated **Flipbook 2.9.0** previewing (`Phase`, `HpPercent`, `ShowIntro`, `ShowDawn`, `ReduceFlashes`).
  - Async loads CC0 Duelyst brackets, shield crest, and gold-crimson filigree corners once `atlas_ui_package_a.png` finishes preloading.
- **Game Feel & 2D Atmosphere:**
  - Vendored **`Sleitnick/RbxCameraShaker` (MIT)** into `src/shared/ThirdParty/CameraShaker/`, integrated into `TopDownCamera.ShakePreset(...)` and `BossTelegraphVFX.luau` (`Intro`, `Slam`, `Charge`, `PhaseShift`, `Death`, `Rain`), strictly honoring `ReduceCameraShake`.
  - Added **`src/client/ScreenParticle2D.luau`** (pooled 48 pixel square motes/embers/bursts) synced to Night/Blood Moon/Dawn and honoring `ReduceFlashes`.
- **Real CC0-1.0 Audio (`assets/audio/`, `1.86 MB` total `.ogg`):**
  - Replaced Python-synthesized `.wav` placeholders with 11 real Duelyst combat SFX + 3 crossfading `55s` BGM tracks (`bgm_night` ← `music_battlemap_duskfall`, `bgm_bloodmoon` ← `music_battlemap_abyssian`, `bgm_dawn` ← `music_battlemap_risensun2`).
  - Updated `SoundConfig.luau` (backwards-compatible `SoundConfig["sfx_*"]` metatable + `Music` table) and `CombatAudio.luau` (`SetMusicPhase` smooth crossfade; safely no-ops when `AssetId == ""`).
- **QA Builder:** `tools/build_2d_qa.py` builds a clean disposable `FOV = 9` 2D Wave 5 Studio test place with all 8 embedded atlases and **no** legacy sci-fi `PixelFloor.luau`.

## 2. Live Roblox Studio Verification Facts

Tested in Roblox Studio MCP on `VD-2D-Overhaul-PR19-v4.rbxlx` (local `EditableImage` preview):
- **Console:** 0 Luau errors (`[VoxelDawn][Server]` & `[VoxelDawn][Client]` ready; only Roblox's external default avatar warning `rbxassetid://203785492`).
- **Visual catches fixed during live QA:**
  1. `Enum.SizingMode.FixedSize` → `Enum.SurfaceGuiSizingMode.FixedSize`.
  2. `BossHUD` UI atlas ornaments waited asynchronously for `PixelSpriteAssets.load()`.
  3. Crate `BillboardGui.MaxDistance` `260` → `0` (high-altitude `FOV = 9` camera sits ~`330` studs away!).
  4. `SurfaceGui.ZOffset = -200` on `TempleFloorTiles` (and `-160`/`-150` on glow/seal) + `LightInfluence = 0` fixed Roblox painter-sorting that previously painted the single `96×96` floor over the northern two crates (`d = 337.6 > 332.6`) and eliminated 3D shadow banding across the stone floor.
  5. Deduplicated `PixelGlowPool` (matched `*_Base` + rounded `(X,Z)` key).
- **Verified on screen in v4:** All 4 `66×48` pixel Reliquary Cover Crates visible & symmetrical, seamless indigo temple stone floor with bronze border, rotating crimson Dong Son × Duelyst Sundial Seal, glowing top-left Dawn Beacon with pixel glow pool, `CRIMSON WARDEN` + `Walker` + `Runner` sprites, floating Blood Moon pixel embers, and bottom-center `BossHUD` with crimson brackets, crest badge & gold corners.
- **Not yet tested in production:** Uploaded `rbxassetid://` PNG/OGG playback in a published place (IDs remain `""` until team uploads), 50-Walker benchmark with `PixelArenaRenderer`, co-op 2-player sync.
- **Flipbook 2.9.0:** Confirmed `Flipbook.rbxm` (`2.23 MB`) installed at `%LOCALAPPDATA%\Roblox\Plugins`; `src/client/Stories/BossHUD.story.luau` is ready to open inside Studio's Plugins → Flipbook tab.

## 3. Update — Pro-Drawn CC0-1.0 Lore Monsters & 60 FPS "Nhún Nhún" Juice (`v1.4.0`)

Following the second round of live QA feedback (monsters should look genuinely monstrous & pro-drawn matching the Boss, and every entity should have lively bouncing idle/walk motion), updated Package A via [`tools/pack_lore_mobs_cc0.py`](../../../../tools/pack_lore_mobs_cc0.py) and `src/client/PixelSpriteRenderer.luau`:
- **`mob_walker` — *Hành Hương Nhật Thực* (`f3_curseddervish`, `CC0-1.0`, `39f`, `41.9 KB`):** Tall upright cursed solar-temple acolyte w/ gold eclipse halo, ivory-sandstone vestments & cyan spectral attack burst, lifted contrast (`68.2%` body WCAG `>=2:1` on `#1C2130`) + crisp `1px` `#0A0812` rim outline (`0.81×` → `48px`).
- **`mob_runner` — *Sói Nhật Thực* (`f6_spiritwolf`, `CC0-1.0`, `39f`, `29.9 KB`):** Sleek low luminous silver-white spirit wolf w/ floating amber-crimson eclipse orbs (`89.6%` body WCAG `>=2:1` on `#1C2130`) + crisp `1px` `#0A0812` rim outline (`1.06×` → `34px`).
- **60 FPS Feet-Anchored Squash-and-Stretch (`src/client/PixelSpriteRenderer.luau`):** Bottom-center `AnchorPoint (0.5, 1)`, per-entity random `BobPhase`, breathing squash (`idle`), bouncy hop + tilt wobble (`run`), hit recoil squash (`hit`), and shadow-disc breathing across `Walker`, `Runner`, `CRIMSON WARDEN`, and `Dawn Beacon`.
- **Verified live in Roblox Studio MCP (`VD-2D-Overhaul-PR19-v7.rbxlx`):** 0 Luau errors; 2 sequential frames confirmed organic non-lockstep bounce, wolf amber-orb attack VFX, and strong silhouette readability alongside widened separation (`SEPARATION_RADIUS = 4.6`). Contact sheet: [`docs/assets/preview_clean_mobs.png`](../../../assets/preview_clean_mobs.png).

## 4. Update — Boss `CRIMSON WARDEN` Presence, Aura & Combat VFX (`v1.4.1`)

Following the third round of live QA feedback (Boss felt faint and under-effected compared to the upgraded arena & monsters), enhanced `CRIMSON WARDEN` via [`tools/enhance_boss_presence.py`](../../../../tools/enhance_boss_presence.py), `src/client/PixelSpriteRenderer.luau`, and `src/client/BossTelegraphVFX.luau`:
- **Boss Atlas Presence (`atlas_manifest.json` v1.4.1, 0 gutter bleed, rects untouched):** Lifted gothic iron-slate armor midtones, blazed crimson cloak/scythe flames, added subtle crimson top rim-light + crisp `1px` `#0A0812` silhouette rim, and raised default scale `1.53× → 1.65×` (`~114px` / `9.5 studs`). Body WCAG `>=2:1` on `#1C2130`: `states` **`32.4% → 58.8%`**, `combat` **`65.7% → 78.2%`**. Contact sheet: [`docs/assets/preview_boss_presence.png`](../../../assets/preview_boss_presence.png).
- **Persistent Rotating Boss Eclipse Aura + Phase 1+2 Embers (`PixelSpriteRenderer.luau`):** Tracks beneath Boss feet (`ZOffset = -120`, `LightInfluence = 0`): crimson `11.5`-stud seal (`18°/s`, `Rate = 14` embers) in Phase 1 → molten gold `14.0`-stud seal (`38°/s`, `Rate = 26` embers) in Phase 2, honoring `ReduceFlashes`. Added `1.12×` impact surge on Slam/Charge beats.
- **Full Attack VFX Hookup (`PixelSpriteRenderer.luau` + `BossTelegraphVFX.luau`):**
  - `Crimson Slam` & `PhaseShift`: `explosion_big` + `impact_red_big` sprite ghosts + expanding twin crimson/gold shockwave rings.
  - `Blood Charge`: 3 staggered `fire_slash` ghosts along exact `7.2`-stud dash path.
  - `Blood Rain`: descending vertical sky-lance beams right before `blood_burst_big` detonates.
- **Verified live in Roblox Studio MCP (`VD-2D-Overhaul-PR19-v8.rbxlx`):** 0 Luau errors; 2 sequential captures confirmed crisp gleaming Boss armor/scythe, rotating Eclipse Aura Ring beneath Boss, `Crimson Slam` ring & `Blood Charge` scythe cleave arc towering cleanly above the arena.

## 5. Handoff Suggestions for Package B (Optional, Not Edited by A)

The arena, crates, Boss, enemies, Beacon, and BossHUD now share one cohesive dark-fantasy pixel art language (`12 px/stud`). The two remaining elements still in prototype style are **Package B's domain**:
1. **Hero sprite (`40–42 px` chibi or `48 px` `12 px/stud`):** Replacing the blocky placeholder Hero with a hand-drawn pixel Hero matching the Boss/Crate outline (`#120E18`) & shading density will instantly unify the entire screen. *(Studio QA preview in `tools/build_2d_qa.py` temporarily previews CC0-1.0 Duelyst `f1_general_skinroguelegacy` — silver-white armor, crimson cape & glowing blade — with zero `src/` edits; strongly recommended as a reference/candidate for Package B!)*
2. **Bottom `CombatHUD` frame:** Swapping rounded demo buttons/bars for crisp `0px` pixel bevels (`RobotoMono`, dark indigo `#141824` fill, gold/slate `#485478` outer stroke, `2px` border) matching `BossHUD` will complete the Modern Pixel RPG look.
