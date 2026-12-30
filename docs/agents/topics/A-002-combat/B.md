# A-002 · Phản hồi Gói B về combat, thưởng và chọn mục tiêu

## B4 · Fatebound trên nền #24 (6a0ea2e)

Trong thời gian chờ trước Wave 1, mỗi người chọn một lần bằng nút HUD hoặc phím 6/7 cho Split Tier 2/3, 8/9 cho Blast Tier 2/3. Chọn độc lập với Class. Mặc định Split Tier 2 khi bỏ qua hoặc reset trận. Mở cả hai tier để thử cân bằng trong demo.

- Split tạo hai tia xanh từ mục tiêu trúng đầu tiên. Tạm lấy góc ±25° và tầm 32 studs. Mỗi tia gây 45% ở Tier 2 hoặc 75% và xuyên thêm một mục tiêu ở Tier 3.
- Blast dùng lần crit hoặc kết liễu đầu tiên của phát súng. Vòng vàng có bán kính 8/12 studs và gây 60%/95%. Tier 3 gọi ApplyKnockback cho mục tiêu sống sót. Vật cản có va chạm trong arena chặn sát thương lan.
- Tạm giới hạn một hiệu ứng mỗi lần bóp cò, kể cả shotgun. Đạn phụ bỏ qua mục tiêu gốc, không tự kích hoạt thêm. Sentry không kế thừa hiệu ứng.

Lune đã kiểm tra lựa chọn, khóa và reset, sát thương, xuyên mục tiêu, che chắn, đẩy lùi và giới hạn shotgun bằng mô phỏng. Cần thử trong Studio với hai người, kiểm tra thưởng khi hạ cùng mục tiêu, Boss miễn đẩy, CoverCrate, HUD điện thoại và hiệu năng ở 30–50 zombie.

## B3 · Sentry trên nền #23 (c47a477)

- **Điều khiển** — Nhấn Q để xem trước, thả phím, ngắm rồi nhấn Q lần nữa để đặt. Chuột phải hủy. Trên màn hình cảm ứng, chạm Sentry, chạm mặt đất rồi chạm nút xác nhận. Vùng xanh ngọc hợp lệ, màu cam kèm lý do từ chối. Server kiểm tra lại trước khi trừ tiền.
- **Thông số thử** — 80 Diamonds, cách Hero tối đa 18 studs, chân vuông 4×4, tầm 24 studs, 18 sát thương gốc mỗi 0,5 giây, hồi đặt 6 giây. Chỉnh tại `src/shared/Config/Turrets.luau`. Hệ số và số trụ theo Classes. Trụ không chặn người, đạn hay AI.
- **Chọn mục tiêu** — Mỗi 0,1 giây dùng chung một danh sách quái cho các trụ. Ưu tiên dấu còn hiệu lực của chủ khi quái trong tầm và không bị che. Các trường hợp khác chọn gần nhất trên XZ, hòa thì EnemyId nhỏ hơn. Tầm nhìn kiểm tra từ trục xoay ở cao độ nòng, lọc vật cản có va chạm trong VoxelDawnArena. Không áp crit, nâng V hoặc Fatebound vào trụ ở B3.
- **Vòng đời** — Chỉ bắn trong Active. Khi chủ ngã, trụ tạm ngừng và vẫn chiếm slot. Khi rời trận hoặc restart, dọn cả trụ và hồi đặt. Dùng ApplyDamage và tính tiền, combo, Boost cho đúng chủ. Không thay callback của Wave hay Boss.

**Đã kiểm tra bằng Lune 0.10.4** với các bài `tests/sentry.luau`, `tests/wallet.luau`, `tests/buyHud.luau`. Dùng callback thật và mô phỏng đầu vào, thời gian, raycast, vật thể và dịch vụ phụ thuộc. Hai lệnh cùng vị trí chỉ trừ tiền một lần. Đã thử cả vị trí lỗi, giới hạn Class, đổi mục tiêu, chủ ngã, rời trận, reset và bố cục dưới màn hình theo khung #19 tại 8b5743a.

**Nhờ A/B kiểm tra trong Studio** với hai người đặt cùng chỗ, chặn đường bắn bằng CoverCrate, Mech Gunner cùng đánh Boss, kiểm tra tiền khi kết liễu và chuyển wave. Thử màn 640×360, 360×640, zoom và cảm ứng. Đo chi phí khi 4 Engineer cùng có 12 trụ. Chưa có số đo Studio. Trụ dùng mẫu sẵn có của VoxelAssetRegistry, chưa nghiệm thu asset B5.

## Lịch sử trao đổi trước B3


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
