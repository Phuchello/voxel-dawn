# Voxel Dawn — Asset Pipeline & Art Direction

Tài liệu hướng dẫn quy chuẩn thẩm mỹ Voxel/Pixel, tỷ lệ trong Roblox, ngân sách hiệu năng và quy trình xuất model từ **Blockbench** / **MagicaVoxel** sang **Roblox Studio**.

---

## 1. Định hướng thẩm mỹ (Visual Direction)

- **Phong cách:** 3D Voxel/Pixel sạch, khối rõ nét, đọc hình bóng (silhouette) tốt ở góc nhìn TPS khi có nhiều quái.
- **Bảng màu & Ánh sáng theo chu kỳ trận:**
  - **Đêm thường (Night Wave):** Tông xanh tím đậm lạnh (`#1B243B` – `#2B3A5E`), điểm nhấn đèn đường/đèn pin vàng ấm.
  - **Blood Moon (Boss Wave):** Bầu trời/sương mù đỏ thẫm (`#5C1622` – `#A3243B`), mắt quái và vết nứt phát sáng **Neon/Bloom**.
  - **Bình minh (Dawn / Hub):** Ánh sáng cam hồng dịu (`#F2A65A` – `#FCE1B6`), tạo cảm giác an toàn & "đã qua cơn bão".
- **Điểm nhấn Neon vừa đủ:** Chỉ dùng `Neon` cho các chi tiết cần hút mắt (mắt zombie, lõi năng lượng súng, tia đạn, nòng turret, yếu điểm Boss) để hình đẹp mà không chói.

---

## 2. Quy chuẩn tỷ lệ (Roblox Stud Reference)

| Đối tượng | Kích thước tham khảo (studs) | Ghi chú |
| :--- | :---: | :--- |
| Nhân vật người chơi (R15) | Cao ~`5.0` studs | Chuẩn tham chiếu để căn tất cả model khác |
| Zombie thường (`Walker` / `Runner`) | Cao `4.8 – 5.2` studs | `Runner` hơi gầy/cúi người để dễ phân biệt |
| Zombie to (`Brute`) | Cao `6.8 – 7.5` studs | Vai rộng, hình bóng nổi bật giữa đám đông |
| Boss (`Crimson Warden`) | Cao `11 – 13` studs | Dễ nhìn thấy từ xa trong Blood Moon |
| Súng trường (`Voxel Rifle`) | Dài `3.2 – 3.8` studs | Vừa tay nhân vật, không xuyên vai ở góc TPS |
| Ô gạch sàn (Arena Tile) | `4 × 4` hoặc `8 × 8` studs | Dễ xếp modular để dựng map |

---

## 3. Ngân sách hiệu năng (Performance Budgets)

> **Quy tắc vàng:** Tuyệt đối **không** xếp hàng trăm `Part` nhỏ trong Roblox Studio để tạo 1 khẩu súng hay 1 con zombie. Hãy dựng thành mesh tối ưu rồi nhập dưới dạng `MeshPart`.

| Loại asset | Ngân sách tam giác (tris) khuyến nghị | Texture |
| :--- | :---: | :--- |
| Vũ khí (`wpn_*`) | `300 – 1,200` tris | Bảng màu `16×16` – `32×32` px (nearest / sắc nét) |
| Zombie thường (`mob_*`) | `400 – 1,000` tris | Palette texture chung hoặc `32×32` – `64×64` px |
| Turret (`turret_*`) | `600 – 1,500` tris | `32×32` – `64×64` px |
| Boss (`mob_boss_*`) | `1,500 – 3,500` tris | `64×64` – `128×128` px |
| Đạo cụ môi trường (`env_*`) | `100 – 800` tris | Dùng chung palette texture cho cả bộ map |

---

## 4. Workflow xuất Asset

### A. Nhân vật, Zombie, Vũ khí, Turret — Dùng **Blockbench** *(Khuyên dùng)*
1. Tạo project (Generic Model hoặc Bedrock/Blockbench format phù hợp voxel/low-poly).
2. Lưu file nguồn `.bbmodel` vào `assets/models/` để Git theo dõi.
3. Gắn khớp (bone/group) rõ ràng (ví dụ: `Root`, `Torso`, `Head`, `LeftArm`, `RightArm`, `Barrel`).
4. Vẽ texture pixel gọn nhẹ (dùng chung bảng màu nếu có thể), lưu `.png` vào `assets/textures/`.
5. Xuất file `.fbx` hoặc `.glb` (chỉ import vào Roblox Studio qua **Asset Manager / 3D Importer**).
6. Trong Roblox Studio:
   - Đặt `CollisionFidelity` thành `Box` hoặc `Hull` cho model động/súng (không dùng `PreciseConvexDecomposition` cho zombie).
   - Tắt `CanCollide` và `CastShadow` cho phụ kiện nhỏ/chi tiết trang trí không cần thiết.

### B. Map, Nhà cửa, Đạo cụ tĩnh — Dùng **MagicaVoxel**
1. Dựng khối modular (tường, cột, thùng gỗ, hàng rào, mặt đường), lưu file `.vox` vào `assets/models/`.
2. Export sang `.obj` (ưu tiên xuất dạng đã tối ưu mặt ẩn / greedy mesh để giảm mạnh số tam giác).
3. Nhập vào Roblox Studio, gom theo nhóm module, đặt `Anchored = true` và chọn va chạm đơn giản (`Box`).

---

## 5. Checklist Asset khởi động cho Mốc 1

Để bắt đầu nhẹ nhàng, bạn chỉ cần làm đúng **4 món nhỏ** này trước:

- [ ] `env_arena_floor.vox` — 1–2 mẫu ô gạch sàn tối giản để ghép thử sân arena.
- [ ] `env_prop_crate.vox` — 1 thùng gỗ / chướng ngại vật để căn tỷ lệ nhân vật.
- [ ] `wpn_voxel_rifle.bbmodel` — 1 khẩu súng trường voxel đầu tiên.
- [ ] `mob_zombie_walker.bbmodel` — 1 con zombie `Walker` (gắn khung đầu/thân/tay/chân đơn giản).
