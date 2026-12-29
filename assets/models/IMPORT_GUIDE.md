# Hướng dẫn nhập Model Voxel `.obj` vào Roblox Studio

Tất cả model có sẵn trong thư mục này thuộc **phạm vi Gói A** và được sinh tự động từ `tools/generate_voxel_models.py` (đã tối ưu **cắt mặt ẩn / hidden-face culling**, mặt trước hướng **`-Z`**, đáy chân đặt ở **`Y = 0`**, tỷ lệ theo Roblox studs).

> **Lưu ý sở hữu:** Các slot của Gói B (`hero_*`, `wpn_*`, `turret_sentry`) **không** lưu sẵn trên nhánh này để Gói B tự quyết định. Nếu muốn sinh bản nháp tham khảo cho cả Gói B, chạy `python tools/generate_all_assets.py --all`.

## Các bước nhập vào game (mất 30 giây / món)

1. Mở **Roblox Studio** → tab **Trang chủ (Home)** → bấm **Nhập 3D (Import 3D)** → chọn file `<id>/<id>.obj`.
   - *(Nếu muốn chỉnh sửa màu hoặc thêm chi tiết trước, mở `.obj` + `voxel_palette.png` trên https://web.blockbench.net rồi xuất lại `.glb`.)*
2. Kiểm tra trong bảng xem trước → bấm **Import**.
   - Nếu `MeshPart` hiển thị màu xám (chưa tự gắn texture), thêm **`SurfaceAppearance`** vào `MeshPart` và gán `voxel_palette.png` vào thuộc tính **`ColorMap`**.
3. Đặt `Model` đúng tên và kéo vào đúng thư mục:
   - **Gói A — Enemies** (`ReplicatedStorage/Assets/Enemies/`): `mob_walker`, `mob_runner`, `mob_boss_crimson_warden`
     - Đặt `PrimaryPart` = `Root` (chính `MeshPart` quái, hướng `-Z`).
     - *(Tùy chọn / bản Blockbench `.glb`)* Đặt part mắt `Neon` riêng có attribute `IsEye = true` để mắt phát sáng và không chớp trắng khi trúng đạn. (Bản `.obj` hiện gộp 1 mesh duy nhất.)
   - **Gói A — Environment / Props**: `dawn_beacon`, `env_prop_crate` — kéo thẳng vào `Workspace/VoxelDawnArena` để trang trí map (`Anchored = true`).
   - **Slot Gói B *(không nằm sẵn trong nhánh này — ghi để đối chiếu hợp đồng tên)***:
     - `ReplicatedStorage/Assets/Heroes/`: `hero_marksman`, `hero_engineer`, `hero_mech_gunner` (`PrimaryPart`, `WeaponMount` ở tay phải hướng `-Z`).
     - `ReplicatedStorage/Assets/Weapons/`: `wpn_voxel_rifle`, `wpn_pixel_shotgun` (`PrimaryPart` = `Body`, `Muzzle` tại đầu nòng hướng `-Z`).
     - `ReplicatedStorage/Assets/Turrets/`: `turret_sentry` (`PrimaryPart` = `Root`, `Muzzle` tại đầu nòng).
