# Voxel Dawn — Game Design Document (GDD)

## 1. Tầm nhìn & Điểm nhận diện

> **Điểm nhận diện cốt lõi:** *"Sinh tồn và giành lại ánh sáng."*

**Voxel Dawn** là game **3D Voxel Top-Down / 2.5D Overhead Wave Survival ARPG** (1–4 người chơi) trên Roblox. Người chơi phòng thủ qua các đợt zombie trong chu kỳ **Đêm → Blood Moon → Bình minh**, nạp **Diamonds** kích hoạt **Dawn Beacons** để giành lại vùng sáng, đặt turret, ghép **Class lai** và kích hoạt bộ đồ **Fatebound**.

| Trụ cột | Mô tả ngắn |
| :--- | :--- |
| **Top-Down Voxel Combat** | Góc nhìn từ trên xuống hơi nghiêng (2.5D) chuẩn *Pixel Zombie Arena* × *Soul Knight Prequel*: nhìn bao quát bầy quái, né telegraph đỏ của Boss bằng `Dash`. **Dùng Custom Voxel Hero riêng (không dùng avatar Roblox mặc định).** |
| **Deep Buildcraft** | Ghép 2 class cơ bản thành 1 class lai (`MechGunner`) và kích hoạt hiệu ứng `Fatebound` (`Split`, `Blast`, ...) biến đổi trực tiếp lối chơi. |
| **High Performance** | Mesh voxel ít mặt, mô phỏng zombie **Zero-Humanoid** kèm **Spatial-Grid Separation AI**, Raycast + Object Pooling cho VFX. |

> Xem nghiên cứu trực tiếp từ video gameplay YouTube trong [docs/RESEARCH.md](RESEARCH.md).

---

## 2. Bốn cơ chế đặc trưng (Signature Mechanics)

| Cơ chế | Mô tả ngắn | v0.1 | v0.5 | v1.0 |
| :--- | :--- | :---: | :---: | :---: |
| **Dawn Beacons** | Đứng trong vòng, nhấn E để dùng Diamonds cá nhân thắp sáng một góc sân cho cả đội. Khi thắng Wave 5, cả bốn trụ cùng sáng đón bình minh. | Giữ sáng đến hết trận | Boss có thể tắt trụ | Hoàn chỉnh |
| **Blood Moon Mutators** | Demo dùng Crimson Fog ở Wave 5. Quái di chuyển nhanh hơn và thưởng thêm Diamonds khi bị hạ. | `1` | `3` | `5+` |
| **Destructible Cover** | Thùng gỗ / rào chắn có thể bị Boss hoặc `Brute` đập vỡ thành mảnh voxel. | — | ✅ | ✅ |
| **Bonded Turrets** | Sentry Turret kế thừa hiệu ứng `Fatebound` từ vũ khí người chơi đang cầm lúc đặt trụ. | — | ✅ | ✅ |

---

## 3. Boss `Crimson Warden` (Wave 5 — Blood Moon)

Máu Boss co-op: `BaseHP × (1 + 0.5 × (playerCount - 1))` (base `2400` HP cho solo). Có **3 chiêu đánh telegraph đỏ rõ ràng trên mặt sân** + chuyển **Phase 2**:

| Chiêu / Trạng thái | Cảnh báo (Telegraph) | Cách né / Xử lý |
| :--- | :--- | :--- |
| **Crimson Slam** | Vòng tròn đỏ bán kính `12` studs phình ra `1.1s` | `Dash` ra ngoài vòng |
| **Blood Charge** | Vạch chữ nhật đỏ dài `32` studs hướng về người chơi `0.9s` | `Dash` sang ngang |
| **Blood Rain** | `4` vòng đỏ nhỏ liên tiếp (`5` ở Phase 2), nổ lệch nhau `0.18s` | Di chuyển liên tục |
| **Phase 2 (≤ 50% HP)** | Đổi màu mắt/hào quang sang vàng–đỏ, gọi thêm `4 Runner` | Tăng tốc đánh, giảm hồi chiêu |

---

## 4. Điều khiển & HUD (Top-Down 2.5D — PC)

- **`WASD`:** Di chuyển | **`Mouse`:** Ngắm tự do theo tâm pixel `+`
- **`LMB`:** Bắn | **`[X]`:** Bật/tắt **Auto-Fire** | **`[Shift]`:** **Dash** né đòn
- **`[1]` / `[2]`:** Đổi `Voxel Rifle` / `Pixel Shotgun` | **`[R]`:** Nạp đạn
- **`[G]`:** **Skip Wave** trong lúc nghỉ để nhận thêm `+20% ◆`
- *(Gói B đang triển khai):* `[C]` HP +20, `[V]` Damage +15%, `[Q]` Sentry Turret, chọn Class & Fatebound.

---

## 5. Cân bằng Class & Fatebound (Full Data-Driven)

| ID | Loại | Điểm mạnh cốt lõi | Chỉ số nổi bật |
| :--- | :--- | :--- | :--- |
| `Marksman` | Base | **Sát thương cá nhân & chí mạng cao nhất** | Damage `+22%`, Fire Rate `+8%`, Reload `+25%`, Crit `+12%`, Max Turret `1` |
| `Engineer` | Base | **Số lượng & hỏa lực Turret cao nhất** | Turret Dmg `+40%`, **Max Turret `3`**, CD `-15%`, HP `+20` |
| `MechGunner` | Hybrid | **Phối hợp bắn + Turret** qua đánh dấu mục tiêu | Base vừa (`Dmg +8%`, `Turret +18%`, Max Turret `2`), **+35% sát thương Turret lên mục tiêu bị đánh dấu** |

Tất cả thông số Fatebound (`Split`, `Blast`, `Twinfire`, `Vampiric`) đều lưu trực tiếp dạng có kiểu trong [src/shared/Config/Fatebounds.luau](../src/shared/Config/Fatebounds.luau), không hardcode.

---

## 6. Roadmap 3 phiên bản

| Tính năng | v0.1 (Demo hiện tại) | v0.5 (Full ARPG) | v1.0 (Hoàn chỉnh) |
| :--- | :---: | :---: | :---: |
| Wave | `5` | `10` | `10+` |
| Map | `1` | `1–2` | `3` |
| Vũ khí | `2` | `4` | `8+` |
| Class | `3` | `3` | `6+` |
| Fatebound | `2` (`Split`, `Blast`) | `4` | `8+` |
| Boss | `1` (`Crimson Warden`) | `2` | `3+` |
| Dawn Beacons | Cơ bản | Nâng cao | Hoàn chỉnh |
| Blood Moon Mutators | `1` | `3` | `5+` |
| Destructible Cover | — | ✅ | ✅ |
| Bonded Turrets | — | ✅ | ✅ |
| Hub & Crafting | — | ✅ | ✅ |
| DataStore | — | ✅ | ✅ |
| Hard Mode | — | — | ✅ |
