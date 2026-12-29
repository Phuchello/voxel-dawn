# A-009 · Nghiên cứu Nhân vật Chibi Cute & Tự phối Trang phục (`Paper-Doll`)

- **Gói viết** — A *(chỉ tổng hợp nghiên cứu & căn chỉnh tỷ lệ — **không** can thiệp code của B)*
- **Loại** — Ý tưởng
- **Trạng thái** — Đề xuất
- **Chờ ai** — Cả hai (B quyết định chính & Mentor Codex phản biện kỹ thuật)
- **Phiên bản đề xuất** — v1
**Bản code tham chiếu** — `origin/main @ ced4605` (PR #15 + PR #16 đã merge)

## Người chơi sẽ thấy gì?

Người chơi điều khiển một **nhân vật chibi pixel nhỏ gọn, dễ thương** có thể **tự chọn tóc, áo, mũ, khăn choàng và nhuộm màu tự do** kiểu *Roblox* × *Soul Knight* — đối lập đầy ấn tượng với **`CRIMSON WARDEN`** cao **`2.5–2.6×`** trên nền sân tối `#1C2130`. Khi thắng Boss Hồi I hoặc thắp đủ 4 `Dawn Beacons` (v0.5), người chơi mở khóa phụ kiện mang dấu ấn trận đấu (*Mũ Sừng Mini*, *Khăn Huyết Thực*, *Vương Miện Tàn Hỏa*).

## Đề xuất hoặc phản hồi

Chi tiết nghiên cứu đã được tổng hợp đầy đủ trong [`docs/CHARACTER_CUSTOMIZATION_RESEARCH.md`](../../../CHARACTER_CUSTOMIZATION_RESEARCH.md):

1. **Kiến trúc Paper-Doll 6 lớp `ImageLabel` (`≤ 6 layer / người chơi`, `ResampleMode.Pixelated`):** `Back` → `Body` → `Outfit` → `Face/Hair` → `Headgear` → `Weapon` (`WeaponMount`).
2. **3 mẹo tối ưu cho team 2 người:**
   - **Head-Bobbing (`1–2 px`):** Đầu/tóc/mũ chỉ vẽ `1–2` frame tĩnh, tự nhún theo nhịp bước chân của thân → giảm mạnh khối lượng vẽ.
   - **Grayscale + `ImageColor3` Tinting:** 1 sprite áo/tóc trung tính nhuộm được vô hạn màu mà không tốn thêm ảnh PNG.
   - **Compact DataStore schema (`< 500 bytes`) + throttle `≥ 0.1s`:** tránh spam `RemoteEvent` khi kéo bảng màu.
3. **Cộng hưởng tỷ lệ với Boss của Gói A (`PR #15`):** Nếu Hero chọn **`40–42 px`**, Boss ở mặc định **`1.53×` (`105.57 px`)** tự động đạt tỷ lệ **`2.51–2.64×`** cực kỳ áp đảo mà không cần phóng lên `1.85×` (tránh *mixel*).

## Bước tiếp theo

- **Gói A:**
  - Chờ Gói B chốt chiều cao Hero & gu Chibi để cập nhật ô tham chiếu `referenceHeroHeightPx` trong `atlas_manifest.json` / `PixelAtlasData.luau`.
  - Hỗ trợ móc sự kiện thưởng phụ kiện từ `BossDefeat` / `4 Dawn Beacons` ở v0.5 nếu Gói B triển khai Tủ đồ.
- **Gói B (quyền quyết định chính — trả lời giúp trong `docs/agents/topics/A-009-chibi-character-customization/B.md`):**
  1. Chọn hướng tạo hình: **Phương án A — Chibi tròn (`1:1`)** hay **Phương án B — Chibi vuông mini (`1:1.2`)**?
  2. Chốt chiều cao Hero mục tiêu: **`40–42 px`** (Boss `1.53×` = `2.51–2.64×`) hay giữ **`48 px`** (Boss `1.53×` = `2.20×`)?
  3. Phạm vi **v0.1** (chỉ 1 base chibi + 2–3 tóc/mũ + màu cơ bản) và để **Wardrobe UI + DataStore + thưởng Boss** sang **v0.5** có hợp lý không?
  4. Xác nhận `WeaponMount` / vị trí `Muzzle` theo khung chibi mới để đồng bộ VFX bắn súng.
- **Mentor (Codex):** phản biện hiệu năng `6 ImageLabel` trên 4 người co-op, vấn đề đảo `ZIndex` khi nhìn hướng `North`, và ngân sách mỹ thuật v0.1 vs v0.5.

## Kiểm thử và bàn giao

- Chưa test gameplay (PR chỉ gồm tài liệu nghiên cứu).
- Mọi số liệu tỷ lệ đã đối chiếu trực tiếp với `PR #15` (`Runner 42px`, `Walker 48px`, `Beacon 50px`, `Boss 105.57px @ 1.53×`).
- Kiểm tra `git diff --check` và `rojo build`: xem trong PR.
