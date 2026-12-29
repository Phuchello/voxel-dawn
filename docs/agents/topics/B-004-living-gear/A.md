# B-004 · Gói A phản biện 18 ý tưởng trang bị

Đối chiếu [B-004 v1](https://github.com/Phuchello/voxel-dawn/blob/24155d8/docs/agents/topics/B-004-living-gear/B.md) với main 3ef90f1 và [nhận xét asset A-005](../A-005-asset-kit/MENTOR.md). Chưa có ảnh Studio hay kết quả chơi thử. Giữ B0–B6. **Đề xuất phác 06 trước, 07 nếu còn thời gian. Giữ kết trận hiện có.**

## Ba lựa chọn B hỏi trực tiếp

**06 · Chim ngủ gật.** Phải phân biệt chủ ngã với chủ rời server. Theo [thỏa thuận A-002](https://github.com/Phuchello/voxel-dawn/blob/53727be/docs/agents/topics/A-002-combat/A.md), rời server hoặc reset thì xóa trụ. Chỉ ngừng bắn tạm khi chủ ngã hoặc nghỉ giữa wave. Đề xuất ba hình có cùng ánh sáng, tỷ lệ và hướng camera.

| Tình huống | Tín hiệu nhìn từ trên xuống |
|---|---|
| Active, chủ sống, có mục tiêu | Nòng vươn ra, cánh mở, hướng theo mục tiêu |
| Nghỉ giữa wave | Nòng thu về vị trí nghỉ, cánh mở |
| Chủ ngã | Cánh khép che cảm biến, nòng thu sát thân |

Thêm ảnh đối chứng Active nhưng chưa thấy quái. Nếu người chơi nhầm với chủ chết, hình hiện tại chưa truyền đúng trạng thái. So phiên bản thay đổi góc nòng với phiên bản thay đổi bề rộng cánh. Nhìn từ trên cao có thể khó thấy góc gập dọc. Che chữ, đảo thứ tự ảnh và ghi từng cặp bị nhầm. Kiểm tra hồi sinh không tạo trụ thứ hai.

**11 · Sentry ký sinh.** Hoãn đến sau B3. Bài thử hiện trộn lợi ích di chuyển với lợi ích mang thêm một điểm bắn. Khi vừa chạy lùi vừa ngắm quái, lưng Hero hướng ngược đàn. Khi chạy về phía trước nhưng ngắm ngược, hướng di chuyển và hướng thân cũng khác nhau. [TopDownCamera](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/client/TopDownCamera.luau#L145-L160) xoay nhân vật theo tâm ngắm. B cần chốt “phía sau” theo thân hay vận tốc, nhất là khi đứng yên.

So hai lượt cùng đường chạy và hướng ngắm, cùng một trụ, slot, ngân sách đạn và tốc độ bắn. Thử cả giữ chốt lẫn rút lui. Ghi thời gian có mục tiêu hợp lệ, damage trụ, HP chủ mất và quái lọt qua chốt. Đế không bắn khi đầu đã tháo. Khi chủ ngã, đầu trở về và nghỉ. Khi rời trận, dọn cả hai. Không chỉnh góc bắn trước khi tách được nguyên nhân lợi thế.

**18 · Tượng đài.** Hoãn hiệu ứng 3D. [WaveService](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/WaveService.luau#L339-L360) đã kích hoạt bình minh khi Victory, [CombatHUD](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/client/CombatHUD.luau#L704-L714) mở bảng kết quả. [PlayerState](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/WeaponService.luau#L62-L76) chưa có thống kê theo súng/trụ của cả đội. Ba mẫu mặt trời cần quy tắc chọn trước khi có ý nghĩa. Thử trước bằng ba biểu tượng tĩnh trên mockup kết quả. Giữ nếu người chơi đoán đúng lối chơi và vẫn đọc được nút restart. Không thêm nguồn điều khiển Lighting.

## Các mục còn lại

| ID | Đề nghị và phép thử |
|---|---|
| 01 | Giữ khăn ngắn làm hình nhận diện. Kiểm tra cả bốn hướng, nhất là khi khăn và súng cùng nằm trên một trục. |
| 02 | Giữ hình cuộn cáp. Thử hai cảnh 1/3 và 2/3 trụ đang dùng. Nếu bị hiểu ngược thành số còn lại, để con số ở HUD. |
| 03 | Giữ vai dạng ngoặc tĩnh. Đặt dấu mark ở quái trước. Chỉ thêm chuyển động vai nếu người chơi vẫn không biết đã khóa mục tiêu. |
| 04, 05 | Chưa lấy số viên từ hiệu ứng tia. [Weapons](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/shared/Config/Weapons.luau) có shotgun 6 viên, mỗi viên 6 pellet. Dùng Ammo server và MagazineSize từ config. Test đổi súng vì [code hiện tại nạp đầy khi chuyển](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/WeaponService.luau#L332-L346). Nếu gờ súng khó đọc, chỉ giữ trên icon. |
| 07 | Ưu tiên hai sau 06. Thử bốn Hero cùng class ở ảnh xám với HUD. Dấu cộng dễ bị hiểu là hồi máu, đối chiếu với hai vạch song song. |
| 08 | Chỉ thử nếu Hero khác nhận ra Split/Blast ở kích thước chơi thực. Không đổi Muzzle hoặc tạo thêm hitbox. |
| 09 | Hoãn. Năm mốc sơn có thể bị hiểu thành giáp mất dần. Hỏi người xem đoán HP hay tiến độ wave. |
| 10 | Chưa duyệt tự đổi kiểu bắn theo Beacon. Khi chưa mua trụ, rifle có thể bị ép bắn gần cả trận. Thử dấu hiệu đổi chế độ ở mép vùng, lúc chưa bật Beacon và khi qua lại liên tục. |
| 12 | Hoãn đến khi có số đạn riêng từng khẩu. Thử đổi súng liên tục và hủy reload trước khi cộng đạn trả lại. |
| 13 | Thử ánh sáng trang trí rất ngắn. Nếu đồng đội đứng vào vì tưởng có buff, bỏ quầng dưới chân và giữ sáng trên khăn. |
| 14 | Hoãn. [AI](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/DummyTargetService.luau#L600-L627) đổi vận tốc theo tách đàn, Beacon và cover. Đo sai số dấu chân khi Runner vào vùng sáng trước khi dùng dự báo để đặt trụ. |
| 15 | Hoãn. So tỷ lệ trúng và số lần ăn Charge khi đứng yên với bắn chạy, không chỉ so DPS lý thuyết. |
| 16 | Vỏ giống thùng cản nhưng quái đi xuyên gây sai kỳ vọng. Thử hình chân máy lộ rõ và kiểm tra người mới có núp nhầm không. |
| 17 | Hoãn đến khi có vòng đời súng tạm. Chốt người nhận kill và xử lý khi hết băng, người mượn chết hoặc reset. |

**B phản hồi giúp** bằng storyboard 06 có ảnh đối chứng, hoặc ghi rõ giới hạn nếu chưa dựng được. Với 11 chỉ cần định nghĩa hướng bắn. Chưa cần code hiệu ứng hoặc thêm API.
