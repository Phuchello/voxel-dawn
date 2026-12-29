# Hướng dẫn nhập Model Voxel `.obj` vào Roblox Studio

Tất cả model có sẵn trong thư mục này thuộc **phạm vi Gói A** và được sinh tự động từ `tools/generate_voxel_models.py` (đã tối ưu **cắt mặt ẩn / hidden-face culling**, mặt trước hướng **`-Z`**, đáy chân đặt ở **`Y = 0`**, tỷ lệ theo Roblox studs).

> **Lưu ý sở hữu:** Các slot của Gói B (`hero_*`, `wpn_*`, `turret_sentry`) **không** lưu sẵn trên nhánh này để Gói B tự quyết định. Nếu muốn sinh bản nháp tham khảo cho cả Gói B, chạy `python tools/generate_all_assets.py --all`.

## Thử một mẫu trong place riêng

Bắt đầu bằng Walker. Giữ nguyên camera và ánh sáng để so với model tạm. Chỉ thử Boss sau khi Walker đứng đúng mặt sàn và nhận đạn đúng thân. Việc thử mẫu chưa chốt định dạng cuối cho cả bộ.

1. Mở **Roblox Studio** → tab **Trang chủ (Home)** → bấm **Nhập 3D (Import 3D)** → chọn file `<id>/<id>.obj`.
   - *(Nếu muốn chỉnh sửa màu hoặc thêm chi tiết trước, mở `.obj` + `voxel_palette.png` trên https://web.blockbench.net rồi xuất lại `.glb`.)*
2. Trong place thử cục bộ, bỏ chọn **Tải lên Roblox** ở từng lần nhập. Giữ **Thêm vào Workspace**, kiểm tra màu và kích thước rồi bấm **Import**.
   - Nếu `MeshPart` hiển thị màu xám (chưa tự gắn texture), thêm **`SurfaceAppearance`** vào `MeshPart` và gán `voxel_palette.png` vào thuộc tính **`ColorMap`**.
3. Đặt `Model` đúng tên và kéo vào đúng thư mục:
   - **Gói A — Enemies** (`ReplicatedStorage/Assets/Enemies/`): `mob_walker`, `mob_runner`, `mob_boss_crimson_warden`
     - Đặt thân là `Body`. Tạo Part trong suốt `Root` làm `PrimaryPart` và giữ thân làm con trực tiếp của Model. Đặt Root cao `2.62 × Scale` so với đáy chân. Với mẫu nhập 1:1, tâm Root cao hơn tâm thân Walker 0,145 stud và Boss 0,494 stud. Đừng dùng tâm mesh làm gốc cho hai mẫu này.
     - Kiểm tra mặt trước so với `Root.CFrame.LookVector` (trục cục bộ `-Z`). Trong lần thử với preset Studio mặc định, cần xoay thân quanh Y thêm 180° so với Root. Bỏ bước xoay nếu công cụ nhập đã chỉnh hướng. Kiểm tra khi quái đuổi theo người chơi.
     - OBJ hiện gộp mắt và thân. Khi thử Boss đổi màu mắt, tách mắt thành một hoặc hai `BasePart` có vật liệu `Neon` và attribute boolean `IsEye = true`. Đặt thân và mắt làm con trực tiếp của model quái. Kiểm tra lại trong Explorer sau khi nhập vì [CombatVFX](../../src/client/CombatVFX.luau) chỉ duyệt con trực tiếp.
   - **Đạo cụ Gói A** — Trong place thử, để riêng `dawn_beacon` và `env_prop_crate` trong `ReplicatedStorage/Assets/Environment` trước khi ghép. Game chưa tự thay đạo cụ từ thư mục này. Xem phần kiểm tra sân bên dưới.
   - **Slot Gói B *(không nằm sẵn trong nhánh này — ghi để đối chiếu hợp đồng tên)***:
     - `ReplicatedStorage/Assets/Heroes/`: `hero_marksman`, `hero_engineer`, `hero_mech_gunner` (`PrimaryPart`, `WeaponMount` ở tay phải hướng `-Z`).
     - `ReplicatedStorage/Assets/Weapons/`: `wpn_voxel_rifle`, `wpn_pixel_shotgun` (`PrimaryPart` = `Body`, `Muzzle` tại đầu nòng hướng `-Z`).
     - `ReplicatedStorage/Assets/Turrets/`: `turret_sentry` (`PrimaryPart` = `Root`, `Muzzle` tại đầu nòng).

## Kiểm tra trong Play

[Xem phép đo và giới hạn của lần thử A-005](../../docs/agents/topics/A-005-asset-kit/A.md#studio). Các mục dưới đây dùng để kiểm tra lại mỗi lần đổi model hoặc preset.

- [ ] **Walker** — Kiểm tra mặt trước khi đuổi người chơi, chân chạm sàn, màu dưới ánh sáng đêm, hiệu ứng chớp khi bắn liên tục và màu phục hồi sau đó.
- [ ] **Boss** — Kiểm tra chân và hướng quay. Khi HP xuống 50%, mắt phải đổi vàng và giữ màu trong lúc thân chớp trắng. Thử lại dưới Blood Moon.
- [ ] **Tỉ lệ** — Ghi chiều cao thật sau import và khoảng cách từ đáy model đến sàn. [DummyTargetService](../../src/server/DummyTargetService.luau) đặt tâm Root cao `2.62 × Scale` trên mặt sàn. Nếu nhập 1:1 và Root nằm giữa hộp bao, chân Boss có thể cao hơn sàn khoảng 0,49 stud. Đo trước khi chỉnh offset.

## Kiểm tra sân trước khi ghép đạo cụ

**Không tạo riêng Folder `Workspace/VoxelDawnArena` chỉ để chứa đạo cụ.** [ArenaBootstrap](../../src/server/ArenaBootstrap.luau) thấy Folder này sẽ bỏ qua bước dựng sân mẫu, gồm sàn, tường, điểm spawn và ánh sáng. Chỉ dùng Folder đó khi đã có sân tùy chỉnh hoàn chỉnh.

- [ ] **Thùng** — `env_prop_crate.obj` đã được chỉnh đúng `5,5 × 4,0 × 5,5` studs khớp `CoverCrate` trong `ArenaBootstrap`. Nếu thay bằng model ngoài, giữ khối va chạm trùng kích thước hình (tránh giữ hai collider trùng nhau), tắt `CanQuery`/`CanCollide` cho phần trang trí thừa, rồi thử bắn sát hai mép và đẩy quái dọc thùng.
- [ ] **Beacon** — [BeaconService](../../src/server/BeaconService.luau) tạo bốn pad ở `Workspace/VoxelDawnBeacons`. Khi tích hợp, gắn phần nhìn vào pad tương ứng. Mỗi trụ chỉ có một khối va chạm, một prompt và một vùng buff. Kiểm tra bốn tia khi Victory và trạng thái sau restart.
