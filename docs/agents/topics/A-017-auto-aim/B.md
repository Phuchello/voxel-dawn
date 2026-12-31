# Gói B · thử điều khiển cảm ứng với #49

Nhánh thử dựa trên 6a60597. Chạm thanh Dash dùng lại hướng MoveDirection, vận tốc và hồi chiêu của Shift. Trên máy cảm ứng, nút khóa ngoài Active, lúc intro và trong lúc chọn điểm đặt trụ. Không thêm remote. Giữ Shift như cũ.

## Kiểm tra tự động

Chạy `lune run tests/aimInput.luau` và `lune run tests/buyHud.luau`. Hai bộ điều khiển trong Lune có trạng thái ngắm và súng riêng, dùng chung hai mục tiêu. Dùng module thật cho AutoAim, WeaponController, TopDownCamera và SentryController. Mô phỏng đồng hồ, ray, UI, sự kiện, MoveDirection và remote. Test HUD riêng kiểm tra kết nối nút. Chưa kiểm tra joystick Roblox hoặc hit test trên thiết bị.

## Cần thử trong Studio và trên máy cảm ứng

1. Hai người đứng hai bên, mỗi bên có một quái gần. P1 giữ joystick và chạm Dash về hướng vuông góc với mục tiêu. Kiểm tra hướng lướt, hướng bắn, hồi chiêu và mục tiêu P2.
2. Giữ joystick, mở Sentry, chạm đất rồi chạm Dash. Điểm đã ghim phải giữ nguyên, P1 không bắn, P2 vẫn bắn. Xác nhận một lần. Thử hủy trước khi ghim và mất focus.
3. Qua intro Boss, giữ chuột ngắm tay rồi thả. Thử chết, replay và mở lại Sentry. Kiểm tra không bắn trong Intermission và không giữ mục tiêu trận cũ.
4. Ghi SHA, số máy, kích thước màn hình, video và lỗi. Chưa có controller kỹ năng định hướng để thử tranh quyền ngắm. Đề xuất tín hiệu bắt đầu/kết thúc ngắm riêng, dọn khi hủy hoặc thay Character. Chờ thống nhất trước khi nối.
