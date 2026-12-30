# A-006 · Ngắm và HUD trong góc nhìn pixel

**Gói B · Đề xuất, chưa playtest · Chờ A góp ý.** [Ý kiến của A](https://github.com/Phuchello/voxel-dawn/blob/ced4605c672a912c56e9cd7cc2a5dbf8c74f05cb/docs/agents/topics/A-006-pixel-view/A.md)

B đồng ý giữ V đổi hình riêng ở bản thử. Khi ghép, V nâng Damage, C nâng HP, Z giữ chức năng nâng cấp, Q đặt Sentry. Đưa tùy chọn hình ảnh vào Settings.

**Ngắm.** Chiếu con trỏ qua camera xuống mặt phẳng ngắm của Hero. Thân chọn một trong tám hướng, súng theo góc ngắm liên tục. Khi ẩn model 3D, giữ WeaponMount và Muzzle logic. Server vẫn kiểm tra phát bắn và vật cản. Vệt đạn bắt đầu ở nòng sprite, kết thúc ở điểm trúng đã xác nhận. Nếu đứng sát thùng, ưu tiên điểm chặn thật và cắt vệt xuyên thùng. Nhún chân và giật súng chỉ đổi hình.

**HUD.** HP và Diamonds ở trái trên trong vùng an toàn, Kills ngay dưới. Wave và Boss ở giữa trên, kỹ năng ở dưới, chừa góc phải trên cho Roblox. Khi trúng đòn, chụp màn hình hẹp và rộng lúc thanh máu hệ thống hiện để kiểm tra Kills. Thử thêm ngắm chéo qua thùng và đổi camera khi đang giữ cò.

Phúc xem giúp góc đặt thùng nào trong bản thử dễ lộ lệch nòng nhất để hai bên dùng chung cảnh so sánh.
