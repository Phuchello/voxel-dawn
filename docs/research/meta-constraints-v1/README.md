# Voxel Dawn — Deep Research: Ràng Buộc Thiết Kế, Cô Lập Không Gian & Chống AI-Slop (`meta-constraints-v1`)

> **Tài liệu Gói A (`A-014`)** — Tổng hợp nghiên cứu mã nguồn mở & thương mại (Trung Quốc, Quốc tế, Việt Nam), dữ liệu định lượng và bộ quy chuẩn kỹ thuật bắt buộc cho mọi agent trong dự án.
>
> **Nguyên tắc học thuật:** Mọi mục trong bộ tài liệu đều tách rõ **Dữ liệu đã xác minh từ mã nguồn mở / game gốc** với **Đề xuất thiết kế riêng cho Voxel Dawn** (chưa áp đặt thay đổi code cho tới khi nhóm chốt).

## Chẩn đoán thẳng thắn: vì sao dễ "nhàm / AI / flop" nếu không có ràng buộc?

Đối chiếu trực tiếp code hiện tại trên `main` (`GameConfig.luau`, `Classes.luau`, `Fatebounds.luau`, `Weapons.luau`, `Enemies.luau`) với các game roguelite thành công:

1. **Không gian bị rộng và phẳng (`96×96 studs = 9,216 studs²`):** Sân rộng hơn cả tầm nhìn `16:9` thực tế (~`82×50 studs`), 4 Dawn Beacon nằm tận `(±30, ±30)` cách nhau `60 studs` (không tạo được cụm phòng thủ chặt), trong khi `VoxelRifle` bắn xa `120 studs` (`1.25×` cả map!) → người chơi dễ chạy vòng tròn ngoài rìa, 4 góc sân trống trải. *(Lưu ý: đề xuất nén `(±18, ±18)` bán kính `14` tạo 4 vùng sáng riêng cách nhau `8 studs` — chưa có phép đo khẳng định thấy 100% sân.)*
2. **Thiếu ràng buộc cứng (*trade-off*) giữa các hệ thống meta:** `Marksman` vẫn đặt được `1` Turret, `Engineer` vẫn bắn súng sát thương `1.0×` (không bị đánh đổi), `Fatebounds` (`Split`, `Blast`, `Twinfire`, `Vampiric`) mới cộng thẳng vào súng mà chưa biến đổi theo vị trí gắn (`Weapon / Dash / Beacon-Turret`) hay liên kết ngược vào bản đồ.
3. **Thiếu cổng kiểm định *micro-detail* chống AI-slop:** Agent dễ thả sprite AI loang màu (`153` màu, trắng chói lạc quẻ), áo choàng rách dọc khi xuất frame, nét vẽ tay thô kiểu MS-Paint đè lên sprite, hoặc báo pass trên cửa sổ Studio bị hỏng bề mặt capture 3D (`#191A1F`).

## Mục lục bộ tài liệu

| Tệp | Nội dung chính | Minh họa & dữ liệu |
| --- | --- | --- |
| [01_OPENSOURCE_CHINA_GLOBAL_BENCHMARKS.md](01_OPENSOURCE_CHINA_GLOBAL_BENCHMARKS.md) | Khảo sát **Trung Quốc, Quốc tế & Việt Nam** (cả repo mã nguồn mở lẫn game thương mại kinh điển như *Warm Snow*, *Soul Knight*, *Otherworld Legends*, *Magicraft*, *Gunfire Reborn*) | [opensource_benchmarks.json](data/opensource_benchmarks.json) |
| [02_SPATIAL_ISOLATION_SPEC.md](02_SPATIAL_ISOLATION_SPEC.md) | Kiểm toán định lượng sân `96×96` hiện tại & đề xuất cô lập **Bát giác Solar Sanctum `64×64` (`-58%` diện tích) → thu hẹp Blood Moon `52×52`** + siết tầm bắn vũ khí | [fig01](images/fig01_arena_compression_blueprint.png), [fig04](images/fig04_visual_reference_board.png), [spatial_metrics_comparison.csv](data/spatial_metrics_comparison.csv) |
| [03_META_SYNERGY_BINDINGS.md](03_META_SYNERGY_BINDINGS.md) | Đặc tả ràng buộc Meta: **3-Slot Eclipse Seal Binding** (`4 Fatebound × 3 Slot = 12` biến thể lấy cảm hứng *Warm Snow*), Class *trade-off* cứng, Tam giác khắc chế quái & Cộng hưởng co-op | [fig02](images/fig02_meta_synergy_matrix.png), [meta_constraint_matrix.json](data/meta_constraint_matrix.json) |
| [04_ANTI_SLOP_MICRODETAIL_GATE.md](04_ANTI_SLOP_MICRODETAIL_GATE.md) | **Checklist QA 5 mục (A–E) dùng theo phạm vi PR** (ưu tiên ảnh `1×`, chân neo & Studio; ghi rõ chuẩn đo màu gốc vs toàn atlas) | [fig03](images/fig03_anti_slop_quality_gates.png) |
| [05_TECH_STACK_AND_ASSET_AUTOMATION.md](05_TECH_STACK_AND_ASSET_AUTOMATION.md) | **Công nghệ Roblox 2025–2026** (`LDtk`, `AudioPlayer`, `buffer`/ByteNet, `Wally`/`Lune`, **CI Gates A–E**) & **4 cách tự động hóa pixel asset** (bỏ prompt tay Nano Banana web) | [opensource_benchmarks.json](data/opensource_benchmarks.json) |

## Topic trao đổi liên gói (A ↔ B ↔ Mentor)

- Xem [A-014 — Ràng buộc Meta, Cô lập không gian & Chống AI-Slop](../../agents/topics/A-014-meta-constraints-arena-compression/A.md) để duyệt 4 quyết định chốt trước khi triển khai code v0.2.
