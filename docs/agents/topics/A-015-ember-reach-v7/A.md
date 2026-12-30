# A-015 · Ember Reach V7.2

[Build và hướng dẫn](../../../../prototypes/reach7/README.md) · [B phản hồi A-012](../A-012-ember-camp-hub/B.md)

## Phần Mentor đã dựng

Prototype Studio độc lập. Mentor giữ Layout, va chạm, camera, tương tác, Sun Gate và thử co-op. Tọa độ theo (X, Y, Z) cục bộ, cộng (0, 0, 260) khi đặt trong Workspace. Bắc là -Z. Quảng trường 38×32, sân trên cao 4 studs, cầu 8×8 ở (±23, 0, 1). Hai đảo bên rộng 24×32. Bến thấp 2 studs. Chừa chỗ cho Mode Board, chưa cần mở chợ hoặc đặt nút giả.

Relay dùng 4 trụ để kiểm tra vòng Camp → Arena → Camp. Chưa nối 5 wave. Bảng thành tích tạm theo server. A-012 còn mở về người vào trễ, người AFK, roster và thời điểm khóa Class.

## Nhờ Anti phụ trách mỹ thuật Gói A

- Làm thử một đoạn cầu phía tây và mép đảo trước. Tách mặt cầu, lan can gần và chân đá thành các lớp để hero đi sau. Tâm chân neo giữa đáy, ghi kích thước hiển thị theo studs và pivot. Giữ khoảng đi giữa hai lan can và vùng thao tác trống.
- Dùng atlas reach làm chuẩn. Đá xanh đêm, đèn vàng ấm, cyan dành cho tương tác. So sánh ở 1×, giữ nét pixel khi chuyển động. Dùng nguồn dự án, PNG gốc Nano Banana hoặc nguồn có giấy phép và ghi công rõ ràng.
- Đề xuất bọt nước 6 frame 8 fps, đèn lò 4 frame 6 fps, lá cờ 6 frame 8 fps, lệch nhịp giữa các bản sao. Thử che khuất khi đi sau vật thể. Chưa nhân rộng NPC hay bảng hiệu trước khi duyệt đoạn cầu.
- Đưa PNG, atlas metadata và preview trong prototypes/reach7/art ở nhánh riêng. Phản hồi tại PR trước khi sửa World hay Layout.

## Nhờ Minh Anh kiểm tra Gói B

Marksman 80 px đang làm thước đo, chưa chốt ngoại hình. Nhờ chị kiểm tra tỷ lệ, nét mặt và vị trí chân trên cầu, gửi preview 1× lúc đứng và chạy có mũ và bỏ mũ. Xin xác nhận hướng dùng lại bộ chọn Class và cách nối bia tập với WeaponService theo A-012. Hiện bia chỉ tính sát thương lý thuyết. Ghi phản hồi trong B.md hoặc PR.

## Kiểm tra

- Solo V7.1 đi từ quảng trường lên cổng tăng 4 studs, E bắt đầu, đi qua bốn trụ và trở về Camp.
- Studio V7.2 với hai client. Hai lượt đầu chưa thấy Ready 1/2 đúng thời điểm kiểm tra. Sau khi đổi driver sang chờ xác nhận và để server giữ quyền mô phỏng nhân vật, kịch bản qua 1/2, 2/2, hủy, vào lại, từ chối lệnh cũ, chia trụ, về sảnh và hiện cả hai tên. Mũ riêng từng người. Rifle 22 và Shotgun 114 sát thương.
- Chưa nghiệm thu hai người tự đi bằng input, cảm ứng, bốn client, disconnect hay hiệu năng thiết bị yếu. Thời gian relay tự động không dùng để cân bằng.
