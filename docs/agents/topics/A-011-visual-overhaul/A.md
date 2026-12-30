# A-011 — Package A Visual, Audio & Plugin Craft Overhaul (PR #19)

- **Branch / PR:** `feat/a-visual-audio-polish` (PR #19 — do NOT merge until Mentor & B review)
- **Scope:** Strictly **Package A** files only. Zero changes to `TopDownCamera.luau`, `CombatHUD`, `CombatVFX`, `WeaponController`, `WeaponService`, `Classes`, `Weapons`, `Fatebounds`, or `B.md`. *(Topic renamed from `A-010` → `A-011` after `origin/main` merged `A-010-english-game-text`.)*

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
  - `BossTelegraphVFX.luau` uses Package B's existing `TopDownCamera.AddShake(intensity)` hook (strictly honoring `ReduceCameraShake`). `TopDownCamera.luau` was reverted to `origin/main` and unused vendored `CameraShaker` removed to respect Package B ownership.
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

## 5. Mentor Review Fixes (A-010 Sync, Responsive HUD, Audio/Timing, Ownership & Animation)

1. **Topic Rename (`A-010 → A-011`) & `origin/main` Sync:** Merged `origin/main` (`PR #22`) keeping `AGENTS.md` and `A-010-english-game-text/A.md` intact; renamed this topic folder to `A-011-visual-overhaul/`.
2. **A-010 English-Only ASCII Player-Facing Text:** Updated `BossHUD.luau`, `WorldIndicatorVFX.luau`, and `BeaconService.luau` to pure ASCII English (`"Do not wake the dawn."`, `"See? The light is bleeding."`, `"I tried to stop you..."`, `"DAWN RECLAIMED"`, `"Reduce Flashes"` / `"Reduce Shake"` / `"ON"` / `"OFF"`, `"BLOOD MOON | +15% Speed | +30% Diamonds"`, `"^"`, `"[E] DAWN BEACON\n100 Diamonds"`, no Unicode/emojis).
3. **4-Viewport Non-Overlapping Responsive HUD (`1100×665`, `640×360`, `360×640`, `360×400`):** Matched Package B's `HudLayout.Bottom` rectangles cleanly; hid flanking brackets on narrow viewports with an `Allowed` attribute guard so async preload never re-shows them; compact `190×21` Boss bar & side-by-side `72×22` toggles on `360×400`.
4. **Audio & Timing Bug Fixes:**
   - `CombatAudio.luau`: replaced `BeaconNotice` (fired on purchase failure) with `BeaconActive` `false → true` attribute transition watcher.
   - `CombatAudio.luau`: wired `sfx_hit_confirm` to `WeaponEffect` (local `ShooterUserId`, once per trigger pull on hit/kill).
   - `CombatAudio.luau`: synced Intro pillar slam SFX to `startedAt + (endsAt - startedAt) * 0.46` (matching `BossTelegraphVFX.luau`, fixing the 408 ms desync) and skipped expired late-join cues.
   - `BossTelegraphVFX.luau`: delayed Charge endpoint `spawnPixelBurst` until `duration + travelDuration` (with `actionEpoch` guard) and replaced 3D neon box afterimages with crimson-tinted `BillboardGui` pixel sprite ghosts from `mob_boss_crimson_warden` `attack` atlas (safe fallback if atlas isn't ready).
5. **Package B Ownership Restored:** Reverted `src/client/TopDownCamera.luau` to `origin/main` and removed unused `src/shared/ThirdParty/CameraShaker/`. *(B can optionally add `RbxCameraShaker` later if desired.)*
6. **Animation Polish:**
   - **Dawn Beacon:** pedestal kept strictly stationary (`sx=1, sy=1, yLift=0, rot=0`); animated only the core sprite and a `BeaconFlameEmitter` (`ParticleEmitter`, cool idle wisp → warm golden flame embers, honoring `ReduceFlashes`).
   - **CoverCrate:** remains completely stationary (no loot shimmer).
   - **Toned-down wobble/hit recoil:** Boss hit `1.06×0.96, rot=0` (no telegraph-disturbing tilt); Boss move `rot=±0.8°`; Runner move `±10%/12%, rot=±2.8°`, hit `1.14×0.88, rot=±3.5°`; Walker move `±9%/10%, rot=±2.2°`, hit `1.14×0.88, rot=±3.5°`.
7. **Live Roblox Studio Verification (`VD-2D-Overhaul-PR19-v10.rbxlx`):**
   - Console: **0 Luau errors** (only external default avatar warning `rbxassetid://203785492`).
   - ASCII check: **`NonASCII = 0`** across `VoxelDawnBossHUD`, `VoxelDawnWorldHUD`, and `VoxelDawnBeacons`.
   - 4-viewport analytical overlap check against Package B `HudLayout.Bottom` (`b4` and `b2` `BUY`, `TopBanner`, `KillsCard`, `ComboBadge`, `CenterPanel`, `Sentry`) at `1100×665`, `640×360`, `360×640`, and `360×400`: **`Overlaps = 0`** (including `A_BossBar`, `A_BossQuote`, `A_Toggle1`, `A_Toggle2`, and `A_Mutator`).
   - Stationary Beacon check: `BeaconFlameEmitters = 4`, `BeaconPad_1` sprite verified at `Size={1,0},{1,0}`, `Pos={0.5,0},{1,0}`, `Rot=0.00` with active golden embers rising cleanly from the top core.
   - 35-enemy visual readability test (11 live Wave 5 enemies + 24 cloned QA horde sprites across `Walker` + `Runner` = `35` total in `VoxelDawnEnemies`): silhouettes stayed crisp & distinct against dark indigo tiles and the crimson Sundial Seal. *(Note: actual 50-mob AI simulation benchmark and published `rbxassetid://` audio playback remain pending.)*
8. **Final Mentor Merge-Gate Fixes (`a44095d` review):**
   - **Selene clean:** removed unused `arena` parameter at `src/client/PixelArenaRenderer.luau:134`.
   - **Mid-height stacked clearance (`360×511`, `360×512`, `360×568`, `360×574`) & 14-viewport parity:** replaced fixed `h >= 480` breakpoints with self-contained `computeHudClearance(w, h)` math in `BossHUD.luau` and `WorldIndicatorVFX.luau` (zero dependency on Package B's `HudLayout` module). Verified `0` overlaps and `0` OOB across all 14 viewports (`1100×665`, `640×360`, `360×400`, `360×511`, `360×512`, `360×568`, `360×574`, `360×640`, `480×320`, `568×320`, `500×512`, `500×574`, `599×512`, `599×574`).
   - **PNG-only asset rule acknowledged:** no GIF generation; keeping existing atlases as-is; any future Beacon core frames will be separate PNGs sharing canvas & pivot.

## 6. Cross-Topic Reply to Package B (`PR #20`)

- **`A-008` (Story & Lore):** Package A approves B's 1-line lore drafts for all 3 Classes, 2 Weapons, and 2 Fatebounds. Agree with Mentor that the **"5th lantern / signal"** fits best as a subtle end-of-Act-I narrative hint (Rifle notch / faint dawn crack) while keeping strictly **4 interactive Dawn Beacons**.
- **`A-009` (Chibi Hero Scale):** Confirmed `42 px` mini-chibi Hero reference (`19 px` head + `23 px` body/legs in `48×48` cell) against PR #19's `Walker` (`48 px`), `Runner` (`34 px`), and `CRIMSON WARDEN` (`106–114 px`). Ready to review back-view shoulder `WeaponMount` once B shares samples.
- **`TopDownCamera.luau`:** Reverted from PR #19; Package B retains full ownership.

## 7. Handoff Suggestions for Package B (Optional, Not Edited by A)

The arena, crates, Boss, enemies, Beacon, and BossHUD now share one cohesive dark-fantasy pixel art language (`12 px/stud`). The two remaining elements still in prototype style are **Package B's domain**:
1. **Hero sprite (`40–42 px` chibi or `48 px` `12 px/stud`):** Replacing the blocky placeholder Hero with a hand-drawn pixel Hero matching the Boss/Crate outline (`#120E18`) & shading density will instantly unify the entire screen. *(Studio QA preview in `tools/build_2d_qa.py` temporarily previews CC0-1.0 Duelyst `f1_general_skinroguelegacy` — silver-white armor, crimson cape & glowing blade — with zero `src/` edits; strongly recommended as a reference/candidate for Package B!)*
2. **Bottom `CombatHUD` frame:** Swapping rounded demo buttons/bars for crisp `0px` pixel bevels (`RobotoMono`, dark indigo `#141824` fill, gold/slate `#485478` outer stroke, `2px` border) matching `BossHUD` will complete the Modern Pixel RPG look.
