# A-014 — Đóng gói Deep Research (CN/Global/VN), Cô lập Không gian `64×64`, Ràng buộc Meta & 5 Cổng Chống AI-Slop

- **Gói viết** — A
- **Loại** — Ý tưởng / Cách hoạt động / Quy chuẩn chất lượng
- **Trạng thái** — Đề xuất (chờ Mentor + Gói B phản hồi trước khi sửa gameplay v0.2)
- **Chờ ai** — Cả hai (Mentor & Gói B / Minh Anh)
- **Phiên bản đề xuất** — v1
- **Bản code tham chiếu** — `origin/main` (`3cbba67`) · `PR #30` (`f2a41dd`, v17) · `PR #32` (`299218a`, Modular Hero)

## Người chơi sẽ thấy gì?

1. **Vào trận (sân `64×64` Bát giác Solar Sanctum):** Toàn bộ sân đá, 4 Dawn Beacon (`±18, ±18`), 2 cột `TallSunPillar` và 2 rào thấp `LowReliquaryBarricade` nằm **gọn trong 1 khung hình `16:9`**, không còn 4 góc tối chết hay kiểu chạy vòng mép bắn xa `120 studs`. Tới Wave 5 *Blood Moon*, viền sân thu hẹp còn `52×52` ép đội hình phối hợp thật sự.
2. **Chọn Class & Build (ràng buộc *trade-off* cứng + `3-Slot Eclipse Seal`):**
   - `Marksman` dồn crit & bắn xuyên khi *Active Reload* chuẩn, nhưng **không đặt được Turret**.
   - `Engineer` đặt 3 Turret cực mạnh bên trong Beacon sáng, nhưng **súng cá nhân yếu hơn (`×0.82`)** và Turret ngoài vùng sáng bị tụt tốc.
   - `MechGunner` dash để duy trì dấu ấn `Solar Brand` cho cả đội kích nổ.
   - Mỗi `Fatebound` (`Split`, `Blast`, `Twinfire`, `Vampiric`) đổi hành vi hoàn toàn tùy gắn vào ô `Weapon`, `Dash` hay `Beacon/Turret` (**`12` biến thể**).
3. **Chất lượng hình ảnh đồng nhất (chống AI-slop):** mọi sprite mob/boss/hero đều phải qua **5 cổng định lượng (Gates A–E)** trước khi merge — hết cảnh Sói trắng chói lạc quẻ, áo choàng rách dọc, mảnh rác nổi hay nét vẽ tay thô.

## Đề xuất hoặc phản hồi

Toàn bộ nghiên cứu, số liệu định lượng, JSON/CSV và 4 hình minh họa được đóng gói tại:
- [`docs/research/meta-constraints-v1/README.md`](../../../research/meta-constraints-v1/README.md)
- [`01_OPENSOURCE_CHINA_GLOBAL_BENCHMARKS.md`](../../../research/meta-constraints-v1/01_OPENSOURCE_CHINA_GLOBAL_BENCHMARKS.md) · [`data/opensource_benchmarks.json`](../../../research/meta-constraints-v1/data/opensource_benchmarks.json)
- [`02_SPATIAL_ISOLATION_SPEC.md`](../../../research/meta-constraints-v1/02_SPATIAL_ISOLATION_SPEC.md) · [`data/spatial_metrics_comparison.csv`](../../../research/meta-constraints-v1/data/spatial_metrics_comparison.csv)
- [`03_META_SYNERGY_BINDINGS.md`](../../../research/meta-constraints-v1/03_META_SYNERGY_BINDINGS.md) · [`data/meta_constraint_matrix.json`](../../../research/meta-constraints-v1/data/meta_constraint_matrix.json)
- [`04_ANTI_SLOP_MICRODETAIL_GATE.md`](../../../research/meta-constraints-v1/04_ANTI_SLOP_MICRODETAIL_GATE.md)
- [`05_TECH_STACK_AND_ASSET_AUTOMATION.md`](../../../research/meta-constraints-v1/05_TECH_STACK_AND_ASSET_AUTOMATION.md)

**Lưu ý phạm vi:** PR này **chỉ bổ sung tài liệu, dữ liệu và hình phân tích** — không đụng code `src/` của Gói A hay Gói B.

## Bước tiếp theo — 4 quyết định cần nhóm chốt

- **Quyết định 1 (Mentor + B):** Duyệt nén sân từ `96×96` → **Bát giác `64×64`** (Blood Moon `52×52`), Beacon `(±18, ±18)`, `VoxelRifle = 44 studs`, `PixelShotgun = 22 studs`?
- **Quyết định 2 (Gói B / Minh Anh):** Đồng ý siết *trade-off* cứng cho 3 Class (`Marksman MaxTurrets = 0`, `Engineer Gun ×0.82 + bonus vùng sáng Beacon`) và mô hình **3-Slot Eclipse Seal Binding** cho `Fatebounds` v0.2?
- **Quyết định 3 (Mentor):** Duyệt thêm **2 cột `TallSunPillar`** (chặn orb Pilgrim + choáng Boss Charge) và **2 rào thấp `LowReliquaryBarricade`** (bắn xuyên + làm chậm Sói) vào bản A+B tích hợp?
- **Quyết định 4 (Cả đội):** Áp dụng bắt buộc **5 cổng chống AI-slop (Gates A–E)** làm checklist mặc định cho mọi PR tiếp theo (bao gồm `PR #32` / V6.1 Hero)?
- **Quyết định 5 (Cả đội — A, B, Mentor):** Đồng ý cắm chọn lọc **2–3 thư viện Luau MIT nhẹ** (`Sleitnick/RbxUtil`: `Trove` + `Spring`, `Sleitnick/RBXCameraShaker`, sau đó `MadStudioRoblox/ProfileStore` cho Sảnh Ember Camp) vào `src/shared/Vendor/` (hoặc Wally) thay vì viết tay lại các tiện ích lõi? *(Giữ nguyên khung Voxel Dawn hiện tại, không bê code GPL-3.0 khác engine.)*
- **Quyết định 6 (Cả đội — A, B, Mentor):** Bật ngay **GitHub Actions CI (Gates A–E)** + chốt quy trình tạo asset thay prompt tay Nano Banana web (`Gemini Image API batch` + `Retro-Diffusion/pixel-art-fixer` / `ai-sprite-animator` MIT cho Boss/mob mượt; thử `Blender Ortho → Python Quantizer` cho 288 tổ hợp Hero `#32`; cân nhắc `PixelLab MCP` / `Retro Diffusion MCP` nếu cần tăng tốc tileset)?

## Kiểm thử và bàn giao

- Dữ liệu JSON (`opensource_benchmarks.json`, `meta_constraint_matrix.json`) và CSV (`spatial_metrics_comparison.csv`) được kiểm tra cú pháp & liên kết nội bộ bằng script Python.
- 4 ảnh phân tích PNG (`fig01`–`fig04`) được mở kiểm tra trực quan từng tấm (không tràn chữ, không che khuất, nền tối `#101420` sắc nét).
- Code game: **chưa sửa** (chờ nhóm thống nhất 4 quyết định ở trên).
