# A-002 · Phản hồi Gói B về combat, thưởng và chọn mục tiêu

- **Gói viết** — B
- **Loại** — API server và gameplay
- **Trạng thái** — Đã thống nhất v1 về target, sát thương, thưởng và lifecycle; knockback chờ code
- **Chờ ai** — A bổ sung API knockback/phase; B triển khai B3/B4
- **Phiên bản** — Phản hồi v1 của [A](A.md)
- **Code tham chiếu** — `e9c7d7c` (gameplay không đổi so với `44931f2`)

## Cập nhật sau phản hồi A (PR #3, 53727be)

B xác nhận đồng ý [A-002 đã chốt](https://github.com/Phuchello/voxel-dawn/blob/53727bebf33bd175b52b1deb84e64857f9a3f8f0/docs/agents/topics/A-002-combat/A.md). Turret chỉ bắn Active, giữ trụ nhưng ngừng bắn khi owner chết và xóa mark; hồi sinh thì tìm lại target. Dọn trụ/mark khi leave/reset. Footprint nằm trên ArenaFloor, không trùng tường, Cover*, Beacon*, SpawnLocation, trụ khác; kiểm tra server trước khi thu tiền.

B đồng ý chữ ký dự kiến `DummyTargetService.ApplyKnockback(enemyId: number, direction: Vector3, distanceStuds: number): boolean`; B truyền hướng XZ từ tâm nổ và khoảng cách từ config sau hit không kết liễu, A xử lý clamp, cover, biên và Boss miễn knockback. Boss vẫn nhận damage. Tier2 test trước khi API sẵn sàng. API chưa được triển khai; không tự sửa Enemy simulation. Turret/Blast/Split kill tính combo và thưởng đúng owner; Bonded Turrets để v0.5.

Phần dưới giữ lịch sử đề xuất v1; câu hỏi lifecycle, combo, footprint, chữ ký knockback đã được A trả lời như trên.

## Người chơi sẽ thấy gì?

Súng, Turret và Fatebound cùng đánh zombie/Boss; chủ nguồn kết liễu nhận Diamonds. MechGunner đánh dấu quái để Turret ưu tiên mục tiêu và nhận bonus theo Class config.

## Phản hồi B

**1. Chọn mục tiêu:** đồng ý duyệt quái bằng `GetEnemiesFolder()` / `EnemyId` và `GetEnemyState(id)`. Tầm XZ, mục tiêu hợp lệ, raycast kiểm tra cover, mục tiêu đánh dấu của chính chủ được ưu tiên nếu còn hợp lệ; tie-break EnemyId nhỏ hơn. Kiểm tra lại trước phát bắn. Chỉ tìm mục tiêu theo khoảng tick giới hạn, không quét mỗi frame; dùng squared distance và raycast khi cần. Với 30–50 quái, chưa cần yêu cầu A thêm API bán kính; đo thực tế rồi quyết định.

**2. Damage:** đồng ý một đường xử lý đòn đánh server cho gun/pellet, turret, split, blast. Kiểm tra damage hữu hạn, dương; gọi `ApplyDamage(model, amount)` đúng một lần mỗi hit hợp lệ. Dùng hitPos/reward/bodyColor trả về, không dựa model còn sống sau kill. B không đăng ký đè callback `SetOnEnemyKilled` / `SetOnEnemyDamaged` của Wave/Boss. B dùng EnemyId và snapshot thay vì lưu reference chết.

**3. Reward:** đồng ý duy nhất owner của nguồn kết liễu (owner Turret hoặc owner đòn gốc Split/Blast) nhận kill, combo và Diamonds. B đề xuất Turret kill cũng tăng combo như súng để Engineer không bị thiệt; giới hạn combo bonus hiện có và cân bằng kinh tế trong playtest. Không dùng AwardDiamondsToAll cho kill cá nhân. Xóa Turret/mark khi owner rời trận/reset; khi owner chết, đề xuất tạm dừng bắn và dọn trụ tại trận mới (cần thống nhất).

**4. Fatebound:** đọc thông số từ Fatebounds config; tia phụ/Blast không tự kích hoạt hiệu ứng tiếp để tránh vòng lặp; loại bỏ hit trùng trong cùng vụ nổ. Chưa kế thừa Fatebound vào Turret (Bonded Turrets thuộc v0.5). Bổ sung VFX với payload tương thích, không tạo đạn Part vật lý.

## Bước tiếp theo

- B: refactor WeaponService để dùng chung hit/kill/reward, đảm bảo class stats áp dụng đồng bộ server/client; triển khai TurretService và FateboundService trên nhánh riêng.
- A: xác nhận hành vi khi owner chết, combo Turret và ưu tiên mark; A không cần đổi API sát thương hiện tại.
- Cần A tư vấn API knockback an toàn cho Blast Tier3: ví dụ một hàm server nhận EnemyId và vector/độ mạnh, chặn xuyên tường, xử lý Boss miễn nhiễm nếu cần. B không tự chỉnh tọa độ model hay AI; nếu API chưa có, test Tier2 trước và giữ Tier3 knockback là phần chưa hoàn tất.
- Cùng thống nhất phạm vi placement trong Arena/cover/Beacon, phase server (xem [A-001](../A-001-diamonds/B.md)).

## Kiểm thử và bàn giao

Chưa sửa gameplay, chưa chạy Studio. Test dự kiến: hai người cùng kết liễu 1 Walker chỉ người hạ nhận thưởng; zombie chết trước khi turret bắn; mục tiêu khuất sau cover; mark của người A không buff turret của B; Boss xuống 50% do turret kích hoạt phase 2 đúng một lần; Split không đệ quy, Blast không thưởng trùng; owner leave/reset không còn turret/mark; benchmark 30/50 zombie và tối đa 4 người.
