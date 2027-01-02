# QA7b · Giao camera Arena và kiểm tra co-op

Từ thư mục gốc, chạy bằng Lune

    lune run docs/agents/topics/A-012-ember-camp-hub/qa7b/camera.luau

Mẫu C1 của EPIC-PA-01 giữ nhánh Arena từ qaWorld.txt dòng 1931–1957.
Camera, thuộc tính và độ lệch vị trí được giả lập. Khi một trong hai cờ bàn giao bật,
A phải nhường cả khi có camera debug. Khi A tự điều khiển, FOV là 26°,
zoom dọc 360×640 là 2,24 và ngang 640×360 là 1.
Mẫu này không tự đồng bộ với code game. Cần kiểm tra riêng trong Studio
khi quay lại Camp, đổi hướng màn hình và chơi hai máy khách.

## C3 · Ca cần xác minh cùng B

Ma trận cũ tự so sánh với giá trị kỳ vọng hoặc gán sẵn kết quả.
Chưa có bằng chứng từ ví, AI hay phiên Studio cho các ca dưới đây.

| Thao tác | Cần quan sát |
|---|---|
| P1 vào Arena, P2 ở Camp hoặc Queued | P2 không bị chọn làm mục tiêu, không nhận thưởng và không tăng HP Boss. |
| P2 Downed tại thời điểm chốt thưởng | Tách quyền chiến đấu và quyền nhận thưởng. Đề xuất giữ thưởng qua wave cho thành viên Downed còn kết nối, chặn hành động combat. |
| P2 rời hàng đợi hoặc rời trận rồi vào lại | Nhả chỗ, giữ lịch sử trận cũ, chặn callback cũ và trả thưởng trùng. |
| P1 Replay, P2 về Camp | P2 giữ camera Camp và không bị kéo sang trận mới. |

Lặp theo số người phù hợp với Solo, Duo và Squad. Khi phản biện, ghi bản build,
số client, hành động, kết quả mong đợi và thực tế, kèm ảnh hoặc log đã ẩn thông tin riêng.
