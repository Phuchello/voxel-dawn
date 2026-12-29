# Voxel Dawn — Asset Pipeline & Hệ thống Drop-In Asset

Tài liệu hướng dẫn quy chuẩn thẩm mỹ Voxel/Pixel, quy tắc **không dùng avatar Roblox mặc định**, kiến trúc nạp asset tự động (`VoxelAssetRegistry`), và danh sách **10 asset ưu tiên cho Demo v0.1**.

---

## 1. Quy tắc thẩm mỹ cốt lõi

- **KHÔNG dùng avatar Roblox mặc định:** Mọi người chơi đều dùng **Custom Voxel Hero** (`CharacterAppearanceService.luau` tự ẩn/xóa body & accessory mặc định của Roblox) để giữ chất Voxel/Pixel đồng bộ tuyệt đối khi nhìn từ góc Top-Down 2.5D.
- **Phong cách:** Khối Voxel sạch, đọc hình bóng (silhouette) rõ từ góc nhìn trên cao.
- **Bảng màu & Ánh sáng theo chu kỳ trận:**
  - **Đêm thường (Wave 1–4):** Xanh tím đậm lạnh (`#1B243B` – `#2B3A5E`), trụ đèn góc cam ấm.
  - **Blood Moon (Wave 5):** Sương mù & ánh sáng đỏ thẫm (`#5C1622` – `#A3243B`), mắt quái và vòng báo hiệu Boss phát sáng `Neon`.
  - **Bình minh (Victory):** Ánh sáng cam hồng dịu (`#F2A65A` – `#FCE1B6`).

---

## 2. Hệ thống Drop-In Asset (`VoxelAssetRegistry`)

Code game gọi asset qua module [src/shared/Assets/VoxelAssetRegistry.luau](../src/shared/Assets/VoxelAssetRegistry.luau). **Bạn vẽ xong chỉ cần thả model đúng tên vào đúng thư mục trong Roblox Studio — game tự nhận ngay, KHÔNG cần sửa 1 dòng code nào!**

```text
ReplicatedStorage/
└── Assets/                     (Rojo KHÔNG ghi đè thư mục này!)
    ├── Heroes/
    │   ├── hero_marksman
    │   ├── hero_engineer
    │   └── hero_mech_gunner
    ├── Weapons/
    │   ├── wpn_voxel_rifle
    │   └── wpn_pixel_shotgun
    ├── Enemies/
    │   ├── mob_walker
    │   ├── mob_runner
    │   ├── mob_brute
    │   └── mob_boss_crimson_warden
    ├── Turrets/
    │   └── turret_sentry
    └── Environment/
        └── env_prop_crate
```

> Nếu một slot chưa có model thật từ artist, `VoxelAssetRegistry` tự sinh **Voxel Placeholder** đúng tỉ lệ để bên lập trình vẫn test mượt không bị chờ nhau.

### Quy chuẩn part bắt buộc khi import Model vào `ReplicatedStorage/Assets/`

| Nhóm | Hướng mặt trước | `PrimaryPart` bắt buộc | Part / Attribute phụ bắt buộc |
| :--- | :---: | :---: | :--- |
| **Heroes** (`hero_*`) | `-Z` | `Root` | 1 part trong suốt tên **`WeaponMount`** đặt tại tay phải (hướng `-Z`) để game tự gắn súng |
| **Weapons** (`wpn_*`) | `-Z` | `Body` | 1 part trong suốt tên **`Muzzle`** đặt tại đầu nòng súng để bắn tia đạn & vỏ đạn |
| **Enemies** (`mob_*`) | `-Z` | `Root` | Gắn attribute **`IsEye = true`** cho các part mắt phát sáng (tránh bị chớp trắng khi trúng đạn) |
| **Turrets** (`turret_*`) | `-Z` | `Root` | 1 part tên **`Muzzle`** tại đầu nòng trụ súng |

---

## 3. Quy chuẩn tỷ lệ & Ngân sách hiệu năng

> **Quy tắc vàng:** Không xếp hàng trăm `Part` nhỏ để tạo súng/zombie. Dựng bằng **Blockbench** / **MagicaVoxel** rồi xuất thành `MeshPart`.

| Loại asset | Chiều cao / dài (studs) | Ngân sách tam giác (tris) | Texture |
| :--- | :---: | :---: | :---: |
| Hero (`hero_*`) | Cao `4.8 – 5.2` | `500 – 1,200` tris | Palette `32×32` – `64×64` px |
| Vũ khí (`wpn_*`) | Dài `2.2 – 3.5` | `300 – 1,000` tris | Palette `16×16` – `32×32` px |
| Zombie thường (`mob_*`) | Cao `4.5 – 5.2` | `400 – 1,000` tris | Palette `32×32` – `64×64` px |
| Boss (`mob_boss_*`) | Cao `10 – 13` | `1,500 – 3,500` tris | `64×64` – `128×128` px |
| Turret (`turret_*`) | Cao `3.2 – 4.0` | `600 – 1,500` tris | `32×32` – `64×64` px |
| Đạo cụ (`env_*`) | Theo module `4×4` / `8×8` | `100 – 800` tris | Palette dùng chung |

---

## 4. Workflow xuất Asset

- **Nhân vật, Zombie, Vũ khí, Turret — Dùng Blockbench *(Khuyên dùng)*:**
  1. Lưu file nguồn `.bbmodel` vào `assets/models/` và texture `.png` vào `assets/textures/` để quản lý bằng Git.
  2. Xuất `.fbx` hoặc `.glb` → Import vào Roblox Studio bằng **3D Importer**.
  3. Đặt đúng tên, `PrimaryPart`, part `WeaponMount` / `Muzzle` (nếu có), sau đó kéo vào `ReplicatedStorage/Assets/<Nhóm>/`.
- **Map & Đạo cụ tĩnh — Dùng MagicaVoxel:**
  1. Lưu `.vox` vào `assets/models/`.
  2. Export `.obj` dạng đã tối ưu mặt ẩn → Import vào Studio, đặt `Anchored = true` và `CollisionFidelity = Box`.

---

## 5. Checklist 10 Asset ưu tiên cho Demo v0.1

### Đợt 1 — 4 món thay Placeholder ngay (thấy game "lột xác" liền)
- [ ] `hero_marksman` — Nhân vật Voxel đầu tiên (mũ trùm/khăn choàng, kính ngắm Neon, có `WeaponMount`).
- [ ] `wpn_voxel_rifle` — Súng trường voxel sắc nét (có `Muzzle`).
- [ ] `mob_walker` — Zombie thường màu xanh rêu, mắt đỏ Neon (`IsEye = true`).
- [ ] `env_arena_floor` + `env_prop_crate` — Gạch sàn & thùng che chắn trong MagicaVoxel.

### Đợt 2 — 6 món hoàn thiện toàn bộ Demo v0.1
- [ ] `wpn_pixel_shotgun` — Shotgun nòng đôi/cỡ to màu gỗ–cam.
- [ ] `mob_runner` — Zombie gầy chạy nhanh, tông đỏ tím, mắt vàng.
- [ ] `turret_sentry` — Trụ súng tự động 3 chân.
- [ ] `hero_engineer` — Mũ bảo hộ + balo năng lượng.
- [ ] `hero_mech_gunner` — Giáp vai cơ khí + lõi ngực Neon.
- [ ] `mob_boss_crimson_warden` — Boss Blood Moon khổng lồ có điểm nhấn phát sáng đỏ/vàng.
