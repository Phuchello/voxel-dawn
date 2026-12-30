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

## 5. Nâng cấp Part 2: Pixel-Art Boss Skill VFX từ Nano Banana 3 & Chuyển động mượt 60 FPS

Đáp ứng trực tiếp góp ý về hiệu ứng chiêu thức còn kiểu "lóe màu" và thao tác Boss chưa đủ mềm — **thay hoàn toàn VFX vẽ tay Python bằng 16 bộ ảnh thật từ Nano Banana 3** đã tách nền sạch viền hồng, bỏ watermark, khóa đúng **20 màu gốc `Warden.png`** (`1px` gutter, không nhòe):

### 5.1. Ba atlas Pixel-Art VFX & Floor Decals (`tools/build_boss_vfx_assets.py`)
Ảnh kiểm chứng: [`docs/assets/preview_pr30_boss_vfx_assets.png`](../../../assets/preview_pr30_boss_vfx_assets.png).

- **`atlas_vfx_boss_skills.png` (`1024×1024`, `28 frame` `128×128`):**
  - `vfx_crimson_cleave` (`8f @ 18fps`): lưỡi liêm lửa cong quét chéo.
  - `vfx_slam_eruption` (`8f @ 16fps`): cột nổ nham thạch + khói đỏ + đá obsidian văng.
  - `vfx_charge_skid` (`4f @ 14fps`): tia lửa & bụi đá cày đất khi Boss phanh dừng cuối đường lao.
  - `vfx_blood_meteor` (`8f @ 16fps`): thiên thạch máu obsidian rơi chéo đúng nhịp nổ `0.34s` trước tick sát thương.
- **`atlas_vfx_boss_cinematics.png` (`1024×1024`, `24 frame` `128×128`):**
  - `vfx_solar_pillar` (`8f @ 14fps`): cột sáng nhật thực có vòng rune vàng xoay xoắn (`Intro` & `Phase 2`).
  - `vfx_eclipse_burst` (`8f @ 16fps`): vòng nổ mặt trời nứt vỡ khi chuyển `Phase 2`.
  - `vfx_boss_ash_burst` (`8f @ 12fps`): mưa tro tàn vàng-đỏ bốc lên khi `BossDefeat`.
- **`atlas_vfx_boss_floor.png` (`1024×512`, `7 decal` `SurfaceGui` Top-Down 90°):**
  - `telegraph_ring_outer` (`192×192`), `telegraph_ring_fill` (`192×192`), `telegraph_charge_lane` (`128×256`), `decal_slam_crater` (`192×192`), `decal_shockwave_ring` (`192×192`, tông trắng trung tính để nhuộm P1 đỏ / P2 vàng), `decal_rain_sigil` (`192×192`), `decal_boss_aura` (`192×192`).
- *(Chưa thấy file `03_vfx_charge_spearwave` trong Downloads nên tạm dùng `vfx_crimson_cleave` dọc đường lao + `vfx_charge_skid` tại điểm phanh — có thể thay thế ngay khi bổ sung file 03.)*

### 5.2. Chuyển động Boss mượt 60 FPS & `86 frame` (`40 states + 46 combat`)
- **Thay `intro 8f`, `death 8f`, `run 8f` bằng bản Nano Banana 3 thật** (`15_warden_walk_8f`, `16_warden_intro_8f`, `17_warden_death_8f`, khớp tỉ lệ `P1_0.png` & khóa 20 màu `Warden.png`).
- **Nội suy `VisualAnchor` phía client (`RenderStepped`):** tách hiển thị `BillboardGui` khỏi bước `PivotTo` ~20 Hz của server bằng damping mũ (`rate = 40` khi Charge, `22` Boss thường, `26` mob; snap khi jump `> 12 studs`) → hết khựng hình.
- **Đường cong keyframe phi tuyến (`evalTimedCurve`) & lực nảy định hướng (`NudgeX`):** giữ nhịp căng trên đỉnh giơ liêm (`slam F5–F6`), quét nhanh qua đòn chém (`F7–F9`), kéo lùi nén lực trước khi lao (`charge F3–F4`) và khựng phanh cuối đường lao.
- **Khóa hướng quay có trễ (`ForcedFlip` + hysteresis `0.06`):** không giật lật trái/phải khi di chuyển sát trục X.
- **Tăng thêm 6 frame chuyển tiếp mượt** (`slam 12→14f`, `charge_windup 10→12f`, `rain_windup 10→12f`).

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
