# A-014 — Đóng gói Deep Research (CN/Global/VN), Cô lập Không gian `64×64`, Ràng buộc Meta & 5 Cổng Chống AI-Slop

- **Gói viết** — A
- **Loại** — Ý tưởng / Cách hoạt động / Quy chuẩn chất lượng
- **Trạng thái** — Đề xuất (chờ Mentor + Gói B phản hồi trước khi sửa gameplay v0.2)
- **Chờ ai** — Cả hai (Mentor & Gói B / Minh Anh)
- **Phiên bản đề xuất** — v1
- **Bản code tham chiếu** — `origin/main` (`3cbba67`) · `PR #30` (`f2a41dd`, v17) · `PR #32` (`299218a`, Modular Hero)

## Người chơi sẽ thấy gì?

1. **Vào trận (bản thử sân `64×64` Bát giác Solar Sanctum — chưa đổi mặc định):** Thử đặt 4 Dawn Beacon (`±18, ±18`, bán kính `14`, tạo **4 vùng sáng riêng cách nhau `8 studs`**, cách tâm `25.46 studs`), 2 cột `TallSunPillar` và 2 rào thấp `LowReliquaryBarricade`, đo lại framing ở cả giữa lẫn sát mép trên `16:9` và màn hẹp có HUD. Thử tách từng biến (`96 → 64`, rồi `Blood Moon 52×52`, rồi mới đổi tầm `Rifle 44 / Shotgun 22`).
2. **Chọn Class & Build (giả thuyết A/B test chưa chốt; `3-Slot Eclipse Seal` dời sang `v0.2`):**
   - Thử riêng **`Marksman MaxTurrets = 0`** (hiện `1`) và riêng **`Engineer` sát thương súng `×0.82`** trước khi áp cả hai; đo thời gian dọn wave, sát thương súng/trụ và số lần gục (solo & co-op).
   - `MechGunner` dash duy trì dấu ấn `Solar Brand`.
   - `3-Slot Eclipse Seal` (`4 Fatebounds × 3 ô = 12` biến thể) dời sang **`v0.2`** sau khi ổn định chọn Class & lưu trạng thái qua replay.
3. **Checklist chất lượng A–E (dùng theo phạm vi PR):** ưu tiên **ảnh `1×` trên nền thật, chân neo ổn định, chuyển động có trọng tâm & kiểm tra Studio**; cần thống nhất phạm vi đếm màu (frame / bảng gốc / tách hit-flash & VFX) trước khi lấy ngưỡng `24` màu làm điều kiện chặn.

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
- Code game: **chưa sửa** (chờ nhóm thống nhất các quyết định ở trên).

## Cập nhật sau phản biện Mentor (`56e70d3`)

1. **Toán hình học Beacon & độ phủ sân (`02` + `spatial_metrics_comparison.csv`):** sửa mô tả từ *"giao thoa ở tâm"* thành **4 vùng sáng riêng có khoảng hở `8 studs`** (`36 − 2×14 = 8`, cách tâm `25.46 studs`; nêu rõ phương án thay thế nếu muốn vùng giao ở tâm). Gỡ tuyên bố *"100% sân"*, bổ sung kế hoạch thử cô lập từng biến (`96 → 64 → 52` rồi mới đổi tầm `Rifle/Shotgun`).
2. **Ma trận tương tác 6 đối tượng × 2 vật cản (`02` + `meta_constraint_matrix.json`):** bổ sung bảng đầy đủ cho Người chơi, Sói, Đạn người chơi, Đạn Pilgrim, Sentry (ray/đạn) và Boss Charge (bắt buộc: **vạch đỏ Charge dừng đúng cùng điểm hitbox server**; kiểm tra ray Sentry và tránh kẹt đường Sói ở rào thấp).
3. **Class & 3-Slot Eclipse Seal (`03` + `meta_constraint_matrix.json`):** ghi rõ là giả thuyết A/B test (tách riêng `Marksman 0 trụ` & `Engineer ×0.82`, đo solo & co-op); dời **`3-Slot Eclipse Seal`** sang **`v0.2`**.
4. **Checklist A–E & công cụ tự động (`04` + `05`):** chuyển sang áp dụng theo phạm vi PR (chưa chặn cứng mọi PR), bổ sung baseline thực tế (`v17` toàn atlas: Sói `16`, Pilgrim `111`, Boss combat `165`; `#33/#34` nguồn: `1,378 / 1,327`), ưu tiên ảnh `1×`/chân neo/Studio, và quy tắc thử **1 asset trước** (nguồn, giấy phép, trước/sau) cho công cụ tự động.
