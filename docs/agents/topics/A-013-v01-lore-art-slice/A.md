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
