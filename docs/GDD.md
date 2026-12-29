# Voxel Dawn — Game Design Document (GDD)

## 1. Tầm nhìn & Ba trụ cột thiết kế

**Voxel Dawn** là game **TPS Co-op Wave Survival ARPG** (1–4 người chơi) trên Roblox. Người chơi phòng thủ qua các wave zombie trong bầu không khí Đêm → **Blood Moon** → Bình minh, thu thập trang bị có hiệu ứng **Fatebound**, ghép **Class lai** và hạ Boss để rèn vũ khí mạnh hơn.

| Trụ cột | Mô tả ngắn |
| :--- | :--- |
| **TPS Voxel Combat** | Góc nhìn sau vai (over-the-shoulder / shift-lock), cảm giác bắn gọn, phản hồi hình ảnh & âm thanh rõ ràng, đặt Turret hỗ trợ phòng thủ. |
| **Deep Buildcraft** | Học hỏi từ ARPG loot-driven: ghép 2 class cơ bản thành 1 class lai và kích hoạt hiệu ứng bộ đồ `Fatebound` (2 món / 3 món) biến đổi hẳn cách bắn. |
| **High Performance** | Thiết kế nhẹ ngay từ đầu (mesh voxel ít mặt, custom enemy simulation không dùng `Humanoid`, client VFX pooling) để 50–100 quái + đạn tách tia vẫn mượt. |

> **Nguyên tắc bản quyền:** Chỉ lấy cảm hứng về cơ chế gameplay. Toàn bộ model, texture, âm thanh, UI và tên class/quái/boss/fatebound đều tự thiết kế riêng.

---

## 2. Vòng lặp gameplay cốt lõi (Core Loop)

```text
Hub (Sảnh)
  ├─ Chọn Class cơ bản / Hybrid Class & trang bị
  ├─ Rèn vũ khí từ nguyên liệu & Boss Card
  ▼
Arena (Trận đấu 1–4 người)
  ├─ Wave thường (1–4, 6–9): Diệt zombie → Nhặt Diamonds → Đặt/nâng cấp Turret, Landmines & Field Overclock
  ├─ Có nút Auto-Skip Wave khi hàng thủ ổn định để tăng tốc farm
  ├─ Wave Blood Moon (5, 10): Trời chuyển đỏ, xuất hiện Boss (Crimson Warden)
  ▼
Phần thưởng & Build
  ├─ Rớt trang bị mang dòng Fatebound + nguyên liệu / thẻ Boss
  ├─ Đạt Dawn Wave (Wave 10) → Chiến thắng, quay về Hub nâng cấp build (giữ nguyên súng/giáp/phụ kiện mang từ Hub)
  └─ Lặp lại ở độ khó cao hơn / thử build mới
```

---

> **Kinh tế 2 tầng (tránh xung đột PZA × SKP):** Trang bị mang **Fatebound** (Vũ khí chính, Giáp, Phụ kiện) và **Hybrid Class** được giữ vĩnh viễn từ **Hub**; còn **Diamonds** nhặt trong trận dùng để đặt/sửa **Turret, Landmines** và mua **Field Overclock** (nâng cấp tạm trong trận) cùng HP/giáp. Xem phân tích chi tiết trong [docs/RESEARCH.md](RESEARCH.md).

## 3. Góc nhìn & Điều khiển (TPS)

- **Camera:** Góc nhìn thứ ba lệch vai phải (shift-lock style), tâm ngắm cố định giữa màn hình.
- **Điều khiển cơ bản (PC):**
  - `WASD`: Di chuyển
  - `Mouse`: Ngắm / `Chuột trái`: Bắn
  - `R`: Nạp đạn
  - `Q` / `E`: Kỹ năng chủ động của Class
  - `F`: Đặt / nâng cấp Turret (khi đủ tài nguyên trong trận)
  - `Space`: Nhảy / `Shift`: Chạy nhanh hoặc lướt (tùy class)
- **Tương thích mở rộng:** Thiết kế input theo lớp abstraction để sau này dễ bổ sung Mobile/Gamepad.

---

## 4. Hệ thống Class lai (MVP Hybrid Class)

Phiên bản MVP gồm **2 Class cơ bản** ghép thành **1 Class lai**:

| ID | Tên | Loại | Vai trò & Đặc trưng |
| :--- | :--- | :--- | :--- |
| `Marksman` | Marksman | Base | Sát thương tầm xa chính xác, tăng tốc nạp đạn và tỉ lệ chí mạng. |
| `Engineer` | Engineer | Base | Triệu hồi & cường hóa Turret, kiểm soát khu vực và giảm hồi chiêu kỹ năng. |
| `MechGunner` | Mech Gunner | Hybrid (`Marksman` + `Engineer`) | Kết hợp hỏa lực cá nhân và hỏa lực tự động: đạn bắn trúng đánh dấu mục tiêu cho Turret tập trung bắn. *(Định hướng mở rộng sau MVP: **Bonded Turrets** — Turret kế thừa hiệu ứng Fatebound của vũ khí đang cầm lúc đặt, lấy cảm hứng từ Bonded Summons.)* |

---

## 5. Hệ thống Fatebound (MVP — 4 dòng đầu tiên)

Mỗi món trang bị (vũ khí, giáp, phụ kiện) mang 1–2 dòng **Fatebound**. Mặc đủ **2 món** hoặc **3 món** cùng dòng sẽ kích hoạt hiệu ứng:

| ID | Tên | Mốc 2 món (Tier 2) | Mốc 3 món (Tier 3) |
| :--- | :--- | :--- | :--- |
| `Split` | Split Shot | Đạn khi trúng tách thêm 2 tia nhỏ hai bên. | Tia tách tiếp tục gây sát thương cao hơn và có thể xuyên 1 mục tiêu. |
| `Twinfire` | Twinfire | 25% cơ hội bắn thêm 1 phát miễn phí (echo). | 50% cơ hội bắn echo; phát echo tăng tốc độ đạn và giữ nguyên hiệu ứng. |
| `Blast` | Blast | Mỗi phát kết liễu hoặc trúng chí mạng gây nổ nhỏ quanh mục tiêu. | Tăng bán kính vụ nổ và sát thương lan, gây hiệu ứng đẩy lùi nhẹ. |
| `Vampiric` | Vampiric | Hồi một lượng nhỏ máu theo phần trăm sát thương gây ra. | Tăng tỉ lệ hút máu và tạo khiên tạm nhỏ khi máu đầy. |

---

## 6. Danh sách nội dung MVP (Roster)

### Vũ khí khởi đầu (4 khẩu dự kiến)
1. **Voxel Rifle** *(đã khai báo trong `Weapons.luau`)* — Súng trường cân bằng, dễ làm quen.
2. **Pixel Shotgun** *(đã khai báo trong `Weapons.luau`)* — Bắn chùm cận chiến, rất hợp với `Blast` / `Vampiric`.
3. **Burst SMG** *(bổ sung ở Mốc 2–4)* — Tốc độ bắn cao, dễ kích hoạt `Twinfire`.
4. **Rail Carbine** *(bổ sung ở Mốc 2–4)* — Bắn chính xác sát thương lớn, rất hợp với `Split`.

### Turret (1 loại MVP)
- **Sentry Turret:** Tự khóa mục tiêu gần nhất trong tầm, bắn đạn nhẹ liên tục; nâng cấp được trong trận bằng tiền nhặt từ zombie.

### Kẻ địch (3 quái thường + 1 Boss)
| ID | Tên | Vai trò |
| :--- | :--- | :--- |
| `Walker` | Walker | Zombie cơ bản, máu & tốc độ trung bình, xuất hiện số lượng đông. |
| `Runner` | Runner | Máu thấp, chạy nhanh, tạo áp lực buộc người chơi di chuyển hoặc dùng Turret. |
| `Brute` | Brute | Máu dày, sát thương cận chiến cao, đi chậm làm bia đỡ cho quái nhỏ. |
| `CrimsonWarden` | Crimson Warden | **Blood Moon Boss** (mỗi 5 wave), máu rất lớn, rơi nguyên liệu & thẻ Boss để rèn đồ. |

---

## 7. Roadmap 5 mốc (Vertical Slice & Tiêu chí hoàn thành)

| Mốc | Mục tiêu | Tiêu chí "Done" |
| :--- | :--- | :--- |
| **Mốc 1 — Lookdev & Asset Test** | Chốt gu thẩm mỹ Voxel/Pixel. | Có 1 sàn arena nhỏ, 1 súng voxel, 1 zombie voxel, ánh sáng Đêm/Blood Moon & Bình minh ưng ý trong Studio. |
| **Mốc 2 — TPS Combat Core** | Cảm giác bắn súng đã tay. | Camera TPS lệch vai, ngắm bắn raycast chuẩn tâm, recoil, tracer, hitmarker, nạp đạn, số damage nổi. |
| **Mốc 3 — Wave Loop & Tối ưu** | Chơi được vòng lặp sinh tồn & mượt. | Spawn 50–100 zombie theo wave bằng custom simulation (đo benchmark so với `Humanoid`), rớt tiền, đặt được 1 Turret. |
| **Mốc 4 — Chất ARPG (MVP)** | Có chiều sâu build đồ. | Chọn được `Marksman` / `Engineer` / `MechGunner`, có 4 Fatebound hoạt động rõ rệt ở mốc 2 và 3 món. |
| **Mốc 5 — Hub, Boss & Data** | Hoàn chỉnh bản demo đồ án. | Boss `Crimson Warden` xuất hiện ở Wave 5/10, rớt nguyên liệu về Hub rèn đồ, UI pixel đồng bộ, lưu dữ liệu người chơi. |
