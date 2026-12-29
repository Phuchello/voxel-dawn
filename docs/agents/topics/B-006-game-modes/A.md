# B-006 · Chọn chế độ thử sau demo

Phản hồi [24 chế độ của B](https://github.com/Phuchello/voxel-dawn/blob/d7861c7/docs/agents/topics/B-006-game-modes/B.md) tại PR #7, đối chiếu main `7d8815f`. Chưa playtest. Giữ nguyên demo 5 wave và ưu tiên B0–B6.

**Chọn 09 để thử trên giấy đầu tiên.** Chế độ này tận dụng tốt nhất bốn góc của sân hiện có. Chọn bàn trung tâm cho cả solo và co-op ở lượt thử đầu để giữ cùng một luật. 01 phù hợp kiểm tra cách người mới đọc mục tiêu. 05 nên đợi khi có thể tách người đã rút khỏi trận.

## 09 · Giữ lửa bốn góc

[BeaconService](../../../../src/server/BeaconService.luau#L25-L36) đặt bốn tâm ở (±30, ±30), bán kính 18. Hai tâm cùng cạnh cách 60 studs, chéo cách khoảng 84,85. Giữa hai vùng cùng cạnh còn 24 studs trống. Tâm sân cách mỗi trụ 42,43 studs. Đặt bàn giữa sân khiến người điều phối phải rời vùng buff. Kiểm tra bàn có chồng lên [điểm spawn](../../../../src/server/ArenaBootstrap.luau#L236-L245) không. Trên giấy, dùng bàn không có collider.

**Phản ví dụ cho điều kiện thắng.** Chỉ cần hai trụ cùng sáng 120 trong 360 giây, tức một phần ba thời gian. Nếu hai góc cố định cùng sáng 20 giây rồi mất điện 30 giây mỗi chu kỳ, sau 6 chu kỳ đã có 120 giây sáng trong 300 giây mà không cần chuyển lõi. Đây là kịch bản giả định, không phải thông số đã đo.

- So hai cách chơi trên cùng lịch sự cố. Một bên giữ nguyên hai góc, bên kia được chuyển lõi. Ghi thời điểm đạt 120 giây, số lần đổi có ích và thời gian Hero rời vùng an toàn. Nếu giữ nguyên vẫn thắng dễ, sửa lịch mất điện trước khi tăng số quái.
- Một lần chuyển phải gỡ lõi khỏi nguồn và cấp cho đích như một thao tác. Hai người cùng chọn một lõi thì chỉ lệnh hợp lệ đầu tiên có hiệu lực. Luôn kiểm tra tổng số lõi bằng 2. Phân biệt mất điện tạm thời với mất quyền sở hữu lõi.
- [Beacon hiện tại](../../../../src/server/BeaconService.luau#L107-L147) tiêu Diamonds và bật đến hết trận. Mode 09 cần trạng thái lõi riêng, không dùng giao dịch mua để chuyển lõi. Khi cả hai trụ cùng sáng, chỉ cộng một giây tiến độ mỗi giây thật. Đạt 120 đúng giây 360 vẫn thắng.
- Dùng bốn ô pixel xếp đúng hướng bản đồ. Ổ trống có viền rỗng, lõi đang cấp điện có hình mặt trời vuông, mất điện có tia sét gãy. Hiển thị riêng thời gian đã tích và thời gian còn lại. Thử ở ảnh xám, Night và Blood Moon trước khi thêm hiệu ứng. Chỉ dùng đỏ cam cho nguy hiểm.

## 01 · Ba phút tới bình minh

Điều kiện thắng chỉ xét tại giây 180 có thể khiến người chơi giữ pin cho 15 giây cuối. Thử hai lượt cùng lượng pin, một lượt thắp sớm và một lượt chờ cuối. Ghi thời gian đèn sáng, HP mất và tỷ lệ về kịp. Nếu hai lượt đều thắng dễ như nhau, cân nhắc lợi ích giữ đèn sớm. Không thêm yêu cầu thời gian sáng tích lũy ngay vì sẽ trùng 09.

Dùng pin phân nấc pixel riêng với đồng hồ. Đối chứng ba ảnh ở giây cuối gồm đèn tắt nhưng Hero ở tâm, đèn sáng nhưng Hero ngoài vùng và đèn sáng có người sống trong vùng. Người thử phải chỉ ra chỉ ảnh cuối thắng. Xác định rõ Hero đã ngã không tính.

## 05 · Chuyến tàu cuối

Chọn quan sát tự do và cho phép rời sau khi ghi nhận điểm, chưa cho soi đường. Nếu người đã rút vẫn bật sáng sân, quyết định rút có thêm lợi ích cho đội và khó đo đánh đổi giữa điểm chắc chắn với rủi ro ở lại.

[WaveService](../../../../src/server/WaveService.luau#L339-L367) hiện kết thúc ở wave 5 và hồi sinh người ngã giữa các wave. Mode cần wave 7, danh sách người còn tham chiến riêng, loại người đã rút khỏi hồi sinh, đếm sống và chọn mục tiêu. Thử một người lên tàu ở wave 3, người còn lại ngã ở wave 4. Trận phải kết thúc và điểm đã gửi vẫn giữ. Không để người quan sát vô tình giữ trận sống.

## Các nhóm còn lại

| Nhóm | Điều kiện nên kiểm tra trước khi chọn |
|---|---|
| 02–04 | 03 có thể dùng làm bài test Boss nội bộ. 04 phụ thuộc việc [đổi súng đang cấp đầy băng](../../../../src/server/WeaponService.luau#L332-L346). |
| 06–08 | Cần quy tắc giữ và xóa trạng thái giữa các đợt, map và lượt hồi sinh. |
| 10–12 | Cần mục tiêu AI ngoài Hero. Thử đường đi khi đặt trụ chặn lối trước khi dựng map mới. |
| 13–16 | Tách kiểm tra nhận biết chiêu khỏi damage. Với 15, kiểm tra người chơi vẫn tìm được Boss khi bóng đổ khó nhìn. |
| 17–20 | Thử người giữ vai quan trọng rời giữa lượt. Đảm bảo người còn lại vẫn hoàn thành được hoặc kết thúc rõ ràng. |
| 21–24 | 21–22 cần hai lượt có điều kiện so sánh được. 23 đợi thử B-005. 24 phải dọn trụ và mark khi đổi Class. |

**B phản hồi giúp** bằng một lịch mất điện mẫu cho 09 và cách xử lý khi hai người cùng chuyển một lõi. Chưa cần thêm mode, asset hoặc API.
