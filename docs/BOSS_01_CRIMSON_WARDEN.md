# Boss 01 Specification — `CRIMSON WARDEN` (Hồi I: Tế Đàn Nhật Quỹ)

> **Tham chiếu kỹ thuật:** [`src/server/BossService.luau`](../src/server/BossService.luau) · **Chủ đề `A-007`:** [`docs/agents/topics/A-007-pixel-animation-bible/A.md`](agents/topics/A-007-pixel-animation-bible/A.md) · **Sprite Kit PR #15:** `art/a007-sprite-pipeline` (`fcc447a`).

---

## 1. Hồ sơ Boss & Kể chuyện qua ngoại hình

| Thuộc tính | Giá trị thiết kế |
| :--- | :--- |
| **Tên hiển thị** | `CRIMSON WARDEN` |
| **Danh hiệu (1 dòng)** | *Kẻ Gác Ngưỡng Huyết Thực* |
| **Vai trò cốt truyện** | Nguyên là **Tư Tế Trưởng** của *Tế Đàn Nhật Quỹ*. Khác với quái vật vô tri, ông ta hiểu rằng **đánh thức Bình minh cũng là xé toạc vết thương của Nhật Thần** — nên chấp nhận bị Trăng Máu ăn mòn để chặn bất kỳ ai thắp sáng 4 `Dawn Beacons`. |
| **Vũ khí & Silhouette** | Giáp gothic sẫm màu tương phản mạnh với nền `#1C2130`, **đại liêm lưỡi đỏ thẫm** quét vòng cung rõ nét, luồng aura đỏ từ mũ/vai và cột sáng giáng thẳng từ trời. |
| **Bộ sprite CC0 đã đóng gói (PR #15)** | `units_boss_chaosknight` (`open-duelyst/duelyst`, `CC0-1.0`) → `atlas_boss_crimson_warden_combat.png` (`1024×1024`, 52f) + `atlas_boss_crimson_warden_states.png` (`1024×512`, 21f). |
| **Tỷ lệ hiển thị** | `nativeBodyHeightPx = 69px` → **mặc định `recommendedDisplayScale = 1.53×`** (`105.57 px` / `8.80 studs` = `2.20×` Hero `48px`, `1.85×` Walker gốc `57px`); **giữ `1.85×`** (`127.65 px` / `10.64 studs`) làm mốc thử A/B trong Studio *(chờ kiểm tra mixel & rung pixel khi di chuyển)*. |

---

## 2. Kịch bản Màn Xuất Hiện `1.8s` (An toàn Co-op & Đồng bộ Server)

> **Quy tắc bắt buộc từ `A-007` (Mentor Codex):** Không khóa di chuyển/ngắm/Dash của người chơi, **không ép camera cả đội về một chỗ**, Boss **bất tử & chưa bật AI** trong suốt `1.80s`. Mọi mốc thời gian bám theo **đồng hồ server** (`Workspace:GetServerTimeNow()`) để client vào muộn vẫn đồng bộ đúng.

| Mốc thời gian | Hình ảnh & Sprite (`PR #15`) | Âm thanh (SFX) | Hành vi Server / An toàn Co-op |
| :---: | :--- | :--- | :--- |
| **`0.00 – 0.40s`** | Bầu trời chuyển dần sang **Crimson Fog** (Wave 5 Blood Moon). Xuất hiện viền **letterbox nhẹ `8%`** trên/dưới HUD. Tụ quầng sáng đỏ tại vị trí spawn `(0, 1, -34)`. | **Trống đồng trầm ngân** (low resonant boom) + gió rít nhẹ. | Server đánh dấu `IntroActive = true`, trì hoãn AI, damage cận chiến và lượt spawn quái phụ. Người chơi vẫn `WASD`, `Dash`, ngắm tự do. |
| **`0.40 – 0.90s`** | **Cột sáng đỏ giáng từ trời xuống** (`attack` keyframes `27..36`, ưu tiên `reduceFlashesSafePillarFrames = [29, 32, 35, 36]` khi bật giảm chớp) chạm đất `(0, 1, -34)`; tung bụi vỡ gạch và vết nứt `SurfaceGui` trên sân. | Tiếng sấm xé không khí + âm kim loại va đá. | Boss chưa nhận sát thương (`Invulnerable = true`). |
| **`0.90 – 1.00s`** | **Impact cục bộ quanh Boss** bằng `fx_impactredbig` (`atlas_vfx_package_a.png`), **không chớp trắng toàn màn hình** khi `ReduceFlashes = true`. Hitstop `40–60 ms` **chỉ áp lên sprite VFX Boss**, không dừng input. | Đòn nện trầm (*sub-drop*). | Nếu `ReduceCameraShake = false`, rung nhẹ ngắn trong phạm vi gần Boss. |
| **`1.00 – 1.80s`** | Hiện **thanh tên & danh hiệu Boss**:<br>**`CRIMSON WARDEN`** — *Kẻ Gác Ngưỡng Huyết Thực*<br>Kèm **1 dòng thoại duy nhất**:<br>*"Đừng thắp ngọn lửa ấy... Ngươi không biết thứ gì đang ngủ sau Bình Minh đâu."* | Ngân âm chuông rạn nhỏ dần. | Duy trì `IntroActive = true` cho đến hết `1.80s`. |
| **`≥ 1.80s`** | Thu gọn letterbox mượt, Boss chuyển sang `idle` / `run`, mở thanh máu Boss và bắt đầu giao tranh. | Bật nhạc nền Blood Moon (layer nhịp trống + dây căng). | Server set `IntroActive = false`, bật AI, sát thương và cho phép Boss nhận damage bình thường. |

---

## 3. Bảng Chiêu Thức × Animation × Ý Nghĩa Cốt Truyện

*Mọi thông số sát thương, bán kính và thời lượng dưới đây **khớp 100%** với [`src/server/BossService.luau`](../src/server/BossService.luau) hiện hành (`FLOOR_EFFECT_Y = 1.06`, `RECOVERY_WINDOW_SECONDS = 0.8`).*

| Chiêu thức | Thông số Server hiện tại (`BossService.luau`) | Sprite & VFX ánh xạ (`PR #15`) | Ý nghĩa kể chuyện (Lore-in-Action) |
| :--- | :--- | :--- | :--- |
| **1. `Crimson Slam`**<br>*(Phán Quyết Huyết Thực)* | • Telegraph vòng tròn đỏ `Radius = 12` studs<br>• Duration: **`1.1s`** (P1) / **`0.9s`** (P2)<br>• Damage: **`34`**<br>• Recovery: **`0.8s`** | • Tụ lực: `atk_00..atk_17` (scale FPS khớp `1.1s`/`0.9s`)<br>• **Marker va chạm:** **`cleaveImpactFrame = 19`**, **`pillarImpactFrame = 27`**<br>• `ReduceFlashes` safe pillar: `[29, 32, 35, 36]`<br>• VFX: `fx_impactredbig` + `fx_explosionbig` | Cú giáng đại liêm mô phỏng **nghi lễ phong ấn** — Boss đập xuống đất như cố đóng chặt vết nứt nhật thực lại. |
| **2. `Blood Charge`**<br>*(Vết Cắt Tàn Nguyệt)* | • Telegraph vạch chữ nhật `Length = 32`, `Width = 6.0` studs<br>• Duration: **`0.9s`** (P1) / **`0.75s`** (P2)<br>• Lao `0.42s`, hit radius `3.6` studs<br>• Damage: **`38`**<br>• Recovery: **`0.8s`** | • Lao: `run` (tốc độ cao) + `atk_05..atk_15` (arc chém)<br>• VFX vệt chém: `fx_fireslash` (`atlas_vfx_package_a.png`) | Nhát lướt dứt khoát của cựu Tư Tế Trưởng — ép người chơi phải đọc hướng và `Dash` sang ngang. |
| **3. `Blood Rain`**<br>*(Mưa Tro Nhật Thần)* | • **`4`** vòng (P1) / **`5`** vòng (P2), `Radius = 5.4` studs<br>• Duration: **`1.05s`** (P1) / **`0.9s`** (P2), `Stagger = 0.18s`<br>• Damage: **`26`** | • Gọi chiêu: `atk_10..atk_15` (vòng tròn nghi lễ trên đầu)<br>• Nổ lệch nhịp: `fx_bloodbig` + `fx_impactredbig` | Những giọt "mưa máu" rơi từ **vết thương trên bầu trời**, buộc cả đội liên tục di chuyển khỏi vùng nguy hiểm. |
| **4. `Phase 2 — Vết Nứt Nhật Thần`**<br>*(Kích hoạt tại **`≤ 50% HP`**)* | • `PhaseShift` `Radius = 14`, `Duration = 0.7s`<br>• Đổi màu mắt `IsEye` sang **vàng–đỏ `RGB(255, 224, 64)`**<br>• Triệu hồi **`4 Runner`** | • Hoạt ảnh chuyển pha: `hit` → `atk_24..atk_32` + aura vàng–đỏ (tạo tint sáng cục bộ)<br>• Dòng thoại ngắn (1 lần): *"Thấy chưa? Ánh sáng đó đang chảy máu..."* | Khi giáp nứt quá nửa, **thần lực vàng của Nhật Thần rò ra ngoài** — hé lộ sớm bí mật lớn của trò chơi trước khi kết thúc Hồi I. |

---

## 4. Kết thúc Hồi I — Tách rạch ròi `BossDefeat` và `Victory`

Theo phản biện `A-007` về logic [`WaveService.luau`](../src/server/WaveService.luau), **hạ Boss chưa đồng nghĩa với Victory** nếu vẫn còn quái sống hoặc hàng đợi spawn chưa cạn:

1. **`BossDefeat` (Ngay khi HP Boss chạm `0`):**
   - Chạy clip `death` (13 frames từ `atlas_boss_crimson_warden_states.png`), hitstop cục bộ `80–100 ms` trên animation kết liễu (không khóa input người chơi).
   - Hiệu ứng tro đỏ tan dần; câu cảm thán nhẹ ở HUD Boss: *"...Ánh sáng... cuối cùng vẫn gọi ngươi tới..."* (tùy chọn tắt/mờ nhanh sau `2.0s`).
   - Chiến đấu vẫn tiếp diễn nếu còn `Runner`/`Walker` sống trên sân.
2. **`Victory` (Chỉ khi `WaveService` xác nhận hết hàng đợi spawn VÀ 0 quái sống):**
   - Toàn bộ **4 `Dawn Beacons`** đồng loạt phát clip `activate` (lửa vàng rực từ `atlas_dawn_beacon_obelysk.png`).
   - Ánh sáng chuyển từ **Crimson Fog** sang **Bình minh vàng ấm**.
   - **Cú móc sang Hồi II (`Foreshadowing`):** Phía trên quầng sáng *DAWN RECLAIMED*, lóe thoáng **1 vết nứt mảnh màu đỏ–đen** như vết rạn trên tấm kính bầu trời trước khi bảng kết quả trận hiện ra.

---

## 5. Âm thanh & Tiếp cận (Accessibility)

- **`ReduceFlashes` (bật giảm chớp toàn màn hình mặc định):** Mọi impact frame (`fx_impactredbig`, `PhaseShift`, `Victory`) chỉ phát **cục bộ quanh thực thể**, không vượt ngưỡng `≤ 3` lần chớp/giây (tham khảo W3C WCAG).
- **`ReduceCameraShake` (tùy chọn độc lập):** Cho phép tắt rung camera khi Boss dậm đất/chuyển pha mà vẫn giữ trọn telegraph đỏ rõ ràng trên mặt đất.
- **Nhóm SFX cần chuẩn bị (ưu tiên CC0 như Kronbits / jsfxr):**
  - `sfx_boss_drum_intro` — trống đồng trầm mở màn `1.8s`
  - `sfx_boss_pillar_slam` — cột sáng bổ xuống đất
  - `sfx_boss_scythe_charge` — gió chém vệt lưỡi liêm
  - `sfx_boss_phase2_crack` — âm giáp nứt + ngân vàng trầm
  - `sfx_boss_defeat` *(đã có mẫu `assets/audio/sfx_boss_defeat.wav` trong kit cũ để tham khảo)*

---

## 6. Cổng nghiệm thu 6 tiêu chí ("Chất lượng > Số lượng")

Chỉ bắt đầu dựng code/sprite cho **Boss Hồi II (`ASHFORGED CANTOR`)** sau khi `CRIMSON WARDEN` đạt đủ **6/6** trong Roblox Studio:

- [ ] **1. Ngoại hình & Tỷ lệ:** Dễ nhận diện ngay trong `0.5s` giữa `30–50` quái, không cắt sừng/vũ khí/cột sáng, tỷ lệ Boss/Hero/Walker khớp `A-007` & `Gói B`.
- [ ] **2. Màn xuất hiện `1.8s` chuẩn Co-op:** Đồng bộ theo thời gian server, không khóa `WASD`/`Dash`/ngắm, không ép camera, Boss bất tử trong `1.8s`.
- [ ] **3. Animation khớp Telegraph:** `Crimson Slam` (`1.1s`/`0.9s`), `Blood Charge` (`0.9s`/`0.75s`), `Blood Rain` (`1.05s`/`0.9s`) khớp đúng thời điểm nổ damage.
- [ ] **4. Phase 2 lột xác rõ rệt:** Mắt/hào quang chuyển vàng–đỏ rõ ràng tại `≤ 50% HP`, gọi `4 Runner`, hiện 1 dòng thoại ngắn đúng thời điểm.
- [ ] **5. Tách biệt `BossDefeat` vs `Victory`:** Hạ Boss khi còn quái vẫn chiến đấu tiếp; chỉ khi dọn sạch mới kích hoạt 4 `Dawn Beacons` & `DAWN RECLAIMED`.
- [ ] **6. Hiệu năng & An toàn thị giác:** Đạt mục tiêu benchmark của `A-007` (50 Walker + Boss hướng tới `60 FPS`), `ReduceFlashes` và `ReduceCameraShake` hoạt động tốt.
