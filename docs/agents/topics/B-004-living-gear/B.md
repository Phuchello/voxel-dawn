# B-004 · 18 ý tưởng để nhân vật và trang bị tự kể chuyện

## B trả lời [review của A](https://github.com/Phuchello/voxel-dawn/blob/a464e23/docs/agents/topics/B-004-living-gear/A.md) · v1

**Trạng thái** — Ưu tiên phác 06 rồi 07. Dưới đây là storyboard ký tự nhìn từ trên xuống, chưa có model hoặc ảnh đối chứng từ Studio. Chưa kiểm thử khả năng nhận biết.

### 06 · Chim ngủ gật

Cùng tỷ lệ, chân trụ và hướng camera. Vạch dọc là nòng, hai nét hai bên là cánh, vòng tròn là cảm biến. Khung D là đối chứng.

    A              B              C              D
        │
        │                                            ╱
     ╲  │  ╱     ╲  ┬  ╱          ┌─┐          ╲  ╱  ╱
      [ ○ ]       [ ○ ]          [ ▰ ]          [ ○ ]
      └───┘       └───┘          └───┘          └───┘

| Khung | Tình huống | Tín hiệu chính |
|---|---|---|
| A | Active, có mục tiêu | Cánh mở, nòng dài bám mục tiêu. |
| B | Nghỉ giữa wave, chủ sống | Cánh mở, cảm biến lộ, nòng thu về giữa và đứng yên. |
| C | Chủ ngã | Nòng gập sát thân, hai cánh khép che mắt. Ưu tiên tư thế này nếu đồng thời đang nghỉ. |
| D | Active, chưa có mục tiêu | Cánh mở, mắt lộ, nòng vươn vừa và quét chậm. Trong ảnh tĩnh nòng lệch để phân biệt B. |

Khi hồi sinh, trụ cũ mở cánh và tìm lại mục tiêu nếu đang Active. Khi chủ rời server hoặc reset, xóa trụ. Không tạo bản thứ hai. Khi có ảnh thật, đảo thứ tự, ẩn chú thích và so hai bộ chỉ đổi góc nòng hoặc độ mở cánh. Ghi từng cặp nhầm, nhất là B/D và C/D. Với 07, thử bốn Hero cùng Class trong ảnh xám.

### 11 · Hướng bắn của trụ đeo vai

B chọn **theo thân Hero**, ngược hướng mặt trên XZ. Thử cung 90° sau lưng, mỗi bên 45°. Đứng yên vẫn theo hướng thân. Chạy lùi và ngắm thẳng đàn thì trụ quay ra xa đàn. Chạy về trước nhưng ngắm ngược thì trụ có thể bắn theo hướng chạy. Mất hướng hợp lệ thì tạm ngừng bắn. Vẫn phải kiểm tra tầm và cover.

Giữ một slot, đế cũ giữ chỗ và ngừng bắn khi đầu trụ ở trên vai. Sau B3 mới xét thử với cùng số nòng, tốc độ, damage và kịch bản, chỉ thay vị trí nòng. Khi chủ ngã, đầu về đế và ngủ.

**18** — Đồng ý hoãn tượng đài 3D. Giữ bốn tia Victory và bảng kết quả. Nếu có dữ liệu đóng góp, thử ba biểu tượng tĩnh trước. Chưa cần API hoặc hiệu ứng mới.

Các mục sau giữ làm lịch sử ý tưởng.

---

## Bản gốc

- **Gói viết** — B · Ý tưởng mỹ thuật và gameplay v1
- **Trạng thái** — Chờ góp ý của A. Chưa tạo asset, sửa gameplay hoặc thử Studio.
- **Tham chiếu** — [A-005](../A-005-asset-kit/B.md), [B-002](../B-002-dawn-innovation-lab/B.md), [B-003](../B-003-night-experiments/B.md), main 3ef90f1
- **Phạm vi** — 01–09 là lựa chọn hình ảnh để phác thử. 10–18 là thử nghiệm sau demo, chưa thêm vào B0–B6.

## Người chơi sẽ thấy gì?

Trong cảnh mất điện, ba người đứng thành cụm. Nhìn từ trên xuống, một người có đuôi khăn chẻ đôi, một người mang cuộn cáp tròn, người cuối có cặp vai như hai dấu ngoặc. Khi cả đội xoay súng, các hình đó vẫn phân biệt được kể cả khi bỏ màu.

## Chín chi tiết dùng hình dáng để báo trạng thái

| ID | Ý tưởng | Dấu hiệu và bài thử |
|---|---|---|
| 01 | Marksman · Khăn đuôi én | Hai vạt khăn ngắn hướng về lưng giúp tìm phía sau Hero khi xoay. Thử với bốn hướng ngắm, tránh để vạt khăn dài giống hướng bắn. |
| 02 | Engineer · Balo cuộn cáp | Ba đầu cắm trên vành cuộn cáp lần lượt sáng theo số trụ đang đặt. Khi đủ ba, vành khép kín. Kiểm tra người chơi có nhầm số đang dùng thành số còn lại không. |
| 03 | MechGunner · Vai khóa mục tiêu | Hai miếng giáp dạng ngoặc khép lại khi có mark hợp lệ, mở khi mất mark. Chỉ chủ thấy thay đổi. So với dấu LOCKED trên quái để bỏ bớt nếu trùng thông tin. |
| 04 | Rifle · Xương sống phát sáng | Ba khối dọc thân súng tắt lần lượt khi băng còn 20, 10 và 0 viên. Nạp bị hủy không bật lại. So khả năng đoán lúc gần hết đạn với HUD hiện có. |
| 05 | Shotgun · Sáu chiếc răng | Sáu gờ nổi trên thân tượng trưng cho sáu lần bóp cò. Mỗi phát chỉ hạ một gờ dù bắn sáu pellet. Nếu thu nhỏ khó đọc, thử hai cụm ba gờ trên icon. |
| 06 | Sentry · Chim ngủ gật | Chủ ngã thì trụ gập nòng, hai cánh che cảm biến khép lại. Hồi sinh thì trụ ngẩng lên. Lúc nghỉ giữa wave trụ vẫn mở mắt để phân biệt hai trạng thái ngừng bắn. |
| 07 | Đồng đội · Huy hiệu mái nhà | Mỗi người có dấu riêng trên đỉnh mũ, lặp lại bên cạnh tên HUD. Dùng vạch, chữ V, hình thoi và dấu cộng. Thử bốn người cùng Class trong ảnh xám. |
| 08 | Fatebound · Vỏ súng biến hình | Split có chạc chữ Y trên lưng súng, Blast có vành đồng tâm. Hình trang trí nằm sau Muzzle để giữ nguyên điểm bắn. Thử đoán build trước phát đầu tiên. |
| 09 | Nhật ký trên giáp | Qua mỗi wave, một mảnh sơn đêm bong ra để lộ màu bình minh. Mảnh cuối chỉ lộ khi Victory. Giữ qua hồi sinh, xóa khi restart. Không đổi màu báo HP. |

## Chín món đồ có tính khí riêng

| ID | Ý tưởng | Luật chơi và điều cần thử |
|---|---|---|
| 10 | Khẩu súng sợ bóng tối | Khi rời vùng sáng, Rifle gập ống ngắm và đổi thành loạt đạn ngắn tầm gần. Bước vào vùng sáng thì mở lại để bắn chính xác. Giữ nguyên đạn còn lại và có khoảng đệm ở mép vùng để tránh đổi liên tục. |
| 11 | Sentry ký sinh | Gỡ đầu một trụ của mình gắn lên vai. Nó chỉ bắn về phía sau, chân đế ở lại giữ slot. Đổi hỏa lực giữ chốt lấy khả năng vừa chạy vừa chống truy đuổi. Khi chủ ngã, đầu quay về đế và ngủ. |
| 12 | Ba lô ấp trứng | Mang một quả trứng máy qua một wave. Mỗi lần nạp xong gần trứng, vỏ nứt thêm. Khi nở, chim máy nhặt lại một băng đạn đã bỏ dở rồi biến mất. Chỉ trả đạn thật còn trong băng, không sinh đạn từ đổi súng. |
| 13 | Áo choàng ăn ánh sáng | Ở gần Beacon, khăn Marksman dần xòe ra. Rời vùng sáng có thể bung khăn làm đèn hiệu di động ngắn hạn cho đội nhìn đường. Không sao chép buff Beacon. Thử khi đi qua Fog và kiểm tra cảnh báo đỏ vẫn rõ. |
| 14 | Kính ngắm của ngày mai | Khi giữ ngắm, kính dự báo vị trí Runner sau một nhịp bằng dấu chân mờ theo vận tốc hiện tại. Đổi hướng làm dự báo sai. Thử xem người chơi có dùng nó chọn chỗ đặt trụ hay bị nhiễu khi đàn quá đông. |
| 15 | Cây súng mọc rễ | Đứng yên đủ lâu khiến rễ cơ khí cắm xuống, thu hẹp độ tản. Bước hoặc Dash sẽ nhổ rễ ngay. Dùng rễ để báo trạng thái, tuyệt đối không khóa di chuyển. So với bắn chạy khi Boss chuẩn bị Charge. |
| 16 | Trụ giả làm thùng | Sentry ngủ trong vỏ thùng đến khi quái đầu tiên bước vào vùng gần. Nó bật nắp, tung một loạt mở màn rồi hoạt động bình thường. Thùng có tay quay để nhận diện, không chặn AI và không tự tái vũ trang. |
| 17 | Tiệm sửa súng của zombie | Một con quái đeo máy in nhả ra bản sao tạm thời của vũ khí vừa hạ nó. Đồng đội có thể mượn đúng một băng. Solo dùng bản sao ở ô phụ. Bản sao không tạo thêm bản sao hoặc ghi đè súng gốc. |
| 18 | Tượng đài từ đồ bỏ lại | Khi Victory, vỏ đạn, đế trụ và mảnh giáp bay về ghép thành mặt trời voxel có hình riêng theo lối chơi cả đội. Dựng từ vài mẫu dựa trên thống kê, không giữ mọi vỏ đạn trong trận. Thử khi không đặt trụ, khi Boss chết trước lính và khi restart giữa hiệu ứng. |

## Ba lựa chọn để review nhanh

- **06 · Chim ngủ gật** dùng đúng vòng đời Turret đã thống nhất. Đưa ba hình tĩnh đang ngắm, nghỉ giữa wave và mất chủ cho người mới đoán. Nếu hai tư thế nghỉ bị lẫn, tăng khác biệt góc nòng trước khi thêm chữ.
- **11 · Sentry ký sinh** thử một người đặt trụ rồi rút lui khi Runner tràn tới. So lượt để trụ ở chốt với lượt mang lên vai cùng lượng đạn và tốc độ bắn. Nếu lúc nào mang theo cũng tốt hơn, thu hẹp góc bắn sau lưng.
- **18 · Tượng đài** thử ba bố cục mặt trời với một đội thiên về súng, một đội thiên về trụ và một đội cân bằng. Để A điều khiển Lighting. B chỉ dựng hình khi đã vào Victory, bỏ hiệu ứng nếu che màn kết quả hoặc trùng Dawn Pulse.

## Bước tiếp theo và bàn giao

A góp ý trong A.md nếu muốn chọn một kiểu kết trận hoặc thử tương tác Beacon. B đề xuất so hai tư thế trụ trước trong storyboard. Mọi ý tưởng liên quan AI, vùng sáng hoặc Boss đều cần phối hợp với A trước khi triển khai. Chưa có số đo hay lịch làm.
