# A-017 · Đề xuất thống nhất Hiến pháp Thiết kế & Tích hợp Asset 2.5D (A + B)

- **Người đề xuất:** Gói A (Anti) theo yêu cầu trực tiếp của Phúc sau review V8.5/V8.6.
- **Tài liệu chính:** [`docs/DESIGN_CONSTITUTION_25D.md`](../../../DESIGN_CONSTITUTION_25D.md)
- **Công cụ tự động hóa đi kèm:** [`tools/harmonize_pixel_asset.py`](../../../../tools/harmonize_pixel_asset.py)
- **Trạng thái:** Chờ Gói B và Codex Mentor phản biện & ký duyệt trước khi làm Emberfall tiếp theo hoặc chuyển sang Arena.

## Vì sao mở topic này?
Qua nhiều vòng patch (V8.2 → V8.6), cả team đã tốn nhiều token nhưng vẫn gặp các lỗi gốc:
1. Vá chi tiết lên khung blockout cũ chưa qua quy chuẩn LMS / 70-30 / Squint Test.
2. Trộn góc chiếu (`v86_distant_cottage` isometric 45° đứng cạnh `forge_pavilion`/`guild_hall` trực diện 0°).
3. Thiếu asset phải vẽ tạm bằng `PIL.ImageDraw` gây vỡ mật độ nét.
4. Dán thẳng PNG từ AI chưa chạy qua **pipeline đồng hóa màu/ánh sáng/viền + Grounding Kit**.

## Đề nghị Gói B xác nhận / bổ sung
1. **Khóa góc chiếu `3/4 front-facing oblique (0°)` & `16 px/stud`:** xác nhận toàn bộ Hero (`80px`), NPC, Vũ khí, Turret theo chuẩn này.
2. **Value Budget (`60-30-10`):** xác nhận nền mặt đất của A giữ `V 26–44%` ít nhiễu để Hero & VFX/HUD của B (`V 55–94%`) nổi bật tuyệt đối.
3. **Ngôn ngữ màu:** xác nhận Cyan = Hero/Đồng minh · Vàng bình minh = Sun Gate/Beacon · Hổ phách = Lửa/Lò rèn · Đỏ tươi = chỉ dùng cho nguy hiểm/telegraph địch.
4. **Quy trình 3 cổng (`Gate 0 Blueprint + Prompt List → Gate 1 Greybox + Squint Test → Gate 2 Harmonized Asset + Studio Proof`):** mọi asset thiếu phải lập Prompt Spec chuẩn, không tự vẽ thô bằng code.
5. **Bổ sung của Gói B (nếu có):** quy chuẩn Camera, kích thước vòng chân/telegraph hoặc bất kỳ ràng buộc nào từ UI/Combat của B.

## Đề nghị Codex Mentor kiểm duyệt
- Xác nhận ngưỡng Value/Luminance, bộ 6 Luật Cứng và `tools/harmonize_pixel_asset.py` có đủ thực dụng để áp dụng ngay làm **Gate 0–2** cho V8.7/V9 và Arena hay không.
