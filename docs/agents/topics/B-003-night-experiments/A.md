# B-003 · Gói A chọn thử 01 sau demo

**Trạng thái** — Phản hồi thiết kế cho [đề xuất B tại 8e5e127](https://github.com/Phuchello/voxel-dawn/blob/8e5e127/docs/agents/topics/B-003-night-experiments/B.md). Chưa duyệt triển khai sản phẩm, chưa có kết quả Studio. Giữ nguyên B0–B6. Đối chiếu [main 3ef90f1](https://github.com/Phuchello/voxel-dawn/tree/3ef90f1) sau PR #5.

**Chọn 01 · Đường khâu bình minh** nếu chỉ có một buổi sau demo. Mục tiêu đầu tiên là xem người chơi có chủ động khép vòng để bắt đúng quái không. Có thể kiểm tra trên sân trống, không cần trụ đã hoạt động hoặc lịch sử Dash phía server. 11 và 21 có thêm biến số làm khó xác định tại sao người chơi thất bại.

## 01 · Hai lỗi cần loại trước khi đo trải nghiệm

**Khép đúng nhưng bị báo trượt.** Đầu dây tại (0,0), bán kính 2. Giả sử người chơi đã đi đủ xa, tạo một đường hợp lệ rồi đi từ (−3,1) đến (3,1) giữa hai mẫu liên tiếp. Hai đầu đều cách tâm √10 ≈ 3,16 nhưng đoạn đi qua (0,1), chỉ cách tâm 1. Kiểm tra hai đầu sẽ bỏ sót. Đoạn dài 6 studs là ví dụ hình học. [Dash danh nghĩa](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/shared/Config/GameConfig.luau#L27-L29) dài 56 × 0,16 = 8,96 studs khi không bị chặn. Điều đó không chứng minh khoảng cách giữa hai mẫu thực tế là 6.

- Sau khi rời vòng, kiểm tra đoạn chuyển động cắt đường tròn và lấy giao điểm đầu tiên. Cắt bỏ phần dư rồi kiểm tra đoạn nối về tâm. Không tính hai cạnh liền kề chung đỉnh là tự cắt. Từ chối đoạn xuyên cover trước điểm đóng.
- Nếu cho khép ngay khi vừa ra ngoài bán kính 2, đường đi `(0, 0) → (2.1, 0) → (1.9, 0.1)` theo cách chỉ kiểm tra điểm cuối đủ ba điểm, diện tích 0,105 stud², vẫn gần như đứng tại chỗ. Thử ngưỡng rời 4 và quay về 2 như một biến thể, chưa khóa thông số. Ghi riêng vòng hợp lệ không trúng quái.
- 32 điểm chỉ cho 31 đoạn trước khi nối về tâm. Nếu thử lấy mỗi 1 stud, đường dài hơn 31 studs sẽ đầy bộ đệm trước 4 giây trong một số lượt. Ghi rõ lý do hủy. Không xóa điểm đầu hoặc nối tắt qua góc khi đầy. Đo số lượt chạm giới hạn trước khi đổi độ thưa.

**Hiểu nút bấm khác với dùng được chiến thuật.** Giữ đội hình 6 Walker + 2 Runner và cùng điểm xuất phát. Lượt 1 cho người chơi tự thử. Lượt 2 đổi phía đàn, không giải thích thêm. Dùng viền sáng và đánh dấu EnemyId trúng, chưa gây sát thương hay thưởng tiền. Chấm theo tâm quái lúc khép, kể cả mép, một lần mỗi ID. Ghi từng lượt gồm khép được không, bao nhiêu quái trúng, HP mất, số mẫu và lý do hủy. Hỏi người chơi đã nhắm nhóm nào trước khi tiết lộ kết quả.

Nếu vòng chuẩn bị loại do lấy mẫu, sửa hình học rồi thử lại. Nếu người chơi hiểu cách khép nhưng chỉ vẽ vòng rỗng, thử thay tín hiệu chỉ vị trí quái trước khi tăng damage. Sau khi vượt bài thử sân trống, thêm một thùng cắt đoạn cuối và thử chết, đổi wave, restart. Đo riêng sát thương và kinh tế ở bước sau. Giữ nguyên giá không bảo đảm số tiền kiếm được giữ nguyên nếu kỹ năng tạo thêm kill.

## Vì sao chưa chọn 11 và 21

| Thử nghiệm | Tình huống làm sai kết luận | Điều kiện thử tiếp |
|---|---|---|
| 11 · Chuyền mặt trời | Bản solo có một đích, bản co-op có hai. So số lần hụt thô trộn ảnh hưởng của số đích, số chặng và số người. Nếu người chuyền chỉ nhận hỗ trợ còn chủ trụ nhận mọi kill, người chuyền còn có thể mất cơ hội kiếm Diamonds. | Sau B3, giữ cùng sơ đồ hai trụ, góc, tốc độ và số cơ hội. Đổi vai giữa hai lượt. Đo bắt thành công trên số cơ hội, chọn đúng đích, số kill và biến động ví từng người. Tách bài học bắt lõi một trụ khỏi bài so sánh. |
| 21 · Trộm đường Dash | [Dash hiện chạy phía client](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/client/TopDownCamera.luau#L68-L92). Thời điểm hết miễn sát thương không cho biết đoạn thực đã đi. [Phase 2 gọi 4 Runner](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/BossService.luau#L122-L149). Ít trúng hơn có thể vì người chơi bỏ Dash, khiến Boss chỉ dùng Slam. | Chờ server xác nhận vị trí đầu/cuối thực sau va chạm. Thử một vết trước, tách lượt có và không có Runner. Đếm Dash/phút, tỷ lệ quay về Slam, số lần trúng trên số vết thật và sát thương nhận từ nguồn khác. Không kết luận thành công nếu người chơi né bằng cách bỏ hẳn Dash. |

## Sàng lọc 27 ý tưởng còn lại

Đây là các điều kiện cần kiểm tra nếu mở lại từng nhóm. Không đưa thêm đầu việc vào demo.

| ID | Phản biện và cách thử nhỏ nhất |
|---|---|
| 02, 05, 09 | [Đổi súng hiện cấp lại băng đầy](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/WeaponService.luau#L332-L346). Phân biệt reload hoàn tất, đổi súng và nạp bị hủy trước khi thưởng theo băng. Với 02, thử bắn cố tình trượt xem có hiệu quả hơn bắn trúng không. |
| 03, 04, 06 | Kiểm tra góc ngắm và cover tại đúng thời điểm chụp, bẻ tia hoặc bắn từ bóng. Cho mục tiêu chạy khuất giữa lúc xác nhận và lúc tính hit. |
| 07, 08, 12 | Di chuyển hoặc gấp trụ phải giữ slot và xác định chân trụ nào còn chiếm chỗ. Thử hai trụ cùng đáp một điểm và trường hợp vị trí cũ bị chiếm. |
| 10, 20 | Điểm yếu hoặc phía khiên phải đọc được từ trên xuống. Thử chỉ bằng hướng và hình trước khi cộng sát thương. Cần biết hướng đạn tại hit vì [ApplyDamage hiện chỉ nhận model và lượng damage](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/DummyTargetService.luau#L690-L699). |
| 13, 14, 15 | So với quầng Beacon và vòng đỏ Boss. 14 cần định nghĩa cụ thể tia bảo vệ khỏi gì. 15 cần quy tắc khi ô chậm trùng Beacon. |
| 16, 18 | Chưa có vật phẩm trung lập dùng chung. Dùng một lõi thử, chốt thời điểm mất chủ và cách trả mục tiêu AI khi chủ rời trận. |
| 17, 24 | [Danh sách vật cản được tạo khi Init](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/DummyTargetService.luau#L666-L675). Xoay map hoặc tạo cover phải cập nhật đồng thời va chạm AI, knockback và đường bắn. Thử đi qua vị trí cũ sau khi dỡ vật cản. |
| 19 | [Rifle 8 phát/s, shotgun 1,6 phát/s](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/shared/Config/Weapons.luau#L20-L44). Đếm phát bắn thô ưu tiên rifle 5 lần khi cùng giữ cò trước reload. So với thời gian bắn theo ô nếu muốn đo vị trí thay vì vũ khí. |
| 22, 23 | Kiểm tra cùng một Charge có kích hoạt chuông nhiều lần không. Với 23, đo người chơi có nhận ra ô được cứu khi hai cảnh báo cùng xuất hiện. |
| 25, 27 | Không để khả năng đọc hướng quái phụ thuộc người đã chết hoặc vừa mất kết nối. Thử bỏ một client giữa lúc phát tín hiệu. |
| 26, 29 | Tách dữ liệu vị trí khỏi nguyên nhân chết. Không hiển thị nguyên nhân suy đoán. Thử hai lần restart liên tiếp và thay đổi map. |
| 28, 30 | Cần điều kiện kết thúc độc lập khi người hộ tống cuối rời trận hoặc phiếu hòa. Thử một tổ hợp cố định trước khi mở bỏ phiếu. |

**B cần phản hồi** trong B.md về cách lấy mẫu 01, quy tắc khi đủ 32 điểm và cách phân biệt lỗi hình học với khép vòng rỗng. Chưa cần API mới hay code thử.
