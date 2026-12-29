# Voxel Dawn — Game Design Document (GDD)

## 1. Tầm nhìn & Ba trụ cột thiết kế

**Voxel Dawn** là game **3D Voxel Top-Down / 2.5D Overhead Wave Survival ARPG** (1–4 người chơi) trên Roblox. Người chơi phòng thủ qua các đợt zombie trong bầu không khí Đêm → **Blood Moon** → Bình minh, đặt turret phòng thủ bằng **Diamonds** ngay trên HUD, chọn **Class lai** và kích hoạt hiệu ứng bộ đồ **Fatebound**.

| Trụ cột | Mô tả ngắn |
| :--- | :--- |
| **Top-Down Voxel Combat** | Góc nhìn từ trên xuống hơi nghiêng (2.5D) chuẩn cả *Pixel Zombie Arena* lẫn *Soul Knight Prequel*: nhìn bao quát bầy quái, né vòng đỏ Boss bằng `Dash` và đặt phòng thủ nhanh gọn. **Sử dụng Custom Voxel Hero riêng theo từng Class (không dùng avatar Roblox mặc định).** |
| **Deep Buildcraft** | Ghép 2 class cơ bản thành 1 class lai và kích hoạt hiệu ứng `Fatebound` (2 món / 3 món) biến đổi hẳn cách bắn — hướng tới cơ chế đặc trưng *Bonded Turrets*. |
| **High Performance** | Mesh voxel ít mặt, mô phỏng zombie **Zero-Humanoid**, Raycast + Object Pooling cho tracer, vỏ đạn, mảnh vỡ và số damage nổi. |

> **Nguyên tắc bản quyền:** Chỉ lấy cảm hứng về cơ chế gameplay. Toàn bộ model, texture, âm thanh, UI và tên class/quái/boss/fatebound đều tự thiết kế riêng. Xem nghiên cứu chi tiết từ video gameplay trong [docs/RESEARCH.md](RESEARCH.md).

---

## 2. Phạm vi Demo v0.1 (Thu gọn theo review)

Để team 2 người làm gọn, chơi vui trước khi mở rộng dài hạn:

| Tính năng | Demo v0.1 (Ưu tiên hiện tại) | Sau Demo (v0.2+) |
| :--- | :---: | :---: |
| Góc nhìn & Điều khiển | 3D Voxel Top-Down 2.5D, `WASD`, Chuột, `Dash`, `Auto-Fire` | Hỗ trợ thêm Mobile / Gamepad |
| Vũ khí | **2** (`Voxel Rifle`, `Pixel Shotgun`) | +`Burst SMG`, `Rail Carbine`, vũ khí Boss |
| Wave | **5** (Wave 5 = Blood Moon Boss) | 10+ wave, Hard Mode, Auto-Skip thưởng Diamonds |
| Class | **3** (`Marksman`, `Engineer`, `MechGunner`) | Cây kỹ năng 3 tab & kỹ năng chủ động đầy đủ |
| Fatebound | **2** (`Split`, `Blast`) — config sẵn 4 dòng | +`Twinfire`, `Vampiric`, `Bonded Turrets` |
| Zombie thường | **2** (`Walker`, `Runner`) | +`Brute` & quái biến dị |
| Boss | **1** (`Crimson Warden`) | Raid Boss & Boss Cards |
| Turret / Phòng thủ | **1** (`Sentry Turret`) | +`Barricade`, `Landmine` |
| Quái đồng thời | **30–50** | Benchmark 100 quái |
| Hub / Crafting / Inventory / DataStore | **Để sau** | Triển khai sau khi combat core đã "đã tay" |

---

## 3. Vòng lặp gameplay mục tiêu

```text
Arena (Trận đấu 1–4 người)
  ├─ Wave thường (1–4): Diệt zombie → Nhặt Diamonds + Combo
  ├─ Nâng cấp nhanh ngay trên HUD: [C] HP · [V] Damage · [Z] Diamond Boost
  ├─ Đặt phòng thủ nhanh: [Q] Barricade · [E] Landmine · [R] Auto Turret
  ├─ Wave 5 (Blood Moon): Bầu trời chuyển đỏ, Boss (Crimson Warden) có telegraph vòng đỏ
  ▼
Victory (Bình minh)
  ├─ Mặt trời mọc, nhạc chiến thắng, tổng kết
  └─ (v0.2+) Mang Boss Card & đồ Fatebound về Hub rèn vũ khí mạnh hơn
```

> **Kinh tế 2 tầng:** Khi mở rộng Hub ở v0.2+, trang bị mang **Fatebound** và **Hybrid Class** giữ vĩnh viễn từ Hub; còn **Diamonds** nhặt trong trận dùng đặt/sửa turret, mìn và mua nâng cấp tạm trong trận.

---

## 4. Điều khiển & HUD (Top-Down 2.5D — PC)

- **`WASD`:** Di chuyển trên mặt sân.
- **`Mouse`:** Ngắm tự do theo tâm pixel `+` (nhân vật tự xoay mặt theo chuột).
- **`Chuột trái (LMB)`:** Bắn (nhấn giữ) / **`[X]`:** Bật tắt **Auto-Fire**.
- **`[Shift]`:** **Dash** né đòn (có hồi chiêu).
- **`[1]` / `[2]`:** Đổi nhanh `Voxel Rifle` / `Pixel Shotgun`.
- **`[R]`:** Nạp đạn.
- *(Dự kiến Mốc 3–5):* `[C]` HP +20, `[V]` Damage +15%, `[Z]` Diamond Boost, `[Q]`/`[E]`/`[T]` Skill & Ultimate, nút `Skip Wave (+20% Diamonds)`.

---

## 5. Cân bằng Class (3 vai trò tách biệt rõ)

Mỗi class có bản sắc riêng — `MechGunner` **không** đè chỉ số nền của hai class gốc:

| ID | Loại | Điểm mạnh cốt lõi | Chỉ số nổi bật |
| :--- | :--- | :--- | :--- |
| `Marksman` | Base | **Sát thương cá nhân & chí mạng cao nhất** | Damage `+22%`, Fire Rate `+8%`, Reload `+25%`, Crit `+12%`, Max Turret `1` |
| `Engineer` | Base | **Số lượng & hỏa lực Turret cao nhất** | Turret Dmg `+40%`, **Max Turret `3`**, CD `-15%`, HP `+20` |
| `MechGunner` | Hybrid (`Marksman` + `Engineer`) | **Phối hợp bắn + Turret** qua đánh dấu mục tiêu | Base vừa (`Dmg +8%`, `Turret +18%`, Max Turret `2`), **+35% sát thương Turret lên mục tiêu bị đánh dấu** |

---

## 6. Hệ thống Fatebound (Full Data-Driven)

Tất cả thông số (tỉ lệ tách, bán kính nổ, hệ số sát thương, đẩy lùi, hút máu, khiên) đều lưu trực tiếp trong [src/shared/Config/Fatebounds.luau](../src/shared/Config/Fatebounds.luau), không hardcode trong combat code.

- **Demo v0.1 ưu tiên 2 dòng:** `Split` (tách tia đạn, không tự đệ quy) và `Blast` (nổ lan khi trúng chí mạng/hạ gục).
- **Khai báo sẵn cho v0.2+:** `Twinfire` (bắn bồi echo) và `Vampiric` (hút máu / khiên tạm).

---

## 7. Roadmap 6 giai đoạn (Demo v0.1)

| Giai đoạn | Mục tiêu | Trạng thái |
| :--- | :--- | :---: |
| **1. Nền móng & Lookdev** | Cấu trúc Rojo/Git, docs, arena mẫu, ánh sáng, model súng & zombie | Đang triển khai (sandbox arena sẵn) |
| **2. Top-Down Combat Core** | Camera 2.5D, ngắm chuột, `LMB`/`Auto-Fire`, `Dash`, đổi súng, reload, tracer, vỏ đạn, hit-flash, vỡ voxel, số damage | Đang triển khai (Prototype Mốc 2) |
| **3. AI Zombie, Wave & Co-op** | 5 wave, `Walker` + `Runner` (30–50 con mượt), Diamonds & Combo | Kế tiếp |
| **4. Turret, Class & Fatebound** | 1 Turret, 3 Class cân bằng, `Split` + `Blast` | Kế hoạch |
| **5. Blood Moon Boss & UI** | `Crimson Warden` + vòng đỏ cảnh báo, ánh sáng bình minh, âm thanh | Kế hoạch |
| **6. Playtest & Tối ưu** | Benchmark FPS/Network, cân bằng số liệu & đánh bóng cảm giác chơi | Kế hoạch |
