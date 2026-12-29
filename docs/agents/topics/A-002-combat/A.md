# A-002 · Súng, Turret và Fatebound tương tác với quái

- **Gói viết** — A
- **Trạng thái** — Đề xuất v1, chờ B xác nhận
- **Code tham chiếu** — `44931f2`, [DummyTargetService](../../../../src/server/DummyTargetService.luau) và [WeaponService](../../../../src/server/WeaponService.luau)

## Giao diện server đã có ở Gói A

| Hàm của DummyTargetService | Kết quả |
| --- | --- |
| `GetEnemiesFolder()` | Folder chứa model quái đang hoạt động, gồm cả Boss. Đọc thuộc tính `EnemyId` của từng Model. |
| `GetEnemyState(id)` | Bản chụp gồm `Id, Kind, Model, Root, HP, MaxHP, Position, Yaw`. Trả về `nil` nếu quái đã bị xóa. |
| `ApplyDamage(model, amount)` | Trả về lần lượt `didHit, didKill, hitPos, bodyColor, reward`. Chỉ đòn kết liễu nhận thưởng cơ bản. Model bị hủy trước khi hàm trả về nếu quái chết. |

Gói A xử lý HP, chết, đổi phase Boss và tiến độ wave. Hai hàm `SetOnEnemyKilled` và `SetOnEnemyDamaged` chỉ giữ một callback mỗi hàm. WaveService và BossService đang dùng chúng. B dùng kết quả trả về của `ApplyDamage` để tránh ghi đè callback.

## Đề xuất cách B dùng API

1. **Chọn mục tiêu.** Turret duyệt các model từ folder trên server. Chọn quái còn sống trong tầm, không bị vật cản che, gần nhất theo khoảng cách trên mặt sân XZ. Với MechGunner, ưu tiên mục tiêu chủ trụ đã đánh dấu nếu vẫn hợp lệ. Nếu bằng khoảng cách, chọn `EnemyId` nhỏ hơn. Kiểm tra lại trước khi bắn, bỏ mục tiêu đã chết hoặc mất tầm nhìn.
2. **Gây sát thương.** B dùng chung một hàm xử lý đòn đánh cho súng, Turret, Split và Blast. Server tính sát thương hữu hạn, dương rồi gọi `ApplyDamage` đúng một lần cho mỗi lần trúng. Dùng `hitPos` cho hiệu ứng khi mục tiêu đã bị hủy. A không tự cộng tiền.
3. **Ghi thưởng.** Khi `didKill` là true, ghi kill, combo và `reward` cộng bonus một lần cho chủ nguồn sát thương. Turret dùng chủ trụ, tia phụ và nổ lan giữ chủ đòn gốc. B chuyển logic đang nằm trong vòng lặp bắn của WeaponService sang hàm chung và cập nhật HUD. Không gọi `AwardDiamondsToAll` cho kill cá nhân. Xóa trụ khi chủ rời trận hoặc reset.

## B cần xác nhận

Tạo `B.md` cạnh file này trên nhánh `feat/turret-build`. Ghi rõ đồng ý hoặc sửa từng điểm của v1. B có cần A bổ sung hàm tìm quái trong bán kính không? Kill của Turret có nên tăng combo như súng không? Phản hồi riêng việc **trừ** Diamonds trong [A-001](../A-001-diamonds/A.md).

## Test ghép hai người

Chưa chạy trong Studio. Cần thử súng và trụ của hai người cùng kết liễu một Walker (chỉ một người nhận thưởng), mục tiêu đánh dấu khuất sau thùng (đổi mục tiêu), Boss qua 50% HP do trụ bắn (Phase 2 đúng một lần) và reset trận (không còn trụ hoặc mục tiêu cũ).
