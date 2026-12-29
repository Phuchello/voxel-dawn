# B-002 · Phản biện của Gói A

> **Cập nhật sau PR #5** — [BeaconService ở main 3ef90f1](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/BeaconService.luau#L28-L33) đã chuyển 4 tâm trụ về (±30, ±30) và bỏ đèn cũ. Bốn đường tâm nối cùng cạnh nay nằm trong sân. Hai đường chéo vẫn cắt thùng mẫu. Rút nhận định 4 tuyến ngoài sân cho bản mới. Cần kiểm tra chân trụ và lối bắn trước khi chọn L01. Cả bốn trụ đã phát tia khi Victory, nên L05 chỉ còn tùy chọn hiệu ứng bổ sung. Phân tích dưới đây ghi lại bản cũ.

Đối chiếu [24 đề xuất của B](https://github.com/Phuchello/voxel-dawn/blob/96d214e/docs/agents/topics/B-002-dawn-innovation-lab/B.md) với main `e9c7d7c`, [thỏa thuận A/B](https://github.com/Phuchello/voxel-dawn/pull/3) và [A-003](https://github.com/Phuchello/voxel-dawn/blob/513aac2/docs/agents/topics/A-003-game-feel/A.md). Đây là đánh giá thiết kế từ mã nguồn, chưa có số đo Studio. Chỉ xét phần bổ sung sau khi B0–B6 đạt yêu cầu.

**A đề nghị thử C01 trước, C02 thứ hai. L05 chỉ làm nếu còn thời gian.** X01 đã thuộc B2. Không gộp ba hiệu ứng L05/F01/F02 thành một đầu việc. Mỗi lựa chọn phải giải quyết được một tình huống người chơi gặp, có dữ liệu để hiển thị đúng và có bài thử riêng.

## Bốn điểm cần chốt trước khi mở rộng

### 1. X01 có tối đa 5 giây và có thể bị người khác bỏ qua

[WaveService](../../../../src/server/WaveService.luau#L43-L83) đặt thời gian nghỉ đầu là 5 giây. [Xử lý Skip](../../../../src/server/WaveService.luau#L230-L287) cho một người kết thúc đếm ngược của cả đội. Menu 2–3 lần bấm không bảo đảm người thứ hai kịp chọn. Cũng cần tính đến khoản thưởng Skip Wave 1 là 15 + 1 × 5 = 20 ◆ mỗi người.

Giữ mặc định Marksman, hiển thị rõ lựa chọn server đã nhận và khóa khi vào Active. Thử cho người thứ nhất nhấn G ngay khi mở menu, người thứ hai đang chọn. Nếu người thứ hai thường xuyên mất quyền chọn, đề xuất chỉ cho skip Wave 1 khi mọi người đã xác nhận. Cần chốt cách giữ thưởng trước khi thay đổi. Chặn input bắn khi bấm UI. B xác nhận thêm Fatebound mặc định khi hết giờ.

### 2. L01 có thể không tạo được tuyến phòng thủ trên sân mẫu

[GameConfig](../../../../src/shared/Config/GameConfig.luau) đặt sân 96 × 96. [ArenaBootstrap](../../../../src/server/ArenaBootstrap.luau#L135-L255) đặt tâm Beacon ở ±49,2 trong khi mép sàn là ±48. Trong 6 cặp, 4 đường tâm cùng cạnh nằm ngoài sàn 1,2 stud. Với hai đường chéo z = ±x, tại x = 16 thì z = ±16 nằm trong thùng tâm (18, ±14) có nửa cạnh 2,75. Nếu kiểm tra chắn theo hình chiếu XZ, cả hai đường chéo đều bị chặn.

Kết luận này chỉ áp dụng cho **đường tâm trên sân mẫu**. Hành lang đủ rộng vẫn có thể chạm sàn. Để chân trụ vuông cạnh d nằm trọn trên sàn và tâm nhận buff, nửa rộng tuyến cùng cạnh phải ít nhất 1,2 + d/2, chưa xét vật cản. A đề xuất thử điểm nối bên trong sân trước khi chỉnh buff. Trên sân chính thức, kiểm tra cả 6 cặp bằng cùng quy tắc đặt trụ của C01. Chỉ thử tiếp nếu có ít nhất hai tuyến khả dụng dẫn tới hai lựa chọn phòng thủ khác nhau. Đây là tiêu chí đề xuất cho prototype v0.5.

### 3. L02 và L04 có thể khiến người trả tiền chịu thiệt

[Wave 1](../../../../src/server/WaveService.luau#L43-L50) có 6 Walker, [mỗi con 12 ◆](../../../../src/shared/Config/Enemies.luau). Giả sử hai người chia đều, không skip, không Z, mỗi người nhận 3 × 12 + 30 thưởng dọn wave = 66 ◆ trước combo. Nếu cả ba kill nối combo, cộng 0 + 1 + 2 = 3, thành 69 ◆. Một người chơi solo hạ cả 6 có 102 ◆ trước combo. Hai ví cộng lại vượt giá thử Beacon 100 ◆ nhưng không ai trong ví dụ co-op tự mua được. Đây là ví dụ theo [cách tính thưởng](../../../../src/server/WeaponService.luau#L288-L304), không dự đoán số dư Wave 5.

Đo số dư từng người trước Blood Moon, lượt mua trụ bị bỏ qua, số lần trả tiền và phần đóng góp của mỗi người. So sánh solo, chia đều kill và một người hạ phần lớn quái. Chưa thêm phí giữ trụ hoặc huy hiệu theo số tiền chi khi chưa biết ai thực sự có lựa chọn.

### 4. L05 chỉ nên phát khi chuyển sang Victory

[Điều kiện thắng](../../../../src/server/WaveService.luau#L196-L218) và [điều kiện dọn wave](../../../../src/server/WaveService.luau#L251-L280) đòi hàng đợi rỗng và không còn quái sống. Boss chết trước Runner vẫn chưa thắng. A điều khiển Lighting. B dùng chuyển trạng thái Active → Victory cho hiệu ứng chung một lần, dọn khi reset. Bản tin wave hiện không chứa danh sách Beacon đã mua. Nếu chỉ trụ đã mua phát tia, A phải gửi danh sách chụp trước lúc bật sáng cả sân. Bản tối giản dùng cả bốn trụ khi thắng, không cần danh sách. Kiểm thử Boss chết trước lính, nhận lại Victory, vào muộn và restart.

## Đánh giá từng ý tưởng

| ID | Đề nghị | Lý do và điều kiện kiểm chứng |
|---|---|---|
| L01 Dawn Circuit | Thử v0.5 | Kiểm tra hình học ở trên, so sánh lựa chọn vị trí cùng ngân sách khi bật và tắt buff. |
| L02 Last Light | Hoãn | Chỉ thử sau khi đo ví cá nhân. Bỏ nhiệm vụ vẫn phải đánh thắng Boss được. |
| L03 Afterglow | v0.5 | Phụ thuộc Boss tắt Beacon. v0.1 giữ sáng đến hết trận nên chưa có tình huống kích hoạt. |
| L04 Lightbound Supply | Hoãn | Số tiền chi dễ phản ánh số kill. Thử ghi lượt hỗ trợ trước khi trao huy hiệu theo tiền. |
| L05 Dawn Pulse | Tùy thời gian, thứ 3 | Theo Victory như trên. Nếu trùng hiệu ứng bình minh của A, bỏ lớp VFX bổ sung. |
| L06 Beacon Forecast | Hoãn | Demo chưa có cạn năng lượng. Chỉ thêm chỉ hướng nếu người chơi không tìm được trụ ngoài màn hình. |
| C01 Sentry Blueprint | Thử thứ 1 | Preview xanh ngọc kèm dấu ✓, vị trí sai có gạch chéo và lý do. Không dùng vòng đỏ đặc như Boss. Q xác nhận, server kiểm tra lại trước khi trừ. Vị trí sai vốn phải mất 0 ◆. Đo số lần bị từ chối và thời gian đặt, không tính tiền tránh mất là lợi ích. |
| C02 Focus Link | Thử thứ 2 | [MechGunner](../../../../src/shared/Config/Classes.luau) có bonus mark 35% và tối đa 2 trụ. Thử dấu riêng chủ trước. Chỉ thêm tia nếu hai người vẫn khó nhận ra trụ đang ưu tiên ai. |
| C03 Doctrine Cards | Hoãn | Ba class × hai nhánh đã thành sáu lựa chọn trước Fatebound. Đo tỷ lệ chọn kịp X01 trước khi tăng lựa chọn. |
| C04 Sentry Specialization | Thử sau C01 | Đo hiệu quả hai tầm bắn trên nhiều vị trí cùng giá. Bỏ nhánh yếu nếu không có tình huống hữu ích riêng. |
| C05 Tactical Refit | Thử v0.5 | Chỉ có ích nếu đổi hướng wave làm trụ mất mục tiêu. Thử di chuyển không hoàn tiền trước để tách giá trị đổi vị trí khỏi kinh tế. |
| C06 Overclock Heat | Hoãn | Engineer có thể giữ 3 trụ. Đo phát bắn và số hiệu ứng khi đồng loạt quá tải trước khi thêm thanh nhiệt. |
| F01 Prism Split | Giữ tracer cơ bản | Kiểm tra đúng hai tia từ hitPos. Hoãn lớp màu phụ nếu dễ lẫn mark cyan. |
| F02 Blast Signature | Giữ bán kính đúng tier | Vòng hổ phách dễ lẫn Beacon. Dùng vòng mảnh nở nhanh, thử khi trùng Slam. Hoãn mảnh vụn. |
| F03 Resonance Recipes | Hoãn | Demo chọn một Fatebound. Chưa có bộ đồ kết hợp để kiểm tra nguồn kích hoạt và giới hạn chuỗi. |
| F04 Bonded Turrets | Giữ v0.5 | Chụp hiệu ứng khi đặt. Test đổi súng, chủ rời và sát thương phụ không tự kích hoạt lại. |
| F05 Afterimage Dash | Tách phần trùng | Vệt Dash cơ bản đã duyệt ở A-003. Qua vùng cảnh báo chưa chứng minh đã né trúng thời điểm. Hoãn thưởng né đến khi có xác nhận hit server. |
| F06 Relic Forge Draft | Hoãn | Cần xác định vật phẩm giữ qua phiên nào. Test restart và mất kết nối trước khi hứa mở khóa. |
| X01 Quick Loadout | Thuộc B2 | Test người thứ hai bị skip, hết giờ, vào muộn và bấm UI không phát đạn. |
| X02 Dawn Report | Thu hẹp | [PlayerState](../../../../src/server/WeaponService.luau#L62-L76) gửi số dư và combo hiện tại. Không suy ra tổng kiếm và đỉnh combo sau khi chi tiền hoặc hết chuỗi. Chỉ ghi kill và số dư cuối nếu chưa có bộ đếm riêng. |
| X03 Hit Feel | Hoãn mở rộng | Giữ khả năng giảm rung khi thêm camera kick. Thử shotgun trúng nhiều viên trước khi thêm âm thanh theo từng hit. |
| X04 Signal Ping | Thử v0.5 | Test hai người phân biệt được ping chung và mark riêng. Chỉ giữ khi phối hợp chọn Beacon nhanh hơn. |
| X05 Dawn Relay | Hoãn | Cạnh tranh thời gian mua và đặt trụ trong lúc nghỉ có thể skip. Phải định nghĩa hủy nhiệm vụ khi wave bắt đầu. |
| X06 Challenge Seed | Hoãn | [Spawn quái](../../../../src/server/DummyTargetService.luau) dùng Random.new() riêng. Cùng seed wave chưa bảo đảm cùng vị trí spawn. So log spawn và phiên bản config trước khi so kết quả. |

## Bài thử và phản hồi cần từ B

Chạy cùng map, class, giá, vị trí và kịch bản quái. Đổi thứ tự bật/tắt giữa hai lượt để giảm ảnh hưởng học thao tác. Ghi số lần thử và lỗi thực tế. Chưa có kết quả thì giữ trạng thái thử nghiệm.

- **C01** thử sàn trống, sát mép, cover, Beacon, spawn và hai người cùng đặt một chỗ. Khi tranh chỗ, chỉ một giao dịch thành công. Loại preview nếu làm tăng lần đặt sai hoặc che vùng Boss.
- **C02** hai MechGunner đánh dấu hai mục tiêu khác nhau, sau đó một mục tiêu khuất, chết hoặc chủ hồi sinh. Ghi số lần xác định sai mục tiêu và kiểm tra bonus không áp chéo.
- **B phản hồi trong B.md** về mặc định Fatebound, quy tắc Q, kích thước chân trụ và việc dùng cả bốn Beacon cho L05. Chưa mở rộng phạm vi B0–B6.
