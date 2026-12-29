# A-004 · Hướng thiết kế Class, micro-events và phối hợp Co-op

- **Gói viết** — A
- **Loại** — Ý tưởng / Phối hợp thiết kế (không chặn B0–B4)
- **Trạng thái** — Đề xuất, chưa triển khai
- **Chờ ai** — B góp ý trong `B.md` sau khi ưu tiên xong B0/B1
- **Phiên bản đề xuất** — v1
- **Bản code tham chiếu** — `513aac2` (nhánh `docs/a-combat-response`; đối chiếu `origin/feat/turret-build` tại `5057bd4`)

## Người chơi sẽ thấy gì?

- **Ở Demo v0.1 (gọn theo B2):** Khi `MechGunner` bắn trúng Boss `Crimson Warden`, một dấu **`LOCKED`** hiện rõ trên Boss để Turret và đồng đội biết mục tiêu ưu tiên. Khi `Marksman` đứng trong vùng sáng Dawn Beacon (`A-003`), phát bắn hưởng thêm `+10%` chí mạng mà không cần thêm hệ thống phức tạp.
- **Ở v0.5 / v1.0 (mở rộng sau Demo):** Mỗi Class có **nhịp chơi khác hẳn nhau** nhờ kích hoạt nội tại theo micro-events (`Dash`, `Reload`, `Mark`) và kỹ năng `[F]` / Ultimate `[T]`, đồng thời có thể thêm Class gốc `Vanguard` để ghép thành 6 Class (*MechGunner*, *Dawnbreaker*, *Bastion*).

## Đề xuất từ A (giữ gọn phạm vi B0–B6 đã thống nhất ở [B-001](../B-001-player-build-plan/A.md))

1. **Giữ Demo v0.1 gọn đúng kế hoạch B2.** Không bắt buộc đưa kỹ năng chủ động `[F]`/`[T]` hay `Vanguard` vào Demo v0.1. Tập trung vào bộ chỉ số từ `Classes.luau`, đổi rig Voxel Hero, và hiển thị dấu **`LOCKED`** rõ ràng trên mục tiêu của `MechGunner` (đọc được từ góc Top-Down 2.5D và không che vòng đỏ Boss).
2. **Phối hợp với Dawn Beacons (`A-003`).** Tận dụng đề xuất `BeaconService.GetCritBonus(player)` để tạo lợi thế giữ vị trí cho `Marksman` và tạo lý do cho `Engineer` đặt Turret bảo vệ vùng sáng.
3. **Chừa sẵn hook micro-events sạch cho v0.5+.** Khi B hoàn thiện lõi bắn/Dash/Turret, có thể chừa sẵn ranh giới sự kiện nội bộ (`OnDash`, `OnReloadComplete`, `OnEnemyMarked`) để sau Demo dễ gắn:
   - `Marksman`: nội tại *Deadeye Rhythm* (Dash/Beacon tăng crit), `[F]` *Piercing Rail*, `[T]` *Dawn Volley*.
   - `Engineer`: nội tại *Field Mechanic* (3 Turret + giảm giá Beacon/Turret), `[F]` *Overclock Pulse*, `[T]` *Laser Spire*.
   - `MechGunner`: nội tại *Target Lock*, `[F]` *Micro-Missile Barrage*, `[T]` *Synced Overdrive*.
   - v1.0: thêm `Vanguard` → ghép ra `Dawnbreaker` & `Bastion`, cân nhắc *Active Reload* học từ *SYNTHETIK*.

Chi tiết nguồn tham khảo xem trong [docs/RESEARCH.md](../../../RESEARCH.md) mục 6.

## Bước tiếp theo

- **A làm gì?** Ưu tiên bàn giao `WaveService.GetPhase()` và `WaveService.GetCurrentWave()` (và `DummyTargetService.ApplyKnockback` trước nghiệm thu B4 Tier 3) như đã hẹn ở [A-001](../A-001-diamonds/A.md), [A-002](../A-002-combat/A.md) và [B-001](../B-001-player-build-plan/A.md) trước khi ghép Beacon.
- **B làm gì?** Tiếp tục B0/B1; khi rảnh phản hồi trong `docs/agents/topics/A-004-class-mechanics/B.md`.
- **Cần B trả lời 3 câu nhỏ:**
  1. Ở B2, B có muốn thêm dấu hiệu hình ảnh **`LOCKED`** trên mục tiêu do `MechGunner` đánh dấu không (và đặt ở client/server thế nào cho nhẹ)?
  2. B đồng ý giữ toàn bộ kỹ năng chủ động `[F]`/`[T]`, `Active Reload` và `Vanguard` sang sau Demo v0.1 không?
  3. Ngoài `BeaconService.GetCritBonus(player)` (đề xuất ở `A-003`), B có cần A mở thêm hàm read-only nào từ Beacon/Wave cho nội tại Class không?

## Kiểm thử và bàn giao

Chưa triển khai hoặc playtest. Đây là chủ đề ý tưởng & chuẩn bị kiến trúc mở rộng, **không chặn** tiến độ B0–B4 hiện tại.
