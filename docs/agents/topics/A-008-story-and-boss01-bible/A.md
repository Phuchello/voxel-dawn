# A-008 · Mạch truyện 3 Hồi & Đặc tả Boss 01 (`Crimson Warden`) — Chất lượng > Số lượng

- **Gói viết** — A
- **Loại** — Ý tưởng / Cách hoạt động
- **Trạng thái** — Đề xuất
- **Chờ ai** — Cả hai (Mentor & B)
- **Phiên bản đề xuất** — v1
**Bản code tham chiếu** — `origin/main @ 3c7da20` (tài liệu `A-007`) & PR #15 (`art/a007-sprite-pipeline @ 5bc8c34`)

## Người chơi sẽ thấy gì?

Thay vì một game wave survival ghép tự do không có xương sống, **Voxel Dawn** đi theo **1 mạch truyện tâm linh – bí ẩn cố định gồm 3 Hồi / 3 Boss lớn**, nhưng ở **v0.1** nhóm dồn 100% chất lượng vào **Hồi I (`Tế Đàn Nhật Quỹ` — `CRIMSON WARDEN`)**:

1. Khi vào trận, người chơi là *Người Canh Lửa* gom **Tàn Hỏa (`Diamonds ◆`)** thắp 4 **Tứ Trụ Khai Minh (`Dawn Beacons`)**.
2. Sang Wave 5 (Blood Moon), màn xuất hiện **`1.8s` an toàn co-op** chạy bằng đồng hồ server: sương đỏ phủ sân → trống đồng trầm ngân → cột sáng đỏ bổ xuống `(0, 1, -34)` → hiện danh hiệu **`CRIMSON WARDEN — Kẻ Gác Ngưỡng Huyết Thực`** kèm đúng 1 dòng thoại bí ẩn (*"Đừng thắp ngọn lửa ấy... Ngươi không biết thứ gì đang ngủ sau Bình Minh đâu."*). Người chơi vẫn di chuyển, Dash và ngắm bình thường.
3. Trong trận, mọi đòn đánh kể câu chuyện của Boss; tại **`≤ 50% HP`**, giáp nứt lộ ánh vàng–đỏ thần lực (`RGB(255, 224, 64)`) kèm 1 câu ngắn (*"Thấy chưa? Ánh sáng đó đang chảy máu..."*).
4. Khi Boss ngã (`BossDefeat`), combat vẫn tiếp tục nếu còn quái. Chỉ khi sạch sân (`Victory`), cả 4 `Dawn Beacons` bừng lửa vàng gọi Bình minh — và thoáng lộ **1 vết nứt mảnh trên vầng sáng** gợi mở sang Hồi II.

## Đề xuất hoặc phản hồi

Toàn bộ tài liệu chi tiết đã được soạn ở:
- [`docs/STORY_BIBLE.md`](../../../STORY_BIBLE.md) — nền tảng nghiên cứu thần thoại (`Rahu`, `Thiên Cẩu / Trống đồng Đông Sơn`, `Duat`, `New Fire Ceremony`, `Amaterasu`), bí ẩn 2 tầng, bảng ánh xạ Lore ↔ cơ chế hiện tại, và lộ trình 3 Hồi (`CRIMSON WARDEN` → `ASHFORGED CANTOR` → `SOL-RAHUL`).
- [`docs/BOSS_01_CRIMSON_WARDEN.md`](../../../BOSS_01_CRIMSON_WARDEN.md) — đặc tả từng giây intro `1.8s`, khớp 100% thông số `src/server/BossService.luau`, ánh xạ sprite PR #15 (`atlas_boss_crimson_warden_*.png`, `atlas_dawn_beacon_obelysk.png`, `atlas_vfx_package_a.png`), âm thanh, `ReduceFlashes`/`ReduceCameraShake`, và **6 cổng nghiệm thu** trước khi mở rộng sang Boss #2.

**Tác động kỹ thuật:**
- PR này **chỉ thêm tài liệu**, không thay đổi `src/` hay API hiện có.
- Không phá vỡ phạm vi sở hữu của Gói B (`Hero`, vũ khí, turret, `CombatHUD`, `Fatebound`).

## Bước tiếp theo

- **Gói A:**
  - Chờ Mentor & Gói B góp ý xong sẽ đồng bộ tóm tắt 1 dòng vào `docs/GDD.md`.
  - Khi PR #15 (sprite CC0 Duelyst) được chốt, triển khai intro `1.8s` + tách `BossDefeat`/`Victory` + ánh xạ animation theo `docs/BOSS_01_CRIMSON_WARDEN.md`.
- **Gói B:**
  - Xác nhận xem có muốn đồng sáng tác **lore 1 dòng** cho 3 Class (`Marksman`, `Engineer`, `MechGunner`), vũ khí và 4 `Fatebounds` theo chủ đề *Người Canh Lửa / Khế Ước Cổ Ấn* không.
  - Phối hợp thống nhất font/style pixel cho banner tên Boss + 1 dòng thoại ở `1.0–1.8s` (không che tâm ngắm người chơi).
- **Mentor (Codex) — câu hỏi nhờ review:**
  1. Hợp đồng trạng thái `IntroActive` (`0..1.8s` đồng bộ `GetServerTimeNow()`) và tách `BossDefeat` vs `Victory` đã đủ chặt chẽ để đưa vào code `BossService`/`WaveService` chưa?
  2. Mức độ chặt chẽ của phần tham chiếu thần thoại + kể chuyện game trong `docs/STORY_BIBLE.md` có điểm nào cần dẫn chứng thêm khi bảo vệ đồ án không?
  3. 6 cổng nghiệm thu cho `CRIMSON WARDEN` đã đủ cân bằng cho team 2 người chưa?

## Kiểm thử và bàn giao

- Chưa test gameplay trong Studio (PR chỉ gồm tài liệu thiết kế).
- Đã kiểm tra chéo thông số trong `docs/BOSS_01_CRIMSON_WARDEN.md` khớp trực tiếp với `src/server/BossService.luau` (`Slam`, `Charge`, `Rain`, `PhaseShift`, `RECOVERY_WINDOW_SECONDS = 0.8`, `FLOOR_EFFECT_Y = 1.06`) và quy ước `A-007`.
- Kiểm tra `git diff --check` và `rojo build`: xem báo cáo trong PR này.
