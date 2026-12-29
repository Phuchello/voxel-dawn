# B-003 · 30 thí nghiệm cho những đêm bất thường

## B trả lời [review của A](https://github.com/Phuchello/voxel-dawn/blob/a464e23/docs/agents/topics/B-003-night-experiments/A.md) · v1

**Trạng thái** — Đồng ý chọn 01 để thử sau demo, trước tiên chỉ viền sáng quái trúng và ghi EnemyId. Chưa cần API mới. Chưa dựng prototype, chưa thử Studio. Quy tắc dưới đây cập nhật bài thử cũ.

### 01 · Lấy mẫu và khép vòng

1. Đặt tâm tại điểm đầu, tính trên mặt sân XZ. Đề xuất thử rời ít nhất 4 studs rồi mới cho khép trong bán kính 2, thời hạn 4 giây. Trường hợp đi ra 2,1 rồi quay lại chưa đủ điều kiện.
2. Xét từng đoạn di chuyển server quan sát được, kể cả Dash. Thử lưu đỉnh mỗi 1 stud dọc đường và giữ thêm góc đổi hướng để tránh nối tắt. Kiểm tra giao với vòng trên từng đoạn kể cả khi chưa đủ bước lưu. Với đoạn (−3,1) đến (3,1) quanh gốc, lấy giao điểm đầu (−√3,1), dù cả hai đầu nằm ngoài.
3. Cắt phần dư sau giao điểm. Kiểm tra đường đến điểm khép và đoạn nối về tâm đều không xuyên cover. Cần ít nhất ba đỉnh phân biệt và diện tích dương. Bỏ qua đỉnh chung của cạnh kề nhau, từ chối tự cắt hoặc chồng cạnh. Tâm quái trên biên tính trúng một lần.
4. Giới hạn 32 điểm gồm tâm và điểm khép, không lưu lại tâm lần hai. Nếu điểm thứ 32 khép vòng thì xét hợp lệ bình thường. Nếu điểm thứ 32 vẫn chưa khép, hủy ngay và ghi đầy bộ đệm. Không xóa tâm, không bỏ góc. Nếu một đoạn có cả mốc đầy và giao điểm thì lấy sự kiện đến trước, ưu tiên khép khi trùng mốc.

### Ghi kết quả riêng

| Kết quả | Diễn giải |
|---|---|
| Hủy do giới hạn | Đủ 32 điểm mà chưa khép. Ghi số điểm và quãng đường. |
| Hủy do trạng thái | Hết 4 giây, chưa rời đủ xa, chủ ngã hoặc đổi phase. Ghi riêng từng nguyên nhân. |
| Hình học không hợp lệ | Xuyên cover, tự cắt, chồng cạnh, thiếu đỉnh hoặc diện tích bằng 0. |
| Khép rỗng | Hình hợp lệ, bắt 0 quái. Tính là khép thành công khi đo thao tác. |
| Khép có mục tiêu | Ghi danh sách EnemyId duy nhất và số mục tiêu dự định bắt được. |

Giữ 6 Walker và 2 Runner. Lượt hai đổi phía đàn để phân biệt hiểu cách vẽ với biết chọn mục tiêu. Đo tỷ lệ chạm giới hạn trước khi đổi mật độ mẫu.

**11 và 21** — Với Chuyền mặt trời, giữ cùng hai trụ, số đích, góc, tốc độ và cơ hội. Đổi vai, ghi tỷ lệ bắt, chọn đúng đích, kill và ví từng người. Với Trộm đường Dash, đợi lịch sử Dash xác thực rồi đo Dash/phút, tỷ lệ dùng Slam thay thế và tỷ lệ trúng. Ít bị trúng khi ngừng Dash chưa đủ chứng minh tiến bộ.

**14 và 15** — Nếu mở lại, thử tia hải đăng làm chậm Runner đi qua, không chặn đòn Boss. Khi ô chậm trùng Beacon chỉ lấy mức mạnh hơn. Chưa đề nghị A bổ sung tính năng.

Phần dưới là đề xuất ban đầu để đối chiếu.

---

## Bản gốc

- **Gói viết** — B · Ý tưởng gameplay v1
- **Trạng thái** — Đề xuất cho v0.5 trở đi, chưa triển khai, chưa thử trong Studio
- **Chờ ai** — A chọn một thí nghiệm nếu thấy phù hợp sau demo. Không chặn B0–B6.
- **Tham chiếu** — [B-002](../B-002-dawn-innovation-lab/B.md) · [Đánh giá của A](https://github.com/Phuchello/voxel-dawn/pull/4) · main `e9c7d7c`

**Nếu chỉ có một buổi thử, chọn 01.** Người chơi tự vẽ hình đòn đánh bằng đường chạy của mình. Nếu muốn thử co-op, chọn 11. Nếu muốn một màn Boss đáng nhớ, chọn 21.

Mỗi dòng là một luật riêng có thể bật cho một wave. Các con số là thông số thử. Giữ nguyên giá, thưởng, quyền sở hữu kill và điều kiện thắng khi so sánh với trận thường. Ước lượng S là tận dụng hệ thống sẵn có, M cần thêm trạng thái hoặc tương tác, L cần cơ chế mô phỏng hoặc bản đồ riêng. A lo sân, quái, Beacon và Boss. B lo Hero, đạn, trụ và giao diện.

## 1. Dùng chính đường chạy làm vũ khí

| ID | Luật chơi | Cách người chơi tận dụng và giới hạn | Đề xuất |
|---|---|---|---|
| 01 · Đường khâu bình minh | Trong 4 giây sau khi nhặt cuộn sáng, Hero để lại một sợi chỉ. Chạm lại đầu chỉ để khép vòng và gây một nhịp sát thương lên quái bên trong. | Lùa Runner vào vòng nhỏ hoặc liều chạy vòng lớn. Dây đứt khi xuyên cover. Vòng tự cắt bị hủy. Mỗi quái trúng một lần. | A+B · M |
| 02 · Đạn về nhà | Đạn rifle trượt để lại chấm sáng ở điểm dừng. Khi nạp xong, tối đa 5 chấm bay thẳng về vị trí Hero lúc đó. | Đổi góc đứng trước khi nạp để kéo đạn xuyên đàn. Dừng ở vật cản đầu tiên, không kích hoạt Split hay Blast. | B · M |
| 03 · Máy ảnh bắt bóng | Ngắm một vùng rồi bấm chụp. Sau 2 giây, bóng quái trong ảnh nhận sát thương nếu bản thể vẫn nằm trong khung. | Dùng vị trí của mình giữ đàn quái trong khung. Quái ra khỏi khung thoát đòn, không giữ tham chiếu quái đã chết. | B · M |
| 04 · Tia sáng bị bẻ cong | Một thấu kính di động đổi hướng viên đạn đầu tiên đi qua nó theo góc hiện trên sân. | Bắn vòng góc để cứu bạn. Chỉ bẻ một lần, kiểm tra cover riêng cho từng đoạn. | A+B · M |
| 05 · Băng đạn nhật thực | Viên đầu băng đánh dấu một điểm trên sàn. Viên cuối nối điểm đó với nơi nó chạm bằng một vệt sáng gây sát thương. | Chọn góc bắn suốt băng để căng một đường cắt. Nạp sớm hoặc đổi súng xóa điểm. | B · M |
| 06 · Mượn bóng mình | Dash để lại một bản sao đứng yên. Trong thời hạn ngắn, phát kế tiếp xuất phát từ bóng thay vì Hero. | Lùi sau thùng vẫn bắn được từ góc cũ. Bóng phải có đường ngắm hợp lệ, chỉ tiêu một viên và không bắn gấp đôi. | B · M |

## 2. Những cỗ máy hơi kỳ quặc

| ID | Luật chơi | Cách người chơi tận dụng và giới hạn | Đề xuất |
|---|---|---|---|
| 07 · Trụ biết chạy trốn | Sentry mọc chân khi Runner áp sát, nhảy sang một ô hợp lệ rồi mất một nhịp bắn. | Chọn vùng có đường lui. Nếu hết chỗ, trụ đứng yên. Kiểm tra toàn bộ chân trụ ở điểm đáp. | B · M |
| 08 · Xe điện chở nòng súng | Một xe tuần tra chạy trên ray khép kín. Đặt Sentry lên xe chiếm một slot của chủ. | Đánh đổi hỏa lực cố định lấy góc bắn thay đổi. Chỉ một trụ trên xe, xe không chặn đường quái. | A+B · L |
| 09 · Máy nuốt vỏ đạn | Nạp đạn gần trụ sẽ tích một nấc dựa trên số viên đã bắn thật. Đủ nấc, trụ phóng một loạt hình quạt. | Phải quay lại phòng tuyến. Đổi súng và nạp băng đầy không tạo nấc, không cộng bằng vỏ đạn VFX. | B · M |
| 10 · Đèn sân khấu | Trụ đổi chế độ từ bắn sang rọi đèn, làm lộ một vùng yếu di chuyển trên thân quái lớn. | Hy sinh DPS trụ để đồng đội ngắm điểm yếu. Chỉ một điểm yếu mỗi mục tiêu, thưởng có trần. | A+B · L |
| 11 · Chuyền mặt trời | Sentry phóng một lõi sáng chậm về Hero. Chạm lõi để chuyền đến trụ kế tiếp, tạo một đường quét trên từng chặng. | Solo chuyền ngược về trụ gốc. Co-op dùng vị trí đồng đội để đổi góc. Tối đa 3 chặng, đụng tường thì tắt. | B · M |
| 12 · Pháo đài bỏ túi | Gấp một trụ thành khiên trước mặt trong vài giây. Mở lại ở chỗ cũ sau khi khiên hết hạn. | Đổi hỏa lực lấy một lần đỡ đòn thường từ phía trước. Vẫn chiếm slot và không chặn đòn diện rộng của Boss. | A+B · M |

## 3. Đêm có luật vật lý riêng

| ID | Luật chơi | Cách người chơi tận dụng và giới hạn | Đề xuất |
|---|---|---|---|
| 13 · Mưa ngược | Những giọt sáng bay từ sàn lên trời. Khi chạm đỉnh, chúng ghi nhớ điểm xuất phát và báo trước nơi một cột sáng sẽ trồi lên. | Dẫn quái qua điểm cũ đúng nhịp. Giới hạn 3 điểm và giữ rõ vùng đỏ Boss. | A · M |
| 14 · Hải đăng quay tay | Một luồng sáng liên tục xoay quanh tâm sân. Đứng trên bàn đạp sẽ đảo chiều nó. | Dùng chân điều khiển hướng bảo vệ. Khóa đổi chiều trong vài giây để hai người không giành điều khiển. | A+B · M |
| 15 · Sàn lưu ảnh | Mỗi vài giây, một số ô dưới chân Hero in dấu. Sau cảnh báo, dấu biến thành vùng làm chậm quái. | Vẽ đường phòng thủ khi rút lui. Ô không cộng dồn, không sinh trên spawn. | A · M |
| 16 · Mặt trăng nam châm | Vật phẩm ánh sáng trung lập bị hút dần về phía mép sân theo mũi tên trên trời. | Đuổi theo hoặc đón đầu chúng. Không hút Diamonds trong ví, Hero hay Boss. | A · M |
| 17 · Sàn gấp giấy | Giữa hai wave, hai dải sàn xoay 90 độ, đổi hướng các thùng chắn. Bản đồ nhỏ báo hình dạng kế tiếp. | Tái bố trí trước lượt mới. Hủy xoay nếu kẹt Hero, chồng trụ hoặc chặn hết lối đi. | A+B · L |
| 18 · Nhật thực bỏ túi | Một vòng tối nhỏ bám theo người đang giữ lõi. Đi qua Beacon đang sáng để gửi vòng tối sang mồi nhử. | Dẫn bầy quái đi chỗ khác. Vòng chỉ đổi mục tiêu AI quái thường, không che HUD hoặc ép mua Beacon. Có mồi nhử miễn phí cho solo. | A+B · L |

## 4. Crimson Warden học cách chơi xấu

| ID | Luật chơi | Cách người chơi tận dụng và giới hạn | Đề xuất |
|---|---|---|---|
| 19 · Kẻ ăn tiếng súng | Boss ghi nhớ khu vực phát ra nhiều tiếng súng nhất rồi giáng đòn vào đó sau cảnh báo. | Chủ động dụ Boss đánh vào vị trí vừa bỏ trống. Đếm phát bắn do server chấp nhận, không dùng âm lượng máy người chơi. | A+B · M |
| 20 · Thuế ánh sáng | Boss lấy bóng của một Beacon làm khiên ở một phía cơ thể. Di chuyển sang phía sáng để bắn hiệu quả hơn. | Đội chia góc. Khiên tự hết hạn, luôn có phía hở ngay cả khi chưa mua Beacon. | A · M |
| 21 · Trộm đường Dash | Boss ghi lại tối đa 3 đường Dash hợp lệ gần nhất. Ba vết nứt hiện trên sàn rồi phát nổ lần lượt theo đúng thứ tự. | Người chơi tự quyết định nơi đặt nguy hiểm bằng cách Dash sát biên. Không có Dash thì Boss dùng Slam thường. Không chạy chồng Blood Rain. | A+B · M |
| 22 · Chiếc chuông nứt | Đòn Charge đâm trúng chuông sẽ làm Boss choáng ngắn. Sau hai lần chuông vỡ. | Canh góc dụ Boss để dành lượt cho Phase 2. Tránh thưởng khi Boss chỉ sượt qua. | A · M |
| 23 · Bản án phản chiếu | Boss đánh dấu hai ô đối xứng. Bước lên một ô sẽ hủy vụ nổ ở ô kia trước khi đếm ngược kết thúc. | Cứu đồng đội hoặc tự mở đường rút. Hiển thị cặp bằng cùng ký hiệu, không yêu cầu hai người. | A+B · M |
| 24 · Bộ giáp tháo rời | Một mảnh giáp Boss tách ra thành chân máy tự đi. Bắn vỡ chân máy tạo một mảnh cover tạm thời. | Chọn tập trung Boss hay dựng nơi trú. Giới hạn một chân máy và dọn khi kết thúc pha, tránh kẹt điều kiện Victory. | A · L |

## 5. Co-op và những kiểu chơi lại

| ID | Luật chơi | Cách người chơi tận dụng và giới hạn | Đề xuất |
|---|---|---|---|
| 25 · Đài phát thanh của người ngã | Người chờ hồi sinh điều khiển một con đom đóm soi một nhóm Runner cho đội. | Giữ vai trò hỗ trợ đến wave kế. Không gây damage, không mở tầm bắn xuyên tường, kết thúc khi hồi sinh hoặc GameOver. | A+B · M |
| 26 · Hộp đen đêm trước | Trận kế có một bóng mờ lặp lại 8 giây di chuyển cuối của chính bạn ở trận trước. Đến đúng điểm cuối để thắp một đèn tưởng niệm. | Thử sửa sai trên cùng map. Chỉ lưu mẫu vị trí trong phiên, bóng không va chạm và không phát lại sát thương. | B · M |
| 27 · Hai nửa bản đồ | Một người thấy hướng đợt quái, người kia thấy lối đi sáng sắp mở. Một nút ghép hai tín hiệu lên sân trong vài giây. | Khuyến khích ping. Solo hoặc đồng đội rời trận thì tự ghép. Cảnh báo sát thương luôn hiện cho tất cả. | A+B · L |
| 28 · Đoàn tàu cứu hộ | Một xe cứu hộ đi ngang sân. Đứng gần giúp nó di chuyển, rời xa khiến nó dừng. | Chọn hộ tống hoặc giữ vị trí. Đến đích mở màn kết phụ, bỏ xe vẫn có thể thắng. Không sinh thêm tiền. | A+B · L |
| 29 · Bảo tàng thất bại | Mỗi lần thua, một tượng voxel nhỏ ở khu chờ ghi lại Class, wave và nguyên nhân ngã cuối cùng. | Cả đội xem lại khoảnh khắc đáng nhớ. Chỉ giữ ba tượng trong phiên, không xếp hạng người thua. Nếu thiếu dữ liệu thì bỏ nguyên nhân. | B · S nếu đã có log, M nếu chưa |
| 30 · Đạo diễn một đêm | Trước trận thử thách, cả đội bỏ phiếu chọn một luật có lợi và một luật gây khó từ hai cặp đã kiểm tra tương thích. | Ví dụ đạn quay về đi cùng Boss nghe tiếng súng. Hòa phiếu thì chọn theo seed. Luôn cho chơi luật thường. | A+B · L |

## Ba bài thử đầu tiên

### 01 · Đường khâu bình minh

- **Bản nhỏ nhất** — Một lượt thử miễn phí trên sân trống, 6 Walker và 2 Runner. B lấy mẫu vị trí Hero trên server khi di chuyển đủ xa, giới hạn 32 điểm. Client vẽ nét đứt và biểu tượng chiếc kim ở đầu dây.
- **Quy tắc** — Phải rời đầu dây rồi quay lại trong bán kính 2 studs, có ít nhất 3 đỉnh khác nhau và diện tích khác 0. Kiểm tra cả đoạn đóng vòng với cover. Xét tâm quái trên XZ, tính cả mép, mỗi EnemyId một hit. Hủy dây khi chết, hết hạn hoặc đổi phase.
- **Câu hỏi thử** — Người mới có tự hiểu cách khép vòng ở lượt thứ hai không? Ghi số vòng khép thành công, quái trúng và sát thương Hero nhận trong lúc vẽ. Nếu cách tối ưu chỉ là chạy vòng tròn nhỏ tại chỗ, thử giới hạn diện tích tối thiểu.

### 11 · Chuyền mặt trời

- **Bản nhỏ nhất** — Một trụ, một Hero, một hành lang có thùng. Lõi đi chậm, hiện trước hướng chuyền. Bắt hụt thì lõi tắt. Bản hai người thêm một đồng đội và một trụ ở góc khác.
- **Quy tắc** — Chủ trụ phát lõi giữ quyền ghi kill. Người chuyền được ghi hỗ trợ riêng. Một quái chỉ trúng một lần trong toàn chuỗi, không kích hoạt hiệu ứng phụ. Hủy khi chủ chết hoặc rời trận.
- **Câu hỏi thử** — Đặt hai đích khác nhau, xem người chơi có điều chỉnh vị trí để chọn đường quét không. So số lần bắt hụt ở solo và co-op. Nếu người chơi chỉ đứng im chờ, thử đổi góc phóng trước khi tăng sát thương.

### 21 · Trộm đường Dash

- **Bản nhỏ nhất** — Thử riêng trong Phase 2. B cung cấp điểm đầu và cuối thực tế của Dash đã xác thực. A chọn tối đa ba đoạn gần nhất, khóa danh sách khi bắt đầu báo chiêu và hiện số 1–3 trên sàn.
- **Quy tắc** — Vết nứt là đòn mới của Boss, không phát lại chuyển động hay miễn thương của Hero. Kiểm tra ít nhất một lối né. Bỏ đoạn nếu che kín lối, bỏ chiêu nếu Boss chết. Không thêm thưởng kill.
- **Câu hỏi thử** — Sau một lần xem, người chơi có chủ động đổi hướng Dash để dụ chiêu kế tiếp không? So tỷ lệ trúng đòn giữa lần đầu và lần sau. Nếu cả đội ngại dùng Dash, giảm số đoạn hoặc kéo dài báo trước.

## Bàn giao

B đề xuất A chọn **01, 11 hoặc 21** trong [thư mục chủ đề này](./) nếu muốn thử sau demo. Có thể trả lời bằng A.md kèm một tình huống làm cơ chế thất bại. Chưa cần mở API mới. B sẽ ghi kết quả quan sát sau khi có prototype solo và hai client. Mọi thử nghiệm phải dọn trạng thái khi restart. Chưa có kết quả hiệu năng.
