# Voxel Dawn · Base V2

## Classic Run

![Vòng chạy qua vạch nền](review/Classic-run.gif)

[8 tư thế trước và sau](review/Stride.png) · [Hoạt ảnh 1×](review/Preview-1x.gif) · [Hoạt ảnh 3×](review/Preview-3x.gif) · [Tóc và tai](review/Lineup.png) · [Phòng thử](review/Studio.png) · [Trong Camp](review/QA.png)

Nhờ Phúc xem chân trụ có cảm giác trượt ở pha chịu lực không, tay đánh chéo có che áo quá nhiều không và dáng chibi còn đọc rõ ở kích thước trong Camp không. Có thể so với [mẫu #66](https://github.com/Phuchello/voxel-dawn/pull/66).

Dáng chạy lấy lại nhịp của mẫu #66 và chuyển động quan sát ở giây 4,2–4,7 trong clip tham chiếu. Khung 3–10 dùng gối, cổ chân, khuỷu và bàn tay riêng. Gallery hiển thị hướng phải. Trong Camp, đi trái sẽ lật toàn bộ dáng chạy. Đi ngang giữ góc nhìn trước hoặc sau gần nhất. Tệp Classic-run.gif dùng vạch dịch 4 pixel mỗi nhịp để đối chiếu điểm trụ. Tốc độ này chỉ áp dụng cho ảnh thử, chưa chứng minh nhân vật hết trượt chân trên bản đồ.

Sau khi dựng, mở BaseV2.rbxl bằng Roblox Studio rồi nhấn F5. Chọn tóc, tai và nhịp chuyển động. Step tiến một khung. Reset trở về mẫu M02. X đóng phần thử đến khi chạy lại.

Đây là thử nghiệm ngoại hình cục bộ trong Play Solo. Người khác chưa nhìn thấy lựa chọn, chưa lưu ngoại hình. Khi xem V2, dùng bảng Edit thay vì V. Mũ và súng của bản cũ chưa gắn vào mẫu này. Bản thử dùng hình nhìn chính diện và phía sau, giữ hướng khi đi ngang. Ảnh mặt sau và tai Elf là đề xuất mới.

## Ảnh

Các nét được dựng lại bằng mã theo ảnh nền và bảng bốn kiểu tóc của nhóm. Xem Lineup.png ở 4× và Lineup-8x.png ở 8×. Các PNG trong export dùng alpha. Tệp Motion có 14 ô ngang 80×80, gốc ô 48×48 ở (16,32), neo chân (40,76). Khi nạp vào game dùng lọc Pixelated. Khung đánh số từ 0.

| Khung | Hoạt động |
| --- | --- |
| 0–2 | Đứng, thở, chớp mắt |
| 3–10 | Chạy 8 hình/giây, pha bay ở 6 và 10 |
| 11–13 | Giảm tốc trong 375 ms rồi trở về đứng |

Atlas.png và từng tệp layers dùng ô gốc 48×48. Mỗi nhóm 5 hàng có thứ tự Plain, M02, F02, Hazel, Onyx. Bốn nhóm lần lượt là người trước, người sau, Elf trước, Elf sau. Chồng ảnh theo thứ tự parts trong Rig.json. Mỗi mục sprites lưu các bộ ba vị trí, độ dài và chỉ số màu. Vị trí bắt đầu từ 0, chỉ số màu và mã lớp bắt đầu từ 1.

## Dựng lại

Chạy tại thư mục này với Node, Rojo 7.4.4 và Lune.

```sh
npm install --ignore-scripts
node build.cjs
rojo build default.project.json -o BaseV2.rbxl
lune run verify.luau
```

Tùy chọn cho máy có bản Ember Reach M02/F02 riêng từ V7.2. Truyền đường dẫn thư mục reach7 có generated.project.json. Nhánh này không có bản sảnh đó. Trong EmberReach-BaseV2.rbxl, chọn Try in camp, đi bằng WASD, chọn Edit để quay lại.

```sh
node camp.cjs PATH_TO_REACH7
rojo build camp.project.json -o EmberReach-BaseV2.rbxl
lune run verify.luau camp
```
