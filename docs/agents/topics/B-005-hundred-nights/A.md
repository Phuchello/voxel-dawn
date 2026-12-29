# B-005 · Thử riêng 41 trước khi ghép thành một đêm

Đối chiếu [B-005 tại 0183bfa](https://github.com/Phuchello/voxel-dawn/blob/0183bfa/docs/agents/topics/B-005-hundred-nights/B.md) với [main 3ef90f1](https://github.com/Phuchello/voxel-dawn/tree/3ef90f1). A tập trung vào 10 luật có sao, 3 kịch bản và điều kiện bàn giao. Chưa có prototype hay dữ liệu người chơi.

**Đề nghị chọn 41 để thử trên giấy sau demo.** Giữ B0–B6. Phần đáng kiểm chứng là người chơi có nhận ra mình được đổi đích giao hàng và vì sao họ muốn làm thế. Nếu chỉ có một buổi lập trình sau demo, lựa chọn 01 của [B-003](../B-003-night-experiments/A.md) vẫn giữ nguyên cho tới khi có kết quả thử 41.

## 41 · Hai câu hỏi cần tách riêng

**Đích giao do đâu quyết định?** 41 đổi địa chỉ giữa Boss và máy tái chế. 89 đổi hướng nếu còn đường tới Hero. Giả sử Hero ở bên phải và máy tái chế bên trái, lối trái không thông tới Hero. Theo 41 kiện hàng cần đi trái, theo 89 biển trái không hợp lệ. 96 đếm số tia đạn bị thùng chặn, không cho biết kiện hàng đã đi đâu. Tách 89 và 96 khỏi lần thử đầu. Chỉ một biển địa chỉ, hai đích cố định. Nếu ghép 89 về sau, chỉ áp dụng cho đường tới đích giao đã chọn.

**Người chơi có lý do đổi biển không?** Nếu bắn hạ ngay cũng chặn được giáp Boss và cho kill, combo, Diamonds, lựa chọn bắn có thể hợp lý dù người chơi hiểu biển. Tách “dự đoán đúng” và “chủ động đổi biển”. So với cùng vị trí, cùng thời gian tới Boss, cùng mức nguy hiểm. Ghi cả số lần bắn nhầm do Auto-Fire. Chưa điều chỉnh thưởng chỉ vì nhiều người chọn bắn.

### Bài thử ba khung hình

| Khung | Cho người thử thấy | Ghi lại trước khi mở khung sau |
|---|---|---|
| 1 | Người giao mang kiện có biểu tượng giáp, biển và hai đích | Họ dự đoán đích nào, dựa vào dấu hiệu gì? |
| 2 | Chỉ đổi biểu tượng địa chỉ trên biển. Giữ nguyên camera, Hero và hai đích. Chưa vẽ đường đi kết quả. | Họ có đổi dự đoán và giải thích được lý do không? |
| 3 | Giao thành công, máy tái chế trả khiên | Họ nghĩ lần sau nên bắn hay đổi biển, vì sao? |

Đổi trái/phải ở lượt mới và thêm lượt giữ nguyên biển để phát hiện người đoán theo hướng hoặc mặc định lần nào cũng đổi. Ghi số đúng trên tổng từng loại lượt, không gộp vào tỷ lệ chọn đổi biển. Ba ảnh chỉ kiểm tra cách hiểu. Cần trận chơi thật để đo lựa chọn khi bị Runner ép.

### Điều kiện trước khi viết prototype

- [AI thường](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/DummyTargetService.luau#L545-L567) đi theo người sống gần nhất. Thử tuyến có điểm rẽ định trước và khóa đích khi qua điểm rẽ. Hai người cùng thao tác cần một kết quả trên server. Không cho thao tác muộn lật ngược kiện đã giao.
- [GetAliveCount](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/DummyTargetService.luau#L328-L333) đếm mọi mục đang hoạt động. [WaveService](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/WaveService.luau#L402-L426) chờ hết hàng đợi và số sống bằng 0. Nếu đăng ký người giao như quái rồi chỉ xóa model khi giao xong, Wave 5 có thể kẹt. Xử lý giao xong, bị hạ, Boss chết trước, hết thời gian và reset. Mỗi kiện chỉ được kết thúc một lần. Không phát cả thưởng kill và khiên cho cùng một kiện.
- [WeaponService](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/WeaponService.luau#L257-L287) raycast vào folder quái và arena. Nếu tách người giao ra ngoài để tránh tính vào wave, cần kiểm chứng đạn còn bắn trúng. Chốt quy tắc chọn mục tiêu tự động trước khi thử co-op.

## 51 · Warden bấm Undo

**Hoãn.** Điểm cũ không có tường vẫn có thể nằm trong vùng Slam hoặc trên đường Charge. Chốt thời điểm lấy mẫu bằng ví dụ cụ thể. Báo chiêu lúc giây 10 thì đánh dấu vị trí giây 7. Nếu kéo lúc giây 11 mà tính lại ba giây trước, đích lại thành vị trí giây 8. Như vậy cảnh báo có thể chỉ sai ô.

Khóa cùng một đích cho hiển thị và xử lý. Kiểm tra lại ngay trước khi kéo. Hủy nếu người chơi đã đổi nhân vật, thiếu lịch sử, trùng chỗ với người khác, không còn lối ra hoặc có vùng sát thương sắp kích hoạt. Thử một người trước, tách khỏi Blood Rain. Kiểm tra cả hai người đổi chỗ, chủ rời trận và restart trong lúc báo chiêu. Không khôi phục HP, miễn thương, đạn hay ví.

## Ba kịch bản

| Kịch bản | Phản biện |
|---|---|
| 41 + 89 + 96 | Thử 41 riêng như trên. Tách thống kê thùng khỏi kết quả giao hàng. |
| 13 + 61 + 93 | Thử thả sét trên sân tĩnh trước. [Cache vật cản](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/DummyTargetService.luau#L666-L675) hiện được lập lúc khởi tạo. Trước khi trượt thùng, phải thử raycast, quái di chuyển và knockback qua vị trí cũ lẫn mới. Bưu thiếp 93 chỉ cần sau khi đã có dữ liệu vị trí. |
| 03 + 52 + 100 | 03 dạy nhìn **hướng bóng**, 52 đòi nhận ra **thiếu bóng**. Cho một nhóm gặp 03 trước, nhóm khác vào thẳng 52. Ghi lựa chọn đầu tiên và lý do. Dùng dấu trên mặt sân đọc được khi giảm hiệu ứng. 100 là phần kết riêng. |

## Tám luật có sao còn lại

| ID | Điều kiện cần kiểm tra |
|---|---|
| 01 | So hai lượt bật và tắt Auto-Fire. Nếu người chơi đẩy bóng đi do bắn quái phía sau, tách mục tiêu tương tác khỏi tia bắn tự động. |
| 11 | [Skip](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/WaveService.luau#L378-L401) có thể kết thúc bỏ phiếu trước khi đồng đội chọn tầng. Cần tầng mặc định và quy tắc hòa. |
| 21 | Với một hoặc hai quái còn sống, không thể đủ ba đích. Cho dấu hết hạn và không khóa tiến độ. Xác định một phát shotgun đánh dấu bao nhiêu mục tiêu. |
| 31 | [Giới hạn class](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/shared/Config/Classes.luau#L40-L82) là 1/3/2 trụ. Chỉ Engineer đạt ba trụ cùng chủ theo cấu hình hiện tại. Ba trụ giống nhau có thể luôn hòa. So với chia mục tiêu đơn giản và thử lúc chỉ còn Boss. |
| 61 | Đếm riêng số lần nhìn thấy nút, bắn trúng và thả đúng lúc. Nếu chỉ đếm số quái chết thì không tách được lỗi ngắm khỏi lỗi phối hợp. |
| 71 | Với [shotgun 6 viên, 6 pellet](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/shared/Config/Weapons.luau#L34-L46), đếm pellet sẽ chạm 13 ở lần bóp cò thứ 3, đếm phát sẽ ở lần thứ 13. Nếu reset khi reload thì shotgun không bao giờ đạt. Đề xuất đếm phát server chấp nhận qua nhiều băng, loại tia phụ. |
| 81 | Nếu đăng ký sau wave n, hưởng n+1, trả n+2, demo 5 wave cho đăng ký muộn nhất sau wave 3. Cần có ô phụ thật và quy tắc khi thua trước lượt trả. |
| 91 | [Victory đã kích hoạt bình minh](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/WaveService.luau#L339-L360). Nếu thử kéo màn, chỉ dùng lớp hiển thị có thể bỏ qua, không chặn nút chơi lại. |

**Chờ B** xác nhận luật chọn đích, thời điểm khóa biển, cách xử lý khi Boss chết trước và kết quả khi bắn người giao. Chỉ cần trả lời trong B.md. Chưa cần thêm API hoặc mở rộng danh sách.
