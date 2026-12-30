# A-008 · Mạch truyện 3 Hồi & Đặc tả Boss 01 (`Crimson Warden`) — Chất lượng > Số lượng

- **Gói viết** — A
- **Loại** — Ý tưởng / Cách hoạt động
- **Trạng thái** — Đang trao đổi (đã xử lý phản biện PR #16 của Mentor Codex)
- **Chờ ai** — Gói B phản hồi trong `B.md` và cả đội nghiệm thu PR #17
- **Phiên bản đề xuất** — v2
**Bản code tham chiếu** — `origin/main @ 3c7da20` · PR #15 (`art/a007-sprite-pipeline @ fcc447a`)

## Nghiệm thu PR #17 · Sau khi merge tài liệu #16

A đã thêm đồng bộ intro khi client sẵn sàng, va chạm quét suốt đường Charge, căn chân khi lật sprite, Beacon, hoạt ảnh quái và hiệu ứng theo thời gian server. Các ghi chú “chưa test” cuối trang là lịch sử của PR tài liệu #16.

- Từ thư mục gốc, chạy `python tools/build_sprite_preview.py` với Pillow và Rojo để tạo `build/VD-PixelQA.rbxlx`. Thêm `--wave5` để vào thẳng Boss hoặc `--stress` để thử 50 Walker + Boss với người chơi có ForceField. Chỉ dùng các bản này trong Studio, không publish. Chúng nhúng PNG bằng EditableImage. Bản build chuẩn đọc `src/shared/Config/PixelAssetIds.luau`. Export lại không xóa ID.
- Studio F5 solo đã thấy Walker, Runner, Boss, intro, HUD và cảnh báo đòn. Build chuẩn với ID rỗng vẫn hiển thị quái voxel ở Wave 1. Bản stress chạy 10 giây, 51 sprite đã gắn, trung bình 60,0 FPS, P50 16,5 ms, P95 20,7 ms, Stats tổng 2556 MB. Đây là một lần đo Studio trên máy phát triển, không phải bộ nhớ riêng của sprite.
- Chạy `node tools/test_boss.mjs <đường-dẫn-luau-web/src/index.js>` để thử BossService bằng đồng hồ giả lập, kiểm tra mép Charge, intro, đồng bộ muộn, Phase 2, chết và restart. Các kiểm tra này không thay thế co-op.
- Còn mở trước khi chốt 6/6: co-op hai client và mạng chậm, 4 tình huống Victory, kiểm tra Beacon và hai mức scale cạnh Hero thật, quyền tải ID Roblox, đối chiếu rung/chớp toàn game. Nhờ B xác nhận HUD và phần phản hồi khi người chơi trúng đòn trong WeaponController. Nút giảm rung/chớp hiện điều khiển hiệu ứng Boss của A.

## Người chơi sẽ thấy gì?

**Voxel Dawn** theo đuổi 1 mạch truyện tâm linh – bí ẩn cố định **3 Hồi / 3 Boss lớn** (*"Người chơi chiến đấu để mang Bình Minh trở lại. Càng tiến gần chiến thắng, họ càng có lý do để nghi ngờ điều mình đang làm."*). Ở **v0.1**, toàn bộ công sức dồn cho **Hồi I (`CRIMSON WARDEN`)**:

1. `Blood Moon` phủ sân; hợp đồng **`BossIntroState` (`1.80s`)** đồng bộ bằng `Workspace:GetServerTimeNow()` giữ nguyên `WavePhase = "Active"`, không khóa điều khiển, Boss bất tử và chưa gọi quái phụ.
2. Thoại cô đọng 3 nhịp (≤ 7 từ/câu):
   - Intro (`1.0–1.8s`): ***"Đừng đánh thức Bình Minh."***
   - Phase 2 (`≤ 50% HP`): ***"Thấy chưa? Ánh sáng đang chảy máu."***
   - Defeat (`HP = 0`): ***"Ta đã cố giữ ngươi lại..."***
3. Khi `Victory`, nếu Boss là quái cuối thì client giữ bản sao sprite `death` chạy trọn `1.3s` rồi nối tiếp `Dawn Reclaimed` — server vẫn trao thưởng ngay, hoạt động tốt ngay cả khi đội chưa mua `Dawn Beacon` nào.

## Đề xuất hoặc phản hồi (Tóm tắt cập nhật `v2` theo review PR #16)

1. **Hợp đồng `BossIntroState` (P0):** Bổ sung `type BossIntroState` (`MatchId`, `BossId`, `IntroActive`, `IntroStartedAt`, `IntroEndsAt`), công thức `progress` trên client, bảo vệ đủ **3 đường server** (`BossService`, `WaveService`, `DummyTargetService.ApplyDamage` dòng 690), giữ `WavePhase = "Active"`, và đủ 5 edge cases (`Game Over`, `Restart`, spawn fail, late join, chặn thưởng/proc khi bất tử).
2. **`BossDefeat` vs `Victory` & Lore `Beacon`:** Giải quyết race condition `DummyTargetService` hủy model ngay (dòng 731) vs clip `death` `1.3s`; sửa lore `Dawn Beacons` khớp thực tế gameplay v0.1 (tùy chọn chiến thuật, tự cộng hưởng khi `Victory`).
3. **Sửa lỗi tài liệu & đồng bộ tên PR #15:** Ghi nhận bug P0 **`Blood Charge`** (`Width = 6.0` vs hitbox `7.2` studs trong `BossService.luau` — phải sửa khi code), thống nhất tên VFX theo `atlas_manifest.json` (`impact_red_big`, `explosion_big`, `blood_burst_big`, `fire_slash`), cập nhật kế hoạch hiển thị Phase 2 cho sprite 2D (thay `IsEye` voxel cũ), và đồng bộ tỷ lệ Boss **`1.53×` mặc định / `1.85×` test**.
4. **Rigor học thuật & đặt tên:** Bổ sung nguồn trực tiếp (*The Met — Rahu*, *Bảo tàng Lịch sử Quốc gia — Trống đồng Ngọc Lũ*, *Amduat Papyrus — The Met*, *Digital Florentine Codex — Getty*, *Encyclopedia of Shinto — Kokugakuin*), tách bạch tham chiếu game định tính khỏi phân tích video, đổi tên Boss Hồi III từ `SOL-RAHUL` → **`SOL-VAEL`**.
5. **6 cổng nghiệm thu nâng cấp:** Bổ sung đủ test case cạnh `Blood Charge`, `2 client`/late join/reset, Phase 2 đa nguồn damage, 4 nhánh `Victory`, và ghi chú `DEMO_MAX_ACTIVE_ENEMIES = 40` trong [`GameConfig.luau`](../../../../src/shared/Config/GameConfig.luau) khi chạy benchmark `50 Walker + Boss`.

## Bước tiếp theo

- **Gói A:**
  - Chờ Mentor (Codex) duyệt lại `v2` để merge PR #16 (cùng PR #15).
  - Sau khi merge: code `BossIntroState` (3 services), fix hitbox `Blood Charge`, tích hợp sprite PR #15 và test đủ 6 cổng nghiệm thu.
- **Gói B (chờ phản hồi trong `docs/agents/topics/A-008-story-and-boss01-bible/B.md`):**
  1. Đồng sáng tác lore 1 dòng cho 3 Class (`Marksman`, `Engineer`, `MechGunner`).
  2. Lore 1 dòng cho vũ khí & `Fatebound`.
  3. Chốt **font pixel hỗ trợ đầy đủ dấu tiếng Việt** cho UI/thoại.
  4. Thống nhất **vị trí banner tên Boss & 1 dòng thoại** tránh che tâm ngắm `+`.
  5. Phối hợp nút bật/tắt `ReduceFlashes` và `ReduceCameraShake` trên HUD/Settings.

## Kiểm thử và bàn giao

- Chưa test gameplay trong Studio (PR chỉ gồm tài liệu thiết kế).
- Đã xác minh đối chiếu line/constant trong `GameConfig.luau` (`DEMO_MAX_ACTIVE_ENEMIES = 40`), `BossService.luau`, và `atlas_manifest.json` PR #15 (`fcc447a`).
- Kết quả `git diff --check` và `rojo build`: đính kèm trong PR #16.
