# Voxel Dawn · Base V2

## Hero Custom · chạy bốn hướng và thay đồ (#67 × #68)

### Chết và hồi sinh · Grove solo

Đứng yên và nhấn **K** hoặc chọn **K • REVIVE** để thử. Nhân vật khuỵu xuống, tan thành đốm sáng rồi hiện lại trong vòng sáng. Nhấn K lần nữa hoặc di chuyển để dừng xem thử. Thao tác này không đổi máu. Khi chết thật, nhân vật chỉ hiện lại sau khi Roblox tạo nhân vật mới. Giữ lựa chọn trang phục và vũ khí, hủy phép đang tụ. Bật `ReduceFlashes` để ẩn tia sáng, vòng sáng và hạt trang trí.

### Phản ứng trúng đòn trong camp QA

Nhấn **H** hoặc chạm hình nhân vật trong Wardrobe để xem thử mà không mất máu. Khi Humanoid còn sống và máu giảm, cùng động tác sẽ tự phát. Nhân vật giật nhẹ, khuỵu gối rồi hồi tư thế sau 0,31 giây. Bật `ReduceFlashes` để bỏ nháy đỏ. Lúc Dash ưu tiên tư thế lướt, trên không giữ dáng chân rơi. Thử khi cầm Rifle và Staff để kiểm tra vị trí tay. Hiệu ứng chỉ chạy trên máy người chơi, giữ nguyên vị trí thật, sát thương và thời gian hồi.

### Rơi và tiếp đất trong camp QA

Thêm `5.6 --fall-qa` sau thư mục đầu ra khi chạy `studio68.cjs` với camp M02/F02 để tạo bục thử ở sảnh và Arena. Nhấn **B** hoặc chọn **BỤC THỬ** trên Wardrobe để trở lại bục của khu hiện tại. Giữ **D** để đi khỏi mép. Bản dựng thường không có bục.

Nhảy chủ động và tự nhảy đều tắt. Khi rơi, chân co rồi duỗi theo tốc độ rơi. Khi chân có điểm tựa trở lại, nhân vật khuỵu gối theo lực đáp. Bậc thấp chỉ nhún nhẹ. Cú rơi mạnh tạo một đợt bụi hai bên chân. Thử Shift trái hoặc nút Dash lúc đang rơi rồi nhấn lại ngay khi đáp. Lần nhấn trên không phải bị bỏ qua, không xếp hàng và không tính hồi chiêu.

### Dash trong camp QA

Giữ WASD và nhấn Shift trái. Khi đứng yên, Dash lấy hướng của HumanoidRootPart. Thử ngắm ngược chiều, bật hoặc cất Rifle và Staff bằng 6/7. Thanh chữ dưới Wardrobe báo khi hồi xong. Tốc độ, thời gian và hồi chiêu lấy từ GameConfig của repo. Camp thử riêng dùng vận tốc ngang như TopDownCamera, giữ vận tốc dọc. Không chạy thêm module này trong game chính.

Ba bóng lưu tư thế tại vị trí thực trên đường lướt. ReduceFlashes tắt bóng. Bụi chỉ phát khi có mặt đất lúc bắt đầu và kết thúc. Đây là bản thử solo, chưa thêm bất tử, sát thương hay đồng bộ P2.

Phúc xem giúp độ rõ của nhân vật khi bóng chồng lên nhau, bụi lúc tiếp đất và hướng ngắm khi lướt ngược nhé. Trong Studio solo đã thử lướt tay trống, Rifle, Staff và bấm lại khi đang hồi. Sau khi giới hạn độ nghiêng Rifle, hai lượt trái/phải đều giữ đầu nòng trong ô 64×64, ghi nhận 3 bóng và 14 hạt bụi mỗi lượt trên nền phẳng, không còn hiệu ứng sau khi tan. Clip 9e12bd2 bên dưới có trước bản Dash.

### Đứng yên · cần Phúc xem nhịp thở và chớp mắt

![Các khung đứng yên trong Studio phóng 3×](review/Idle-3x.png)

Hai hàng đầu lần lượt là mở mắt, khép nửa và nhắm mắt. Hàng cuối kiểm tra trượng khi nhìn trái và quay lưng. Ảnh ghép từ pixel trong Studio solo. Vai nâng trước đầu, biên độ 1 px, chu kỳ 3,8 giây. Mỗi lần chớp kéo dài 0,18 giây. Khi chạy hoặc ngắm, nhân vật trở về tư thế hoạt động ngay.

Đã kiểm tra chân đứng yên và mốc vũ khí theo nhịp thở trong các mẫu tay trống, Rifle và Staff. Phúc xem giúp mắt ở góc ngang có tự nhiên và vai có giật khi chuyển từ thở sang ngắm không nhé. Clip bên dưới quay trước khi thêm hoạt ảnh đứng yên.

[Clip Studio solo · 9e12bd2](review/Studio-9e12bd2.mp4) — Chạy trái bắn phải, đổi áo và váy, chuyển sang trượng, chạy phải ngắm trái rồi quay Bắc. Quay trực tiếp trong Play ở camp M02/F02, không âm thanh.

**Studio solo · Rifle và Dawnroot Staff** — Chọn 6 hoặc 7 để đổi vũ khí, bấm lại để cất. Giữ chuột phải để ngắm. Giữ chuột trái để bắn Rifle liên tục hoặc giữ 0,28 giây để phóng một hạt phép. Nhả sớm để hủy. Bấm lại cho mỗi lần thi triển. Chỉ mô phỏng phía client, không đổi combat, đạn, sát thương hoặc tốc độ game. Bia sân tập hoạt động riêng.

![Rifle và trượng ở hướng E/N trên hai nền](review/Weapons-contrast.png)

Mỗi nền có bốn hàng Rifle E, Rifle N, Staff E, Staff N. Bốn cột đầu so tư thế đứng, bốn cột cuối lấy mẫu chân chạy. Cột 3 của trượng là thi triển F05, cột 4 là hủy F02. [Ảnh trong suốt 1×](review/Weapons-1x.png) và các file *-clean-*.png do rifle-check.cjs dựng từ dữ liệu Studio. Đây là ảnh ghép kiểm tra, không phải ảnh chụp Play.

| Vũ khí | Hướng | HandGrip | Tay phụ | EmissionOrigin |
|---|---|---|---|---|
| Rifle | E | 32,41 | 46,38 | 58,36 |
| Rifle | N | 47,41 | 51,28 | 55,16 |
| Staff | E | 29,42 | 41,42 | 52,42 |
| Staff | N | 39,42 | 45,32 | 52,23 |

Khi thử trượng, giữ ngắm sang phải và chạy sang trái. Hai tay phải bám cán khi kéo trượng về, đẩy ra phóng hạt và hạ xuống. Nhả trước 0,28 giây để kiểm tra cả hai tay hạ cùng trượng và không phóng hạt.

Điểm ngắm tĩnh trong ô 64×64, gốc trên trái, đếm từ 0. Khi chạy, mốc cộng nhịp thân và lật theo hướng ngắm. Ảnh Gemini trong AnhVuKhi giữ nguyên để đối chiếu. Lấy màu từ vùng vũ khí hướng E, ngưỡng alpha >160, bỏ vùng ngoài, xoay quanh tay cầm. Hướng N dùng góc chiếu lệch vai để tránh tóc. Ảnh toàn thân, khung giật và hủy chỉ làm mẫu tư thế. Tay và áo được dựng riêng trên Hero #68. Lõi gắn với trượng, hạt bay độc lập. Còn cần duyệt độ ngắn của góc N và nhịp đổi góc khi vượt 35°.

Đã thử Play solo trong camp M02/F02 với tốc độ QA 5,6 studs/s. Ghi nhận chạy trái phóng phép sang phải, nhả sớm không tăng số phát, đổi áo/váy/giày khi ngắm và chuyển Rifle bắn lên khi đang chạy. Chưa thử P2, mobile, màu đội hay Grove. Chưa ghép vào game chính.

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

Tham số cuối tùy chọn của `studio68.cjs` sau thư mục xuất là tốc độ spawn QA (mặc định 5,6 studs/s). Dùng `inherit` để giữ nguyên thiết lập của map. Renderer không ghi WalkSpeed. Tốc độ QA mặc định chưa được xác nhận là tốc độ của Grove.

### Kiểm tra chân trụ trong Studio

Chạy [plant-trace.luau](plant-trace.luau) trong Command Bar phía client khi mặc váy và giày, tắt súng. Chạy ngang phải/trái, lên/xuống, đổi chéo SD sang WA, dừng rồi chạy lại trong 12 giây trên mặt phẳng. Đọc `workspace:GetAttribute("FootLog")`. Mỗi mẫu cách nhau bằng dấu chấm phẩy. Script chỉ dùng để đo thủ công.

Với mỗi đoạn liên tục cùng hướng nhìn và chân trụ có ít nhất 3 mẫu, lấy khoảng cách lớn nhất giữa hai vị trí trung điểm hàng đế giày. Tọa độ tính bằng pixel sprite, cộng X và Z của root nhân 64/5,6 và chiếu Z thêm hệ số 75/√(75²+58²) theo camera camp. So sánh cùng quỹ đạo trước và sau khi cộng PlantX/Y. Phép đo không bao gồm lúc đổi chân, khung bay hay bước qua địa hình dốc.

Studio solo 5,6 studs/s, 721 mẫu trong 12,015 giây, 16 lần chuyển 16→1. Trên 35 đoạn, trung vị giảm từ 1,87 xuống 0,86 px, lớn nhất từ 6,08 xuống 0,96 px. Cả 297 mẫu trụ đều có ít nhất một pixel trùng màu đế ở vị trí dự kiến trên ảnh ghép. Kiểm tra màu không phân biệt được hai lớp cùng màu. Lấy mẫu lại ở 30 Hz cho trung vị 0,69 px trên 32 đoạn. Chưa chạy Studio khóa ở 30 FPS hay thử hai người.

### Đã kiểm tra

- Studio solo trên sảnh M02/F02 cục bộ ghi nhận đủ 16 frame mỗi hướng, đứng yên ở frame 17. Đã đổi giày và áo khi chạy lên, mặc lại áo, váy và giày khi chạy xuống.
- Sảnh gốc từ #36 đã build bằng Rojo từ nguồn Git, cho dữ liệu nhân vật trùng từng byte với bản Studio trên. Chưa Play riêng bản sảnh gốc này.
- Nhân vật 64×64, mốc chân y=62, chiều rộng 5,6 studs. Một vòng 32 px theo quãng đường tương ứng 2,8 studs. Ở 5,6 studs/s một vòng dài 0,5 giây. Mô phỏng khớp trong [handoff](HERO_CUSTOM_HANDOFF.md) dùng nhịp khác. Chưa có clip A/B, đồng bộ trang phục nhiều người hoặc kiểm tra trên điện thoại. Chỉ dùng nội bộ.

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
