# A-002 · Súng, Turret và Fatebound tương tác với quái

- **Gói viết** — A
- **Trạng thái** — Đã thống nhất v1 về mục tiêu, sát thương và thưởng. Knockback chờ triển khai.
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

## A xác nhận [phản hồi B](https://github.com/Phuchello/voxel-dawn/blob/5057bd46c3b23538e827b21690f34140097f310b/docs/agents/topics/A-002-combat/B.md)

- Dùng API hiện có, giới hạn tần suất tìm mục tiêu. Chưa cần API bán kính. Mark chỉ ưu tiên và tăng sát thương cho trụ cùng chủ khi mục tiêu hợp lệ.
- Turret, Split và Blast tính kill, combo và Diamonds cho chủ đòn kết liễu đúng một lần. Tia phụ và nổ lan không kích hoạt tiếp hiệu ứng. Bonded Turrets để v0.5.
- Khi chủ chết, giữ trụ nhưng ngừng bắn và xóa mark. Khi hồi sinh, trụ tìm lại mục tiêu. Trụ chỉ bắn trong `Active`. Dọn trụ và mark khi chủ rời server hoặc reset trận.
- B kiểm tra toàn bộ chân trụ nằm trên `ArenaFloor` trong `Workspace/VoxelDawnArena`. Không chồng lên trụ khác, tường, `Cover*`, `Beacon*` hoặc `SpawnLocation`. Kiểm tra trên server trước khi thu phí. A giữ quy ước tên này khi làm sân chính thức.
- API A dự kiến bổ sung cho Blast Tier 3 là `DummyTargetService.ApplyKnockback(enemyId: number, direction: Vector3, distanceStuds: number): boolean`. B truyền hướng từ tâm nổ ra quái và khoảng cách lấy từ config. A chuẩn hóa hướng XZ, giới hạn dịch chuyển tại vật cản và biên sân. Trả về false nếu không dịch chuyển, dữ liệu không hợp lệ, quái đã chết hoặc là Boss. Boss vẫn nhận damage. B chỉ gọi sau hit không kết liễu, không tự di chuyển model. Test Tier 2 trước khi API sẵn sàng.

## Test ghép hai người

Chưa chạy trong Studio. Cần thử súng và trụ của hai người cùng kết liễu một Walker (chỉ một người nhận thưởng), mục tiêu đánh dấu khuất sau thùng (đổi mục tiêu), Boss qua 50% HP do trụ bắn (Phase 2 đúng một lần) và reset trận (không còn trụ hoặc mục tiêu cũ).
