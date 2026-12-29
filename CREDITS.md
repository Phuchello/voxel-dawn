# Voxel Dawn — Ghi công & Giấy phép Tài nguyên (`CREDITS.md`)

Tất cả tài nguyên bên ngoài được **nhập thực tế vào game** (ảnh sprite, VFX, âm thanh, nhạc nền, model 3D) **phải** được ghi đầy đủ vào bảng dưới đây trước khi phát hành / nộp đồ án.

> **Quy tắc kiểm tra:**
> - **CC0:** Được dùng & chỉnh sửa tự do (vẫn khuyến khích ghi nguồn để minh bạch đồ án).
> - **CC BY 4.0:** Được dùng & chỉnh sửa, **bắt buộc ghi rõ tên tác giả + giấy phép + mô tả thay đổi** (cả trong repo và mục Credits trong game).
> - **CC BY-ND 4.0:** **KHÔNG** ưu tiên cho asset cần đổi màu, tách mắt hoặc chỉnh hình khối.

## Bảng theo dõi tài nguyên

| Asset / Pack | Tác giả | Nguồn (URL) | Giấy phép đã xác minh | Thay đổi đã thực hiện | Phạm vi | Trạng thái |
| :--- | :--- | :--- | :--- | :--- | :---: | :---: |
| *Duelyst Open-Source Art* (`boss_chaosknight`, `f4_nightfiend`, `f4_crawler`, `f3_obelyskgoldenflame`, `fx_impactred`, `fx_blood_explosion`, `fx_fireslash`) | Counterplay Games | https://github.com/open-duelyst/duelyst | **CC0-1.0** (Public Domain — xác minh qua GitHub API) | Tách frame từ `.plist`/`.png`, crop theo union bbox giữ cố định chân, chèn gutter trong suốt `1px`, đóng gói thành 6 atlas `≤ 1024×1024` + `atlas_manifest.json` v1.1.0, đổi bảng màu xanh zombie cho Walker (`f4_nightfiend`) và crimson-coral tương phản cao cho Runner (`f4_crawler`, giữ viền tối 1px), đánh dấu frame va chạm Boss `f19`/`f27` bằng [`tools/unpack_duelyst_cc0.py`](tools/unpack_duelyst_cc0.py) | Gói A | ✅ Đã đóng gói |
| *Stack Worlds* | PlayDrop Inc. and contributors | https://github.com/playdrop-ai/stack-worlds | **CC BY 4.0** (art) · **MIT** (code) | *(Chưa nhập — mẫu credit chuẩn: "Art from Stack Worlds by PlayDrop Inc. and contributors, CC BY 4.0.")* | Tham khảo | ⏳ Chưa dùng |
| *Bộ mẫu Python nội bộ* (`tools/`) | Nhóm Voxel Dawn | Trong repo | Tự tạo | — | Gói A | ✅ Đang thử |

*(Khi bạn thả pack sprite vẽ tay từ itch.io vào `assets/raw/` và đóng gói bằng `tools/pack_pixel_sprites.py`, thêm 1 dòng tương ứng vào bảng trên kèm đường dẫn pack và giấy phép đọc trực tiếp trên trang tải.)*
