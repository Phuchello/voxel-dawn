# Voxel Dawn — Architecture & Optimization

Tài liệu mô tả kiến trúc **Client–Server**, cách tổ chức dữ liệu **Data-Driven**, và kế hoạch **tối ưu hiệu năng + benchmark** cho đồ án.

---

## 1. Mô hình Client–Server Authoritative

Nguyên tắc cốt lõi: **Server tính gọn & chống gian lận — Client vẽ đẹp & mượt 60 FPS.**

| Phía | Trách nhiệm chính | Không nên làm |
| :--- | :--- | :--- |
| **Server** (`src/server`) | Quản lý trạng thái trận đấu/wave, mô phỏng vị trí & máu zombie, xác thực phát bắn (hit validation), tính sát thương/Fatebound, rơi đồ, tiền trong trận, lưu dữ liệu. | Tạo hiệu ứng nổ/particle dày đặc, chạy tween UI hay loop animation từng khớp xương cho 100 quái. |
| **Client** (`src/client`) | Điều khiển camera TPS & input, gửi yêu cầu bắn, nội suy (interpolation) vị trí quái, render rig voxel + animation, vẽ tia đạn/tracer/hiệu ứng nổ, số damage bay, UI. | Tự quyết định sát thương cuối cùng, tự cộng tiền hoặc tự spawn loot. |
| **Shared** (`src/shared`) | Bảng dữ liệu cấu hình (`Config/*`), kiểu dữ liệu Luau (`export type`), helper lấy `RemoteEvent` (`Remotes.luau`), tiện ích toán học dùng chung. | Chứa logic bí mật của server hoặc gọi API chỉ có trên một phía. |

---

## 2. Thiết kế Data-Driven

Toàn bộ chỉ số gameplay đặt trong `src/shared/Config/` và được khóa bất biến bằng `table.freeze`:

- `GameConfig.luau`: Hằng số toàn cục (`MAX_PLAYERS`, `BLOOD_MOON_INTERVAL`, `DAWN_WAVE`, `SERVER_SIM_HZ`, ...).
- `Weapons.luau`: Định nghĩa vũ khí (`WeaponDef`) — sát thương, tốc độ bắn, băng đạn, nạp đạn, số viên/phát, độ giật/tản, tầm bắn.
- `Classes.luau`: Class cơ bản & class lai (`ClassDef`) — công thức ghép class, nội tại, kỹ năng, hệ số chỉ số.
- `Fatebounds.luau`: Hiệu ứng bộ đồ (`FateboundDef`) — mô tả và thông số kích hoạt mốc 2 và mốc 3.
- `Enemies.luau`: Chỉ số zombie và Boss (`EnemyDef`) — máu, tốc độ, sát thương, tiền thưởng, cờ `IsBoss`.

**Lợi ích:** Thêm súng mới, chỉnh cân bằng wave hay mở rộng Fatebound chỉ cần sửa dữ liệu bảng, không đụng tới lõi combat.

---

## 3. Bốn trụ cột tối ưu hiệu năng

### 3.1. Lightweight Custom Enemy Simulation (Thay thế `Humanoid`)
- Mặc định trên Roblox, 100 con zombie dùng `Humanoid` sẽ tiêu tốn nhiều CPU cho physics, state machine, floor detection và replication tự động.
- **Giải pháp mục tiêu:**
  - Server lưu zombie dưới dạng mảng dữ liệu thuần (`id`, `kind`, `x`, `y`, `z`, `yaw`, `hp`, `state`).
  - Cập nhật AI/vị trí theo nhịp cố định (`SERVER_SIM_HZ = 20`), chỉ gửi gói tọa độ rút gọn xuống client.
  - Client giữ pool các model voxel nhẹ, cập nhật vị trí mượt theo từng frame (interpolation) và chỉ làm animation đơn giản (lắc người, giơ tay, chớp đỏ khi trúng đạn).

### 3.2. Projectile & Hit Detection (Raycast/Shapecast + Object Pooling)
- Không tạo `Part` vật lý bay thật cho từng viên đạn (nhất là khi bật `Split` hoặc `Twinfire`).
- **Giải pháp mục tiêu:**
  - Tính đường đạn bằng **Raycast / Shapecast** tức thời (hoặc bước nhỏ cho đạn chậm đặc biệt).
  - Tia đạn (tracer), tia lửa (muzzle flash), hạt nổ và chữ damage nổi được tái sử dụng qua **Object Pooling**, tránh liên tục `Instance.new` / `:Destroy()`.

### 3.3. Tối ưu mạng (Network Optimization)
- Tuyệt đối không bắn `RemoteEvent` theo mỗi `Heartbeat`/`RenderStepped` cho từng con zombie riêng lẻ.
- **Giải pháp mục tiêu:**
  - Gom toàn bộ thay đổi trạng thái zombie thành **1 batch** (`EnemyBatchUpdate`) ở tần số `SERVER_SIM_HZ` (hoặc thấp hơn cho quái ở xa).
  - Sự kiện hiệu ứng bắn (`WeaponEffect`) chỉ gửi dữ liệu tối thiểu (id người bắn, id vũ khí, điểm đầu/điểm cuối, cờ Fatebound).
  - Để client tự sinh các tia phụ của VFX nếu đã xác định được seed/hướng.

### 3.4. Kế hoạch Benchmark (So sánh trước / sau tối ưu)
Ở **Mốc 3**, tạo một cảnh test cố định spawn **100 zombie** đuổi theo người chơi trong 60 giây và ghi nhận kết quả bằng **MicroProfiler**, **Developer Console (`F9`)** và **Script Performance**:

| Kịch bản test (100 zombie) | Client FPS (avg / 1% low) | Server Script Activity (%) | Physics / Heartbeat (ms) | Network Recv (KB/s) | Ghi chú |
| :--- | :---: | :---: | :---: | :---: | :--- |
| **Baseline:** `Humanoid` mặc định + đạn `Part` | _TBD_ | _TBD_ | _TBD_ | _TBD_ | Cách làm cơ bản để đối chiếu |
| **Optimized v1:** Custom Enemy Data + Client Rig | _TBD_ | _TBD_ | _TBD_ | _TBD_ | Tách simulation khỏi `Humanoid` |
| **Optimized v2:** Batch Net + VFX Object Pooling | _TBD_ | _TBD_ | _TBD_ | _TBD_ | Thêm Pooling & gom gói mạng |

> Sau khi có số liệu thật, chụp ảnh biểu đồ đưa vào `docs/` và tóm tắt trong `README.md` để làm điểm nhấn cho portfolio.

---

## 4. Quy chuẩn code Luau

- **Strict typing:** Luôn đặt `--!strict` ở dòng đầu mỗi file `.luau`.
- **Naming conventions:**
  - Module / Class / Type: `PascalCase` (`GameConfig`, `WeaponDef`, `EnemyService`).
  - Biến / hàm cục bộ: `camelCase` (`fireRate`, `spawnEnemy`).
  - Hằng số cấu hình: `UPPER_SNAKE_CASE` (`MAX_PLAYERS`, `SERVER_SIM_HZ`).
- **Formatting & Lint:** Chạy `stylua` (theo `stylua.toml`) và `selene` (theo `selene.toml`) trước mỗi commit lớn.
- **Rojo safety:** Chỉ đặt code trong `src/`; không chỉnh tay script trực tiếp trong Roblox Studio rồi quên đồng bộ ngược về Git.
