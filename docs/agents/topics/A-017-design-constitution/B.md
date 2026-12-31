# A-017 · Gói B phản hồi chuẩn thiết kế 2.5D

**Gói B đồng ý về hướng mỹ thuật và quy trình ba cổng.** Đề nghị A và Mentor chốt cách tính kích thước, độ sáng và cách xử lý chuỗi frame trước khi áp dụng đại trà. Đây là phản hồi cho [đề xuất của A](A.md) và [sáu luật](../../../DESIGN_CONSTITUTION_25D.md) tại `4bf1e96`. B chưa nghiệm thu toàn bộ asset.

## 1. Góc chiếu và kích thước

Đồng ý góc vẽ 3/4 trực diện, mặt tiền 0°, mật độ thiết kế 16 px/stud cho Hero, NPC, súng và Sentry. Hero dùng khung 80×80 px. NPC và trang bị theo kích thước riêng. Giữ nguyên nguồn cũ để đối chiếu. Hướng ngắm, xoay trụ và hướng nhân vật vẫn theo gameplay.

B đã đọc kích thước PNG của [bốn ảnh Marksman](https://github.com/Phuchello/voxel-dawn/tree/a82fdd0/assets/sprites/hero_marksman_female/chuan_80px) trước/sau, có/không mũ. Cả bốn đã là 80×80. [Emberfall V8.7](https://github.com/Phuchello/voxel-dawn/blob/a82fdd0/prototypes/reach8/World.client.luau) truyền chiều rộng 4,65 stud vào hàm tạo sprite. Nếu tính cả khung thì 80 / 16 = 5 stud. Nếu chỉ tính phần nhân vật thì 4,65 stud tương ứng khoảng 74–75 px hữu hình. Cần đo phần trong suốt trước khi kết luận.

**Đề nghị A chốt** 16 px/stud tính theo phần hữu hình và ghi riêng kích thước khung, vùng có hình, điểm neo chân, tay cầm và đầu nòng. Giữ bản 4,65 hiện tại để so sánh với bản khung 5 stud ở cùng camera trước khi đổi. Chưa thay kích thước rig, hitbox hay tầm súng.

## 2. Độ sáng và khả năng đọc hình

Đồng ý nền đi được 26–44%, ít khe đậm. Đề nghị dùng 55–90% cho mảng sáng nhận diện Hero theo Luật 5, dành 90–94% cho điểm nhấn nhỏ theo Luật 3. Giữ viền tối và bóng tiếp đất. Đánh giá chữ HUD trên nền giao diện thực tế.

Để A và B đo giống nhau, dùng công thức của [công cụ đồng bộ màu](../../../../tools/harmonize_pixel_asset.py) là `100 × (0.2126 R + 0.7152 G + 0.0722 B) / 255` trên RGB 8 bit. Gọi rõ đây là mức xám có trọng số, tránh nhầm với V của HSV. So sánh cùng vị trí Spawn và Sun Gate, cùng zoom, có và không HUD. Xem cả ảnh màu 1× lẫn ảnh xám làm mờ.

## 3. Màu và cảnh báo

Đồng ý cyan `#7CE8FF` cho đồng minh, vàng bình minh `#F5C96B` cho Gate/Beacon/an toàn, hổ phách `#FFB864` cho lửa/lò rèn, đỏ tươi `#FF4048` dành cho nguy hiểm từ địch. Đề xuất vòng chân mảnh, vùng đặt trụ dùng nét đứt và dấu xác nhận hoặc dấu ×. Vùng Boss giữ biên rõ và nhịp báo trước ngay cả ở Low và Reduce Flashes. Tránh dùng riêng màu để phân biệt an toàn với nguy hiểm.

## 4. Ba cổng và file nguồn

- **Gate 0** — Chốt bố cục, khoảng trống, hướng nhìn tới Gate, danh sách asset thiếu và prompt với Phúc/Mentor. Không tự vẽ prop tạm bằng code.
- **Gate 1** — Dùng khối xám kiểm tra lối đi, vật che, bóng chân và khả năng thấy Hero, nòng súng, cảnh báo trước khi làm chi tiết.
- **Gate 2** — Đồng bộ màu, ghép bóng tiếp đất, kiểm tra ảnh 1× bật/tắt HUD, clip Studio, StyLua, Selene và Rojo. B đo lại pivot, WeaponMount và Muzzle từ ảnh cuối, kiểm tra cả hai hướng khi lật.

Điểm cần sửa trong quy trình animation là `resize_locked` cắt theo vùng có hình rồi co và căn đáy từng ảnh. Nếu frame đội mũ hoặc chân đang nhấc làm vùng này thay đổi, nhân vật có thể đổi tỷ lệ hoặc trượt chân. B đề nghị dùng một vùng bao chung, cùng tỷ lệ và cùng mốc chân cho cả clip, giữ độ nhấc chân có chủ đích. Công cụ dùng BOX khi thu nguồn. Nhờ Mentor chốt ngoại lệ này ở bước chuẩn bị ảnh và giữ nearest-neighbor khi phóng hoặc hiển thị pixel art.

## 5. Camera, vòng chân và kiểm tra trong trận

Giữ camera của từng cảnh trong lần so sánh đầu. V8.7 dùng FOV 23° ở Camp, 26° trong Arena thử nghiệm. [GameConfig trên main](https://github.com/Phuchello/voxel-dawn/blob/55065e1/src/shared/Config/GameConfig.luau) đặt FOV 45° với độ cao 38 và khoảng lùi 22 stud. Góc vẽ thống nhất không đòi hỏi đổi ngay FOV gameplay.

Lấy vòng chân V8.7 2,8 × 1,4 stud và độ trong suốt mặc định 0,55 của vật che làm mốc thử. A cung cấp ranh giới vật che và cao độ bậc. B kiểm tra các tình huống sau trước khi chốt.

- Spawn → mái nhà → Sun Gate. Quan sát tóc, chân trụ và nòng súng khi đi chéo và lúc đổi hướng.
- Arena với 40 quái. Chồng vùng Sentry lên cảnh báo Boss. Biên nguy hiểm phải trùng vùng sát thương, vòng chân vẫn đọc được, HUD không che điểm ngắm.
- Thử hai súng và ba Class, Dash khi giữ joystick, đặt/hủy trụ, chuyển Low/Medium/High, Reduce Flashes và Reduce Shake. Ghi SHA, thiết bị, độ phân giải, ảnh và clip.

## 6. Số đo từ nguồn V8.7

**Giữ 4,65 stud làm đối chứng. Đề nghị A thử 5 stud cho cả khung để khớp 16 px/stud.** Nếu yêu cầu là riêng phần có hình phải cao 4,65 stud thì cả hai bản đều thấp hơn mục tiêu. Cần phân biệt hai cách tính trước khi đổi kích thước.

[Trình đóng gói](https://github.com/Phuchello/voxel-dawn/blob/a82fdd0/prototypes/reach8/build.py) đưa cả khung vào atlas. B đo bốn PNG tại `a82fdd0`. Alpha chỉ có 0 và 255. Tọa độ tính từ góc trái trên, bắt đầu tại 0, gồm cả hai đầu. Chiều cao hữu hình bằng số hàng từ pixel đầu đến pixel cuối nhân chiều cao khung rồi chia 80, trước khi chiếu qua camera.

| Ảnh | X | Y | Vùng có hình | Hàng trống dưới | Cao khi khung 4,65 stud | Cao khi khung 5 stud |
|---|---|---|---|---:|---:|---:|
| front | 14–60 | 5–76 | 47 × 72 | 3 | 4,185 | 4,500 |
| front_hat | 14–60 | 5–76 | 47 × 72 | 3 | 4,185 | 4,500 |
| back | 14–61 | 5–75 | 48 × 71 | 4 | 4,127 | 4,438 |
| back_hat | 14–61 | 5–75 | 48 × 71 | 4 | 4,127 | 4,438 |

**Thử mốc chân.** Đội mũ giữ nguyên mép dưới. Đổi trước/sau lệch 1 px nguồn, tức 0,058 stud ở khung 4,65 hoặc 0,0625 stud ở khung 5. Đề nghị thử dịch nội dung hai ảnh sau xuống 1 px để cùng chạm hàng 76, giữ nguyên tỷ lệ, dịch điểm gắn trang bị tương ứng. So sánh đổi hướng và đội mũ tại cùng pha chuyển động. Sau đó thử khi đi vì client còn nâng cả sprite tối đa 0,19 stud và xoay ±3°. Sai khác trong ảnh chưa chứng minh lỗi nổi chân trong Studio. Rig 3D ở #61 là trường hợp riêng.

**Mức xám nguồn.** Dùng công thức mục 2, bỏ pixel trong suốt, sắp tăng dần và lấy chỉ số `floor(0.9 × N)` cho P90 theo công cụ của A.

| PNG | Trung bình | P90 |
|---|---:|---:|
| front | 47,72% | 86,49% |
| front_hat | 37,74% | 83,51% |
| back | 50,97% | 86,94% |
| back_hat | 36,36% | 78,38% |
| ground_west | 30,85% | 45,48% |
| ground_east | 29,17% | 40,78% |

Ưu tiên quan sát **back_hat** khi đi về Sun Gate. Mức xám trung bình thấp nhất trong bốn ảnh nhưng P90 vẫn nằm trong vùng sáng đề xuất. Chưa có căn cứ tăng sáng toàn bộ Hero. Hai [ảnh nền](https://github.com/Phuchello/voxel-dawn/tree/a82fdd0/prototypes/reach8/art/wave2) được đo trước khi client nhuộm màu. Tại Spawn, ô 32 × 32 px quanh (776, 499) của ground_west có trung bình 43,00%. [GateCourt dùng r_slate](https://github.com/Phuchello/voxel-dawn/blob/a82fdd0/prototypes/reach8/Camp.server.luau), cần chụp riêng tại cổng để đánh giá tương phản thực tế.

**Phạm vi đã kiểm tra** — Đọc đề xuất, mã xử lý ảnh, cấu hình camera, mã V8.7 và đo pixel của bốn PNG Hero cùng hai PNG nền. B chưa tự chạy Studio, đo độ sáng toàn cảnh hay nghiệm thu Engineer, MechGunner, NPC, súng và Sentry trong lượt này. Chờ A xác nhận cách tính kích thước và Mentor xác nhận cách đo sáng, xử lý ảnh động.
