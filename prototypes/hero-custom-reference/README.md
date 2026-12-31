# Hero Custom · bàn giao mẫu của Phúc cho Gói B

Đối chiếu với #67 trước khi sản xuất trang phục. Đề xuất giữ mặt, tóc bob và bảng màu của mẫu này, thử trên nhịp chạy của B. Chưa chốt thay Base V2. Không trộn hai bộ frame trực tiếp.

![Lớp trang phục và sáu dáng chạy](review/preview_hero_layers.png)

## Cách xem

Mở [review.html](review.html) từ thư mục đã tải về, giữ nguyên art/. Xem ở 1× và 4×, Pause rồi Next. Bật riêng shoes socks, sau đó top hoodie. Vạch đỏ là mốc y=62. Bản xem mô phỏng lớp tĩnh, cố ý hiện giày và không thêm tint, bob hay bóng Studio. Offset chép từ [hero_meta.json](art/hero_meta.json). Nếu thay offset nhớ cập nhật cả viewer.

![NB bên trái, Veo giữa, chớp mắt bên phải](review/anim_base_run_vs_veo.gif)

[Ảnh Studio NB](review/anim_qa_1_nb_sheet.jpg) · [Ảnh Studio Veo](review/anim_qa_2_veo.jpg) · [So sánh frame lẻ](review/anim_compare_grid.png)

## Phản biện và hướng sửa

- Tóc và mặt đọc rõ ở kích thước nhỏ. Mẫu mặc đồ đầy đặn hơn dáng tay trống. Mặt ba phần tư giúp giữ nguyên biểu cảm khi chạy ngang. Giữ phần này làm tham chiếu. Cần xem mắt và bàn tay còn tách được ở nền Blood Moon.
- NB có sải chân rõ ở 1 và 4, nhưng 2 và 5 rất giống nhau. Ở 6, chân phía trước co thành mẩu nhỏ sát quần. So 3 và 6, cùng được QA coi là bật lên nhưng đỉnh đầu lần lượt y=2 và y=9. Chênh 7 px trên khung 64 px. Đáy alpha của cả sáu đều dừng ở hàng 61. Chưa đủ căn cứ gọi đây là bật nhảy tự nhiên. Sửa cặp 3/6 và làm rõ gót xa trước khi thêm frame. Đừng kéo giãn từng ảnh để khớp chiều cao.
- Veo 1 gần dáng đứng, làm đứt nhịp. Giữ để đối chiếu. Clip local có nhãn Veo và chạy tại chỗ ở các thời điểm đã xem. Chưa dùng nó để kết luận NB không trượt chân.
- QA ẩn giày khi chạy ngang, áo và quần dùng độ lệch đầu cộng 2 px. Tay áo tĩnh không theo khuỷu. Trang phục của người chơi khác mặc định tắt trong QA. Chưa đủ điều kiện nhân rộng sang tủ đồ co-op.
- Idle nghiêng và blink có đáy alpha lệch 1 px. Giữ nguyên thân khi chớp, chỉ đổi vùng mắt. Hướng trước/sau mới có dáng tĩnh.

## Một lượt thử tiếp theo cho B

1. Dùng một chu kỳ chung cho mọi bộ đồ. Chốt điểm chân trụ, hông, vai, đầu và bàn tay theo từng pose. Gắn tóc vào đầu, áo vào vai, quần vào hông, giày theo từng chân. Dùng lớp tay trước/sau hoặc biến thể theo pose khi tay che áo. Không xuất lại toàn bộ nhân vật cho từng tổ hợp đồ.
2. Bộ nguồn 64×64, chiều cao mục tiêu 56 px, footY=62. Nếu thử trên canvas 80×80, căn theo chân và so chiều cao cơ thể thực trong Camp trước khi đổi scale. Giữ WeaponMount và Muzzle riêng, kiểm tra khi FlipX.
3. Gửi chung một clip 1× ở Camp và Arena. Chạy qua đường gạch, dừng, đổi hướng, thay áo và giày giữa bước, cầm súng rồi bỏ súng. Kiểm tra cả góc nhìn client thứ hai. Đạt khi không mất giày, không reset bước, chân trụ không trượt rõ, báng không rời tay, tia đạn đúng nòng. Thử ngang ổn rồi mới nhân sang Front/Back, Dash và Hit.

Nguồn do Phúc cung cấp từ Hero Custom QA, gồm PNG đã xử lý từ Nano Banana và Veo, ảnh Studio và GIF so sánh. 31 PNG trong art/ gồm 3 base, 15 lớp đồ, 1 blink và 12 frame chạy. Bàn giao nội bộ để thử nghiệm, chưa xác nhận quyền phát hành lại ngoài dự án. Không kèm video thô, place hoặc thay đổi runtime.

[Bộ prompt Gemini và cách so 8, 16, 24 tư thế](GEMINI_MOTION.md)
