# A-013 · Nâng cấp toàn vẹn Mob (`Combat-01`), Khử chất AI & Hoàn thiện `Crimson Warden` (82 frame) + Boss VFX

- **Gói viết** — A *(nhánh art riêng **`art/a-v01-lore-animation-slice`**, tách từ `PR #19 @ ba0d509` — không đụng `#19` hay file của Gói B)*
- **Loại** — Asset PNG production + Animation + Final Boss VFX
- **Trạng thái** — Hoàn tất nâng cấp cả 2 mob thường (`Pilgrim 32f`, `Wolf 32f`), **bỏ hẳn Boss Duelyst cũ & bộ procedural `VD-Combat-02/Slam1`**, đưa bộ **`Crimson Warden` gothic 82 frame (`128×128`)** + final Boss VFX vào code và kiểm chứng.
- **Chờ ai** — Mentor (Codex) & Phúc review visual sheet + Studio QA trước khi merge `PR #30`.
- **Phiên bản đề xuất** — v2.0.0 (`atlas_manifest.json`)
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
