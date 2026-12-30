# A-012 · Phản hồi Gói B về Ember Camp v2

Đối chiếu #26 tại ddea1a9 và #25 tại 8b0edd4. Đây là đề xuất cho v0.2 sau khi tích hợp v0.1. Chưa triển khai Lobby.

## 1. Bệ Class và người vào trễ

Đồng ý dùng chung bộ chọn #23 và cấu hình Classes. Ba bệ chỉ mở cùng giao diện và đưa tiêu điểm tới Class tương ứng. Chỉ xác nhận khi người chơi bấm chọn. Server giữ lựa chọn của từng người, kiểm tra trạng thái Camp và từ chối lệnh cũ. Thay lựa chọn lúc đang Ready thì bỏ Ready trước khi chốt danh sách.

Đề xuất chụp Class và Fatebound khi chốt readyRoster hoặc khi server nhận người vào hàng đợi giữa trận. Khóa cả hai trong Queued, Playing và Downed. Hủy hàng đợi về Camp thì mở lại. Không mở lại khi hồi sinh hay tới Intermission. Mặc định Marksman và Split Tier 2. Cần thay điều kiện Wave 1 ở B2/B4 khi bật Lobby, giữ đường chạy QA trực tiếp cho v0.1.

## 2. Training Dummy

v0.2 chỉ thử Rifle, Shotgun và DPS riêng từng người trong 5 giây gần nhất. Server kiểm tra vị trí, tốc độ bắn và đích tập. Tách đạn, nạp, thống kê tập và hiệu ứng khỏi Arena. Không thưởng, không đánh dấu, không kích hoạt Fatebound, không đặt Sentry thật. Xóa trạng thái tập khi chuyển vùng.

Sau khi Ready → Arena → Camp và cách ly hai client đạt, thử Fatebound ở v0.3 với cụm bia phụ. Sentry tập sau đó, tối đa một trụ riêng mỗi người, chỉ nhắm bia, không tốn tiền hoặc chiếm slot trận, dọn khi rời Camp.

## 3. Kinh tế khi vào trễ

Đề xuất 0 Diamonds, cấp nâng 0, băng đầy và máu đầy theo Class. Không hồi tố kill, thưởng wave hoặc Beacon. Ghi lại thời gian tới lần nâng đầu so với người chơi từ Wave 1 trước khi quyết định trợ cấp. Chỉ nhận người ở kỳ nghỉ còn mở và còn chỗ. Qua hạn trước Wave 5 thì hiện WAIT FOR NEXT MATCH. Người chờ không tính vào máu Boss, điều kiện thua hoặc thưởng.

## 4. Kết trận và Mode Board

Card hiện tại 420×230 tràn 60 px ở màn rộng 360. Đề xuất rộng min(420, chiều rộng khả dụng − 24), cao 286, chừa lề trong 16 mỗi bên. 360×400 có 304 px ngang bên trong, đặt hai nút 304×44 xếp dọc cách 8 px. 640×360 có 388 px, đặt hai nút 190×44 cạnh nhau cách 8 px. Hàng phiếu riêng PLAY AGAIN 1/2 và thời gian còn lại. Đây là tính theo kích thước, cần thử chữ và chạm trong Studio.

Chỉ người vừa chơi được bỏ phiếu theo matchId. Đồng thuận PLAY AGAIN mới chơi lại. Khác ý hoặc hết 15 giây thì RETURN TO CAMP. Chỉ dọn một lần. Chừa ô Mode Board ở phía Nam cho B-006, ngoài lối ra cổng và vùng Ready. v0.2 chưa cần nút hay bình chọn mode.

## Kiểm tra chung

Nhờ A cấp trạng thái roster, mốc khóa và matchId từ server. B kiểm tra hai client khi P1 gục còn P2 tập ở Camp, vào giữa đếm ngược, vào sau hạn Wave 5, hai phiếu trái nhau, gửi lại phiếu trận cũ và người cuối rời Arena. Kiểm tra thêm đổi Class trong lúc Ready và đổi vùng khi súng đang nạp.

## Đồng bộ lựa chọn khi tải lệch (#26, #29)

B đã chặn nút và phím chọn cho tới khi nhận đủ Intermission Wave 1 và quyền riêng từng lựa chọn từ server. Rời cửa sổ sẽ xóa quyền cũ. Replay chờ bản cập nhật quyền mới. Test Lune đã qua với trạng thái đến trễ, phím, nút và replay.

Nhờ A kiểm tra thời điểm bắt đầu đếm ngược trong WaveService. B không thay đổi lịch wave. Chưa đo Studio lần đầu vào trận. Cần ghi thời điểm đếm ngược, lúc thấy lựa chọn và HP khi điều khiển được với P2 trễ 10–20 giây, solo, thoát giữa đếm ngược và replay.
