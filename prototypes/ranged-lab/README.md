# Hero Lab V4 · Vũ khí tầm xa

**Gửi Minh Anh · #67 và #68.** Phúc xác nhận phạm vi vũ khí tầm xa có thể bao gồm phép thuật. Chỉ Voxel Rifle và Pixel Shotgun đang có thông số trong [Weapons.luau](../../src/shared/Config/Weapons.luau). Mười mẫu khác là concept. Chưa chốt class nào dùng được món nào.

Tải [Hero-Banana.html](Hero-Banana.html) bằng **Download raw file**, mở offline, chọn vũ khí → động tác → hướng → khung. Mỗi lần gửi Gemini một prompt và đúng ảnh A/B/C nêu trong ô hướng dẫn. [12 mẫu gốc](Weapons.txt) và [12 khung thử](Pilot.txt) đọc được ngay trên GitHub. Pilot là các điểm kiểm tra, cần duyệt mẫu gốc và góc tương ứng trước khi tạo tư thế.

## Thử ít ảnh trước

1. Dùng Rifle làm đối chứng. Duyệt cạnh E, grip và mặt ở cỡ 1×. Thử thêm hướng N để kiểm tra lớp sau tóc. Không lấy màu đồng đội phủ lên da.
2. Làm Dawnroot Staff trước với mẫu gốc, góc E, ngắm, F05 thi triển, hủy, một hạt phép riêng. Bàn tay mở dẫn phép, hạt sáng neo vào đầu trượng. Nếu tay và đầu trượng tách nhau khi xoay, sửa neo trước khi tăng frame.
3. Thử cung giữ rồi hạ dây, sách đang phát tia bị Dash ngắt, đĩa bị đổi trang bị khi còn bay. Chỉ mở đủ 8 hướng sau khi mẫu đọc rõ. Lưu một PNG mỗi lần. Không dùng ảnh đã lỗi làm tham chiếu kế tiếp.

## Nghiên cứu và đề xuất cho B

| Bằng chứng | Ứng dụng đề xuất trong Emberfall | Dấu hiệu lỗi |
|---|---|---|
| [Capcom · Bow](https://game.capcom.com/manual/MH_Gen/en-UK/page-123.html) tách thời gian kéo cung, di chuyển và nhả | Cung giữ được tư thế căng. F06 là nhả trong mẫu, có nhánh hạ dây riêng | Chỉ giữ ngắm mà tên đã bay hoặc tay kéo xuyên mắt |
| [Warframe · Glaive](https://forums.warframe.com/topic/1234487-glaive-revisit-workshop/) mô tả thu hồi và ném tiếp khi vũ khí trở về | Đĩa F04 rời tay, khi bay chỉ có một bản ngoài thế giới. Chỉ hiện trên tay lại lúc bắt | Hai đĩa cùng hiện, tay trống còn phát đòn |
| [Dead Cells · Update 26](https://dead-cells.com/patchnotes/26) ghi nhận trường hợp mất lượt dùng khi boomerang bị hủy | Test đĩa biến mất, đổi món, chết, Replay. Callback cũ không được trả đĩa sang lượt mới | Kẹt tay trống hoặc hoàn hai lần |
| [Godot · Discrete Carry](https://docs.godotengine.org/en/latest/classes/class_animationnodeblendspace2d.html) cho phép chuyển animation rời rạc và giữ tiến độ | Dùng nguyên tắc này cho sprite, giữ pha chân theo quãng đường khi đổi hướng, đổi áo hay đổi cách ngắm | Quay mặt làm bước chạy về F01 |
| [Roblox · ImageLabel](https://create.roblox.com/docs/ui/labels) hướng dẫn Pixelated khi phóng pixel art | So ảnh 1× và camera thật. Tách lỗi lọc hình khỏi lỗi neo | Cạnh mờ, điểm phát rung khi đổi hướng |
| [Google · Nano Banana](https://blog.google/innovation-and-ai/models-and-research/gemini-models/nano-banana-3/) nêu cách dùng nhiều ảnh tham chiếu giữ phong cách | Chỉ dùng kỹ thuật này nếu bản đang dùng hỗ trợ. Khóa A là dáng, B là vũ khí, C là mốc phụ. So lại alpha, kích thước và đăng ký điểm neo thủ công | Lẫn trang phục hoặc đổi tỉ lệ qua từng khung |

## Hợp đồng hình ảnh đề xuất

- Giữ HandGrip và SupportHand nếu cần. Đề xuất một điểm phát chung gọi là EmissionOrigin trong dữ liệu art. Muzzle hiện tại của súng chỉ ánh xạ vào điểm đó, không đổi API hoặc vị trí tính sát thương. Khi lật pixel có chỉ số 0 đến W−1 dùng x mới = W−1−x. Đo lại neo trên các góc vẽ riêng.
- Tách lớp tay xa, thân và trang phục, vật cầm, tay gần. Hướng N thử che vật sau vai. Tách hiệu ứng tại điểm phát, đường bay, chỗ tách Split và điểm trúng. Sách mở tia F03 rồi lặp giữ, cắt ngay khi mất mục tiêu. Thân tia dùng đoạn giữa ghép lặp, hai đầu xử lý riêng. Low có thể bớt bụi, vẫn thấy điểm phát và nguy hiểm.
- Thời điểm hình trong Lab chỉ để so dáng. Rifle 125 ms/phát, Shotgun 625 ms/phát. Không phát mỗi frame một viên. Khi chạy và ngắm khác hướng, Lab dùng vòng chân minh họa 500 ms. Runtime cần giữ pha thực tế. Hủy trước khi nhả không sinh đòn. Sau khi nhả, số phận projectile do gameplay quyết định.
- 64×64 là nguồn #68, 96×96 là ảnh ghép có đệm, 80×80 là khung đối chiếu #67. Chưa chốt đổi tỷ lệ. [Ghi chú B](https://github.com/Phuchello/voxel-dawn/blob/af3291c7ca6e7c55962bad33a92642382443112b/prototypes/base-v2/HERO_CUSTOM_HANDOFF.md) ghi base chạm hàng 62, RUN hàng 61. Đánh dấu đế chân trụ thực, đừng căn theo đáy áo. Không đổi WalkSpeed để khớp art.
- Ví dụ bộ nhớ RGBA thô cho 12 món × 8 hướng × 16 tư thế × 96² × 4 byte là 54 MiB cho một bộ đồ. Nếu chỉ có 12 × 8 ảnh vật cầm tĩnh 64² × 4 byte thì riêng lớp này là 1,5 MiB. Đây là hai khoản khác phạm vi, chưa tính tay, dây cung, atlas, VFX hay bộ nhớ GPU. Dùng lại pha chân, tránh nhân toàn bộ cơ thể theo trang bị.

## Bàn giao một lượt

Chị Minh Anh giúp đối chiếu Rifle và Staff trên cùng một nhân vật. Gửi chung một lượt có SHA, PNG 1×, clip đi ngang ngắm ngược rồi đổi áo/giày, điểm phát E/N, khung lỗi nếu có và nhận xét. Nếu chỉ có mockup, ghi rõ. Chưa cần gen cả thư viện, đổi #67 hay sửa production.

Chạy lại bằng Node từ repo có commit #67 af3291c và art #68. Nếu thiếu commit, fetch nhánh feat/goi-b-base-v2-classic-run. Chạy node prototypes/ranged-lab/build.cjs để tái tạo HTML và TXT. Kiểm tra dùng DOM giả lập, duyệt 12 món × 40 mục × 8 hướng cùng các khung, có lặp hướng chung. Chưa kiểm chứng ảnh sinh, trình duyệt thật, Studio hoặc thiết bị di động.
