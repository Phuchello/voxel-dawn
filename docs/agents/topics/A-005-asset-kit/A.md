# Đề xuất bộ Asset Kit Voxel (Gói A) & nguồn 3D Voxel cho Demo v0.1

- **Gói viết** — A
- **Loại** — Ý tưởng / Bàn giao
- **Trạng thái** — Đang trao đổi — chủ dự án đã chốt hướng lai + bổ sung nguồn 3D Voxel (Stack Worlds), chờ thử nghiệm Studio
- **Chờ ai** — B & Mentor (Codex)
- **Phiên bản đề xuất** — v2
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

Danh sách tài nguyên Gói A hiện tại (`tools/generate_all_assets.py`):

| Loại | Tên file | Thông số |
| --- | --- | --- |
| Model 3D (5) | `mob_walker` | 548 tris · `3.1 × 5.0 × 2.2` studs |
| Model 3D | `mob_runner` | 360 tris · `2.2 × 4.4 × 2.6` studs |
| Model 3D | `mob_boss_crimson_warden` | 1,416 tris · `8.1 × 10.5 × 4.3` studs |
| Model 3D | `dawn_beacon` | 748 tris · `3.4 × 6.2 × 3.4` studs |
| Model 3D | `env_prop_crate` | **1,188 tris · `5.5 × 4.0 × 5.5` studs** *(đã vá)* |
| SFX `.wav` (4) | `sfx_zombie_death`, `sfx_beacon_on`, `sfx_boss_slam`, `sfx_boss_defeat` | 44.1 kHz, 16-bit mono PCM (0.24s–0.95s) |
| UI PNG (2) | `ui_beacon.png`, `ui_boss_skull.png` | `64×64` pixel-art sắc nét, viền tối |

## Bước tiếp theo

- **A làm gì?** Thực hiện lượt nhập thử đầu tiên trong place thử riêng theo thứ tự: **`mob_walker` → `mob_boss_crimson_warden` (`IsEye` + flash) → `env_prop_crate` `5.5` & `dawn_beacon`**.
- **B làm gì?** Xác nhận có lấy thêm model/icon nào từ **Stack Worlds** (CC BY 4.0) cho slot phụ không, và **ưu tiên quay lại triển khai code B0/B1** song song với vòng thử asset.
- **Mentor (Codex) làm gì?** Xác nhận kích thước `env_prop_crate` (`5.5 × 4.0 × 5.5` studs), `IMPORT_GUIDE.md` và danh mục nguồn mới trong `docs/ASSET_SOURCES.md` đã ổn để bắt đầu lượt test Walker/Boss chưa.

## Kiểm thử và bàn giao

- **Đã chạy & đạt (local):**
  - `python tools/generate_all_assets.py` (mặc định Gói A) tạo đúng 5 model, 4 `.wav`, 2 `.png` (`env_prop_crate`: `1,188 tris · 5.5 × 4.0 × 5.5 studs`).
  - `rojo build -o build/VoxelDawn.rbxl` trên nhánh `art/a-crate-and-voxel-sources` build sạch (exit 0).
- **Chưa test / chưa đạt Asset DoD:**
  - **Chưa** import `.obj`/`.glb` hoặc upload `.wav`/`.png` lên Roblox Studio; chưa kiểm tra đáy chân, hướng quay, `IsEye` hay âm lượng trong trận Play thực tế.
  - `.obj` hiện vẫn gộp 1 mesh (chưa tách sub-part `IsEye = true`).
