# Đề xuất bộ Asset Kit Voxel (Gói A) & nguồn 3D Voxel cho Demo v0.1

- **Gói viết** — A
- **Loại** — Ý tưởng / Bàn giao
- **Trạng thái** — Đang trao đổi — chủ dự án đã chốt hướng lai + bổ sung nguồn 3D Voxel (Stack Worlds), đã thử bốn OBJ trong place riêng, chờ duyệt mỹ thuật
- **Chờ ai** — B & Mentor (Codex)
- **Phiên bản đề xuất** — v2

<a id="studio"></a>
## Kết quả Studio trên main `2e8e74d`

Đã nhập cục bộ bốn OBJ với palette dùng chung. Các thay đổi để đo chỉ nằm trong place thử. Game trên Git vẫn dùng model dự phòng nếu chưa có asset trong registry.

| Mẫu | Phép thử và kết quả |
| --- | --- |
| Walker | Cao 4,95 studs. Root cao hơn tâm mesh 0,145 stud. Khoảng hở đo được 0,0000 stud. Raycast trúng thân, gọi `ApplyDamage` với 10 sát thương đưa HP từ 80 xuống 70. Ở Wave 1, mặt hướng về người chơi khi đuổi. |
| Crimson Warden | Cao 10,54 studs. Dời Root lên 0,494 stud so với tâm mesh cho khoảng hở 0,000 stud. Hai Part Neon gắn thêm, có `IsEye = true`, đổi vàng ở 50% HP qua BossService. OBJ gốc vẫn gộp mắt. |
| Hiệu ứng trúng đạn | Trên bản sao Boss đứng yên có mắt vàng, gọi `CombatVFX.PlayShotEffect` ở Night và Blood Moon. Thân chuyển Neon rồi phục hồi vật liệu, mắt được bỏ qua. Ánh sáng Blood Moon được đặt trực tiếp, chưa chơi trọn Wave 5. |
| Thùng | Bốn mesh khớp collider 5,5 × 4 × 5,5. Giữ collider gốc, ẩn viền cũ, tắt va chạm, chạm và truy vấn trên mesh. 16/16 tia song song trục Z đúng kết quả ở X tương đối ±2,70 (trúng) và ±2,80 (trượt). |
| Beacon | Gắn mesh vào bốn pad có sẵn. Mỗi pad giữ một collider và một prompt. Gọi `TriggerDawnFinale` hai lần vẫn có bốn tia. `ResetAll` đưa về 0. Chưa thử thanh toán hay buff co-op. |

**Nhận xét hình ảnh.** Ở cùng camera 2.5D, mắt vàng rõ trong cả hai cảnh. Dưới Blood Moon, giáp đỏ sẫm khó tách khỏi sàn. Đề xuất thử viền sáng một hàng voxel ở vai rồi so lại trước khi chốt màu.

**Còn mở.** A cần kiểm tra đẩy quái dọc thùng và chơi hết Wave 5. B xác nhận thời điểm có Hero và Rifle để so chung khung hình, cùng API ví để thử mua Beacon. Chủ dự án duyệt mỹ thuật sau khi so mẫu. Xem [cách đặt Root](../../../../assets/models/IMPORT_GUIDE.md).

### Đề xuất v2 trước lượt thử

- **Bản code tham chiếu** — nhánh `art/a-crate-and-voxel-sources` (tạo từ `main` `7d8815f`), đối chiếu [`B.md`](./B.md) và [`MENTOR.md`](./MENTOR.md) trên `main`

## Người chơi sẽ thấy gì?

Trên Demo v0.1, kẻ địch, Boss, Beacon và thùng chắn của Gói A dùng chung hệ mỹ thuật voxel sắc nét (`128×128` palette, hướng `-Z`) thay cho khối hộp tạm. Chủ dự án đã duyệt **hướng lai có chọn lọc** theo đồng thuận của cả Gói B và Mentor (Codex), đồng thời bổ sung danh mục nguồn 3D Voxel tuyển chọn (nổi bật là **Stack Worlds** CC BY 4.0) để không phải tự vẽ lại từ đầu những đạo cụ phụ.

## Đề xuất hoặc phản hồi

### 1. Chốt hướng v2 (đã đồng thuận với Gói B & Mentor Codex)

- **Nguồn lai có chọn lọc:** Giữ 5 model `.obj`, 4 `.wav` và 2 icon pixel `64×64` của Gói A làm mốc thử nghiệm Studio đầu tiên; chỉ bù phần phụ từ gói ngoài sau khi kiểm tra đúng giấy phép và độ đồng nhất voxel.
- **Màu & tỉ lệ chung:** Dùng chung `voxel_palette.png` (`128×128`, ô `8×8` px), hướng mặt trước `-Z`, kiểm tra đáy chân thực tế trong Play trước khi bù offset.
- **Âm thanh lượt đầu:** Giữ 4 `.wav` của Gói A (`sfx_zombie_death`, `sfx_beacon_on`, `sfx_boss_slam`, `sfx_boss_defeat`) để nghe thử cùng tiếng súng trong cảnh Boss Slam trước khi cân nhắc thay bằng Kenney hoặc SFX ngoài.
- **Sở hữu Gói B:** `assets/` tiếp tục **chỉ giữ tài nguyên Gói A**; Gói B toàn quyền chọn Blockbench, gói ngoài hoặc tự chạy `python tools/generate_all_assets.py --all` để lấy bản nháp.

### 2. Bổ sung nguồn 3D Voxel tuyển chọn (`docs/ASSET_SOURCES.md`)

Đã lọc bỏ smooth low-poly và cập nhật thêm vào [docs/ASSET_SOURCES.md](../../../ASSET_SOURCES.md):

- **Stack Worlds (PlayDrop):** `https://playdrop-ai.github.io/stack-worlds/` · `https://github.com/playdrop-ai/stack-worlds` (5,615+ model `.GLB`/`.VOX`/`.PNG`, 150 rig, 548 icon UI — **CC BY 4.0** cho art / MIT cho code).
- **Max Parata (`monogon`):** `voxelzombieapocalypse` & `voxel-mechas` (miễn phí tải; ghi credit `Max Parata (monogon)` và kiểm tra license từng trang).
- **PixelForge 3D** (8 micro-voxel starter kits `$0.00`) & **Voxel Assets** (70 props/vũ khí 3D voxel — kiểm tra license trên itch.io).
- **Tham khảo cộng đồng Roblox:** VantaSystems, Aldrenis studio (`.rbxm`, credit `@Sspeki`, **bắt buộc xóa sạch script lạ**), DevForum *Shatterbox* (cho v0.5).
- **Âm thanh pixel bổ sung:** **Kronbits** (`200 Free SFX`, CC0), **JDSherbert** (`Pixel UI & Retro SFX`, CC0), **Alkakrab** (`Free 30 Pixel Fantasy RPG Tracks`, No AI).
- **Quy tắc bản quyền:** Mọi tài nguyên `CC BY` / yêu cầu ghi công phải ghi rõ vào `CREDITS.md` (và mục Credits trong game) trước khi phát hành.

### 3. Hai bản vá kỹ thuật theo review `MENTOR.md`

1. **Chỉnh kích thước thùng chắn `env_prop_crate` khớp collider mẫu:** Tăng từ `3.5 × 3.5 × 3.5` lên đúng **`5.5 × 4.0 × 5.5` studs** (`1,188 tris`, `11 × 8 × 11` voxel ở `0.5`) khớp `CoverCrate` (`Vector3.new(5.5, 4.0, 5.5)`) trong `ArenaBootstrap.luau` — tránh dư `1 stud` vô hình mỗi bên.
2. **Cập nhật [IMPORT_GUIDE.md](../../../../assets/models/IMPORT_GUIDE.md):** Giữ nguyên toàn bộ cảnh báo kỹ thuật của Codex (không tạo `Workspace/VoxelDawnArena` rỗng, gắn mesh Beacon vào 4 pad `BeaconService`, không lồng nhóm con vì `CombatVFX` duyệt `GetChildren()` còn `BossService` duyệt `GetDescendants()`, đo đáy chân thực tế trong Play) và đồng bộ lại dòng kiểm tra thùng `5,5 × 4,0 × 5,5` studs.

Danh sách tài nguyên Gói A hiện tại (`tools/generate_all_assets.py` — sau tối ưu rectilinear axis-cut merging):

| Loại | Tên file | Trước | Sau tối ưu | Kích thước |
| --- | --- | ---: | ---: | --- |
| Model 3D (5) | `mob_walker` | 548 tris | **428 tris** | `3.15 × 4.95 × 2.25` studs |
| Model 3D | `mob_runner` | 360 tris | **268 tris** | `2.20 × 4.40 × 2.64` studs |
| Model 3D | `mob_boss_crimson_warden` | 1,416 tris | **1,232 tris** | `8.06 × 10.54 × 4.34` studs |
| Model 3D | `dawn_beacon` | 748 tris | **580 tris** | `3.36 × 6.24 × 3.36` studs |
| Model 3D | `env_prop_crate` | 1,188 tris | **444 tris** *(trong ngân sách 100–800)* | **`5.5 × 4.0 × 5.5` studs** |
| SFX `.wav` (4) | `sfx_zombie_death`, `sfx_beacon_on`, `sfx_boss_slam`, `sfx_boss_defeat` | — | 44.1 kHz, 16-bit mono PCM | 0.24s–0.95s |
| UI PNG (2) | `ui_beacon.png`, `ui_boss_skull.png` | — | `64×64` pixel-art | Viền tối sắc nét |

### 4. Cập nhật sau review PR #9 của Mentor (Codex)

1. **Tối ưu lưới không sinh T-junction (`rectilinear axis-cut merging`):** Trong `tools/generate_voxel_models.py`, nén lưới mặt đồng phẳng theo các mặt cắt đổi màu/trạng thái trên từng trục — giữ nguyên chất pixel và hình khối, đưa `env_prop_crate` từ `1,188` xuống **`444` tris** (−62.6%, đạt ngân sách `100–800` tris); cả 5 model đều đạt **`0` pháp tuyến ngược/suy biến và `0` cạnh hở**.
2. **Tắt raycast trên phần trang trí trong `ArenaBootstrap.luau`:** Đặt `CanQuery = canCollide` và `CanTouch = canCollide` trong `makePart(...)` để `CoverCrateTrim` (`5.8 × 0.45 × 5.8`, `canCollide = false`) và `GridLine` không chắn đạn hay va chạm truy vấn.
3. **Sửa giấy phép trong `docs/ASSET_SOURCES.md`:**
   - **Stack Worlds:** Giữ ưu tiên hàng đầu (`CC BY 4.0` art / `MIT` code), thêm mẫu credit chuẩn: `Art from Stack Worlds by PlayDrop Inc. and contributors, CC BY 4.0.` *(kèm mô tả thay đổi nếu sửa model)*.
   - **Max Parata (`monogon`):** Đánh dấu rõ **`CC BY-ND 4.0` (NoDerivatives)** cho cả `voxelzombieapocalypse` và `voxel-mechas` — không ưu tiên cho asset cần đổi palette, tách mắt hoặc chỉnh hình khối nếu chưa có quyền bổ sung.
   - **SFX:** Dẫn link chính xác **Kronbits** (`CC0` đã xác nhận), bỏ nhãn `CC0` chưa đủ căn cứ ở **JDSherbert** (ghi rõ kiểm tra file giấy phép từng bản), dẫn đúng **Alkakrab** *Castle Tales Free Pixel Fantasy Music Pack*.
4. **Quyết định hiện tại của Mentor:** **Đã duyệt bắt đầu import thử trong place riêng theo thứ tự 4 bước (`Walker → Crimson Warden → Thùng 5.5 → Dawn Beacon`).** Nghiệm thu mỹ thuật cuối và giấy phép chi tiết cho gói ngoài vẫn chờ kết quả thực tế trong Studio.

## Bước tiếp theo

- **A làm gì?** Thực hiện lượt nhập thử đầu tiên trong place thử riêng theo thứ tự: **`mob_walker` → `mob_boss_crimson_warden` (`IsEye` + flash) → `env_prop_crate` `5.5` & `dawn_beacon`**; kiểm tra UV/độ sắc nét pixel dưới camera 2.5D thật.
- **B làm gì?** Xác nhận có lấy thêm model/icon nào từ **Stack Worlds** (CC BY 4.0) cho slot phụ không, và **ưu tiên quay lại triển khai code B0/B1** song song với vòng thử asset.
- **Mentor (Codex) làm gì?** Xác nhận 3 bản vá sau review PR #9 (mesh `444` tris kín cạnh, `CanQuery`/`CanTouch` cho phần trang trí, giấy phép `ASSET_SOURCES.md`).

## Kiểm thử và bàn giao

- **Đã chạy & đạt (local):**
  - `python tools/generate_all_assets.py` (mặc định Gói A) tạo đúng 5 model, 4 `.wav`, 2 `.png`.
  - Kiểm tra hình học OBJ tự động trên cả 5 model: **`bad_n = 0`**, **`open_e = 0`**, `env_prop_crate` = **`5.5 × 4.0 × 5.5` studs · `444` tris**.
  - `stylua --check src`, `rojo build -o build/VoxelDawn.rbxl` và `git diff --check` đều **pass (exit 0)**.
- **Chưa test / chưa đạt Asset DoD:**
  - **Chưa** import `.obj`/`.glb` hoặc upload `.wav`/`.png` lên Roblox Studio; chưa kiểm tra đáy chân, hướng quay, `IsEye`, độ nét UV pixel hay âm lượng trong trận Play thực tế.
  - `.obj` hiện vẫn gộp 1 mesh (chưa tách sub-part `IsEye = true`).
