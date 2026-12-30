# A-013 · Lượt mỹ thuật PNG v0.1, Nền Night/Blood Moon cho B (`#28`) & Chuẩn bị Animation tách clip

- **Gói viết** — A *(nhánh art riêng **`art/a-v01-lore-animation-slice`**, tách từ `PR #19 @ ba0d509` — không đụng `#19` hay logic gameplay)*
- **Loại** — Bàn giao art PNG / Pipeline animation
- **Trạng thái** — Hoàn tất Phần A (nền `handoff_b28`, bảng so sánh màu/ảnh xám, tool cắt sheet, plumbing tách clip Boss). Chờ `gemini-nano-banana-3` mở lại capacity để sinh 28 keyframe PNG thật.
- **Chờ ai** — Gói B (`#28` ghép thử Marksman `42 px` trên 4 nền) & Mentor (Codex) duyệt so sánh
- **Phiên bản đề xuất** — v1
**Bản code tham chiếu** — `origin/feat/a-visual-audio-polish @ ba0d509`

## 1. Bàn giao 4 nền PNG `12 px/stud` cho Gói B (`#28`)

Thư mục: `docs/assets/handoff_b28/` (**chỉ PNG, không GIF**, cùng camera, cùng mốc chân `y = 310`, dùng đúng gạch `atlas_env_package_a.png`):
- `backdrop_night_empty_12px.png` (`640×420`)
- `backdrop_night_populated_12px.png` (`640×420` — `Eclipse Wolf 34px`, `Eclipse Pilgrim 48px`, `Crimson Warden 1.65× ~114px` + khung đứt nét **`HERO 42px`** đúng `y = 310`)
- `backdrop_bloodmoon_empty_12px.png` (`640×420`)
- `backdrop_bloodmoon_populated_12px.png` (`640×420` — cùng bố cục & mốc chân dưới ánh đỏ Huyết Nguyệt)

## 2. So sánh Bản cũ (Duelyst CC0) vs Bản mới (Nano Banana 3 — `build/VD-A-01/`)

Xem ảnh đầy đủ: `docs/assets/preview_v01_lore_contrast_comparison.png` (có đủ 4 ô: Night Color, Night Grayscale, Blood Moon Color, Blood Moon Grayscale).

Tỷ lệ pixel thân đạt tương phản **WCAG `≥ 2:1`** (loại viền tối gần đen):

| Quái | Night Cũ (`Duelyst`) | Night Mới (`VD-A-01`) | Blood Moon Cũ | Blood Moon Mới | Nhận xét nhanh |
| :--- | :---: | :---: | :---: | :---: | :--- |
| **`Eclipse Pilgrim`** (`Walker`) | `65.3%` | `52.5%` | `65.3%` | `57.2%` | Hết cyan sáng (nhường cyan cho kính Hero B), khe mặt hổ phách & áo choàng rách nổi bật hơn trên cả nền xám. |
| **`Eclipse Wolf`** (`Runner`) | `90.7%` | `52.0%` | `90.7%` | `54.9%` | Hết bị trắng toát toàn thân (`90.7% → 52–55%`), giữ rõ dáng thấp 4 chân, lưng tối + bờm bạc + dấu trăng đỏ. |
| **`Crimson Warden`** (`Boss`) | `62.6%` | `44.7%` | `63.9%` | `47.4%` | Dáng hiệp sĩ sắt đen + ấn nhật thực vỡ + liêm lửa sắc nét, rõ chất Boss Hồi I; phần giáp sắt tối tạo độ sâu mạnh. |

*(Bộ sprite chuẩn hóa từ 4 concept được lưu riêng tại `assets/sprites/package_a/v01_concepts/` — **chưa** ghi đè atlas production của `#19`.)*

## 3. Tách riêng 3 clip Boss & cờ QA `HideSecondaryVFX`

- **`src/client/PixelSpriteRenderer.luau`:**
  - `Slam` ưu tiên clip riêng `slam` (`1..4` wind-up & peak hold theo `ActionDuration`, `5..8` bổ xuống + rút liêm trong `0.8s`), fallback an toàn về `attack` cũ cho tới khi đủ 28 keyframe PNG.
  - `Charge` / `Rain` ưu tiên `charge_windup` / `rain_windup`, fallback về `attack` cũ.
  - `mob_runner` (`Eclipse Wolf`) bổ sung `WalkDist` bám **quãng đường di chuyển thực tế** để chu kỳ 4 chân không trượt; `mob_walker` (`Eclipse Pilgrim`) lệch pha đi bộ theo `BobPhase` từng con.
  - Hỗ trợ `Workspace:GetAttribute("HideSecondaryVFX") == true` để tắt VFX phụ (burst, slash, aura, embers) khi kiểm thử khả năng nhận diện tư thế Boss độc lập.
- **`src/client/BossTelegraphVFX.luau`:** tôn trọng `HideSecondaryVFX` cho burst/afterimage/shockwave/sky-lance, giữ nguyên hình học cảnh báo đỏ trên sàn.

## 4. Pipeline cắt keyframe PNG & Trạng thái 28 frame

- Đã thêm [`tools/slice_animation_sheet.py`](../../../../tools/slice_animation_sheet.py) (chroma-key flood-fill `#FF00FF` + fringe despill + căn chung union canvas & `FeetAnchorPx` + xuất từng frame PNG & atlas `1px` gutter) — đã `--self-test` OK.
- Đã lưu đủ 4 prompt sẵn sàng chạy tại [`docs/ANIMATION_SLICE_PROMPTS.md`](../../../ANIMATION_SLICE_PROMPTS.md).
- **Trạng thái thật:** Trong lượt chạy này, máy chủ `gemini-nano-banana-3` trả về **`HTTP 503 UNAVAILABLE (No capacity available)`** ở cả 4 yêu cầu sinh sprite sheet song song. Nhóm **không** kéo giãn PNG tĩnh để giả chuyển động — sẽ sinh đủ 28 frame thật (`Pilgrim 6f`, `Wolf 6f`, `Warden Slam 8f`, `Warden Charge 4f + Rain 4f`) ngay khi server mở capacity hoặc khi Phúc thả 4 sheet từ Nano Banana 3 vào `build/VD-A-01/sheets/`.

## Kiểm thử và bàn giao

- `stylua --check src/`, `selene src/`, `rojo build`, `git diff --check`: xem kết quả trong PR.
- `tools/build_v01_art_handoff.py`: tạo thành công 4 nền `handoff_b28`, 5 PNG concept chuẩn hóa và bảng so sánh màu/ảnh xám.
- `tools/slice_animation_sheet.py --self-test`: pass (`SELF_TEST OK frames=1 cell=(39, 58) feet=(19, 56) atlas=(1024, 64)`).
- Chưa chạy Studio 2-pass (`HideSecondaryVFX` true/false) vì đang chờ 28 frame keyframe thật; giữ nguyên AI, hitbox, damage, thưởng và `PR #19 @ ba0d509`.
