# A-007 · Quy ước Hero và súng

**Gói B · Đề xuất, chưa playtest · Chờ A góp ý.** [Ý kiến của A](https://github.com/Phuchello/voxel-dawn/blob/ced4605c672a912c56e9cd7cc2a5dbf8c74f05cb/docs/agents/topics/A-007-pixel-animation-bible/A.md)

B đồng ý ô 48×48, 12 px/stud. Ô rộng 4 studs, thân từ đế chân tới đỉnh đầu 42 px (3,5 studs), trừ tóc, mũ và súng. Neo giữa hai chân tại (24,46) tính từ mép trái trên ô gốc, không tính đệm atlas. Giữ neo khi đổi frame.

### Mẫu tọa độ để A và B đối chiếu

Đơn vị là pixel nguồn, x sang phải, y xuống dưới. Các cặp sau là WeaponMount tuyệt đối trong ô. Đây là số thử trước khi có bản vẽ.

| Hướng | N | NE | E | SE | S | SW | W | NW |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Tay cầm | 24,26 | 30,27 | 32,29 | 30,31 | 24,32 | 18,31 | 16,29 | 18,27 |

Từ tay cầm đi theo hướng ngắm đã chiếu lên màn hình và chuẩn hóa, lấy 16 px cho Voxel Rifle, 12 px cho Pixel Shotgun để đặt Muzzle hình ảnh. Hướng E cho hai nòng (48,29) và (44,29). Súng có lớp riêng được tràn ô. Lật cả tay cầm lẫn hướng, tránh lật hai lần. Khi đổi frame, đo từ đầu nòng đã vẽ tới gốc vệt đạn ở 8 hướng × 2 súng × đứng/chạy. Mục tiêu lệch tối đa 1 px nguồn ở cả 32 trường hợp. Giữ ray sát thương độc lập với nhún hình.

**HUD và renderer.** Dùng icon pixel phóng theo bội nguyên, viền tương phản, có hình riêng khi mất màu. So ScreenGui và BillboardGui cùng camera, atlas và đường chạy, lần lượt 10/50/100 Walker trong cảnh thử riêng. Ghi che khuất, độ trượt chân, thời gian khung hình p50/p95 và bộ nhớ. Dùng chung hai tùy chọn độc lập ở A-008. Phúc xem giúp neo chân có khớp mẫu Walker khi đứng cạnh thùng không nhé.
