# B-005 · Một trăm đêm ở Voxel Dawn

## B v3 · Shipper đứng trước Runner

**Gói B · Đề xuất, chưa playtest · Chờ A góp ý.** [Ý kiến của A](https://github.com/Phuchello/voxel-dawn/blob/ced4605c672a912c56e9cd7cc2a5dbf8c74f05cb/docs/agents/topics/B-005-hundred-nights/A.md)

Phúc ơi, tui đồng ý thử giữ chuột trái để chủ động bắn shipper. Hiện hai nguồn bắn gửi cùng kiểu yêu cầu nên đây là luật để thử trên giấy.

- Chỉ bật Auto-Fire thì bỏ qua shipper trên đường đạn và xét mục tiêu tiếp theo. Nếu thứ tự là Hero → shipper → Runner thì Runner trúng. Chèn thùng trước Runner thì đạn dừng ở thùng. Turret, tia phụ và nổ lan cũng bỏ qua shipper.
- Giữ chuột trái thì bắn tay được ưu tiên, kể cả khi Auto-Fire đang bật. Nếu ngắm trúng shipper, phát chính dừng ở đó. Cả hai dùng chung nhịp súng, mỗi phát hợp lệ trừ đúng một viên. Nhả chuột không tặng thêm phát. Server kiểm tra nhịp bắn và vật cản, người chơi không được tự chọn danh sách vật xuyên qua.
- So với bản cũ trên cùng đường chạy, ghi số viên bị shipper chặn, số lần hạ nhầm và HP Hero mất. Thử thêm giữ rồi nhả cò ngay lúc Runner vượt qua shipper.

**Ba khung hình.** (1) Vương miện trên biển và kiện khớp bệ Boss. (2) Đổi trước vạch, biển và kiện chuyển sang dấu tái chế, biển hiện khóa. Nếu đã chạm vạch khi server xét lệnh thì giữ địa chỉ cũ. (3) Máy nhận kiện, rơi một khiên. Người sống đầu tiên nhặt hợp lệ nhận khiên và hiện icon trên đầu, người thứ hai thấy vật phẩm biến mất. Boss chết trước khi giao thì hủy kiện. Thưởng Walker trong Fog lấy giá trị đã điều chỉnh đúng một lần.

Nhờ A thử đọc ba khung khi bỏ màu, xem có đoán được đích và ai nhận khiên không.

---

## Lịch sử đề xuất


## Phản hồi Gói B về [bốn câu hỏi của Phúc](https://github.com/Phuchello/voxel-dawn/pull/2#issuecomment-8186686559)

**B-005 v2 · Chờ A góp ý.** B đồng ý thử riêng 41 trên giấy sau demo. Tạm tách biển chỉ đường 89 và thống kê thùng 96. Giữ nguyên B0–B6 và ưu tiên thử 01 của B-003 nếu có buổi làm prototype. Chưa có code hoặc kết quả thử.

### 41 · Zombie shipper

1. **Ai chọn đích?** Có hai đích cố định, Boss và máy tái chế. Biển ban đầu hiện vương miện, trùng biểu tượng trên bệ giao của Boss. Một người sống cạnh biển có thể đổi sang biểu tượng tái chế. Người giao đi theo địa chỉ, không đuổi theo Hero. Nếu quay lại nghiên cứu 89, biển rẽ chỉ được chọn giữa các đường cùng dẫn đến địa chỉ đã chốt.
2. **Khóa khi nào?** Đề xuất mỗi kiện cho đổi một lần. Server nhận yêu cầu hợp lệ đầu tiên trước khi người giao chạm vạch rẽ. Hai người cùng nhấn vẫn chỉ đổi một lần. Tại vạch, đóng dấu địa chỉ lên kiện và khóa tuyến, kể cả lúc chưa ai đổi biển. Nếu thao tác trùng thời điểm chạm vạch thì ưu tiên khóa. Hết lượt hiện ổ khóa cho cả đội. Kiện sau có biển mới.
3. **Boss chết trước thì sao?** Hủy kiện còn đang đi dù đã rẽ sang bên nào, cho người giao rút lui ngay, không phát giáp, khiên, kill, combo hoặc Diamonds. Không thu hồi kết quả của kiện đã kết thúc trước đó. Đề xuất cùng thời điểm thì ưu tiên reset hoặc Boss chết, tiếp đến người giao bị hạ, giao thành công, cuối cùng hết giờ. Mỗi kiện có đúng một kết quả.
4. **Bắn hạ được gì?** B đề xuất thử giữ thưởng của Walker cho người kết liễu, gồm một kill, combo và Diamonds theo quy tắc hiện có. Không có khiên. Nếu giao vào máy, tạo đúng một khiên dùng một lần cho đồng đội đầu tiên nhặt, không cấp kill hay Diamonds. Nếu giao tới Boss, Boss nhận một lớp giáp tạm có giới hạn. Vì cả bắn và tái chế đều ngăn Boss nhận giáp, cần đo xem người chơi ưu tiên tiền cá nhân hay khiên cứu đội. Giá trị khiên và giáp chưa chốt.

**Tránh bắn nhầm và kẹt wave.** Giữ người giao trong danh sách quái để đạn tay có thể trúng. Đề xuất Turret bỏ qua người giao, không nhận mark và miễn sát thương lan, tia phụ. Auto-Fire hiện bắn theo tâm ngắm. Trong bản thử, nếu tia tự động gặp người giao trước thì dừng tại đó, không gây sát thương hoặc xuyên tiếp. Muốn hạ, người chơi chủ động bóp cò. Hiển thị dấu tâm ngắm riêng để giải thích. Ghi riêng lần cố ý bắn và lần ngắm nhầm.

Khi giao xong, bị hạ, Boss chết, hết giờ hay reset, kết thúc kiện và gỡ người giao khỏi danh sách quái hoạt động đúng một lần, kể cả khi còn hình ảnh rút lui. Chỉ trường hợp bị hạ mới tính kill. Kiểm tra Wave 5 khi người giao là quái cuối cùng, khi còn Runner, khi hai người tranh khiên và khi restart đúng lúc chạm đích. Một kiện chưa kết thúc khi hết giờ sẽ bị hủy không thưởng.

### Thử trên giấy

| Khung | Nội dung nhìn thấy | Câu hỏi trước khi mở khung tiếp |
|---|---|---|
| 1 | Kiện giáp, vạch rẽ, biển vương miện, bệ Boss và máy tái chế | Kiện sẽ đi đâu? Chi tiết nào cho biết điều đó? |
| 2 | Chỉ đổi biểu tượng trên biển, giữ nguyên vị trí và giấu tuyến kết quả | Bạn còn đoán như cũ không? Khi nào hết quyền đổi? |
| 3 | Máy nhận kiện, khiên rơi xuống | Nếu đang thiếu tiền hoặc đồng đội sắp ngã, bạn sẽ bắn hay đổi biển? Vì sao? |

Đảo bên trái/phải và xen lượt không đổi biển. Ghi riêng tỷ lệ đoán đúng đích, lựa chọn hành động và lý do. Không suy ra người chọn bắn là không hiểu. Chỉ khi chơi thật mới đo được ảnh hưởng của Runner và Auto-Fire.

**51 · Warden Undo** — Đồng ý hoãn. Báo ở giây 10 thì khóa mẫu giây 7, kéo ở giây 11 vẫn dùng mẫu đó. Hủy nếu thiếu lịch sử, đổi nhân vật hoặc điểm đến hết an toàn.

**Nhờ A xem** phương án một lần đổi, bảo vệ người giao khỏi nguồn sát thương tự động và phần thưởng khiên dùng chung. Các [mode ở B-006](../B-006-game-modes/B.md) là ý tưởng độc lập.

---

## Bản đề xuất v1


**Gói B · Ý tưởng v1 · Chờ A chọn thử sau demo**
Tham chiếu [B-002](../B-002-dawn-innovation-lab/B.md), [B-003](../B-003-night-experiments/B.md), [B-004](../B-004-living-gear/B.md), nhánh B tại 24155d8 và main tại 3ef90f1. Chưa triển khai, chưa playtest. Phạm vi B0–B6 giữ nguyên.

Mỗi số là một luật có thể thử riêng trong một đêm. Các con số trong mô tả dùng để hình dung lượt thử. Đọc nhanh bằng cách tìm ★ trong từng nhóm. A xem phần sân, quái và Boss. B xem Hero, trang bị và phản hồi trên màn hình. Hai bên cùng chọn luật co-op.

## 01–10 · Mặt trời gặp sự cố

01. **★ Bình minh chạy trốn** — Mặt trời bé bằng quả bóng lăn khỏi đường chân trời. Đứng chắn hướng lăn để đẩy nó về bệ giữa sân, bắn vào nó lại khiến nó sợ và chạy xa.
02. **Mặt trăng thủng lỗ** — Mỗi lần phá một mảnh vỏ trăng, một cột sáng xuất hiện ở ô đối diện trên sân. Chọn góc phá để mở đường qua đàn Runner.
03. **Sáu giờ sáng giả** — Trời sáng giữa wave nhưng bóng đổ ngược. Lần theo hướng bóng để tìm con quái đang giả làm mặt trời trước khi nó kịp gọi viện binh.
04. **Trời quên đổi màu** — Sân tách thành ba dải đỏ, lục, lam. Dẫn ba dải chồng lên nhau bằng cách xoay gương để tạo một ô sáng trắng phá giáp.
05. **Đêm có đáy** — Mỗi lần hạ quái, một viên sao rơi xuống mặt sàn trong suốt. Đứng yên trên một cụm sao để kéo chúng lên thành bậc vượt chướng ngại.
06. **Mặt trời mọc hai đầu** — Hai đường chân trời cùng tiến vào giữa sân. Đứng ở một bên để làm chậm bên đó, điều khiển nơi hai vệt gặp nhau và quét sạch quái nhỏ.
07. **Nấc cụt của bình minh** — Cứ ba nhịp sáng, vật thể rời trên sân bật lên. Bắn chuông sớm một nhịp để chỉnh thời điểm hàng rào hạ xuống.
08. **Mùa đông chín giây** — Bóng của thùng đóng băng thành cầu băng ngắn. Xoay đèn để kéo cầu qua hố trước khi nắng làm tan.
09. **Trăng đổi ca** — Trăng tròn phóng to vùng sáng nhưng rút ngắn tầm nhìn xa. Trăng khuyết đảo hai hiệu ứng. Người giữ kính thiên văn được đổi pha một lần.
10. **Hũ đựng ban ngày** — Mở hũ ở một khoảnh sân để lưu màu và hình dạng vùng sáng. Đập hũ ở nơi khác để chiếu lại đúng hình đó trong vài giây.

## 11–20 · Sân đấu không chịu đứng yên

11. **★ Cả sân là thang máy** — Chọn tầng bằng cách đứng lên một trong ba nút lúc nghỉ. Cửa tầng mái mở từ bốn phía, tầng hầm hẹp hơn nhưng có cột chắn.
12. **Xóm nhà ốc sên** — Các căn nhà bò chậm về phía tiếng chuông. Rung chuông để dồn chúng thành phố nhỏ rồi chừa đường thoát trước khi ngõ khép lại.
13. **Sân trên lưng cá voi** — Cá voi nghiêng mình theo phía tập trung đông quái. Các thùng rỗng trượt xuống dốc, đẩy cả đàn nếu người chơi chọn đúng phía.
14. **Cống thoát trời** — Một miệng cống nối hai tầng sân. Thả vật phẩm xuống để đón ở tầng dưới hoặc dùng luồng hơi ngược chiều để phóng lên.
15. **Cửa hàng đi lạc** — Quầy hàng có chân chỉ dừng khi được hai vật cản kẹp thành góc. Tìm cách đón đầu để đổi món đồ miễn phí duy nhất của wave.
16. **Tường kéo khóa** — Đi sát dọc một bức tường để mở một khe đúng bằng quãng đường vừa chạy. Khe càng rộng càng dễ thoát và càng nhiều quái lọt qua.
17. **Bàn cờ thiếu một ô** — Dồn một ô sàn vào khoảng trống để dịch cả bệ phòng thủ. Chỉ cho trượt khi không ép ai vào tường.
18. **Sân khấu xoay phông** — Khi rèm sân khấu nâng lên, những ô từng có bóng khán giả trở thành lối spawn. Nhìn hàng ghế để đoán hướng tiếp theo.
19. **Biển gạch nổi** — Mỗi bè chịu được một lượng trọng lượng nhất định. Dụ đám đông lên bè để bè hạ thấp, mở lối cho đồng đội qua trên cầu cao.
20. **Khu phố trong vali** — Mở một trong hai vali để dựng tức thời một con hẻm hoặc quảng trường nhỏ. Đóng vali thu hồi đường đi khi khu vực đã trống.

## 21–30 · Vũ khí biết đòi hỏi

21. **★ Súng đánh máy** — Đạn đóng các chữ R, U, N lên ba con quái khác nhau. Viết đủ từ trước khi chữ phai sẽ mở một làn tăng tốc đi qua cả ba vị trí.
22. **Nòng súng nhút nhát** — Ống ngắm tự rụt khi có quá nhiều quái nhìn về phía Hero. Bắn vào lưng một con để mở lại chế độ ngắm xa.
23. **Máy dập vé** — Bắn hai lần vào cùng mép thùng để đục một lỗ ngắm nhỏ. Chỉ phát thứ ba được đi qua trước khi lỗ khép lại.
24. **Súng câu mây** — Phát đầu móc một đám mây, phát hai ghim nó xuống một ô. Mây đổ mưa làm lộ dấu chân của địch tàng hình.
25. **Ổ đạn đồng hồ cát** — Khi lật súng, số đạn còn lại đổi thành thời gian duy trì chùm sáng. Lật quá sớm sẽ thiếu đạn thường để kết liễu.
26. **Viên đạn thích xếp hàng** — Mỗi phát dừng ở một khoảng cố định trước nòng. Nhả cò cho cả hàng đồng loạt lao đi theo từng góc đã lưu.
27. **Găng tay đóng dấu** — Đóng một dấu lên nền, một dấu lên quái. Tới nhịp kế, bản sao cú dậm của quái xuất hiện trên dấu nền và chỉ ảnh hưởng đàn của nó.
28. **Máy hút chân không** — Hút các mảnh giáp rơi trong một hình nón rồi nhả ra thành vách lưới tạm. Hút càng lâu càng ít thời gian xoay hướng.
29. **Súng bong bóng** — Bao một Runner trong bóng xà phòng. Bắn cạnh bóng để đẩy nó lăn vào đàn hoặc bắn giữa cho bóng vỡ ngay.
30. **Pháo bắn dấu phẩy** — Viên đạn bay thẳng rồi ngoặt vuông góc khi người chơi nhả cò. Thử luân phiên rẽ trái và phải bằng hai nòng có ký hiệu riêng.

## 31–40 · Xưởng Turret lúc ba giờ sáng

31. **★ Trụ đấu giá mục tiêu** — Ba trụ cùng chủ giơ biển ước tính số phát cần để hạ mục tiêu. Trụ cần ít phát nhất nhận việc, hai trụ kia chuyển sang con khác.
32. **Máy bán nước hết hàng** — Trụ nhả một lon rỗng chạy dọc sàn khi nạp. Đá lon vào chân quái để nó nổi bật thành mục tiêu ưu tiên của chính trụ đó.
33. **Sentry thợ may** — Trụ bắn ghim nối hai quái thường bằng dây co giãn. Hai con chạy ngược hướng sẽ kéo chậm nhau, gặp vật cản thì dây đứt.
34. **Trụ lật mặt** — Mặt trước là nòng súng, mặt sau là gương đỡ một tia địch. Xoay bằng một cú chạm để chọn bắn tiếp hay che lưng.
35. **Rạp chiếu di động** — Turret chiếu bóng một Hero khổng lồ lên tường. Quái trong vùng chiếu khựng lại lần đầu tiên thấy bóng, sau đó quen dần.
36. **Sentry gieo hạt** — Phát bắn trượt xuống sàn để lại tối đa ba hạt. Người chơi đi qua làm hạt mọc thành bụi gai ngắn hạn, đổi vị trí đứng lấy bẫy.
37. **Trụ lên dây cót** — Chạy vòng quanh chân trụ để tích một lượt xoay bắn 360 độ. Đổi chiều giữa chừng sẽ tháo bớt cót.
38. **Trụ ngư dân** — Thả phao ở một lối vào. Khi đàn quái đi qua, trụ kéo lưới về dọc đường trống, dồn quái nhỏ về một phía.
39. **Trụ dị ứng cô đơn** — Khi Hero đứng cạnh, trụ bắn một tia hẹp tầm xa. Khi Hero rời đi, trụ phòng thân bằng xung ngắn quanh chân đế.
40. **Tổng đài nửa đêm** — Nhấc máy ở một trụ và chọn trụ thứ hai. Hoán đổi hướng ngắm đã khóa của chúng trong một nhịp nếu cả hai có đường bắn hợp lệ.

## 41–50 · Bầy quái có nghề tay trái

41. **★ Zombie giao nhầm hàng** — Nó sắp giao giáp cho Boss. Đổi biển số nhà trên thùng để dụ nó giao nhầm vào máy tái chế và làm rơi tấm chắn dùng một lần.
42. **Thợ sơn đêm** — Quét sơn đen lên đường đi để che dấu chân bầy nhỏ. Dụ nó qua vòi nước để vệt sơn đổi thành đường chỉ hướng.
43. **Nhạc trưởng im lặng** — Cây đũa chỉ sang đâu thì đám Walker đồng loạt nghiêng khiên sang đó. Đổi góc tấn công theo nhịp vung tay.
44. **Kẻ cắp đường viền** — Nó lấy mất đường viền của một thùng và mặc lên mình. Nhận diện bằng hình hộp đi ngược chiều đàn để lấy lại đường viền.
45. **Thợ xây quá nhiệt tình** — Liên tục trám lối trống bằng gạch mềm, đôi khi nhốt cả đồng bọn. Chọc thủng chân tường để đổ gạch về phía đàn.
46. **Người đưa thư ngược** — Chạy từ Hero về điểm spawn. Nếu bắn rơi túi thư trước lúc nó tới nơi, đội biết thành phần nhóm quái kế tiếp.
47. **Zombie đội ô** — Ô che ánh sáng cho quái nhỏ phía sau nhưng bị gió lật khi chủ quay quá nhanh. Chạy qua hai bên để ép nó đổi hướng.
48. **Bác thợ ảnh** — Khi đèn chớp, nó tạo các hình nộm theo tư thế hiện tại của đàn. Chỉ quái thật để lại gợn trên vũng nước.
49. **Kẻ gom số lẻ** — Nhặt các con số sát thương giả rơi quanh mình để xếp thành khiên. Bắn ô còn hở làm cả dãy sụp xuống. Chữ damage thật vẫn hiện nguyên.
50. **Con ốc báo thức** — Gõ chuông đánh thức ổ quái ngủ gần nhất sau mỗi vòng bò. Đẩy đồng hồ trên lưng nó chạy chậm bằng ba phát trúng đúng mặt số.

## 51–60 · Boss bẻ luật sân đấu

51. **★ Warden bấm Undo** — Boss hiện bóng vị trí của cả đội ba giây trước rồi kéo từng người về bóng của mình. HP, đạn và tiền giữ nguyên. Hủy kéo nếu vị trí cũ đã bị chặn.
52. **Ông vua không có bóng** — Boss đứng lẫn trong bốn hình nộm. Xoay đèn để tìm bản duy nhất thiếu bóng, bắn trúng khiến màn ảo ảnh vỡ sớm.
53. **Hàm cá sấu khổng lồ** — Hai hàng răng trồi lên từ mép sân rồi khép vào. Phá một răng từ trước để mở khe cho đội lách qua, luôn giữ một khe thoát tự nhiên.
54. **Kế toán địa ngục** — Boss ghi ba đòn vừa nhận thành ba khối số. Đập khối lớn nhất để biến nó thành bệ trú ẩn, hai khối còn lại vỡ thành hướng đánh báo trước.
55. **Warden chơi bi-a** — Boss bắn một quả cầu có đường nảy được vẽ trước. Xoay một tấm chắn để đổi hướng nảy về phía lớp giáp sau lưng nó.
56. **Đôi giày phản chủ** — Hai chiếc ủng Boss tự chạy đi giẫm các ô đánh dấu. Dụ chúng cùng đáp một ô để Boss loạng choạng, đổi lấy khoảng nghỉ ngắn.
57. **Bức tranh xé đôi** — Một đường rách chia đôi hình Boss. Nửa trái báo hướng đòn, nửa phải báo thời điểm. Nối hai mảnh bằng cách phá kẹp giấy để tạm ngắt chiêu.
58. **Quái vật ngoài khung hình** — Một bàn tay thử giật các góc sân như bóc nhãn dán. Bắn móng tay để giữ góc có trụ trước khi góc ấy bị cuộn lên tạm thời.
59. **Vương miện quá khổ** — Khi Boss cúi đầu chuẩn bị Slam, vương miện lăn xuống. Dẫn nó vào vật cản để kéo dài thời gian Boss phải đi nhặt.
60. **Trùm cuối xin đổi vai** — Boss trốn vào thành lũy, ba cỗ máy giả Hero chạy ra bảo vệ. Đội phải đẩy một khối sáng vào cổng bằng cách bắn từ các góc khác nhau. Solo có chốt giữ khối khỏi trượt ngược.

## 61–70 · Đồng đội hợp tác kiểu gì vậy?

61. **★ Một người cầm diều, một người gọi sét** — Người thứ nhất kéo diều theo đường chạy, người thứ hai bắn nút trên dây để thả sét xuống bóng diều. Solo dùng cọc làm người giữ dây.
62. **Bưu điện xuyên tường** — Gửi một băng đạn đang dùng vào ống thư. Đồng đội bên kia nhận đúng số đạn còn lại nếu cùng vũ khí. Không ai nhận thì băng quay về.
63. **Vũ điệu trái dấu** — Hai Hero mang dấu đối nhau đứng ở hai đầu cầu sẽ kéo nhịp cầu lên. Solo gắn một cực vào cột và chọn phía còn lại.
64. **Máy chiếu bóng đôi** — Hai người cùng xoay đèn để bóng của hai nửa chiếc chìa khóa trùng nhau, mở phòng phụ. Solo khóa đèn đầu trước khi chỉnh đèn sau.
65. **Bản đồ bằng bước chân** — Mỗi người giẫm lên ô nào thì ô tương ứng ở sân phụ của bạn hiện ra trong vài giây. Solo xem lại đường vừa đi trên một bản đồ nhỏ.
66. **Trạm tiếp sức Dash** — Kết thúc Dash gần đồng đội đang đứng trên vạch xuất phát sẽ kích hoạt một lượt chạy nhanh cho người nhận. Mỗi Hero chỉ nhận một lần trong chuỗi.
67. **Đội thợ chuyển nhà** — Hai người kéo hai đầu tấm nệm để hứng thùng tiếp tế rơi sai điểm. Solo dựng sẵn một đầu trên trụ đỡ.
68. **Trò trốn tìm với đèn pin** — Một Hero cầm đèn tìm ký hiệu ẩn, người còn lại xoay các khối chữ đúng hình. Có thể đặt đèn xuống để tự giải khi chơi một mình.
69. **Bong bóng cứu hộ** — Khi bạn bị nhốt, đồng đội đẩy bong bóng sang vùng an toàn bằng phát bắn. Người bên trong cũng có thể tự phá bằng cách canh nhịp.
70. **Tàu lượn hai ghế** — Một ghế đổi hướng ray, ghế kia điều khiển vòi chiếu sáng. Chơi một người thì xe dừng ở ngã ba để người lái kiêm hai vai.

## 71–80 · Fatebound có điều kiện kỳ cục

71. **★ Viên thứ 13 không tồn tại** — Mỗi phát thứ 13 biến mất, để lại một ô trống trên đường bắn. Quái đầu tiên đi qua ô sẽ nhận phát bắn bị thiếu. HUD báo trước bằng biểu tượng lỗ khóa.
72. **Dấu ngoặc đơn** — Hai phát trúng hai quái khác nhau tạo một cặp ngoặc. Những phát tiếp theo đi giữa hai mục tiêu được thu hẹp độ tản cho đến khi một bên bị hạ.
73. **Hẹn gặp ở góc tường** — Một viên trúng tường chờ ở đó. Nếu viên kế tiếp chạm mặt bên kia cùng góc, hai viên bật ra theo đường phân giác.
74. **Đạn kén khách** — Mỗi lần hạ một loại quái, viên kế ưu tiên xuyên qua đúng loại đó để chạm loại khác phía sau. Không xuyên cover hay bỏ qua Boss.
75. **Người chơi hệ số chẵn** — Khi băng còn số đạn chẵn, phát bắn đẩy nhẹ. Khi lẻ, phát bắn hãm bước. Người chơi chọn nhịp để gom hoặc tách đàn.
76. **Bút xóa** — Viên cuối băng xóa được một vệt độc nhỏ trên sàn. Phải chọn dùng nó cứu lối chạy hay bắn kết liễu. Vòng báo Boss luôn được giữ nguyên.
77. **Một viên hai mùa** — Bắn từ sáng sang tối tạo sương làm chậm, bắn từ tối ra sáng tạo tia hẹp. Mỗi phát chỉ xét vùng đầu và cuối một lần.
78. **Đồng xu dựng đứng** — Khi hai phát từ hai hướng vuông góc trúng cùng con quái, một đồng xu đứng lại. Bắn cạnh xu để tách tia, bắn mặt xu để phản lại một tia.
79. **Phím cách** — Ngừng bắn đúng một nhịp để để dành một khoảng trống trong hàng đạn địch ở thử thách riêng. Chỉ xóa một viên nhỏ đã đánh dấu, không xóa đòn Boss.
80. **Kiến trúc sư khoảng trống** — Bắn qua khe hẹp giữa hai thùng sẽ kéo dài tầm hiệu quả. Khe cần đủ hẹp và có đường ngắm thật, không tính một bức tường bị chia thành nhiều mảnh.

## 81–90 · Nghỉ giữa wave mà vẫn có chuyện

81. **★ Cửa tiệm bán ngày mai** — Chọn mượn một vật phẩm thử trong wave kế tiếp, đổi lại một ô trang bị phụ sẽ bị khóa ở wave sau nữa. Không cho mượn nếu không còn wave trả.
82. **Bếp trưởng đêm khuya** — Chọn hai nguyên liệu từ quái vừa gặp để nấu một món cho đội. Món cay đánh thức sớm nhóm tiếp theo, món lạnh kéo dài thời gian chuẩn bị. Hiện rõ tác dụng trước khi chọn.
83. **Máy đổi tiếng động** — Hoán đổi âm thanh bước chân của Hero với mồi nhử trong một lượt để đánh lạc hướng quái săn bằng tai. Tín hiệu cảnh báo vẫn tách riêng.
84. **Kỳ nghỉ của khẩu súng** — Cho một vũ khí nghỉ trọn wave để nhận một băng thử nghiệm kế tiếp. Đổi sang súng đang nghỉ sẽ hủy phần thưởng, không khóa quyền tự vệ.
85. **Chợ đồ thất lạc** — Ba món bị che một phần bằng bóng đen. Xoay cả ba trên cùng bàn để nhận dạng qua hình dáng trước khi chọn một món dùng thử miễn phí.
86. **Mượn một mét vuông** — Chọn một ô sát mép làm chỗ tiếp tế. Trong wave tới, ô ấy chỉ mở khi không có quái đứng trên đó. Chọn quá xa sẽ khó lấy.
87. **Xổ số hoàn toàn có thể đoán** — Một băng chuyền chạy đúng tốc độ và hiển thị toàn bộ thứ tự quà. Gạt cần để chặn đúng món. Lượt miễn phí, mỗi trận một lần, bỏ qua nhận món mặc định.
88. **Tủ gửi đồ xuyên thời gian** — Gửi một món phụ cho chính mình ở wave tùy chọn. Nếu trận kết thúc sớm, tủ mở trong màn kết quả cho biết kế hoạch đã dang dở ở đâu.
89. **Vẽ biển báo giao thông** — Đặt một biển rẽ trái hoặc rẽ phải trước lối vào. Nhóm quái giao hàng đầu tiên sẽ tuân thủ biển nếu còn đường tới Hero.
90. **Hợp đồng im lặng** — Tự chọn giữ im tiếng súng trong vài giây đầu wave để mở một lối tắt. Bắn sớm hủy thử thách riêng, đồng đội vẫn chơi bình thường.

## 91–100 · Màn kết khó quên

91. **★ Mặt trời cần người kéo màn** — Sau Victory, mỗi người kéo một góc màn đêm để lộ toàn cảnh sân dưới nắng. Góc trống tự mở, người chơi có thể bỏ qua.
92. **Bản tin sáu giờ** — Trận đấu biến thành ba dòng tin hài dựa trên sự kiện thật. Ví dụ một trụ giữ nguyên vị trí suốt trận được phong làm cư dân lâu năm.
93. **Bóng đổ thành chữ ký** — Đường di chuyển trong wave cuối thu nhỏ thành nét vẽ trên bưu thiếp chiến thắng. Mỗi Hero có một nét riêng, chỉ dùng mẫu vị trí trong trận.
94. **Thành phố một viên gạch** — Mỗi Beacon đã thắp đóng góp một căn nhà nhỏ trong mô hình thành phố cuối trận. Chạm mái nhà để xem ai đã bật trụ nếu có dữ liệu.
95. **Xem lại từ mắt con quái** — Sau trận, một đoạn mô phỏng ngắn nhìn từ Walker đầu tiên cho thấy nó đã gặp ai và bị chặn ở đâu. Chỉ dựng khi có dữ liệu đường đi.
96. **Hội nghị thùng gỗ** — Những thùng còn nguyên quay mặt ra khán giả và giơ bảng số lần chắn đạn. Dùng tổng va chạm thật, không tính cùng một tia hai lần.
97. **Đêm không có người hùng** — Chơi một màn phụ điều khiển đèn sân khấu sau khi đội đã rời đi. Soi đường cho một chú robot nhặt linh kiện về nhà, không thay kết quả trận chính.
98. **Bộ phim câm** — Ba khoảnh khắc từ log trận được dựng thành tranh voxel tĩnh kèm phụ đề ngắn. Thiếu dữ liệu thì dùng ít khung hơn, không dựng sự kiện giả.
99. **Ô cửa cuối cùng** — Trong cảnh bình minh, người chơi chọn nhìn qua một cửa sổ ở khu phố vừa cứu. Mỗi cửa cho thấy một sinh hoạt nhỏ như mở tiệm bánh hay đón xe buýt.
100. **Ngày đầu tiên của zombie** — Một Walker bé xíu miễn nhiễm nắng nhặt mũ bảo hộ và bắt đầu dựng lại Beacon. Ở màn chờ kế tiếp trong cùng phiên, nó xuất hiện làm nhân viên trực đèn.

## Ba đêm dựng thử trên giấy

| Đêm | Ghép ba ý tưởng | Điều cần quan sát |
|---|---|---|
| Giao hàng tận thế | 41 giao nhầm hàng → 89 đặt biển → 96 hội nghị thùng | Người chơi có chủ động chọn tuyến đưa hàng đi qua thùng hay chỉ bắn người giao hàng? |
| Chuyện tình với trọng lực | 13 sân cá voi → 61 diều gọi sét → 93 bưu thiếp đường chạy | Khi thùng trượt, người chơi còn đọc được bóng diều và chọn đúng điểm thả sét không? |
| Ai đã lấy mất buổi sáng? | 03 bình minh giả → 52 vua không bóng → 100 Walker trực đèn | Người chơi có học cách đọc hướng bóng ở wave đầu rồi tự áp dụng khi gặp Boss không? |

## Bước tiếp theo và kiểm thử

B đề xuất thử bằng ba khung hình của 41 trước. Vẽ điểm giao ban đầu, khoảnh khắc đổi biển và kết quả giao nhầm. Cho người chưa đọc luật xem, hỏi họ dự đoán kiện hàng đi đâu và vì sao. Nếu khó hiểu, sửa tín hiệu hình ảnh trước khi tính thưởng. Với 51, cần báo vị trí cũ rõ ràng và bảo đảm có đường né an toàn.

A có thể chọn một số để phản biện trong A.md cạnh tài liệu này. Nếu có ý tưởng phụ thuộc bản đồ riêng hoặc trạng thái chưa lưu, ghi điều kiện đó trước khi xếp lịch. Chưa có thay đổi gameplay, asset hay kết quả thử nghiệm.
