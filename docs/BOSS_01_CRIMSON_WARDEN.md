# Boss 01 Specification — `CRIMSON WARDEN` (Hồi I: Tế Đàn Nhật Quỹ)

> **Tham chiếu kỹ thuật:** [`src/server/BossService.luau`](../src/server/BossService.luau) · [`src/server/WaveService.luau`](../src/server/WaveService.luau) · [`src/server/DummyTargetService.luau`](../src/server/DummyTargetService.luau) · [`src/shared/Config/GameConfig.luau`](../src/shared/Config/GameConfig.luau) · **Sprite Kit PR #15:** `art/a007-sprite-pipeline` (`fcc447a`).

---

## 1. Hồ sơ Boss & Kể chuyện qua ngoại hình

| Thuộc tính | Giá trị thiết kế |
| :--- | :--- |
| **Tên hiển thị** | `CRIMSON WARDEN` |
| **Danh hiệu (1 dòng)** | *Kẻ Gác Ngưỡng Huyết Thực* |
| **Vai trò cốt truyện** | Nguyên **Tư Tế Trưởng** của *Tế Đàn Nhật Quỹ*. Ông ta biết đánh thức Bình minh cũng là làm rách vết thương của Nhật Thần, nên chấp nhận bị Trăng Máu ăn mòn để chặn người chơi vượt qua ngưỡng cửa Hồi I. |
| **Vũ khí & Silhouette** | Giáp gothic sẫm màu tương phản với nền `#1C2130`, **đại liêm lưỡi đỏ thẫm** quét vòng cung rõ nét, luồng aura đỏ từ mũ/vai và cột sáng giáng thẳng từ trời. |
| **Bộ sprite CC0 (PR #15 `fcc447a`)** | `units_boss_chaosknight` (`open-duelyst/duelyst`, `CC0-1.0`) → `atlas_boss_crimson_warden_combat.png` (`1024×1024`, 52f) + `atlas_boss_crimson_warden_states.png` (`1024×512`, 21f). |
| **Tỷ lệ hiển thị** | `nativeBodyHeightPx = 69px` → **mặc định `recommendedDisplayScale = 1.53×`** (`105.57 px` / `8.80 studs` = `2.20×` Hero `48px`, `1.85×` Walker gốc `57px`); **giữ `1.85×`** (`127.65 px` / `10.64 studs`) làm `imposingTest` để so sánh trong Studio *(kiểm tra mixel & rung pixel khi di chuyển)*. |

---

## 2. Hợp đồng kỹ thuật `BossIntroState` (`1.80s`, An toàn Co-op & Đồng bộ Server)

> **Quy tắc tương thích Gói B:** Giữ nguyên **`WavePhase = "Active"`** khi Boss spawn; dùng **`IntroActive`** làm trạng thái phụ để không làm thay đổi hợp đồng API `GetPhase()` mà Gói B đang dùng.

### 2.1. Kiểu dữ liệu đồng bộ & công thức phía Client

```lua
type BossIntroState = {
	MatchId: number,        -- Tăng mỗi lần Restart để vô hiệu hóa callback trận cũ
	BossId: number,         -- ID thực thể Boss từ EnemyService
	IntroActive: boolean,   -- true trong [IntroStartedAt, IntroEndsAt)
	IntroStartedAt: number, -- Workspace:GetServerTimeNow() lúc spawn thành công
	IntroEndsAt: number,    -- IntroStartedAt + 1.80
}
```

Client tính tiến độ dựa hoàn toàn trên **đồng hồ server** (không tự đếm `task.wait(1.8)` cục bộ):

```lua
local duration = math.max(0.001, state.IntroEndsAt - state.IntroStartedAt)
local progress = math.clamp((workspace:GetServerTimeNow() - state.IntroStartedAt) / duration, 0, 1)
```

- Client vào muộn `1.2s` → thấy ngay `0.6s` còn lại.
- Client vào sau `IntroEndsAt` → bỏ qua intro, vào thẳng trạng thái chiến đấu.

### 2.2. Ba đường logic bắt buộc phải bảo vệ phía Server (P0)

| Service | Trách nhiệm bắt buộc trong khi `IntroActive == true` |
| :--- | :--- |
| **`BossService.luau`** | Trì hoãn AI, di chuyển, melee và toàn bộ kỹ năng cho tới khi `GetServerTimeNow() >= IntroEndsAt` (gắn với `sessionToken` / `MatchId`). |
| **`WaveService.luau`** | Trì hoãn hàng đợi spawn quái phụ trong suốt `1.80s` intro; giữ nguyên `WavePhase = "Active"`. |
| **`DummyTargetService.luau` (`ApplyDamage`, dòng 690)** | **Chặn trực tiếp sát thương vào Boss** khi `IntroActive == true` (mọi nguồn: súng, `Turret`, `Fatebound`). **Không** phát hit-confirm, **không** cộng `Diamonds ◆`, **không** kích hoạt lifesteal hay hiệu ứng trúng đòn khi Boss bất tử. |

### 2.3. Quy định xử lý 5 trường hợp bất thường (Edge Cases)

1. **`Game Over` giữa intro:** Hủy ngay cinematic trên tất cả client và đưa `IntroActive = false`.
2. **`Restart` giữa intro:** Tăng `MatchId` và xoay `sessionToken` trong `BossService` để mọi callback cũ tự hủy.
3. **Boss spawn thất bại (`nil`):** Không bật `IntroActive` (hoặc tắt ngay + ghi log lỗi) để tránh treo trận vĩnh viễn.
4. **Người chơi vào muộn (Late Join):** Server gửi lại snapshot `BossIntroState` hiện tại khi client đăng ký sẵn sàng.
5. **Chặn thưởng/proc khi bất tử:** Mọi đòn bắn/Turret trúng Boss trong `1.80s` bị `ApplyDamage` từ chối sạch sẽ trước khi gọi callback `OnDamaged`.

### 2.4. Kịch bản hình ảnh & âm thanh `1.80s` *(tên clip đúng `atlas_manifest.json` PR #15)*

| Mốc thời gian | Hình ảnh & Sprite (`PR #15 fcc447a`) | Âm thanh (SFX) | Điều khiển người chơi |
| :---: | :--- | :--- | :--- |
| **`0.00 – 0.40s`** | Crimson Fog phủ sân, viền letterbox nhẹ `8%` (không che tâm ngắm), quầng đỏ tụ tại `(0, 1, -34)`. | Trống đồng trầm ngân + gió rít. | Tự do `WASD`, `Dash`, ngắm. |
| **`0.40 – 0.90s`** | Cột sáng đỏ giáng xuống (`attack` frames `27..36`; ưu tiên `reduceFlashesSafePillarFrames = [29, 32, 35, 36]` khi bật `ReduceFlashes`). | Sấm xé + âm va đá. | Tự do `WASD`, `Dash`, ngắm. |
| **`0.90 – 1.00s`** | Impact cục bộ quanh Boss bằng **`impact_red_big`** (hitstop `40–60 ms` **chỉ áp lên sprite VFX**, không dừng input). | Đòn nện trầm (*sub-drop*). | Tự do `WASD`, `Dash`, ngắm. |
| **`1.00 – 1.80s`** | Banner tên **`CRIMSON WARDEN`** — *Kẻ Gác Ngưỡng Huyết Thực* + **1 dòng thoại 5 từ**: ***"Đừng đánh thức Bình Minh."*** *(Câu dài 16 từ lưu trong nhật ký Boss sau trận.)* | Ngân âm chuông rạn nhỏ dần. | Tự do `WASD`, `Dash`, ngắm. |
| **`≥ 1.80s`** | Thu letterbox, mở thanh máu Boss, chuyển `idle`/`run`, bắt đầu giao tranh. | Bật nhạc nền Blood Moon. | Server set `IntroActive = false`. |

---

## 3. Chiêu thức × Animation × Bug cần sửa trước khi nghiệm thu

> **⚠️ P0 Gameplay Bug đã phát hiện trong `src/server/BossService.luau` (`Blood Charge`):**
> Hiện tại vùng cảnh báo chữ nhật có **`Width = 6.0` studs**, trong khi phép kiểm tra va chạm dùng bán kính **`3.6` studs** (tương đương bề rộng **`7.2` studs** — tràn ra ngoài vạch cảnh báo **`0.6` stud mỗi bên**!). Ngoài ra cần kiểm tra khớp hình học cả **hai đầu đường lao** và **kẹp biên sân `ARENA_SIZE`**.
> **Yêu cầu bắt buộc:** Đồng bộ hình học telegraph với đúng vùng gây damage trước khi nghiệm thu Cổng 3.

*Tất cả tên clip VFX dưới đây dùng **chính xác tên trong `assets/sprites/package_a/atlas_manifest.json` (PR #15 `fcc447a`)**: `impact_red_big`, `explosion_big`, `blood_burst_big`, `fire_slash`.*

| Chiêu thức | Thông số Server hiện tại (`BossService.luau`) | Clip Atlas PR #15 (`fcc447a`) | Ghi chú kỹ thuật & Lore |
| :--- | :--- | :--- | :--- |
| **1. `Crimson Slam`**<br>*(Phán Quyết Huyết Thực)* | • Telegraph vòng tròn `Radius = 12` studs<br>• Duration: **`1.1s`** (P1) / **`0.9s`** (P2)<br>• Damage: **`34`** · Recovery: **`0.8s`** | • Tụ lực: `attack[0..17]` (scale FPS khớp `1.1s`/`0.9s`)<br>• **Markers:** `cleaveImpactFrame = 19`, `pillarImpactFrame = 27`<br>• Safe pillar: `[29, 32, 35, 36]`<br>• VFX: **`impact_red_big`** + **`explosion_big`** | Đập đại liêm mô phỏng nghi lễ phong ấn — cố đóng vết nứt nhật thực lại. |
| **2. `Blood Charge`**<br>*(Vết Cắt Tàn Nguyệt)* | • Telegraph vạch `Length = 32`, **`Width = 6.0`** *(⚠️ đang lệch hitbox `7.2` — P0 cần sửa)*<br>• Duration: **`0.9s`** (P1) / **`0.75s`** (P2)<br>• Dash: **`0.42s`** · Damage: **`38`** · Recovery: **`0.8s`** | • Lao: `run` + `attack[0..10]` → `attack[19]`<br>• VFX vệt chém: **`fire_slash`** | Nhát lướt dứt khoát buộc người chơi đọc vạch và `Dash` sang ngang. |
| **3. `Blood Rain`**<br>*(Mưa Tro Nhật Thần)* | • **`4`** vòng (P1) / **`5`** vòng (P2), `Radius = 5.4` studs<br>• Duration: **`1.05s`** (P1) / **`0.9s`** (P2), `Stagger = 0.18s`<br>• Damage: **`26`** | • Gọi chiêu: `attack[6..15]`<br>• Nổ lệch nhịp: **`blood_burst_big`** + **`impact_red_big`** | Những giọt "mưa máu" rơi từ vết thương bầu trời. *(Lưu ý: `blood_burst_big_14` là frame fade-out trong suốt chủ đích.)* |
| **4. `Phase 2 — Vết Nứt Nhật Thần`**<br>*(tại **`≤ 50% HP`**, kích hoạt **đúng 1 lần**)* | • `PhaseShift` `Radius = 14`, `Duration = 0.7s`<br>• Gọi **`4 Runner`**<br>• Hiện 1 lần: ***"Thấy chưa? Ánh sáng đang chảy máu."*** | • `hit` → `attack[24..32]`<br>• **Hiển thị 2D Sprite:** vì `IsEye` chỉ đổi màu được trên model voxel cũ, bản 2D sprite sẽ dùng **lớp hào quang/mắt vàng–đỏ (`RGB(255, 224, 64)`) hoặc tint variant cục bộ** (tôn trọng `ReduceFlashes`). | Khi giáp nứt quá nửa, thần lực vàng của Nhật Thần rò rỉ ra ngoài. |

---

## 4. Kết thúc Hồi I — Tách `BossDefeat` vs `Victory` & Xử lý Boss chết cuối cùng

Theo kiểm tra code trên `main`:
- [`BossService.luau` dòng 416](../src/server/BossService.luau#L416) phát `BossDefeat`.
- [`WaveService.luau` dòng 422](../src/server/WaveService.luau#L422) kiểm tra hết hàng đợi spawn + 0 quái sống rồi kích hoạt `Victory`.
- [`DummyTargetService.luau` dòng 731](../src/server/DummyTargetService.luau#L731) **hủy model Boss ngay khi chết** — trong khi clip `death` của PR #15 dài **`13 frame @ 10 FPS = 1.3s`**.

**Phương án chốt (không trì hoãn trao thưởng hoặc kéo dài trận đấu):**
1. **Phía Server:** Xác nhận `Victory` và trao thưởng **ngay khi đủ điều kiện** (không chờ cinematic phía client).
2. **Phía Client khi `BossDefeat`:** **Tạo/giữ một bản sao sprite `death` độc lập** tại vị trí cuối của Boss để chạy trọn **`1.3s`** ngay cả khi model server đã bị hủy; hiện dòng thoại cuối ***"Ta đã cố giữ ngươi lại..."*** (`≤ 2.0s`).
3. **Phía Client khi `Victory`:** Nếu Boss là quái cuối cùng và clip `death` đang chạy, **xếp hàng hiệu ứng `Dawn Reclaimed` phát nối tiếp ngay sau khi `death` kết thúc** — đồng loạt kích hoạt 4 `Dawn Beacons` (`activate` từ `atlas_dawn_beacon_obelysk.png`), chuyển ánh sáng sang bình minh vàng, và thoáng lộ 1 vết nứt mảnh gợi mở Hồi II. *(Hoạt động sạch sẽ kể cả khi đội chưa mua Beacon nào trong v0.1.)*

---

## 5. Âm thanh & Tiếp cận (Accessibility)

- **`ReduceFlashes` (giảm chớp toàn màn hình mặc định):** Impact (`impact_red_big`), `PhaseShift` và `Victory` chỉ chớp cục bộ, giữ nhịp `≤ 3` lần/giây (tham khảo W3C WCAG).
- **`ReduceCameraShake` (tùy chọn độc lập):** Có thể tắt rung camera riêng biệt mà không ảnh hưởng telegraph.
- **SFX cần chuẩn bị (ưu tiên CC0 như Kronbits / jsfxr):** `sfx_boss_drum_intro`, `sfx_boss_pillar_slam`, `sfx_boss_scythe_charge`, `sfx_boss_phase2_crack`, `sfx_boss_defeat`.

---

## 6. Sáu cổng nghiệm thu `CRIMSON WARDEN` (Phải đạt 6/6 trước khi làm Boss Hồi II)

- [ ] **1. Ngoại hình & Tỷ lệ:** So sánh `1.53×` và `1.85×` trong Studio, kiểm tra mixel/rung pixel và đặt Boss cạnh **sprite Hero chính thức của Gói B**.
- [ ] **2. Intro `1.80s` An toàn Co-op:** Test đủ **2 client**, **vào muộn giữa intro**, **`Game Over`/`Restart` giữa intro**, và **bắn súng / Turret / Fatebound vào Boss khi bất tử** (0 damage, 0 Diamonds, 0 lifesteal/proc).
- [ ] **3. Combat & Telegraph công bằng:** Kiểm tra **mép vùng `Blood Charge`** sau khi đã sửa lỗi lệch `6.0` vs `7.2` studs, thời điểm nổ damage **`Slam`** (`f19`/`f27`), và từng vòng lệch nhịp của **`Blood Rain`**.
- [ ] **4. Phase 2 đúng 1 lần:** Kiểm tra khi Boss tụt dưới `50% HP` bởi **nhiều nguồn damage đồng thời** (súng + Turret + Blast) — chỉ chuyển pha 1 lần, gọi đúng `4 Runner`, đổi mắt/hào quang vàng–đỏ rõ ràng.
- [ ] **5. `BossDefeat` vs `Victory`:** Test đủ 4 kịch bản: *(a)* Boss chết khi còn quái, *(b)* Boss là quái cuối cùng (sprite `death` `1.3s` chạy hết rồi mới `Dawn Reclaimed`), *(c)* còn hàng đợi spawn, *(d)* **thắng khi chưa mua Dawn Beacon nào**.
- [ ] **6. Hiệu năng & Accessibility:** Đo FPS trung vị, P95 frame time, bộ nhớ, và test độc lập hai nút `ReduceFlashes` / `ReduceCameraShake`. *(Lưu ý: [`GameConfig.luau` dòng 16](../src/shared/Config/GameConfig.luau#L16) hiện đặt `DEMO_MAX_ACTIVE_ENEMIES = 40`, nên bài benchmark **50 Walker + Boss** cần chạy qua **chế độ test riêng** ghi đè giới hạn này.)*
