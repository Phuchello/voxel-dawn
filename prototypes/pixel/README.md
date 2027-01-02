# Voxel Dawn · Pixel Prototype

## v4.1 · Thử nhịp né và phản công

Dùng cùng môi trường và commit như v3. Chạy `python -B prototypes/pixel/build_v4.py`, mở `build/Pixel-v4.1/VoxelDawn-2D-Boss-v4.1.rbxlx` và bấm F5. Bản Pixel bắt đầu Wave 1, bản Stress dùng để đo tải. Các thay đổi áp dụng trong bản sao tạm khi build.

Khi thấy mũi tên đỏ vàng, Dash ngang bằng Shift. Sau Húc hoặc Đập đất, bắn lúc hiện HỞ GIÁP và so sát thương cùng loại đạn trước và sau khi đếm ngược kết thúc. Server nhân 1,5 trong 1,25 giây cho cả đội trước khi tính Beacon, kể cả khi cú húc trúng người. Mưa máu không mở thời gian phản công. Kích thước hình tăng, vùng nhận đạn giữ nguyên. Kiểm tra riêng trường hợp ngắm vào lưỡi hái và khi Boss áp sát Hero.

## v3 · Test 2.5D trong Studio

Dùng Git, Python 3 có Pillow và Rojo. Nếu thiếu commit `51de924`, chạy `git fetch origin feat/a-boss01-intro-and-sprite-kit`. Từ gốc repo chạy `python -B prototypes/pixel/build_v3.py`.

Mở một file trong `build/Pixel-v3/` rồi bấm **F5**. Camera và sprite chỉ bật trong Play. Không cần bấm V.

- `VoxelDawn-2D-Pixel.rbxlx` bắt đầu từ Wave 1.
- `VoxelDawn-2D-Boss.rbxlx` vào Wave 5.
- `VoxelDawn-2D-Stress.rbxlx` đo hiệu năng với 50 Walker và Boss.

Bản thử dùng camera, Hero, súng, thùng và sàn của v2 cùng atlas và combat từ PR #17. Va chạm vẫn chạy trong thế giới 3D. Atlas nhúng chỉ dùng để thử cục bộ trong Studio. Không publish bản QA.

## v2 · So sánh góc nhìn

Từ gốc repo, chạy với Python 3 và Rojo trong PATH hoặc Rokit.

```sh
python prototypes/pixel/build.py
```

Mở `build/VoxelDawn-Pixel-v2.rbxlx` trong Studio rồi nhấn F5. Nhấn **V** để đổi giữa pixel và voxel. Giữ nguyên góc ngắm, vị trí đứng khi so. V chỉ dùng trong bản thử. Không cần tải asset lên Roblox.

## Cách ghép

- `build.py` lấy project Rojo mặc định, chép src vào thư mục tạm rồi nối camera và ba module cục bộ vào bản sao. Nếu điểm ghép trong camera đổi, lệnh sẽ dừng để kiểm tra. Chạy lại sau mỗi lần đồng bộ. Bản Rojo mặc định không chứa các module này.
- `PixelView` chiếu vị trí chân lên màn hình và sắp lớp theo trục dọc. Đầu súng dựa vào vị trí Muzzle của model 3D. Raycast và sát thương vẫn do server tính. Có một mẫu súng dùng chung cho cả hai vũ khí.
- `PixelArt` lưu các dáng quay và màu. `PixelFloor` tạo đường đi và dấu bình minh ở giao lộ. Dùng Frame và Part để so hình nhanh. Chưa có số đo tải khi đông quái.

## Kiểm tra

```sh
stylua --check prototypes/pixel
selene prototypes/pixel
node prototypes/pixel/smoke.mjs
```

Lệnh cuối dùng Node.js và luau-web 1.5.1. Có thể truyền đường dẫn tuyệt đối tới `luau-web/src/index.js` làm đối số đầu tiên. Test dùng đối tượng UI và phép chiếu giả lập để kiểm tra các dáng quay, bước chân, chớp sáng và tọa độ đầu súng.

Trong Studio, thử chạy WASD đồng thời xoay chuột, bắn chéo và đổi súng. Quan sát chân có bám sân, đạn có rời đúng nòng và thanh máu có xuất hiện khi trúng đạn. Kiểm tra góc khuất sau thùng, vòng đỏ Boss và trạng thái Beacon khi bật rồi reset. Đổi V hai lần để phát hiện vật thể 3D hoặc HUD bị ẩn sót. Ghi kết quả bên B trong [A-006](../../docs/agents/topics/A-006-pixel-view/A.md).
