# Hướng dẫn nhập Model Voxel `.obj` vào Roblox Studio

Tất cả model trong thư mục này được sinh tự động từ `tools/generate_voxel_models.py` (đã tối ưu **cắt mặt ẩn / hidden-face culling**, mặt trước hướng **`-Z`**, đáy chân đặt ở **`Y = 0`**, tỷ lệ theo Roblox studs).

## Các bước nhập vào game (mất 30 giây / món)

1. Mở **Roblox Studio** → tab **Trang chủ (Home)** → bấm **Nhập 3D (Import 3D)** → chọn file `<id>/<id>.obj`.
   - *(Nếu muốn chỉnh sửa màu hoặc thêm chi tiết trước, mở `.obj` + `voxel_palette.png` trên https://web.blockbench.net rồi xuất lại `.glb`.)*
2. Kiểm tra trong bảng xem trước → bấm **Import**.
   - Nếu `MeshPart` hiển thị màu xám (chưa tự gắn texture), thêm **`SurfaceAppearance`** vào `MeshPart` và gán `voxel_palette.png` vào thuộc tính **`ColorMap`**.
3. Đặt `Model` đúng tên và kéo vào đúng thư mục trong **`ReplicatedStorage/Assets/`**:
   - **Heroes** (`ReplicatedStorage/Assets/Heroes/`): `hero_marksman`, `hero_engineer`, `hero_mech_gunner`
     - Đặt `PrimaryPart` = `MeshPart` (hoặc tạo part trong suốt `Root` làm `PrimaryPart`).
     - Thêm 1 `Part` trong suốt tên **`WeaponMount`** ở vị trí tay phải (hướng `-Z`) để game tự gắn súng.
   - **Weapons** (`ReplicatedStorage/Assets/Weapons/`): `wpn_voxel_rifle`, `wpn_pixel_shotgun`
     - Đặt `PrimaryPart` = `Body` (chính `MeshPart` súng).
     - Thêm 1 `Part` trong suốt tên **`Muzzle`** tại đầu nòng súng (hướng `-Z`).
   - **Enemies** (`ReplicatedStorage/Assets/Enemies/`): `mob_walker`, `mob_runner`, `mob_boss_crimson_warden`
     - Đặt `PrimaryPart` = `Root` (chính `MeshPart` quái, hướng `-Z`).
     - *(Tùy chọn)* Đặt part mắt `Neon` riêng có attribute `IsEye = true` để mắt phát sáng và không chớp trắng khi trúng đạn.
   - **Turrets** (`ReplicatedStorage/Assets/Turrets/`): `turret_sentry`
     - Đặt `PrimaryPart` = `Root`, thêm `Part` **`Muzzle`** tại đầu nòng.
   - **Environment / Props**: `dawn_beacon`, `env_prop_crate` — kéo thẳng vào `Workspace/VoxelDawnArena` để trang trí map (`Anchored = true`).
