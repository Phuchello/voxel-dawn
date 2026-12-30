# A-009 · Nghiên cứu Nhân vật Chibi Cute & Tự phối Trang phục (`Paper-Doll`)

- **Gói viết** — A *(chỉ tổng hợp nghiên cứu & căn chỉnh tỷ lệ — **không** can thiệp code của B)*
- **Loại** — Ý tưởng
- **Trạng thái** — Đã đồng bộ theo phản hồi Gói B (`A-009/B.md`) & Mentor
- **Chờ ai** — Cả hai (B triển khai mẫu v0.1, A hỗ trợ đối chiếu tỷ lệ & khung nhìn sau)
- **Phiên bản đề xuất** — v1
**Bản code tham chiếu** — `origin/main @ ced4605` (PR #15 + PR #16 đã merge)

## Người chơi sẽ thấy gì?

Người chơi điều khiển một **nhân vật chibi pixel nhỏ gọn, dễ thương** có thể **tự chọn tóc, áo, mũ, khăn choàng và nhuộm màu tự do** kiểu *Roblox* × *Soul Knight* — đối lập đầy ấn tượng với **`CRIMSON WARDEN`** cao **`2.5–2.6×`** trên nền sân tối `#1C2130`. Khi thắng Boss Hồi I hoặc thắp đủ 4 `Dawn Beacons` (v0.5), người chơi mở khóa phụ kiện mang dấu ấn trận đấu (*Mũ Sừng Mini*, *Khăn Huyết Thực*, *Vương Miện Tàn Hỏa*).

## Đề xuất hoặc phản hồi

Chi tiết nghiên cứu đã được tổng hợp đầy đủ trong [`docs/CHARACTER_CUSTOMIZATION_RESEARCH.md`](../../../CHARACTER_CUSTOMIZATION_RESEARCH.md):

1. **Chốt tỷ lệ & hướng tạo hình (`A-009/B.md`):** Chibi vuông mini **`42 px`** (đầu `19 px` + thân/chân `23 px`, `~1:1.2`) trong ô `48×48 px`. Boss `CRIMSON WARDEN` ở `1.53×` (`105.57 px`) cao **`2.51×`** Hero.
2. **Thứ tự 6 lớp Paper-Doll đồng bộ Mentor + B (gộp mặt vào `Body`, tách riêng `Hair`):**
   - **Hướng Nam (nhìn xuống):** `Back` → `Body` (có mặt) → `Outfit` → `Hair` → `Headgear` → `Weapon`.
   - **Hướng Bắc (nhìn lên):** `Weapon` → `Body` (lưng không mắt) → `Outfit` → `Back` → `Hair` (gáy) → `Headgear`.
   - **Hysteresis `±5°`** quanh trục ngang để tránh nhấp nháy lớp; tóc/mũ nhún theo đầu, không kéo raycast/`WeaponMount`.
3. **3 mẹo tối ưu & kế hoạch benchmark (chưa khẳng định hiệu năng trước khi đo):**
   - **Head-Bobbing (`1–2 px`)** cho `Hair`/`Headgear`/`Back`, **Grayscale + `ImageColor3` tinting** (v0.1 giữ màu da/mắt cố định), **Compact DataStore schema (`< 500 bytes`) + throttle `≥ 0.1s`**.
   - **Benchmark trước v0.5:** `1 vs 4 Hero × 1 vs 6 lớp × 40 quái`, 3 lượt × 60 giây sau khi tải ảnh, đo `p50/p95`, bộ nhớ ảnh và số instance sau 20 lần thay đồ.
4. **Mốc thưởng thắng trận (v0.5):** dùng sự kiện **`Victory`** (KHÔNG dùng `BossDefeat`, vì có thể còn `Runner` sống sau khi Boss gục).

## Phản hồi Gói A cho `A-009/B.md`

- Đồng ý chọn **chibi vuông mini `42 px` trong ô `48×48`**, thứ tự 6 lớp Nam/Bắc + hysteresis `±5°`, và phạm vi v0.1 (`1` thân, `1` áo, `2` kiểu tóc, `1` mũ, `2` bảng màu, `2` súng).
- Lưu ý đối chiếu thực tế với `PR #19` mới nhất (`feat/a-visual-audio-polish`): `Walker` (`f3_curseddervish`) cao **`48 px`**, `Runner` (`f6_spiritwolf`) cao **`34 px`** (`1.06×`), `CRIMSON WARDEN` mặc định **`1.65×` (~`114 px`)** — rất dễ tách biệt Hero `42 px` nhờ dáng đứng + khăn + súng; sẵn sàng chuyển xám (grayscale contrast check) khi B gửi mẫu đầu tiên.
- Sẵn sàng đối chiếu khung nhìn từ sau (`N/NW/NE`) để đảm bảo nòng súng và vai không bị che khuất.

## Bước tiếp theo

- **Gói A:**
  - Chờ Gói B chốt chiều cao Hero & gu Chibi để cập nhật ô tham chiếu `referenceHeroHeightPx` trong `atlas_manifest.json` / `PixelAtlasData.luau`.
  - Hỗ trợ móc sự kiện thưởng phụ kiện từ **`Victory`** / `4 Dawn Beacons` ở v0.5 nếu Gói B triển khai Tủ đồ.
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

## V6.1 · Đề xuất thử dáng trước khi nhân rộng Class

Mẫu Gói A ở [phòng thử đồ](../../../../prototypes/reach/wardrobe.png) và [kích thước chơi](../../../../prototypes/reach/preview.png). Phúc ưu tiên mặt dễ đọc, dáng chibi và phối đồ. Giữ thiết kế combat của B trong màn thử. Đây là đề xuất xem lại tỷ lệ, chưa thay quy ước 42 px hoặc các mốc WeaponMount và Muzzle.

- Mẫu sảnh có tối đa 44 px trong ô 48, chia đầu và thân ở cổ, tách áo, khăn, tay và hai chân. Tóc vẫn đi kèm mặt. Chưa có mũ hoặc hướng Bắc. 12 cách phối là ba đầu, hai áo và hai khăn.
- Studio solo đã thử tóc bạc, áo xanh đậm, khăn cam, hoàn thành Beacon Sprint và về sảnh giữ nguyên bộ đồ. Lune kiểm tra 12 tổ hợp. Chưa kiểm thử co-op.
- Nhờ B đối chiếu với PR #32 và cho ý kiến xem có thể giữ đầu lớn, tách tóc khỏi mặt và cho súng nghỉ khi ở Camp trong khung 42 px không. Ưu tiên một mẫu Nam và Bắc có và không đội mũ ở 1x. Đợi Phúc duyệt dáng trước khi nhân sang các Class.
