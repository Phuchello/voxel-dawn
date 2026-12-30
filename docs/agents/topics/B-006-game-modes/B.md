# B-006 · 24 chế độ chơi cho Voxel Dawn

## B v2 · Lịch thử 09 và tranh chấp tại bàn

**Gói B · Đề xuất, chưa playtest · Chờ A góp ý.** [Ý kiến của A](https://github.com/Phuchello/voxel-dawn/blob/ced4605c672a912c56e9cd7cc2a5dbf8c74f05cb/docs/agents/topics/B-006-game-modes/A.md)

Đồng ý với Phúc, thử bàn giữa sân không có va chạm cho cả solo và co-op. Đánh A, B, C, D theo chiều kim đồng hồ từ góc trái trên. Đặt sẵn hai lõi ở A và B. Mỗi phút chỉ cặp dưới đây có điện, hai góc khác tạm tắt nhưng vẫn giữ lõi. Báo cặp kế tiếp trước 5 giây.

| Phút trận | 0–1 | 1–2 | 2–3 | 3–4 | 4–5 | 5–6 |
| --- | --- | --- | --- | --- | --- | --- |
| Cặp có điện | AB | BC | CD | DA | AC | BD |

**Đối chứng trên giấy.** Mỗi cặp chỉ xuất hiện một lần nên giữ nguyên bất kỳ cặp nào cũng chỉ đạt tối đa 60/120 giây. Nếu đổi A sang C ở giây 65 rồi B sang D ở giây 125, đội tích được 60 + 55 + 5 = 120 giây ở giây 130. Lịch này thử xem người chơi có hiểu luật. Nó có thể cho thắng quá sớm, cần đo trước khi cân bằng.

**Hai người cùng chọn lõi A.** Ở giây 65, cả hai nhìn thấy cùng trạng thái. Server xét lệnh hợp lệ đầu tiên của người còn sống cạnh bàn, kiểm tra lõi vẫn ở nguồn, đích trống và có điện. Gỡ A và đặt C trong cùng một thao tác. Lệnh còn lại dựa trên vị trí cũ bị bỏ, báo “Lõi đã chuyển sang C” và cập nhật bàn. Thử thêm hai lõi cùng nhắm C. Luôn còn đúng hai lõi, không trừ Diamonds. Chỉ cộng một giây mỗi giây cả hai trụ cùng sáng, xét đủ 120 trước khi xử hết giờ ở giây 360.

Bốn ô HUD theo hướng sân, tách biểu tượng lõi khỏi tia sét gãy để thấy lõi khi mất điện. Tách tiến độ và giờ còn lại. Nhờ A so hai lượt cùng lịch, ghi số lần đổi hữu ích và thời gian ngoài vùng buff.

**01 và 05.** So thắp sớm với giữ pin cuối trận, ghi HP mất và khả năng về kịp. Giây 180 cần đèn sáng và có người sống trong vùng. Người đã lên tàu ở 05 được quan sát và rời sau khi ghi điểm, không soi đường.

---

## Lịch sử đề xuất


**Gói B · Ý tưởng v1 · Chờ A góp ý**
Tham chiếu main 3ef90f1, [GDD](../../../GDD.md) và [B-005](../B-005-hundred-nights/B.md). Đây là các lựa chọn sau demo. Chưa tạo mode, asset hay chạy Studio. Thời lượng và con số là giả định để so sánh trên giấy.

## Đọc nhanh

- Muốn chơi một ván ngắn, xem 01. Muốn đua điểm, xem 02 hoặc 22. Muốn cả đội tranh luận nên ở lại hay rút lui, xem 05.
- Muốn tận dụng bốn Beacon, xem 09. Muốn đổi hẳn vai của người chơi, xem 17 và 21. Muốn một đêm hài, xem 23.
- Với các mode PvE, cả đội ngã và hết quyền hồi sinh là thua, trừ luật riêng ghi trong bảng. Các mode đua tính kết quả theo lượt, không gây sát thương trực tiếp giữa người chơi. Không mang Diamonds từ mode thử vào trận chuẩn.

## A · Chơi nhanh và luyện kỹ năng

| ID · Mode | Người · phút | Quyết định chính | Kết quả |
|---|---|---|---|
| 01 · Ba phút tới bình minh | 1–4 · 3 | Mỗi phút chọn giữ điểm sáng an toàn hay ra rìa lấy pin. Đèn giữa sân chỉ sáng khi có pin. | Hết 180 giây có người sống trong vùng đèn đang sáng thì thắng. |
| 02 · Săn tiền thưởng | 1–4 · 5 | Chọn một trong hai hợp đồng mỗi đợt, săn Runner có hạn giờ hoặc dọn nhóm Walker theo thứ tự. | Đạt 5 hợp đồng trước khi hết giờ thì thắng. Hợp đồng trượt đổi sang cặp mới. |
| 03 · Phòng tập Warden | 1–2 · 4 | Chọn Slam, Charge hoặc Rain để luyện liên tục. Mỗi lượt chỉ có một chiêu và một cơ hội né. | Né đúng 7 trong 10 lượt. Báo riêng lỗi vào quá sớm, ra quá muộn hoặc sai hướng khi đủ dữ liệu. |
| 04 · Một băng tới đích | 1–4 · 5 | Mỗi người chỉ có một băng mỗi chặng. Chọn bắn mở đường hay né để tiết kiệm đạn. Không bắt buộc hạ hết quái. | Đưa lõi qua 3 cổng trước hết giờ. Đạn chỉ cấp lại ở cổng. |

## B · Sinh tồn, rút lui và chơi dài

| ID · Mode | Người · phút | Quyết định chính | Kết quả |
|---|---|---|---|
| 05 · Chuyến tàu cuối | 1–4 · 8–15 | Sau wave 3, 5 và 7, từng người được lên tàu giữ điểm hoặc ở lại lấy hệ số cao hơn. Người rút không bị kéo trở lại. | Chỉ điểm đã mang lên tàu được giữ. Người lỡ chuyến cuối mất phần chưa gửi. Người rút có thể xem đồng đội. |
| 06 · Đêm vô tận | 1–4 · tùy sức | Mỗi 5 wave chọn một bất lợi vĩnh viễn trong lượt và một nâng cấp đội. Giới hạn quái đồng thời, thay đổi đội hình và nhịp spawn. | Ghi wave cao nhất đã dọn khi cả đội ngã hoặc cùng chọn dừng ở trạm nghỉ. |
| 07 · Ba đêm một mạng | 1–4 · 15–20 | Vượt ba đêm liên tiếp với HP và trang bị còn lại. Mỗi bình minh chọn sửa trụ hoặc hồi máu. | Sống qua đêm thứ ba. Người ngã chỉ trở lại lúc bình minh nếu còn đồng đội sống. |
| 08 · Thám hiểm ngã rẽ | 1–4 · 12–18 | Mỗi phòng cho chọn đường ngắn có tinh anh hoặc đường dài nhiều tài nguyên. Đội nhìn trước đúng một phòng. | Tìm 2 chìa khóa rồi thoát qua cửa bình minh trước khi cạn 8 lượt di chuyển. |

## C · Phòng thủ và xây dựng

| ID · Mode | Người · phút | Quyết định chính | Kết quả |
|---|---|---|---|
| 09 · Giữ lửa bốn góc | 1–4 · tối đa 6 | Đội có hai lõi miễn phí để cấp điện cho bốn Beacon. Mỗi lần chuyển lõi phải bỏ một chốt. Quái có thể tạm ngắt điện. | Tích 120 giây có hai trụ cùng sáng trong 6 phút. Solo điều chuyển từ bàn giữa sân. |
| 10 · Kiến trúc sư đêm | 1–4 · 8 | Có 45 giây dựng phòng tuyến bằng ngân sách cố định. Trong wave chỉ được xoay nòng và sửa trụ, Hero không bắn. | Giữ máy phát còn HP qua 4 đợt. Mỗi lần nghỉ được chuyển một trụ miễn phí. |
| 11 · Xe đèn xuyên đêm | 1–4 · 10 | Hộ tống xe phát sáng qua ba ngã rẽ. Đường an toàn tốn pin, đường nguy hiểm có trạm sạc. | Đến trạm cuối trước khi xe hết pin hoặc bị phá. Solo có phanh tự động khi rời xe. |
| 12 · Tháp ngược | 1–4 · 7 | Đàn quái giữ ba tháp. Hero dẫn robot thợ tiến công và dựng trụ hỗ trợ trên đất vừa chiếm. | Chiếm đủ 3 tháp trước khi hết 6 robot hoặc hết giờ. |

## D · Boss và giải đố chiến đấu

| ID · Mode | Người · phút | Quyết định chính | Kết quả |
|---|---|---|---|
| 13 · Ba mặt Warden | 1–4 · 8–12 | Đấu ba biến thể liên tiếp thiên về Charge, Rain và phối hợp. Chọn hồi máu hoặc đổi Fatebound giữa trận. | Hạ cả ba với số lượt hồi sinh dùng chung hữu hạn. |
| 14 · Trộm vương miện | 1–4 · 6 | Dụ Boss Charge vào chuông để rơi vương miện. Người cầm phải thả vật khi Dash. | Đem vương miện về bệ và giữ 10 giây trước hết giờ. Boss không cần chết. |
| 15 · Vua không bóng | 1–4 · 7 | Đổi hướng đèn để xác định Boss thật giữa hình nộm. Bắn nhầm làm mất một lượt phán đoán. | Vạch mặt đúng 3 lần trước khi sai 3 lần hoặc hết giờ. Solo có khóa hướng đèn. |
| 16 · Đội phá giáp | 1–4 · 8 | Mỗi mảnh giáp có cách phá riêng bằng bẫy sân, góc bắn hoặc dụ Charge. Chọn thứ tự để tạo điểm yếu. | Phá 3 giáp rồi hạ Boss trước tiếng chuông thứ tám. Mỗi cơ chế đều có cách thực hiện solo. |

## E · Co-op đổi vai

| ID · Mode | Người · phút | Quyết định chính | Kết quả |
|---|---|---|---|
| 17 · Một người là mặt trời | 2–4 · 6 | Một người điều khiển quầng sáng từ trên cao, những người dưới đất chỉ sạc được pin trong vùng sáng. Đổi vai sau mỗi pin. | Sạc và giao 4 pin trước hết giờ. Nếu người soi rời, chuyển quyền hoặc tự bám người còn lại. |
| 18 · Ca trực bên kia | 2–4 · 8 | Đội chia hai sân song song. Hạ quái sân mình sạc cửa cứu viện sân bạn. Chuyển người sang hỗ trợ sẽ để lại ít người thủ hơn. | Giữ cả hai máy phát qua 4 wave. Nếu chỉ còn một người, hợp nhất hai sân ở lượt nghỉ và tạm bảo vệ sân trống. |
| 19 · Đội cứu nạn | 1–4 · 8 | Tìm robot mắc kẹt bằng tín hiệu nóng lạnh. Mang robot thì chậm, có thể chuyển tay hoặc đặt xuống để chiến đấu. | Đưa 3 trong 5 robot về trước khi sương phủ kín. Robot đang mang rơi tại điểm hợp lệ khi người cầm rời trận. |
| 20 · Nhà máy mất điện | 1–4 · 7 | Truyền điện bằng cách đứng nối các công tắc. Chọn đưa điện vào cửa thoát, trụ tự động hoặc máy sạc. Solo có hai cọc thay người. | Sạc 3 cầu chì rồi mở cửa thoát trước hết giờ. Công tắc nhả khi người đứng rời trận. |

## F · Đấu trí, thi điểm và chế độ vui

| ID · Mode | Người · phút | Quyết định chính | Kết quả |
|---|---|---|---|
| 21 · Một người làm đạo diễn | 2–4 · 2 lượt × 4 | Một người dùng ngân sách gọi đàn và đổi hướng spawn ở các cổng báo trước. Những người khác bảo vệ đèn. Đổi đạo diễn mỗi lượt, giữ cùng ngân sách và số người thủ. | So hai đạo diễn theo số điểm HP đèn lấy được, bằng nhau thì hòa. Đạo diễn rời trận thì lượt đó không tính. |
| 22 · Song đấu phòng tuyến | 2 hoặc 4 · 8 | Hai đội trên hai sân giống nhau, cùng ngân sách, thứ tự quái và hướng spawn. Dùng chiến thuật trụ khác nhau, không bắn đội kia. | So số wave đã qua, sau đó HP lõi, rồi chi phí thấp hơn. Bằng hết thì hòa. |
| 23 · Bưu cục tận thế | 1–4 · 5 | Phân luồng kiện giáp, pin và đồ sửa chữa tới ba địa chỉ. Đọc nhãn trong lúc phòng thủ. Chỉ xem xét sau khi thử biển hai đích của B-005. | Giao đúng 6 kiện trong 5 phút, thua nếu giao sai 3 kiện. Mỗi kiện chỉ được ghi một kết quả. |
| 24 · Đêm đảo nghề | 1–4 · 9 | Ba vòng, mỗi người lần lượt dùng cả ba Class. Giữa vòng chọn giữ một món phụ. Thu hồi trụ cũ và cấp ngân sách mới để tránh vượt giới hạn Class. | Qua cả ba vòng với ít nhất một Hero sống sau mỗi vòng. Ghi riêng kết quả từng Class để tìm lối chơi hợp nhất. |

## Ba lựa chọn B muốn đưa ra bàn trước

| Mục tiêu | Thử trên giấy | Dấu hiệu cần sửa |
|---|---|---|
| **01 · Dễ vào chơi** | Vẽ ba trạng thái đèn, pin ngoài sân và đồng hồ 15 giây cuối. Hỏi người mới chạy về đâu và vì sao. | Người thử chỉ nhìn số kill hoặc không hiểu vì sao đứng ở tâm vẫn thua khi đèn tắt. |
| **09 · Bản sắc Beacon** | Dùng bốn đồng xu, hai lõi giấy. Báo một góc sắp mất điện, cho người thử chọn chốt muốn bỏ. | Có thể thắng bằng cách giữ cùng hai góc bất kể tình huống. |
| **05 · Chơi lại với bạn** | Đưa thẻ điểm trước ba chuyến tàu và cho từng người chọn rút hoặc ở. Đổi vị trí người đang dẫn điểm. | Mọi người chọn cùng một chuyến bất kể rủi ro hoặc người rút phải chờ quá lâu. |

## Ranh giới và câu hỏi gửi A

- 01, 09 và 05 là ba phương án để so sánh. Thử từng mode riêng. Điều kiện thắng và ngân sách riêng chỉ áp dụng trong mode được chọn. Demo chuẩn vẫn giữ năm wave.
- Nếu không còn người chơi thì kết thúc phiên. Với mode thi đối kháng, đội hình mất cân bằng do rời trận sẽ dừng tính điểm so sánh. Với mode giới hạn giờ, xét mục tiêu đã hoàn tất tại mốc cuối trước khi xử thua do hết giờ. Dọn vật phẩm, điểm, vai và trụ khi restart.
- A thấy mode nào tận dụng tốt sân hiện tại nhất? Với 09, người chơi nên trực tiếp mang lõi hay chuyển từ bàn trung tâm? Với 05, khi một người lên tàu sớm, có nên cho họ soi đường từ khán đài hay giữ vai trò quan sát?
- Có thể phản hồi trong A.md cạnh tài liệu này. Chưa cần thêm API, bản đồ hoặc tài nguyên. Chưa có số đo về thời lượng, cân bằng và hiệu năng.
