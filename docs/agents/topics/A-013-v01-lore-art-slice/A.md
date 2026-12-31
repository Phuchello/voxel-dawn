# A-013 · Nâng cấp toàn vẹn Mob (`42f/46f`), `Crimson Warden` (`90f`), Vòng Mặt Trăng & Solar Sanctuary Arena (`v2.3.0`)

- **Gói viết** — A *(nhánh art riêng **`art/a-v01-lore-animation-slice`**, tách từ `PR #19 @ ba0d509` — không đụng `#19` hay file của Gói B)*
- **Loại** — Asset PNG production + Animation + Solar Sanctuary Arena + Boss VFX + P0/P1 Fairness Fixes
- **Trạng thái** — Hoàn tất bản **`v2.3.0` (`v11`)**: `Eclipse Pilgrim 42f`, `Eclipse Wolf 46f`, `Crimson Warden 90f`, tích hợp **Solar Sanctuary Arena (`atlas_env_package_a.png` 1024×1024, 73 rects)**, giảm ~35–40% VFX trang trí thường trực + phân cấp màu chuẩn, sửa trọn **P0 hitbox Sói / dọn đạn hết wave**, bỏ bất tử mặc định trong bản QA và chuẩn hóa bàn giao/giấy phép.
- **Chờ ai** — Mentor (Codex) & Phúc review bản `v11` trước khi merge `PR #30`.
- **Phiên bản đề xuất** — v2.3.0 (`atlas_manifest.json`)
- **Bản code tham chiếu** — `origin/feat/a-visual-audio-polish @ ba0d509`

## 1. Xử lý đúng phản hồi của Phúc (bỏ hàng cũ & lỗi lệch phong cách)

1. **Bỏ hẳn Boss Duelyst cũ** (`units_boss_chaosknight`): toàn bộ `atlas_boss_crimson_warden_states.png` & `atlas_boss_crimson_warden_combat.png` cũ đã được thay thế 100%.
2. **Bỏ hẳn bộ procedural phẳng `VD-Combat-02`** (`Slam1/2`, `Charge1/2`, `Rain1/2` vẽ bằng `warden.js`): không dùng bất kỳ frame nào từ đây.
3. **Đưa 2 mob đã duyệt (`VD-Combat-01`) vào production (`1px` transparent gutter, `Scale = 1.0`, tắt giả lập nhún/giãn):**
   - `mob_walker` (`Eclipse Pilgrim`): `atlas_walker_nightfiend.png` (`512×512`, `32 frame`, `64×64`, `FeetAnchorPx = [32, 56]`, `nativeBodyHeightPx = 50`). Clips: `idle 6f @ 6fps`, `run 8f @ 9fps`, `attack 6f @ 13.04fps`, `hit 4f @ 22.22fps`, `death 8f @ 12fps`.
   - `mob_runner` (`Eclipse Wolf`): `atlas_runner_crawler.png` (`1024×512`, `32 frame`, `96×64`, `FeetAnchorPx = [47, 53]`, `nativeBodyHeightPx = 35`). Clips: `idle 6f @ 6fps`, `run 8f @ 12fps` (bám quãng đường `WalkDist` với `cycleStuds = 11.0`), `attack 6f @ 13.04fps`, `hit 4f @ 22.22fps`, `death 8f @ 12fps`.

## 2. Khử chất AI & Nâng cấp `Crimson Warden` lên 82 frame (`128×128`)

Tool tái tạo: [`tools/build_pr30_sprites.py`](../../../../tools/build_pr30_sprites.py) (chỉ xuất **PNG**, không GIF).

- **Khóa đúng 20 màu gốc** của `VD-Combat-01/Warden.png` (Redmean perceptual quantization, **không dither**) + **viền ngoài `1px` sắc nét `#0A0812`** + tách nền `#FF00FF` chống viền hồng JPEG 2 lượt + che watermark góc phải dưới.
- **Sửa lỗi AI nhảy tay ở `Blood Rain`:** lật ngang `R3` & `R4` để liêm lửa luôn cắm bên **phải** xuyên suốt cả 10 frame khi vầng nhật ấn vỡ thành mảnh bay lên trời.
- **Chuẩn hóa rim-light:** chỉ sáng viền ngoài `1–2px` & vùng năng lượng cao (`lum >= 165`), giữ nguyên giáp sắt tím đen gothic sắc nét (không bị ám màu be/vàng bệt).
- **Bảng 82 frame thực tế (`FeetAnchorPx = [64, 120]`, `Scale = 1.0`, `nativeBodyHeightPx = 114`):**

| Atlas | Kích thước | Clip | Frame | FPS | Điểm nhấn nâng cấp WOW |
| :--- | :---: | :--- | :---: | :---: | :--- |
| `atlas_boss_crimson_warden_states.png` | `1024×1024` | `idle` | 8 | 8 | Giữ nguyên bản gốc `VD-Combat-01` Phase 1 |
| | | `idle_phase2` | 8 | 8 | Giữ nguyên bản gốc Phase 2 (giáp nứt sáng vàng) |
| | | `intro` | 8 | 10 | Cột sáng đỏ-vàng xé trời + mắt chữ T rực + đáp đất cắm liêm |
| | | `phase_shift` | 8 | 12 | Nứt ấn ngực → vòng nổ mặt trời trắng-vàng → tàn lửa P2 |
| | | `death` | 10 | 10 | Khựng đòn → khuỵu gối → tan thành tro đỏ-vàng bay lên |
| `atlas_boss_crimson_warden_combat.png` | `1024×1024` | `run` | 8 | 10 | Bước nặng 2 nhịp + tia lửa dậm chân (`WalkDist`, `cycleStuds = 16`) |
| | | `slam` | 12 | 14 | F5 tụ lực đỉnh đầu → **F6 impact flash** (tự bỏ qua khi `ReduceFlashes`) → F7 vệt chém đỏ → F8 nứt đất nổ ngang |
| | | `charge_windup` | 10 | 14 | F1–F3 nén lực/chớp mắt → F4–F6 loop lao vạch tốc độ → F7–F8 phanh trượt tóe lửa |
| | | `rain_windup` | 10 | 12 | Cắm liêm bên phải + nứt nhật ấn → loop vỡ hào quang dẫn sét |

Xem ảnh đối chiếu đầy đủ (`#1C2130`, `1×`, kiểm chứng không bleed gutter & không cắt vũ khí): [`docs/assets/preview_pr30_warden_deai_sheets.png`](../../../assets/preview_pr30_warden_deai_sheets.png).

## 3. Hoàn thiện `PixelSpriteRenderer.luau` & `BossTelegraphVFX.luau`

- **Tắt hoàn toàn bounce/squash/stretch giả** (`sx=1, sy=1, yLift=0, rot=0`) cho `Pilgrim`, `Wolf`, và `Crimson Warden` vì cả 3 đã có frame animation riêng.
- **Micro-hitstop chỉ trên sprite Boss** (`50ms` khi Slam chạm đất nếu tắt `ReduceFlashes`, `80ms` lúc bắt đầu `BossDefeat`), **không** dừng input, camera, server hay đồng hồ cảnh báo.
- **VFX Boss nâng cấp (tôn trọng cả `ReduceFlashes` & `HideSecondaryVFX`, 100% ASCII English):**
  - **Slam:** thêm 6 vết nứt đất rực lửa (`spawnGroundFissures`, nguội dần `3.2s`) + `fire_slash` chồng lên `explosion_big` + `impact_red_big` (đổi sang đỏ-vàng ở Phase 2).
  - **Charge:** bóng dư ảnh (`afterimage`) lấy đúng frame lao `F4..F6` của `charge_windup`, 3 chùm tia lửa cày đất + vòng xung kích phanh dừng (`spawnTwinShockwave`) cuối đường lao.
  - **Rain:** vòng ấn triệu hồi dưới chân Boss (`spawnRainChannelHalo`) + sóng xung kích nhỏ & tia lửa tại từng điểm rơi.
  - **Phase 2 (`PhaseShift`):** cột sáng mặt trời `0.5s` (`spawnPhase2Pillar`) + burst vòng xung kích.
  - **Intro & Defeat:** chặn late-joiner (`initialProgress > 0.56`) khỏi nổ VFX cũ; `BossDefeat` thêm mưa tro tàn vàng bay lên khớp với ghost `death` `10f`.

## 4. Bàn giao 4 nền PNG `12 px/stud` cho Gói B (`#28`)

Giữ nguyên từ commit trước tại `docs/assets/handoff_b28/` (`backdrop_night_empty_12px.png`, `backdrop_night_populated_12px.png`, `backdrop_bloodmoon_empty_12px.png`, `backdrop_bloodmoon_populated_12px.png`) và bảng so sánh màu/ảnh xám `docs/assets/preview_v01_lore_contrast_comparison.png`.

## 5. Nâng cấp Part 2: 17/17 Asset Boss VFX Nano Banana 3 & Đồng nhất 9/9 Clip `Crimson Warden` Có Sừng

Đáp ứng đủ cả 3 phản hồi: hiệu ứng chiêu thức pixel thật, chuyển động mượt 60 FPS, và **đồng nhất 100% cùng một nhân vật Boss duy nhất** across cả 9 clip (bỏ hoàn toàn trộn lẫn 3 phiên bản Boss cũ/không sừng/có sừng):

### 5.1. Ba atlas Pixel-Art VFX & Floor Decals (`tools/build_boss_vfx_assets.py`)
Ảnh kiểm chứng: [`docs/assets/preview_pr30_boss_vfx_assets.png`](../../../assets/preview_pr30_boss_vfx_assets.png).

- **`atlas_vfx_boss_skills.png` (`1024×1024`, `36 frame` `128×128`):**
  - `vfx_crimson_cleave` (`8f @ 18fps`): lưỡi liêm lửa cong quét chéo.
  - `vfx_slam_eruption` (`8f @ 16fps`): cột nổ nham thạch + khói đỏ + đá obsidian văng.
  - `vfx_charge_spearwave` (`8f @ 20fps`): sóng xung kích mũi lao lửa xé ngang (`03_vfx_charge_spearwave`).
  - `vfx_charge_skid` (`4f @ 14fps`): tia lửa & bụi đá cày đất khi Boss phanh dừng cuối đường lao.
  - `vfx_blood_meteor` (`8f @ 16fps`): thiên thạch máu obsidian rơi chéo đúng nhịp nổ `0.34s` trước tick sát thương.
- **`atlas_vfx_boss_cinematics.png` (`1024×1024`, `24 frame` `128×128`):**
  - `vfx_solar_pillar` (`8f @ 14fps`): cột sáng nhật thực có vòng rune vàng xoay xoắn (`Intro` & `Phase 2`).
  - `vfx_eclipse_burst` (`8f @ 16fps`): vòng nổ mặt trời nứt vỡ khi chuyển `Phase 2`.
  - `vfx_boss_ash_burst` (`8f @ 12fps`): mưa tro tàn vàng-đỏ bốc lên khi `BossDefeat`.
- **`atlas_vfx_boss_floor.png` (`1024×512`, `7 decal` `SurfaceGui` Top-Down 90°):**
  - `telegraph_ring_outer`, `telegraph_ring_fill`, `telegraph_charge_lane`, `decal_slam_crater`, `decal_shockwave_ring` (tông trắng trung tính nhuộm P1 đỏ / P2 vàng), `decal_rain_sigil`, `decal_boss_aura`.

### 5.2. Đồng nhất 100% `Crimson Warden` Có Sừng (`86 frame`, `9/9 clip`) & Mượt 60 FPS
Ảnh kiểm chứng: [`docs/assets/preview_pr30_warden_deai_sheets.png`](../../../assets/preview_pr30_warden_deai_sheets.png).

- Khóa cứng **1 mẫu gốc duy nhất** (`warden_master_ref.png` Phase 1 & `warden_master_p2_ref.png` Phase 2, cùng 2 sừng cong, vòng nhật thực lõi đen đặc, giáp sắt tím & liêm lửa sắt đen):
  - `idle (8f)`: `h=114`, `bot=121`, `steel=37.7%`, `bronze=5.2%`, `crim=15.0%`, `fire=12.4%`.
  - `idle_phase2 (8f)`: `h=114`, `bot=121`, `steel=35.1%`, `bronze=5.2%`, `crim=15.2%`, `fire=15.6%`.
  - `intro (8f)`: `h=114`, `bot=121`, `steel=37.9%`, `bronze=5.2%`, `crim=14.9%`, `fire=12.6%`.
  - `phase_shift (8f)`: `h=114`, `bot=123`, `steel=37.7%`, `bronze=5.2%`, `crim=15.0%`, `fire=12.4%`.
  - `run (8f)`: `h=114`, `bot=121`, `steel=41.3%`, `bronze=5.4%`, `crim=13.5%`, `fire=13.0%`.
  - `slam (14f)`: `h=114`, `bot=121`, `steel=38.5%`, `bronze=5.3%`, `crim=14.3%`, `fire=12.6%`.
  - `charge_windup (12f)`: `h=95` (dáng cúi lao), `bot=121`, `steel=38.1%`, `bronze=5.6%`, `crim=12.8%`, `fire=14.0%`.
  - `rain_windup (12f)`: `h=113`, `bot=121`, `steel=38.4%`, `bronze=5.3%`, `crim=15.2%`, `fire=11.9%` (đã lật khóa liêm bên phải).
  - `death (8f)`: `h=114`, `bot=121`, `steel=35.0%`, `bronze=5.5%`, `crim=15.2%`, `fire=15.5%`.
- **Nội suy `VisualAnchor` phía client (`RenderStepped`)** tách hiển thị khỏi bước `PivotTo` 20 Hz của server + **đường cong easing phi tuyến (`evalTimedCurve`)** + **khóa hướng có trễ (`ForcedFlip` + hysteresis `0.06`)** + **`NudgeX` kéo lùi / bổ tới trước**.

## Kiểm thử

- `python tools/build_pr30_sprites.py`: **pass** (`Pilgrim h=50px 32f`, `Wolf h=35px 32f`, `Warden h=114px 82f: 42 states + 40 combat`, khóa đúng 20 màu `Warden.png`, kiểm tra `1px` transparent gutter toàn bộ frame không bleed).
- `python tools/export_atlas_luau.py`: **pass** (`src/shared/Config/PixelAtlasData.luau` 16.879 bytes).
- `stylua --check src/`: **pass** (exit `0`).
- `selene src/`: **pass** (`0 errors / 0 warnings / 0 parse errors`).
- `rojo build default.project.json`: **pass** (exit `0`).
- `git diff --check`: **pass** (exit `0`).
- Kiểm tra ký tự ASCII trên 3 file Luau (`PixelSpriteRenderer.luau`, `BossTelegraphVFX.luau`, `PixelAtlasData.luau`): `non-ascii = 0`.
- **Roblox Studio Live Playtest (`VD-PR30-Wave5-QA.rbxlx`, `FOV=9`, `12 px/stud`):**
  - Spawn trực tiếp `CrimsonWarden: 1`, `Walker (Pilgrim): 4`, `Runner (Wolf): 2` trên nền Huyết Nguyệt.
  - Console: **0 lỗi Luau** từ start đến stop (chỉ còn 3 cảnh báo audio cũ `rbxassetid://203785492` không liên quan PR này).
  - Pass 1 (`HideSecondaryVFX = false`): **Crimson Warden**, **Eclipse Pilgrim**, **Eclipse Wolf**, vầng ấn nguyệt thực và telegraph đường lao hiển thị sắc nét, đúng tỉ lệ `12 px/stud`, không nhòe/mixel/viền hồng.
  - Pass 2 (`HideSecondaryVFX = true`): kiểm chứng độ rõ ràng silhouette Pilgrim, Wolf, Hero và vòng cảnh báo Slam mà không bị VFX phụ che lấp.

## 6. Nâng cấp Part 3: Concept-Locked Mob Sheets (`v2.2.0`) & Vòng Mặt Trăng Sau Lưng Cổ (`v10`)

- **Nâng cấp 2 mob thường từ 6 concept sheet khóa cứng (`tools/build_pr30_sprites.py`):**
  - `mob_walker` (`Eclipse Pilgrim`): `atlas_walker_nightfiend.png` (`512×512`, `42 frame`, `h=56px`, `FeetAnchorPx = [32, 59]`, `1px` transparent gutter), đồng bộ windup cast `1..4` → launch `5..12` trong `0.54s`.
  - `mob_runner` (`Eclipse Wolf`): `atlas_runner_crawler.png` (`1024×512`, `46 frame`, `h=44px`, `FeetAnchorPx = [48, 58]`, `1px` transparent gutter), đồng bộ pounce windup `1..3` → lunge/claw/skid `4..14` trong `0.58s`.
  - `atlas_manifest.json` nâng lên `version = "2.2.0"` và export lại `src/shared/Config/PixelAtlasData.luau`.
  - Cập nhật bảng kiểm chứng [`docs/assets/preview_pr30_warden_deai_sheets.png`](../../../assets/preview_pr30_warden_deai_sheets.png).
- **Hiệu ứng vòng mặt trăng / nhật thực sau lưng cổ (`src/client/PixelSpriteRenderer.luau`):**
  - **`Eclipse Pilgrim` (`mob_walker`):** thêm `PilgrimHaloImg` (`ZIndex = 1`, `Position = (0.5, 0.24)`, `Size = (0.76, 0.76)`, dùng `vfx_boss_floor/decal_boss_aura`, fallback `env_arena_pack/glow_pool`) xoay `24 deg/s` khi đi/đứng (vàng `RGB(255, 198, 92)`, `Transparency = 0.44` / `0.54` khi `ReduceFlashes`) và bùng sáng `95 deg/s`, `×1.18` (cam `RGB(255, 152, 76)`, `0.22` / `0.36`) khi tung chiêu, tự ẩn khi `HideSecondaryVFX = true`.
  - **`Crimson Warden` (`mob_boss_crimson_warden`):** căn lại cụm hào quang sau gáy/sừng/vầng nhật thực lõi đen:
    - `BodyGlowImg.Position = (0.5, 0.34)`
    - `BodySigilImg.Position = (0.5, 0.30)`
    - `BodySigilInnerImg.Position = (0.5, 0.23)`, `Size = (0.68, 0.68)` xoay ngược chiều `-36 deg/s` (P1) / `-82 deg/s` (P2) / `-130 deg/s` (skill).
- **Kiểm thử bản `v10` (`VD-PR30-v10-MoonHalo-Live.rbxlx`):**
  - `python tools/build_pr30_sprites.py` & `python tools/export_atlas_luau.py`: **pass**.
  - `stylua --check src/`: **pass** (exit `0`).
  - `selene src/`: **pass** (`0 errors / 0 warnings / 0 parse errors`).
  - `rojo build default.project.json`: **pass**.
  - `git diff --check`: **pass**, `non-ascii: []`.
  - **Roblox Studio Live Playtest (`VD-PR30-v10-MoonHalo-Live.rbxlx`):** **0 lỗi Luau** (chỉ còn 3 cảnh báo audio cũ `rbxassetid://203785492`), xác nhận live `pilgrimHalos = 6` (`ZIndex = 1`, `(0.5, 0.24)`) và `BossBodyGlow`/`BossBodySigil`/`BossBodySigilInner` (`(0.5, 0.34)` / `(0.5, 0.30)` / `(0.5, 0.23)`, `Size = 0.68+`) hiển thị sắc nét sau gáy Boss và toàn bộ Pilgrim, đang để mở trực tiếp ở chế độ `Play`.

## 7. PR #30 `v11` (`v2.3.0`) — Xử lý toàn bộ P0 & P1 theo review của Mentor

1. **P0-1 · Đồng bộ hitbox & vạch cảnh báo Sói (`DummyTargetService.luau`, `PixelSpriteRenderer.luau`):**
   - Khóa chung hằng số server: `WOLF_POUNCE_HIT_RADIUS = 1.9` (bề rộng gây sát thương thực **`3.8 studs`**), `WOLF_POUNCE_WINDUP = 0.36`, `WOLF_POUNCE_DASH_DURATION = 0.24`, `WOLF_POUNCE_SPEED = 38.0`.
   - Payload `WolfPounceTelegraph` truyền chính xác `Length = max(1.0, dashTravel * frac + 1.9)`, `Width = 3.8`, `Duration = 0.36`.
   - Bỏ điều kiện chặn `HideSecondaryVFX` khỏi `spawnWolfPounceLine`; vẽ vạch bằng `SurfaceGui` (`telegraph_charge_lane`) + viền đỏ tươi `UIStroke` `2px` sắc nét đúng bề rộng `3.8 studs`.
   - Xác nhận **live trong Studio** khi `HideSecondaryVFX = true`: `WolfPounceTelegraph` vẫn tạo đúng `Size = 3.8 × 0.04 × 11.02`, `WolfPounceGui = true`.
2. **P0-2 · Dọn sạch đạn Pilgrim khi hết wave (`DummyTargetService.luau`, `WaveService.luau`, `init.server.luau`):**
   - Bổ sung `DummyTargetService.ClearProjectiles()` (tái dùng trong `ClearAll()`) và gọi ngay đầu `handleWaveCleared()`, `beginIntermission()` và `triggerGameOver()`.
   - Thêm `"MobAbilityEffect"` vào `CORE_EVENTS` trong `src/server/init.server.luau`.
3. **P0-3 · Chẩn đoán hiện tượng màn hình tối khi capture Studio:**
   - Khi Studio render khung mới sau `start_stop_play(true)`, ảnh chụp sắc nét đầy đủ (`60 FPS`, `16.6 ms avg frame`, `camFov = 24`, `TempleFloorTiles = 144`, `arenaChildren = 141`).
   - Khi cửa sổ mất focus hoặc bị `EndModalBackdrop`/`GameOver` che phủ, MCP `screen_capture` thỉnh thoảng trả framebuffer nền tối phía sau HUD/vignette → xác nhận là hành vi capture/focus của Studio MCP, **không phải** lỗi camera hay lighting Luau.
4. **P1 · Tiết chế VFX (~35–40%) & phân cấp màu rõ ràng:**
   - Boss (`Crimson Warden`): ẩn hẳn `BossBodyGlow` và `BossBodySigil` khi P1 đi/đứng (chỉ bùng lên khi tung chiêu hoặc `Phase 2`); giữ gọn **vòng mặt trăng vàng nhật thực sau cổ** (`BossBodySigilInner`, `(0.5, 0.23)`, `Size = 0.64`); thu vòng chân `BossEclipseAura` xuống `12 / 14.5 studs` tông vàng dịu; giảm shard bay xuống `2 (P1) / 3 (P2)` vàng nhỏ và giảm ~40% tốc độ hạt nền để nhường khoảng lặng trước đòn đánh và giữ Hero rõ nét.
   - `Eclipse Pilgrim`: giữ vòng mặt trăng sau cổ gọn hơn `(0.5, 0.24)`, `Size = 0.60`, dịu `Transparency = 0.60 / 0.68` (`ReduceFlashes = ON`) khi đi/đứng và bùng sáng `0.28 / 0.40`, cam-vàng khi đang cast.
   - `Eclipse Wolf`: giảm dư ảnh vồ từ 2 bóng đỏ đặc xuống **1** vệt lướt mờ (`imageTransparency = 0.58`, `fps = 28`) để tránh nhầm số lượng quái.
5. **P1 · Tích hợp Solar Sanctuary Arena (`art/a-environment-kit` → `PixelArenaRenderer.luau`):**
   - Nhập `atlas_env_package_a.png` (`1024×1024`, `73 rects`), cập nhật `env_arena_pack` (`38 clips`, gồm `sundial_seal` từ `outer_dial`), `env_prop_crate` (`cover_crate`/`cover_damaged`), `dawn_beacon` (`beacon_dark`/`beacon_pulse 8f @ 8fps`).
   - Nền đá `12×12` biến thể + `processional_path` + `spawn_threshold` 4 hướng + decal rêu/nứt/tro/mảnh ấn bất đối xứng; ấn trung tâm `outer_dial` `22 studs` tương phản thấp; 4 thùng xen kẽ nguyên/vỡ kèm decal lệch; 8 trụ `sun_pillar` + `burning_bowl` động 8 FPS (`ivy`/`banner_torn`); viền vực sâu & kiến trúc ngoài sân (`camp_parapet`, `cliff`, `dawn_gate` + `gate_light`, `camp_step`, `fallen_arch`, `broken_column`, `distant_ruin`, `pine`, `lamp_light`, `cloud_bank`) chạy chung 1 đồng hồ 8 FPS. **Không thay đổi collider server.**
6. **P1 · Test không bất tử, bàn giao Gói B & repo hygiene:**
   - `tools/build_2d_qa.py`: **tắt `ForceField` mặc định** (chỉ bật qua cờ `--godmode`); đã test **live không bất tử** (`hasForceField = false`, HP giảm thật `100 → 28 → 0 Game Over`).
   - Tái tạo `assets/sprites/package_a/v01_concepts/eclipse_wolf_concept_34px.png` từ concept-locked Wolf `idle` f1 → chiều cao alpha thực **`61×34 px`** (khớp tên file thay vì `18 px`).
   - Xóa toàn bộ đường dẫn tuyệt đối máy cá nhân trong `tools/*.py` (`hardcoded-paths: 0`, dùng `ROOT / "build/..."` + env var/CLI flag).
   - Tách rõ `source` & `license` từng atlas trong `atlas_manifest.json` (`Project-Owned AI-assisted` vs `Mixed Solar Sanctuary` vs `CC0-1.0 OpenDuelyst`).
   - **Khác biệt build:** `tools/build_2d_qa.py` nhúng `EditableImage` local + camera 2.5D (`FOV=24`, `90/76`) để QA offline; `rojo build default.project.json` giữ placeholder rỗng trong `PixelAssetIds.luau` cho bản production chờ upload asset ID.
   - **Ghi chú benchmark 35–40 quái:** `execute_luau` trên MCP tạo bảng module cô lập cho `DummyTargetService` (`enemiesFolder = nil`), nên benchmark đầy tải 35–40 quái + Boss cần harness/wave test riêng trong bản kế tiếp.
7. **Kiểm thử tĩnh & live `v11` (`VD-PR30-v11-SanctuaryFair-Live.rbxlx`):**
   - `stylua --check src/`: **pass** (`exit 0`).
   - `selene src/`: **`0 errors / 0 warnings / 0 parse errors`**.
   - `rojo build default.project.json`: **pass**; `git diff --check`: **pass**; `non-ascii: []`; `hardcoded-paths: 0`.
   - **Studio Live (`VD-PR30-v11-SanctuaryFair-Live.rbxlx`, `9,976,763 B`, NO `ForceField`):** **0 lỗi Luau** (chỉ còn 3 cảnh báo audio cũ `rbxassetid://203785492`), `60 FPS` (`16.6 ms`).

## 8. Benchmark 40+ quái, Xác minh tự động `VerifyP0` & Sửa race condition khởi động (`WaveService`)

1. **Benchmark đầy tải 41 quái thực tế (`tools/build_2d_qa.py --wave5 --benchmark --godmode`):**
   - *Lưu ý:* `--godmode` chỉ dùng riêng cho mẫu stress `10s` để người chơi không chết giữa phép đo; `VerifyP0` và bản QA thường đều **tắt `ForceField`**.
   - Kết quả trực tiếp trong Roblox Studio (`VD-PR30-v12-Benchmark40.rbxlx`, **0 lỗi Luau**):
     - `START Alive=41 (Pilgrim=24 Wolf=15 Boss=2) PilgrimHalos=24 SimStepMs=1.933`
     - `MID 5s Alive=41 (P=24 W=15 B=2) Halos=24 SimStepMs=1.878 Frames=301`
     - `DONE Alive=41 (P=24 W=15 B=2) Halos=24 | AvgFPS=60.0 | P50=16.7ms | P95=19.0ms | Max=20.3ms | SimStepMs=1.971 | Mem=2258MB`
2. **Phát hiện & vá race condition sinh 2 Boss lúc khởi động (`src/server/WaveService.luau`):**
   - Trong `Benchmark40`, `onPlayerAdded` bị yield bởi `player:LoadCharacter()` trước khi đặt `matchStarted = true` và `beginIntermission(INITIAL_INTERMISSION)`. Khi `INITIAL_INTERMISSION = 1`, `runMatchLoop()` đếm hết trước khi `onPlayerAdded` hoàn tất, gọi `startWave()` lần 1 (`Zombie_CrimsonWarden_1`, `Invuln = true`, đứng yên ở `z = -34`), rồi `onPlayerAdded` reset `Intermission` gây `startWave()` lần 2 (`Zombie_CrimsonWarden_2`, `Invuln = false`).
   - **Bản vá:** thêm điều kiện chặn `if not matchStarted or #Players:GetPlayers() == 0 then continue end` trong `runMatchLoop()`.
3. **Xác minh tự động không bất tử (`tools/build_2d_qa.py --wave5 --verify-p0`):**
   - Kết quả trực tiếp trong Roblox Studio (`VD-PR30-v12-VerifyP0.rbxlx`, **NO `ForceField`**, **0 lỗi Luau**, đúng `1` Boss / `aliveBefore = 7`):
     - `[VerifyP0][Client] orbsSeen=4 clearedAllSeen=true activeOrbsAfterClear=0`
     - `[VerifyP0] BossIntroInvulnerable=PASS (hpBefore=2400 hpAfter=2400)`
     - `[VerifyP0] NoForceField=PASS`
     - `[VerifyP0] WaveEndClearProjectiles=PASS (aliveBefore=7 phase=Victory hpAtVictory=100.0 hpAfter1600ms=100.0)`
     - `[VerifyP0] SUMMARY=ALL_PASS`
4. **Truy nguồn gốc 3 cảnh báo `ContentId: rbxassetid://203785492`:**
   - Đã kiểm tra toàn diện: **`0`** kết quả trong `src/`, **`0`** kết quả trong file `.rbxlx` xuất ra, **`0`** kết quả trên cả 5 service (`workspace`, `Players`, `ReplicatedStorage`, `SoundService`, `StarterPlayer`).
   - `src/shared/Config/SoundConfig.luau` giữ toàn bộ `AssetId = ""` và đã chặn an toàn không phát cảnh báo → 3 cảnh báo `203785492` xuất phát từ môi trường/avatar/plugin có sẵn của Roblox Studio, **không thuộc code Voxel Dawn**.

## 9. PR #30 `v13` — Chốt 3 điểm phản biện `v12` (Wolf `PounceRemainingDist`, gỡ xung đột `#29`, `VerifyP0` chặt & Benchmark `20s`)

1. **Giới hạn tuyệt đối quãng đường vồ của Sói (`src/server/DummyTargetService.luau`):**
   - Bổ sung `PounceRemainingDist` vào `EnemyEntry` (đặt bằng `plannedDist = dashTravel * frac <= 9.12 studs` lúc vào `PounceWindup`, reset `0` khi hết chiêu hoặc bị knockback).
   - Giữ cố định vị trí XZ của Sói trong lúc lấy đà `PounceWindup` (`0.36s`) để cú vồ xuất phát đúng `Origin` của vạch cảnh báo.
   - Khi `PounceDash`, kẹp `desiredStep = math.min(WOLF_POUNCE_SPEED * dt, entry.PounceRemainingDist)` → dù server lag `50 ms`, `100 ms` hay hơn, tầm sát thương tối đa luôn `<= 9.12 + 1.9 = 11.02 studs` (`0` overshoot).
   - Kiểm chứng live trong Studio: `wolfTelegraphs = 2`, **`wolfMaxOvershoot = 0.000`**.
2. **Gỡ sạch xung đột Git với Gói B (`#29` / `origin/feat/b6-integration`):**
   - Gỡ `"MobAbilityEffect"` khỏi `CORE_EVENTS` trong `src/server/init.server.luau` (file khớp `origin/main`; `DummyTargetService.Init()` tự khởi tạo `Remotes.GetEvent("MobAbilityEffect")` lúc server boot).
   - Kiểm tra `git merge-tree --write-tree --name-only HEAD origin/feat/b6-integration` → **exit `0` (`0` xung đột)**.
3. **Siết chặt `VerifyP0` (bắt buộc xác nhận cả server + client + `SingleBoss`):**
   - Bổ sung `DummyTargetService.GetActiveProjectileCount()`, remote QA-only `StudioVerifyP0Ack` và kiểm tra đủ 5 cổng mới báo `SUMMARY=ALL_PASS` (`VD-PR30-v13-VerifyP0.rbxlx`, **NO `ForceField`**, **`0` lỗi Luau**):
     - `[VerifyP0][Client] orbsSeen=4 clearedAllSeen=true activeOrbsAfterClear=0 wolfTelegraphs=2 wolfMaxOvershoot=0.000`
     - `[VerifyP0] SingleBoss=PASS (bossCount=1)`
     - `[VerifyP0] BossIntroInvulnerable=PASS (hpBefore=2400 hpAfter=2400)`
     - `[VerifyP0] NoForceField=PASS`
     - `[VerifyP0] ServerClearProjectiles=PASS (aliveBefore=7 phase=Victory serverProj=0 hpAtVictory=100.0 hpAfter1600ms=100.0)`
     - `[VerifyP0] ClientClearProjectiles=PASS (ack=true orbsSeen=4 clearedAll=true activeOrbs=0)`
     - `[VerifyP0] SUMMARY=ALL_PASS`
4. **Benchmark sạch `1 Boss` kéo dài `20.0s` sau bản vá `WaveService` (`VD-PR30-v13-Benchmark40-20s.rbxlx`, `0` lỗi Luau):**
   - `START Alive=40 (Pilgrim=24 Wolf=15 Boss=1) PilgrimHalos=24 SimStepMs=1.856`
   - `MID 10s Alive=40 (P=24 W=15 B=1) Halos=24 SimStepMs=2.521 Frames=600`
   - `DONE Alive=40 (P=24 W=15 B=1) Halos=24 | AvgFPS=59.9 | P50=16.7ms | P95=19.6ms | Max=39.9ms | SimStepMs=2.465 | Mem=2273MB`
   - *Lưu ý:* `--godmode` chỉ dùng cho mẫu stress `20s`; bản chơi thử live (`VD-PR30-v13-SanctuaryFair-Live.rbxlx`) và `VerifyP0` đều **tắt `ForceField`**. Vẫn còn việc test co-op 2 người chơi thật và upload 11 Asset ID ở mốc tích hợp Gói A + Gói B.
5. **Bản vá `v14` — Khóa đứng Sói ngay tick chuyển sang `PounceWindup` & cổng thứ 6 `WolfOvershoot`:**
   - Bọc khối dịch chuyển cuối nhánh `else` của `PouncePredator` trong `if entry.AIState == "Move" then ... end` (`src/server/DummyTargetService.luau`) → Sói di chuyển `0` studs ngay ở tick phát `WolfPounceTelegraph`, `0` studs trong `PounceWindup`, và `<= plannedDist` trong `PounceDash` (triệt tiêu hoàn toàn lỗi trôi `11.645 / 12.27 studs` ở `50/100 ms`).
   - Bổ sung cổng bắt buộc thứ 6 `WolfOvershoot` (`telegraphs > 0 and maxOvershoot <= 0.01`) vào điều kiện `SUMMARY=ALL_PASS` của `--verify-p0`:
     - `[VerifyP0][Client] orbsSeen=4 clearedAllSeen=true activeOrbsAfterClear=0 wolfTelegraphs=1 wolfMaxProj=7.642 wolfMaxOvershoot=0.0000`
     - `SingleBoss=PASS (bossCount=1)` · `BossIntroInvulnerable=PASS (hpBefore=2400 hpAfter=2400)` · `NoForceField=PASS`
     - `ServerClearProjectiles=PASS (aliveBefore=7 phase=Victory serverProj=0 hpAtVictory=90.0 hpAfter1600ms=92.0)`
     - `ClientClearProjectiles=PASS (ack=true orbsSeen=4 clearedAll=true activeOrbs=0)`
     - `WolfOvershoot=PASS (telegraphs=1 maxProj=7.642 maxOvershoot=0.0000)`
     - **`SUMMARY=ALL_PASS`** (`0` lỗi Luau).

## 10. PR #30 `v15` — Khôi phục vòng mặt trăng sau cổ & lửa lưỡi hái Boss, chuẩn hóa `Eclipse Wolf` 16 màu (de-AI)

1. **Khôi phục vòng nhật thực sau lưng cổ & lửa sống trên lưỡi hái Boss (`src/client/PixelSpriteRenderer.luau`):**
   - `BossBodySigilInner` (vòng mặt trăng/nhật thực sau cổ): đặt tại `Position = (0.5, 0.22)`, `Size = 0.86`, `Transparency = 0.16 / 0.24`, sắc vàng nhật thực (`RGB(255,214,98)` P1 / `RGB(255,238,148)` P2), xoay rõ bên ngoài sừng và giáp vai Boss mà vẫn giữ ẩn vòng ngoài `BossBodySigil` khi P1 đi/đứng.
   - `BossBodyGlow`: giữ gọn sau cổ tại `Position = (0.5, 0.24)`, `Size = 0.92`, vàng ấm dịu (`Transparency = 0.56 / 0.64`) để không nuốt Hero ở chân Boss.
   - `BossScytheGlow` (`ZIndex = 3`, `glow_pool` nhấp nháy trên lưỡi hái tại `(0.19/0.81, 0.36)`, `Size = 0.34×0.40`, vàng cam nóng chảy) kết hợp `BossScytheFlameAnchor` (`2.6×3.2×1.0`, `Rate = 34` P1 / `50` P2 `+22` khi tung chiêu, `LightEmission = 0.85 / 0.68`, nhân `0.8` khi `ReduceFlashes`).
2. **De-AI & đồng bộ bảng màu `Eclipse Wolf` (`tools/build_pr30_sprites.py`):**
   - Khóa toàn bộ `atlas_runner_crawler.png` về đúng **`16` màu RGB đục** (giảm từ `153` màu pha đục) bằng `WOLF_GOTHIC_PALETTE`, thêm `despeckle_pixel_art()`, bỏ lớp nhuộm `_tint_mob_rim(...)` gây ám hồng/be, và đổi hit flash sang `_wolf_hit_flash()` giữ nguyên viền tối `#0A0812`.
   - Xuất lại `assets/sprites/package_a/v01_concepts/eclipse_wolf_concept_34px.png` đúng kích thước **`59×34`** (`34 px` chiều cao alpha) và giữ nguyên `version = "2.3.0"` cùng provenance/license riêng từng atlas trong `atlas_manifest.json`.
   - Cập nhật `src/shared/Config/PixelAtlasData.luau` và `docs/assets/preview_pr30_warden_deai_sheets.png`.
3. **Tinh chỉnh VFX vồ của Sói (`spawnWolfAfterimages`):**
   - Thay dư ảnh đỏ nhòe bằng vệt lướt bạc ánh trăng trong suốt (`RGB(214,224,255)`, `Transparency = 0.64`), vệt cào mảnh sắc gọn đỏ bạc (`vfx_boss_skills / vfx_crimson_cleave`, `scale = 0.82`, `24 fps`) và `4` tia lửa lúc bật nhảy.
4. **Kiểm chứng (`v15`):**
   - `stylua --check src/`: pass (`0`).
   - `selene src/`: `0 errors / 0 warnings / 0 parse errors`.
   - `rojo build default.project.json`: pass.
   - `git diff --check origin/main`: pass (`0`); `hardcoded-paths: 0`.
   - Build sẵn `VD-PR30-v15-BossHaloWolf-Live.rbxlx` (mortal, không `ForceField`) và `VD-PR30-v15-Preview.rbxlx` (`--godmode` chỉ để chụp ảnh kiểm chứng).
   - Studio live (`Play` mode, `0` lỗi Luau): xác nhận trực quan giữa sân đấu vòng nhật thực vàng sau cổ Boss, lửa lưỡi hái cháy rõ và đàn Sói 16 màu sắc nét cùng vệt cào gọn gàng.

## 11. PR #30 `v16` — Hạ tông `Eclipse Wolf` sang tím tro trầm 16 màu & truy nguyên lỗi màn hình đen `v15`

1. **Đồng bộ tông màu trầm cho `Eclipse Wolf` (`tools/build_pr30_sprites.py`, `atlas_runner_crawler.png`):**
   - Chuyển `WOLF_GOTHIC_PALETTE` từ bờm trắng tuyết lạnh (`#F8FAFF` / `#DEE4F6`) sang bảng **16 màu tím than – xám tro ấm** hòa quyện với Boss, Pilgrim và nền đá Solar Sanctuary:
     - Lông thân: `#0A0812` – `#181224` – `#2A1F3A` – `#403052` – `#5C486C`.
     - Bờm xám tro ấm: `#72607A` – `#8E7A8A` – `#AC989C` – `#CAB8AE`.
     - Điểm nhấn huyết nguyệt: `#6C142C` – `#A61A38` – `#DF2644` – `#EE6066`.
     - Mắt & hit flash vàng ấm: `#D6762A` – `#F2BA44` – `#F8E0A6` (tách `WOLF_BODY_PALETTE = WOLF_GOTHIC_PALETTE[:15]` để lông không bao giờ bắt nhầm `#F8E0A6`).
   - Bổ sung `_mute_wolf_source()` (giảm nhẹ vùng trắng trung tính `min(R,G,B) > 135` xuống `(0.79, 0.72, 0.75)` mà giữ nguyên đỏ/vàng bão hòa), cập nhật `_wolf_hit_flash()` sang `#F8E0A6` / `#CAB8AE` giữ viền `#0A0812`.
   - **Kiểm định định lượng:** đúng **`16` màu RGB đục**, **`0.000%` pixel trắng gắt (`lum > 235`)**, độ tương phản `run >= 2.0:1` so với nền `#1C2130` đạt **`29.9%`** (tăng rõ so với bản `10.8%` ban đầu mà không còn chói lạc quẻ), concept `v01_concepts/eclipse_wolf_concept_34px.png` đúng **`59×34`** (`34 px` alpha height), `atlas_manifest.json` giữ nguyên `v2.3.0` (`0` diff).
2. **Đồng bộ màu VFX vồ của Sói (`src/client/PixelSpriteRenderer.luau`):**
   - Đổi vệt lướt `spawnWolfAfterimages` từ trắng xanh lạnh `RGB(214,224,255)` sang tím tro khói `RGB(168,124,148)` (`Transparency = 0.62`) và vệt cào `vfx_crimson_cleave` sang `RGB(232,92,108)` (`Transparency = 0.26`).
3. **Truy nguyên nhân gốc lỗi màn hình đen `v15` khi Mentor chụp trực tiếp Studio (`#191A1F`):**
   - Đã chạy kiểm tra live ngay trên phiên `v15` bị đen (`TIME = 1411.8s`, lúc đang mở song song `5–7` cửa sổ Studio / `3` phiên Play):
     - `W2V(0, 1, 0) = (619.5, 493.0, z = 111.9)` (`onScreen = true`), `CAM fov = 24.00`, `Lighting Brightness = 1.95`, `FogEnd = 100000`, `0` GUI toàn màn hình che phủ (`DamageVignette` / `BossHUDRoot` đều `bgTr = 1.00`).
     - `Raycast` từ camera trúng `Workspace.VoxelDawnEnemies.Zombie_Runner_8.Head`, `TempleFloorTiles = 144`, `BOSS_ANCHOR EditableImage vis = true tr = 0.00`, `0` lỗi Luau.
     - Nhưng `screen_capture` (kể cả khi truyền `camera_position` tường minh) chỉ trả màu nền viewport trống đồng nhất **`RGB(25, 26, 31)` (`#191A1F`)** kèm lớp HUD 2D.
   - **Kết luận:** đây là lỗi compositor của Roblox Studio khi mở nhiều cửa sổ/Play nền cùng lúc, **không phải lỗi camera, lighting hay renderer Luau**. Khi đóng bớt các cửa sổ cũ và chạy lại **1 cửa sổ Studio `v16` sạch**, cả **2** lần chụp live liên tiếp đều render trọn vẹn sân 3D Solar Sanctuary, vòng mặt trăng sau cổ Boss, lửa lưỡi hái và đàn Sói tím tro 16 màu (`0` lỗi Luau).
4. **Kiểm chứng (`v16`):**
   - `stylua --check src/`: pass (`0`).
   - `selene src/`: `0 errors / 0 warnings / 0 parse errors`.
   - `rojo build default.project.json`: pass (`0`); `hardcoded-paths: 0`.
   - Build sẵn bản mortal (`VD-PR30-v16-Live.rbxlx`, không `ForceField`) và bản preview (`VD-PR30-v16-Preview.rbxlx`, đang chạy **live Play** trong Studio `1` cửa sổ sạch).

## 12. PR #30 `v17` — "Check var" toàn diện animation & VFX (vá rách áo choàng Boss, bỏ nét vẽ tay thô, halo rỗng giữa & lửa lưỡi hái bám tư thế)

1. **Vá triệt để lỗi rách áo choàng & cắt cổ chân Boss Idle P1/P2 (`tools/build_pr30_sprites.py`):**
   - Nguyên nhân gốc: hàm `make_master_idle()` cũ dùng vòng lặp **forward-scatter** đẩy rời vùng `is_cape = (y >= 34) & (rxs < 44)` và cắt cứng `y < 96`, tạo khe nứt dọc `2 px` trên áo choàng và khe cắt ngang qua cổ chân.
   - Bản vá: viết lại bằng **inverse pull-sampling** liên tục (`torso_w = clamp((94 - y) / 14, 0, 1)`, `cape_taper = clamp((44 - x) / 22, 0, 1)` từ `y >= 38`), kết hợp `add_crisp_outline()` giữ viền `#0A0812` `1 px` trước khi chạy hiệu ứng lửa/halo. Kiểm định tự động: **`v_cape_gaps = 0`**, **`h_leg_gaps = 0`** trên cả `idle` và `idle_phase2`.
2. **Xóa mảnh áo choàng đỏ bị tách rời lơ lửng trên Boss `rain_windup` F1 & F12:**
   - Bổ sung `remove_small_detached_blobs()` (lọc thành phần liên thông 8 hướng); áp trên `S`, `C`, `R`, `intro`, `walk` (truyền `min_area = 220, keep_near_small = False` riêng cho `R[0]` để xóa trọn mảng đỏ dư `178 px` tại `x=117..126, y=74..102`). Kiểm định tự động: **`0 px`** rác nổi trên `Rain F1/F12`.
3. **Gỡ toàn bộ nét vẽ thô kiểu MS-Paint trên frame Boss:**
   - `make_phase_shift_frames`: bỏ vòng tròn vàng lớn (`draw_pixel_arc`) và 8 tia kẻ thẳng (`d.line`) trên F3–F5, chỉ giữ `tint_rim` vàng + `draw_star_spark` sắc nét (phần vòng nổ lớn giao cho `vfx_eclipse_burst` trong engine).
   - `upgrade_slam_14f`: bỏ cung nhỏ thừa trên đầu F6 và 6 đường chéo `width=2` ở F9, giữ nguyên vệt chém lưỡi liềm lửa F7–F8 và tia lửa điểm chạm F9–F10.
   - `upgrade_charge_12f`: bỏ toàn bộ `draw_speed_lines` F5–F9, giữ `tint_rim` ấm, cung lửa mảnh đầu lưỡi hái F7 và hạt tàn lửa `1–2 px`.
   - `upgrade_rain_12f`: bỏ `draw_speed_lines` F2, tia đỏ dọc F6/F8 và cung bán nguyệt phẳng F7/F8, giữ `tint_rim` vương miện và sao lửa bay lên.
4. **Khôi phục viền đen sắc nét cho `Eclipse Pilgrim` (`atlas_walker_nightfiend.png`):**
   - Bổ sung `_pilgrim_hit_flash()` (giữ viền tối, flash ruột sang `#FFF3CC` / `#F7DDAD`) và thay `_tint_mob_rim` ở `i2_pulse`, `i0_glow`, `c4_flare`, `c6_fade`, `d0_crack` bằng `tint_rim()` giữ nguyên viền `#0A0812`.
5. **Đổi halo sau cổ sang vòng rỗng giữa & lửa lưỡi hái bám theo tư thế (`src/client/PixelSpriteRenderer.luau`):**
   - Chuyển `BossBodySigilInner` và `PilgrimHaloImg` từ `decal_boss_aura` (đĩa đỏ đặc) sang **`decal_rain_sigil`** (tâm rỗng trong suốt, hoa văn vàng sắc nét), chuyển vòng ngoài `BossBodySigil` sang **`telegraph_ring_outer`**; giữ `decal_boss_aura` riêng cho vòng chân Boss trên mặt sân.
   - Đưa khối cập nhật `ScytheFlamePart` / `ScytheFlameEmitter` / `ScytheGlowImg` xuống **sau** khi xác định `clipName` & `frameIdx1` để bám sát từng tư thế (`idle`/`run`/`slam`/`charge_windup`/`rain_windup`, ẩn sạch khi `intro`/`death`), đồng thời thu gọn kích thước hạt lửa (`0.48 -> 0.24 -> 0`) và hộp neo (`1.8×2.2×0.8`).
6. **Cập nhật bằng chứng truy nguyên lỗi màn hình đen Studio `#191A1F`:**
   - Ngay cả khi chỉ mở `1` cửa sổ Studio cũ bị tái sử dụng qua nhiều bản build (`PID=37176`, `v14 -> v17`), sau khi `SetForegroundWindow`, tắt toàn bộ `PostEffect`, và đặt hẳn một **khối Neon xanh lá `20×20×20` cách `CurrentCamera` đúng `30 studs`**, `screen_capture` vẫn chỉ trả nền `#191A1F` + HUD 2D. Quan sát thực tế cho thấy bề mặt capture 3D ở phiên Studio cũ vẫn tối ngay cả khi đặt khối Neon sát camera, trong khi mở tiến trình Studio mới (`VD-PR30-v17-Preview.rbxlx`) khôi phục hiển thị 3D sắc nét ở cả **2/2** lần chụp live (`0` lỗi Luau); nguyên nhân nội bộ ở phiên Studio cũ chưa được cô lập hoàn toàn.
7. **Kiểm chứng (`v17`):**
   - `stylua --check src/`: pass (`0`); `selene src/`: `0 errors / 0 warnings`; `rojo build`: pass (`0`); `hardcoded-paths: 0`.
   - Đã soi trực tiếp cả **3 atlas** đã xuất lại + ảnh chụp live `v17` (`idle/run` áo choàng liền mạch + `Blood Rain` lửa bám đúng mũi lưỡi hái + halo rỗng sạch đẹp + Sói tím tro 16 màu). Build sẵn bản mortal (`VD-PR30-v17-Live.rbxlx`) và bản preview (`VD-PR30-v17-Preview.rbxlx`, đang chạy **live Play** trong tiến trình Studio mới).

## 13. PR #30 `v18` — Tái tạo lưới pixel thật bằng công cụ MIT `Retro-Diffusion/pixel-art-fixer`

1. **Tích hợp tùy chọn không hardcode (`tools/build_pr30_sprites.py`):**
   - Đọc đường dẫn công cụ qua biến môi trường `VOXEL_DAWN_PIXEL_FIXER_DIR` (`hardcoded-paths: 0`), tự động fallback sạch về `LANCZOS` nếu máy chưa cài `pixelfixer`.
   - Bổ sung `detect_sheet_step()`, `reconstruct_keyed_cell()` (lấp nền trong suốt bằng `#0A0812` trước khi bỏ phiếu 5-bit mode để tuyệt đối tránh ám hồng magenta lên viền đục), và `split_sheet_cells_with_grid()`.
   - Tái tạo **một bước `(step_x, step_y)` khóa chung cho mỗi sheet nguồn** (tối ưu tốc độ & đồng nhất mật độ pixel giữa mọi frame), nhân `scale * sx/sy` trước khi resize `Image.Resampling.NEAREST` (bỏ `UnsharpMask` / `Contrast` / `Color` gây ringing trên pixel lưới thật) rồi lượng tử hóa đúng palette từng thực thể.
   - **Lưới lọc an toàn (sanity guard):** tự động khóa **`12/13`** sheet nguồn vào lưới pixel thật (`warden_p1`, `warden_p2`, `15_walk`, `16_intro`, `17_death`, `18_slam`, `20_pilg_iw`, `21_pilg_cast`, `22_pilg_hd`, `23_wolf_ir`, `24_wolf_atk`, `25_wolf_hd`) và chặn đúng `19_warden_charge_rain_8f.png` (`1152×864`, bước ảo `(12.16, 16.76)` → `est_h = 15.3 < 112 × 0.92`) để fallback sạch về `LANCZOS`.
2. **Đo đạc định lượng & giảm mạnh pixel nhiễu đơn lẻ (orphan pixels) so với `v17`:**
   - `atlas_boss_crimson_warden_states.png` (`44f`, `h = 116 px`): `36,878 → 20,878` (**`-43.4%`**).
   - `atlas_boss_crimson_warden_combat.png` (`46f`, `h = 116 px`): `35,171 → 27,641` (**`-21.4%`**).
   - `atlas_walker_nightfiend.png` (`42f`, `h = 56 px`): `16,987 → 8,629` (**`-49.2%`**).
   - `atlas_runner_crawler.png` (`46f`, `h = 46 px`): `11,031 → 4,222` (**`-61.7%`**).
   - **Magenta bleed:** **`0` px** trên cả 4 atlas (`649,968` px đục).
   - **Wolf:** đúng **`16` màu RGB đục**, **`0.000%`** `lum > 235`, độ tương phản `run >= 2:1` vs `#1C2130` đạt **`28.8%`**, `eclipse_wolf_concept_34px.png` giữ nguyên **`59×34`** (`34 px` alpha height).
   - **Boss:** `idle` / `idle_phase2` **`max_h_leg_gap = 0`**, `rain_windup F1/F12` **`stray_right_box = 0 px`** (`comp_sizes = [5223]`), không rách áo choàng khi soi trực quan.
3. **Đồng bộ `PixelAtlasData.luau` & kiểm chứng `v18`:**
   - `python tools/export_atlas_luau.py` + `stylua --check src/`: pass (`0`).
   - `selene src/`: `0 errors / 0 warnings / 0 parse errors`.
   - `rojo build default.project.json`: pass (`0`); `git diff --check`: pass (`0`); `hardcoded-paths: 0`.
   - Soi trực quan đủ cả **4 atlas** + `preview_pr30_warden_deai_sheets.png` + **2/2 ảnh live Studio** trên tiến trình Studio mới sạch (`VD-PR30-v18-Preview.rbxlx`, **`0` lỗi Luau**, đang chạy **live Play**). Build sẵn bản mortal `VD-PR30-v18-Live.rbxlx`.

## 14. PR #30 `v19` — Gọn cụm Wave/Boss HUD (`1094×663` & `640×360`), nâng `SpawnBadge_South` & nghiệm thu live `Phase 2 / Charge / Replay`

1. **Thu gọn cụm Wave/Blood Moon khi Boss xuất hiện (`src/client/WorldIndicatorVFX.luau` — `0` chỉnh sửa `CombatHUD.luau`, `0` xung đột Gói B):**
   - Lắng nghe `BossStateChanged` (và reset khi `Intermission / Victory / GameOver`), gắn `UIScale` (`BossCompactScale`) trực tiếp lên `TopBanner` của `VoxelDawnHUD`:
     - Khi `bossActive` & màn ngang: `TopBanner` thu gọn **`0.72×`** tại `y = 6..47.8` (`230.4×41.8`, trước đây `14..72`), `MutatorPill` hạ gọn còn `18 px` tại `y = 50..68` (`224×18`, trước đây `76..102`) → **đáy cụm trên giảm từ `102 → 68 px` (`-34 px` thoáng phía Bắc cho Boss)**.
     - Khi hết Boss / Replay: tự trả `TopBanner` về `Scale = 1.00, y = 14`.
2. **Làm gọn & hạ thanh HP Boss (`src/client/BossHUD.luau`):**
   - Màn ngang `>= 780` (`1094×663`): `340×34` tại `y = h - 124` (**`505..539`**, trước đây `404×46` tại `483..529` → **hạ mép trên `+22 px`, hẹp hơn `64 px`**, chừa khe `6 px` trên `CenterPanel y = 545`). Thu gọn `crest` `24×24`, `brackets` `14×30`.
   - Màn hẹp `< 780` (`640×360`): `<= 320×30` tại `y = h - 124` (**`206..236`**, trước đây `182..226` → **hạ mép trên `+24 px`**, khe `6 px` trên `CenterPanel y = 242`). `0` chồng lấn với `BUY` (`x = 8..152`) hay `Sentry/Dash/Auto` (`x = 488..632`).
   - *Ghi chú mỹ thuật nhỏ:* vạch mốc vàng `50%` (`1 px`) trên thanh Boss hơi chạm nhẹ dấu `/` trong chữ `2400 / 2400`, vẫn đọc rõ — sẽ cân chỉnh ở lượt polish HUD sau.
3. **Nâng `SpawnBadge_South` tránh thanh HP người chơi (`src/client/WorldIndicatorVFX.luau`):**
   - Thay hộp đối xứng `boundY` bằng chiếu ray-box bất đối xứng (`minY = 114 / 86`, `bottomClear = 172 / 154` cho `h >= 420 / < 420`), tự thu nhỏ badge `30×30` ở `h < 420`.
   - Đo live `1094×663`: `SouthBadge y = 471..511` (chừa sạch `CenterPanel y = 545`); mô phỏng `640×360`: `SouthBadge 30×30 @ y = 191..221` + mũi tên đáy `236 < 242`. *(Lưu ý: `SpawnBadge` chỉ hiện khi `Intermission`, còn `BossBar` chỉ hiện khi đánh Boss → không bao giờ chồng nhau.)*
   - Bảng so sánh trước/sau: [`docs/assets/preview_pr30_v19_hud_comparison.png`](../../../assets/preview_pr30_v19_hud_comparison.png).
4. **Sửa câu chữ Mục 12 (`A-013`):** đổi cụm *"chứng minh 100%"* về lỗi capture `#191A1F` thành mô tả quan sát khách quan (chưa cô lập hoàn toàn nguyên nhân nội bộ ở phiên Studio cũ).
5. **Nghiệm thu thực chiến live trong Roblox Studio mới sạch (`VD-PR30-v19-Preview.rbxlx`, `VP = 1094×663`, `0` lỗi Luau):**
   - **Wave 5 `v19` HUD:** xác nhận trực tiếp tọa độ `TopBanner y=6..47.8 (0.72×)`, `MutatorPill y=50..68`, `BossBar y=505..539`, `CenterPanel y=545..647`.
   - **Phase 2 thật** (bắn `PixelShotgun` `29–35` phát): kích hoạt đúng **`phase = 2`**, Boss bar chuyển vàng cam, halo mặt trăng & vòng chân bừng sáng vàng rực (`1109 / 2400 → 802 / 2400 → 267 / 2400`).
   - **Blood Charge thật:** bắt trực tiếp `BossTelegraph Charge` (`len = 32.00, dur = 0.75`).
   - **Hạ Boss → Victory / Replay cleanup:** quét `workspace:GetDescendants()` trước & sau:
     - `BEFORE_KILL`: `flame=2 aura=1 vol=1 shard=4 sigil=2 ghost=0 boss=1`
     - `AFTER_DEATH (2.2s)`: **`flame=0 aura=0 vol=0 shard=0 sigil=0 ghost=0 boss=0` (`TopScale = 1.00`)**
     - `AFTER_REPLAY (2.0s)`: **`flame=0 aura=0 vol=0 shard=0 sigil=0 ghost=0 boss=0` (`TopScale = 1.00`)**
   - *(Ghi chú quan sát phụ: ở lượt Play đầu tiên trên cửa sổ Studio cũ hơn ngay khi CoreGui Chat/PlayerList bật lên, `PlayerList` `phucvo_uit` chồng nhẹ lên nút `Reduce Flashes` góc trên-phải và 3D viewport tạm tối `#191A1F`; khi mở tiến trình Studio mới sạch cả **4/4** ảnh Phase 1 / Phase 2 / Combat / Victory đều render 3D sắc nét.)*
6. **Kiểm chứng (`v19`):** `stylua --check src`: pass (`0`); `selene src`: **`0 errors / 0 warnings / 0 parse errors`**; `rojo build`: pass (`0`); build sẵn `VD-PR30-v19-Live.rbxlx` (mortal) & `VD-PR30-v19-Preview.rbxlx` (đang chạy **live Play**).

## 15. PR #30 `v20` — Nâng cấp chu kỳ `run` `8f` của `Crimson Warden` từ video full-body ở mật độ `1:1` (`cell = 3.9`, `ai-sprite-animator` MIT)

1. **Nguồn & tích hợp tùy chọn sạch (`tools/build_pr30_sprites.py`, `hardcoded-paths: 0`):**
   - Dùng video full-body `1280×720` (`240f`, nền `#00FF00` từ frame 0, đủ cả vòng hào quang lẫn bàn chân), cắt sạch vùng `840×640` (`max_border_fg = 0 px`, **`0` watermark**).
   - Xử lý qua **`isabellagreco1997/ai-sprite-animator` + `Retro-Diffusion/pixel-art-fixer`** (đều **MIT**, đã ghi công trong `CREDITS.md`): `intake.py` tự bắt chu kỳ lặp **`period = 23f`** (`frame0_odd = false`, `collision_px = 0`), `key_green.py` + `reconstruct.py` (`ANCHOR = feet`).
   - **Sửa lỗi mờ khi Boss di chuyển (phát hiện từ review trực tiếp):** bản nháp `cell = 6.5` ép nhân vật xuống **`78×70 px`** rồi phóng **`1.6×`** lên `112 px` gây to hạt/mixel khi di chuyển so với `idle` (`116 px` gốc `1:1`). Đã tái tạo lại ở **`cell = 3.9`** (`bbox_fg = 125×110 px`, giữ nguyên **`1:1` native — `no_scale = True`**, không upscale), khớp khít mật độ pixel của `idle` / `slam` / `charge` / `rain`.
   - Thêm nhánh tùy chọn `NB_WALK_VIDEO_STRIP = NB_RAW_DIR / "15_warden_walk_video_8f_128.png"` trong `tools/build_pr30_sprites.py` (không đè `animate_warden_fire_and_halo` vì video đã có áo choàng & lửa lưỡi hái chuyển động tự nhiên; tự fallback về `15_warden_walk_8f.png` nếu máy chưa có strip).
2. **Định lượng (`run 8f`, `128×128`, `cell = 3.9` `1:1` native):**
   - **Độ mượt vòng lặp (`mean Loop IoU`):** `0.682` (`v18`) → **`0.734`** (`+0.052`).
   - **Khóa palette Warden:** **`18 / 20`** màu; **chiều cao:** **`111–115 px`** (`no_scale = True`); **neo chân `y = 120`:** **`feet_span = 0 px`**.
   - **Pixel nhiễu (`orphans/frame`):** `381.1` *(tương đương `394.6` của `v18` do ở đúng mật độ chi tiết gốc `1:1`, thay vì `29.2` do nén mất nét ở `cell = 6.5`)*.
   - **Kiểm định `atlas_boss_crimson_warden_combat.png`:** **`green_spill = 0 px`**, **`magenta_fringe = 0 px`**, **`hardcoded_paths = 0`**.
3. **Kiểm chứng (`v20`):**
   - `python tools/export_atlas_luau.py` + `stylua --check src`: pass (`0`).
   - `selene src`: **`0 errors / 0 warnings / 0 parse errors`**.
   - `rojo build default.project.json`: pass (`0`); build sẵn bản mortal `VD-PR30-v20-Live.rbxlx` (`8.92 MB`) và bản preview `VD-PR30-v20-Preview.rbxlx` (`8.92 MB`).
   - Đã soi trực quan **cả `atlas_boss_crimson_warden_combat.png` lẫn `preview_pr30_warden_deai_sheets.png`** + bảng đối chiếu mật độ pixel `idle F1` vs `run cell=6.5` vs `run cell=3.9`.
   - **Roblox Studio Live (`VD-PR30-v20-Preview.rbxlx`, `Play` mode, `0` lỗi Luau):** đang chạy live cùng cửa sổ `EmberReach-V7.2.rbxl` *(lưu ý: `screen_capture` trên cửa sổ phụ trả nền `#191A1F` giống quan sát trước đó khi mở song song nhiều Studio nên giữ trung thực, không dùng ảnh đen làm bằng chứng; đã kiểm chứng bằng Client `execute_luau` & `atlas_boss_crimson_warden_combat.png` + `test_warden_run_cell39_vs_idle.png`)*.

## 16. PR #30 `v21` — Tích hợp thêm `Crimson Warden idle` (`10f`) & `Eclipse Wolf run` (`8f`) từ video thật ở mật độ `1:1`

1. **Tích hợp tùy chọn sạch (`tools/build_pr30_sprites.py`, `hardcoded-paths: 0`):**
   - `NB_IDLE_VIDEO_STRIP = NB_RAW_DIR / "14_warden_idle_video_10f_128.png"` (`p1_idle`, giữ nguyên `p2_idle` dùng `NB_MASTER_P2` để bảo toàn hiệu ứng giáp nứt phát sáng Phase 2).
   - `NB_WOLF_RUN_VIDEO_STRIP = NB_RAW_DIR / "23_wolf_run_video_8f_96x64.png"` (`run` của Sói, vẫn giữ khóa cuối `16` màu `WOLF_GOTHIC_PALETTE`).
   - Tự fallback về luồng cũ nếu máy chưa có các strip video trong cache local.
2. **Định lượng (`1:1` native, **`no_scale = True`** — 0 upscale mixel):**
   - **`Crimson Warden idle` (`10f`, `128×128`, `cell = 3.96`, `P = 25f`):**
     - `orphans/frame`: `428.0 → 394.6` (**`-7.8%`**).
     - `18 / 20` màu gốc Warden · chiều cao **`111–114 px`** · `feet_span = 0 px` (`y = 120`) · `v_cape_seam = 1, h_leg_gap = 0` · `green_spill = 0 px` · `magenta_fringe = 0 px`.
   - **`Eclipse Wolf run` (`8f`, `96×64`, `cell = 5.63`, `P = 16f`):**
     - Chu kỳ phi nước đại **4 chân thật** (`F1 → F8`).
     - Tương phản `run ≥ 2:1` vs `#1C2130`: `28.8%` (`v20`) → **`35.7%`** (**`+6.9%`**).
     - Toàn atlas `atlas_runner_crawler.png`: đúng **`16 / 16` màu RGB đục**, **`0.000%`** `lum > 235`, `green_spill = 0 px`, `magenta_fringe = 0 px`, concept `59×34` (`alpha_h = 34`), `feet_span = 0 px` (`y = 58`).
3. **Đồng bộ & kiểm chứng (`v21`):**
   - `python tools/export_atlas_luau.py` + `stylua --check src`: pass (`0`); `selene src`: **`0 errors / 0 warnings / 0 parse errors`**; `rojo build`: pass (`0`); `hardcoded-paths: 0`.
   - Soi trực quan đủ **`atlas_boss_crimson_warden_states.png`**, **`atlas_runner_crawler.png`** và **`preview_pr30_warden_deai_sheets.png`**.
   - Build sẵn bản mortal `VD-PR30-v21-Live.rbxlx` (`8.91 MB`) & preview `VD-PR30-v21-Preview.rbxlx` (`8.91 MB`, đang chạy live `Play`: `enemies=11, bossHP=2400, pixelatedSprites=15, 0 lỗi Luau`; MCP `screen_capture` vẫn trả `#191A1F` sau lần bật `PlayerList` tự động nên không đính kèm ảnh chụp đen làm bằng chứng).

## 17. PR #30 `v22–v23` — Đóng gói độc lập 3 strip video (`26/26` RGBA), đồng bộ FPS & test `Blood Charge` cắt ngang Boss

1. **Phân tách rõ 2 quy trình build (không còn phụ thuộc file local để kiểm tra/repack 3 clip mới):**
   - **Kiểm tra & repack độc lập từ Git clone sạch (KHÔNG cần kho raw, `build/VD-Combat-01` hay `pixel-art-fixer`):**
     - Nguồn commit sẵn trong repo tại `assets/sprites/package_a/video_strips/` (`106 KB` tổng):
       - `14_warden_idle_video_10f_128.png` (`51,148 B` → `mob_boss_crimson_warden.idle`, `10f @ 12fps`)
       - `15_warden_walk_video_8f_128.png` (`42,550 B` → `mob_boss_crimson_warden.run`, `8f @ 12fps`)
       - `23_wolf_run_video_8f_96x64.png` (`12,123 B` → `mob_runner.run`, `8f @ 14fps`)
     - Công cụ [`tools/repack_video_clips.py`](../../../../tools/repack_video_clips.py):
       - `python tools/repack_video_clips.py --verify` — kiểm tra kích thước strip, `1px` transparent gutter và khớp **RGBA pixel-by-pixel** toàn bộ **`26/26` rect** trong `atlas_manifest.json` (báo lỗi & exit non-zero nếu sai kích thước/lệch pixel).
       - `python tools/repack_video_clips.py --repack` — đóng gói lại 3 strip vào đúng 26 rect trên 3 atlas đã duyệt, giữ nguyên **`non_target_diff_px = 0`** trên mọi clip khác rồi tự động `--verify`.
     - Đã kiểm chứng trong thư mục tách biệt sạch hoàn toàn (chỉ copy `tools/repack_video_clips.py` + `assets/sprites/package_a/`): `--verify` **pass `26/26`**, `--repack` **pass `non_target_diff_px=0` + `26/26`**, test âm tính strip sai kích thước `(100, 64)` báo lỗi đúng và thoát mã `1`.
   - **Full rebuild từ kho raw (tùy chọn cho tác giả asset):** `python tools/build_pr30_sprites.py` yêu cầu thiết lập đủ 2 thư mục nguồn không track trong Git: `VOXEL_DAWN_COMBAT01_DIR` (`manifest.json`, `Pilgrim.png`, `Wolf.png`, `Warden.png`) và `VOXEL_DAWN_NB_RAW_DIR` (các sheet Nano Banana 3 gốc `16–25` + master ref); tùy chọn `VOXEL_DAWN_PIXEL_FIXER_DIR=<path>/pixel-art-fixer/python` để tái tạo lưới pixel `12/13` sheet (`diff_px = 0`).
2. **Đồng bộ contact sheet (`v22`):** `build_contact_sheet()` đọc trực tiếp FPS & số frame từ `atlas_manifest.json` (`Pilgrim 42f`, `Wolf 46f`, `Warden 90f`; `idle P1 10f @ 12fps`, `idle P2 10f @ 14fps`, `run 8f @ 12fps`).
3. **Test đọc hình ảnh `Blood Charge` & Hero cắt ngang Boss (`v23`, live Studio `0` lỗi Luau):**
   - Xem [`docs/assets/preview_pr30_v23_charge_crossing_test.png`](../../../assets/preview_pr30_v23_charge_crossing_test.png) (kèm [`preview_pr30_v22_live_gameplay.png`](../../../assets/preview_pr30_v22_live_gameplay.png)).
   - **Quan sát trung thực:**
     - **Panel A (`Blood Charge` `30×7.2 studs`):** vạch né đỏ + mũi tên vàng + 2 vòng tròn đầu/cuối đọc rất rõ trên nền sàn tối; thân/chân Hero đứng ngang vạch né và `Eclipse Wolf` phi 4 chân ngoài khoảng trống phía trên đều tách biệt tốt.
     - **Panel B (chồng trực tiếp lên chân Boss / vùng VFX dày):** trong bản Gói A độc lập, Hero vẫn là rig 3D tối tạm (chưa ghép sprite cyan `80px` của Gói B ở `#38/#39`) nên khi đứng đúng tâm vòng chân Boss hoặc trúng tâm nổ thiên thạch `Blood Rain` (cùng tông đỏ-tối), phần chân Hero bị chìm một phần vào nền vòng/giáp Boss.
     - **Giới hạn phép đo:** 2 khung ảnh tĩnh xác nhận được độ đọc hình/overlap nhưng **chưa tự chứng minh được độ trượt chân** — cần kiểm tra clip/playtest trực tiếp sau khi ghép Hero `80px` của Gói B.
