# A-005 · Góp ý mỹ thuật từ Gói B

- **Loại** — Phản hồi thiết kế v1 của [Gói A](https://github.com/Phuchello/voxel-dawn/blob/17e176c5/docs/agents/topics/A-005-asset-kit/A.md)
- **Tham chiếu** — art/voxel-asset-kit tại 21f640f, main tại 3ef90f1
- **Trạng thái** — Đề xuất của B. Chờ chủ dự án và A chọn sau khi xem mẫu. Chưa nhập hoặc đánh giá trực tiếp trong Studio.

## Nếu nhìn từ camera thật, người chơi cần thấy gì?

Trong Blood Moon, người chơi phải tìm được Hero của mình, biết nòng súng quay về đâu và nhận ra vòng cảnh báo dù nhiều quái cùng chớp trắng. Dùng tình huống đó để chọn mẫu.

## Bốn phản hồi

1. **Nguồn tài nguyên** — B nghiêng về phương án lai. Dùng OBJ của A để thử tỉ lệ và hình khối sớm. Giữ thiết kế riêng cho Hero, Boss, vũ khí, Turret và Beacon. Chỉ bù phần phụ còn thiếu bằng gói ngoài sau khi kiểm tra giấy phép từng gói và ghi nguồn. Tránh thay đồng loạt model, âm thanh và ánh sáng trong một lượt so sánh.
2. **Màu và tỉ lệ** — B đề xuất dùng chung palette 128×128 ô 8×8, hướng trước −Z và kích thước stud theo ASSET_PIPELINE. Phân biệt Hero bằng hình nhìn từ mái đầu và vai. Giữ vùng đỏ đặc cho nguy hiểm. Trước khi ghép, đối chiếu mốc đáy Y=0 của OBJ với điểm đặt Root trong game để tránh nhân vật nổi hoặc chìm.
3. **Mắt và nòng súng** — Một mesh đủ để so kích thước. Với mẫu nghiệm thu, thử tách mắt Boss trước và kiểm tra IsEye khi chớp trắng. Nếu nhập GLB vẫn gộp mắt, thử phần mắt riêng gắn vào thân. Kiểm tra trực tiếp trong Studio trước khi nhân quy trình sang Walker và Runner. B cần WeaponMount, Muzzle và nòng trụ xoay độc lập. Không mặc định file xuất đã có đúng điểm gắn.
4. **Âm thanh** — Giữ bốn WAV của A cho lượt nghe thử. So cùng âm lượng trong cảnh bắn liên tục khi Boss chuẩn bị Slam. Nếu mất tín hiệu cảnh báo, thử giảm tiếng súng hoặc đổi âm sắc trước khi thay cả bộ.

## Hướng nguồn Gói B

Đề xuất phác sáu model bằng Blockbench, giữ nguồn bbmodel và PNG. Dùng thử mẫu sinh tự động nếu cần đối chiếu tỉ lệ. Icon pixel tự vẽ theo hình khối model, SFX ngắn tự tạo hoặc lấy từ nguồn có giấy phép phù hợp. Đây là lựa chọn đề nghị, chưa chốt hay tạo tài nguyên.

## Cách thử sau khi được duyệt

Đặt Marksman và Rifle cạnh Walker, Beacon và thùng. So một ảnh ban đêm với một ảnh Blood Moon ở cùng góc camera. Tiếp đó thử chớp trắng, kiểm tra mắt, điểm phát đạn và vùng đỏ khi hai Hero đứng cạnh nhau. Ghi lỗi cụ thể trước khi chọn định dạng cuối. Chưa có kết quả thử.
