# Voxel Dawn · Base V2

## Hero Custom · chạy bốn hướng và thay đồ (#67 × #68)

**Thử cầm súng trong Studio** — Bật sẵn Rifle. Phím 6 hoặc nút Rifle chuyển giữa cầm súng và tay trống, giữ quãng đường đã chạy. Dùng ảnh rifle.png của Marksman trong repo. Grip, tay đỡ và đầu nòng cùng đổi hướng với súng. Khi chạy lên, thân và ba lô che phần giữa súng. Giữ chuột phải để ngắm theo con trỏ. Bấm hoặc giữ chuột trái để xem phát bắn, giật súng, chớp đầu nòng và đường đạn khi chạy. Đây là hoạt ảnh phía client, chưa có va chạm, sát thương theo con trỏ hay đồng bộ sang máy khác. Tương tác bia trong sân tập vẫn hoạt động riêng. Bản HTML và các ảnh bên dưới vẫn là đối chứng tay trống.

Sau khi dựng bản Studio, chạy `node prototypes/base-v2/rifle-check.cjs build/hero68` để kiểm tra điểm gắn trên 51 tư thế và xuất Rifle-1x.png cùng Rifle-poses.png. Trong Studio solo trên bản M02/F02, đã ghi nhận 16 frame cầm súng mỗi hướng, thử cất/rút khi chạy ngang và thay áo, ba lô khi chạy dọc.

Phúc xem giúp nhịp chuyển giữa chạy ngang và chạy dọc, chân phía xa khi bật váy, vị trí giày lúc tiếp đất và tay áo có che tay quá nhiều không nhé. Bản thử riêng cho Studio solo, chưa thay Base V2 trong game. Dùng ảnh gốc của Phúc ở #68, tách lớp và dựng 16 tư thế theo từng góc. Trái và phải dùng chung bộ ngang lật hình. Hai hàng trước và sau cho thấy dáng mặc và tháo đồ.

![Chạy xuống](review/front-16.png)
![Chạy lên](review/back-16.png)
![Chạy ngang](review/Outfit-16.png)

### Dựng bản thử

Từ gốc nhánh #67, dùng Node.js, npm, Git và Rojo trên PATH. Hai worktree dưới đây chỉ cung cấp nguồn cho build. Giữ chúng và thư mục đầu ra trên cùng ổ đĩa.

```sh
git fetch origin refs/pull/68/head refs/pull/36/head
git worktree add --detach ../hero68-art a9761f9103a80f14fe9945c97043cd6650b003eb
git worktree add --detach ../hero68-camp cc1274d5e5ae1d2d24dba3bd15b90a0f1a9aa65d
npm --prefix ../hero68-camp/prototypes/reach7 ci
npm --prefix ../hero68-camp/prototypes/reach7 run build
npm --prefix prototypes/base-v2 install --no-package-lock
node prototypes/base-v2/studio68.cjs ../hero68-art/prototypes/hero-custom-reference/art ../hero68-camp/prototypes/reach7 build/hero68
```

Mở `build/hero68/EmberReach-Hero68.rbxl` trong Studio, bấm Play. W chạy lên, S xuống, A/D ngang. Giữ phím di chuyển khi bấm 1 tóc, 2 hoodie, 3 váy, 4 giày, 5 ba lô hoặc bấm Wardrobe. Thử đảo chiều, chạy chéo, dừng và chạy lại. Bản HTML trong thư mục build chỉ xem được góc ngang.

### Đã kiểm tra

- Studio solo trên sảnh M02/F02 cục bộ ghi nhận đủ 16 frame mỗi hướng, đứng yên ở frame 17. Đã đổi giày và áo khi chạy lên, mặc lại áo, váy và giày khi chạy xuống.
- Sảnh gốc từ #36 đã build bằng Rojo từ nguồn Git, cho dữ liệu nhân vật trùng từng byte với bản Studio trên. Chưa Play riêng bản sảnh gốc này.
- Nhân vật 64×64, mốc chân y=62, chiều rộng 5,6 studs. Một vòng 32 px theo quãng đường tương ứng 2,8 studs. Ở 5,6 studs/s một vòng dài 0,5 giây. Mô phỏng khớp trong [handoff](HERO_CUSTOM_HANDOFF.md) dùng nhịp khác, chưa đo độ trượt thật trong Studio. Chưa có clip A/B, súng, đồng bộ trang phục nhiều người hoặc kiểm tra trên điện thoại. Chỉ dùng nội bộ.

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
