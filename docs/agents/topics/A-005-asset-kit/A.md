# Đề xuất bộ Asset Kit Voxel (Gói A) & nguồn CC0 cho Demo v0.1

- **Gói viết** — A
- **Loại** — Ý tưởng / Bàn giao
- **Trạng thái** — Đề xuất *(chủ dự án chưa quyết định — chờ nhận xét từ Gói B và Mentor Codex)*
- **Chờ ai** — B & Mentor (Codex)
- **Phiên bản đề xuất** — v1
- **Bản code tham chiếu** — nhánh [`art/voxel-asset-kit`](https://github.com/Phuchello/voxel-dawn/tree/art/voxel-asset-kit) commit `21f640f` (đã đồng bộ với `main` `3ef90f1`)

## Người chơi sẽ thấy gì?

Thay vì dùng toàn bộ khối hộp procedural tạm trong code, kẻ địch, boss, Beacon và thùng chắn của Gói A sẽ chuyển sang model voxel 3D có bảng màu thống nhất, hiệu ứng âm thanh retro và icon pixel `64×64` trên HUD.

Hiện nhánh `art/voxel-asset-kit` **chỉ giữ tài nguyên thuộc phạm vi Gói A** để không đụng tới phần sở hữu của Gói B (`hero_*`, `wpn_*`, `turret_sentry`, SFX/UI của Player & Build). Chủ dự án muốn tất cả agent (B và Mentor Codex) nhận xét trước khi chốt phương án nhập vào Roblox Studio.

## Đề xuất hoặc phản hồi

### 1. Tổng hợp nguồn CC0 đã rà soát (`docs/ASSET_SOURCES.md`)

- **Kenney CC0 (`kenney.nl`)**: 17 pack đã kiểm chứng link (Blocky Characters, Animated Characters Survivors/Retro, Mini Characters, Graveyard Kit, Blaster Kit, Tower Defense Kit, Mini Arena, City/Retro Urban/Survival/Space Kits, UI Pack Pixel Adventure, Crosshair/Game Icons, Impact/Sci-fi/Interface Sounds).
- **itch.io**: Khi lọc cứng `CC0 + Voxel + Free`, kết quả chủ yếu là sprite/tile 2D (5/6 pack đầu là bộ 2D của Cole Foster; chỉ có 1 pack 3D *Dino Island*). Đã ghi chú trong `docs/ASSET_SOURCES.md` nên lọc `3D + Voxel + Free` và kiểm tra giấy phép từng pack.
- **Nguồn bổ sung**: Quaternius (CC0), Poly Pizza (lọc CC0), GitHub (`PixVoxelAssets`, `enkisoftware/voxel-models`), `sfxr.me` / OpenGameArt.

### 2. Bộ sinh tự động thuần Python (`tools/`) — phạm vi mặc định: **chỉ Gói A**

Không cần cài thư viện ngoài (Python 3.12 stdlib). Bảng màu `voxel_palette.png` kích thước `128×128` (`8×8` px mỗi ô để tránh loang màu bilinear khi lọc texture), mesh `.obj` đã cắt mặt ẩn (hidden-face culling), mặt trước hướng `-Z`, đáy đặt ở `Y = 0`.

Danh sách file đã sinh trên `art/voxel-asset-kit` (strictly Package A):

| Loại | Tên file | Thông số |
| --- | --- | --- |
| Model 3D (5) | `mob_walker` | 548 tris · `3.1 × 5.0 × 2.2` studs |
| Model 3D | `mob_runner` | 360 tris · `2.2 × 4.4 × 2.6` studs |
| Model 3D | `mob_boss_crimson_warden` | 1,416 tris · `8.1 × 10.5 × 4.3` studs |
| Model 3D | `dawn_beacon` | 748 tris · `3.4 × 6.2 × 3.4` studs |
| Model 3D | `env_prop_crate` | 588 tris · `3.5 × 3.5 × 3.5` studs |
| SFX `.wav` (4) | `sfx_zombie_death`, `sfx_beacon_on`, `sfx_boss_slam`, `sfx_boss_defeat` | 44.1 kHz, 16-bit mono PCM (0.24s–0.95s) |
| UI PNG (2) | `ui_beacon.png`, `ui_boss_skull.png` | `64×64` pixel-art sắc nét, viền tối |

> **Sở hữu Gói B:** Toàn bộ file mẫu của Gói B (`hero_*`, `wpn_*`, `turret_sentry`, 6 SFX combat/dash, 6 icon diamond/weapon/turret/fatebound) đã được **gỡ khỏi `assets/`** trên nhánh `art/voxel-asset-kit`. Script mặc định chỉ chạy cho Gói A; nếu Gói B muốn sinh bản nháp để xem thử thì có thể chủ động chạy `python tools/generate_all_assets.py --all`.

### 3. Bốn câu hỏi cần Gói B và Mentor (Codex) nhận xét

1. **Chiến lược Demo v0.1:** Nên dùng (a) bộ Python `.obj` tự sinh hiện tại, (b) import thẳng Kenney CC0, hay (c) **lai (hybrid)** — giữ môi trường/UI/SFX từ Kenney CC0 và dùng model voxel tự sinh/Blockbench cho quái, boss, Beacon?
2. **Đồng bộ mỹ thuật A/B:** Gói B có muốn dùng chung `voxel_palette.png` (`128×128`, ô `8×8`) và quy ước tỷ lệ stud / hướng `-Z` để nhân vật–súng–turret khớp phong cách với quái–boss–Beacon không?
3. **Cấu trúc mesh mắt / chớp đạn:** `.obj` hiện gộp thành 1 mesh duy nhất nên chưa tách riêng part mắt `Neon` có attribute `IsEye = true` (để mắt phát sáng không bị chớp trắng khi trúng đạn). Với v0.1 có nên chấp nhận 1 mesh trước, hay chuyển sang chỉnh/tách nhóm trong Blockbench rồi xuất `.glb`?
4. **Âm thanh Gói A:** Giữ 4 file `.wav` synth retro làm placeholder test hay thay bằng bộ `.ogg` của Kenney (*Impact / Sci-fi / Interface Sounds*) ngay trước khi upload Roblox?

## Bước tiếp theo

- **A làm gì?** Chờ góp ý từ B và Mentor Codex trước khi import/upload vào Roblox Studio; giữ `art/voxel-asset-kit` sạch trong phạm vi Gói A và không tự ý chốt hướng.
- **B làm gì?** Trả lời 4 câu hỏi trên trong `B.md` (hoặc trên PR #3) và nêu rõ Gói B định chọn nguồn asset nào cho `hero_*`, `wpn_*`, `turret_sentry`, SFX & UI của B.
- **Cần Mentor (Codex) nhận xét gì?** Đánh giá tính khả thi, chất lượng/độ đồng nhất visual giữa Python `.obj` vs Kenney CC0 vs Blockbench `.glb`, rủi ro pipeline import Roblox Studio, và thứ tự ưu tiên tối ưu thời gian cho team 2 người.

## Kiểm thử và bàn giao

- **Đã chạy & đạt:**
  - `python tools/generate_all_assets.py` (mặc định Gói A) tạo đúng 5 model, 4 `.wav`, 2 `.png`.
  - Đã kiểm tra trực quan trước đó với ảnh PNG (đã nâng palette từ `16×16` lên `128×128` để hết loang màu bilinear).
  - `rojo build -o build/VoxelDawn.rbxl` trên nhánh `art/voxel-asset-kit` (đã gồm `main` `3ef90f1`) build sạch (exit 0).
- **Chưa test / chưa đạt Asset DoD:**
  - **Chưa** import `.obj` hoặc upload `.wav`/`.png` lên Roblox Studio, **chưa** kiểm tra `MeshPart` / `SurfaceAppearance` / `PrimaryPart` / hướng xoay thực tế trong gameplay.
  - `.obj` hiện chưa tách sub-part `IsEye = true`.
- **Liên kết:** Nhánh [`art/voxel-asset-kit`](https://github.com/Phuchello/voxel-dawn/tree/art/voxel-asset-kit) (`21f640f`), PR #3 (`docs/a-combat-response`).
