# Voxel Dawn — Story Bible (`Đêm Không Hồi Kết & Lời Nói Dối Sau Bình Minh`)

> **Tuyên ngôn:** *"Mặt Trời không bị đánh cắp. Mặt Trời đang bị giam — và những con Boss chính là kẻ giữ chìa khóa."*

---

## 1. Triết lý thiết kế: Mạch truyện cố định & "Chất lượng > Số lượng"

Từ phiên bản **v0.1**, *Voxel Dawn* không mở rộng theo kiểu nhét thêm nhiều chế độ/Boss rời rạc, mà vận hành trên **một mạch truyện cố định gồm 3 Hồi — 3 Boss lớn**.

- **Chất lượng > Số lượng:** Trước khi thiết kế code hay sprite cho Boss thứ 2, **Hồi I (`Crimson Warden`)** phải đạt trọn vẹn 6 cổng nghiệm thu về ngoại hình, màn xuất hiện `1.8s`, animation chiến đấu, Phase 2, âm thanh và khoảnh khắc kết thúc (xem [docs/BOSS_01_CRIMSON_WARDEN.md](BOSS_01_CRIMSON_WARDEN.md)).
- **Không đập lại nền kỹ thuật:** Mọi yếu tố cốt truyện bám sát những cơ chế đã có trên `main` (`Dawn Beacons`, `Diamonds ◆`, `Fatebound`, `Walker`, `Runner`, `Crimson Warden`, `Blood Moon`, chu kỳ Đêm → Bình minh).
- **Đồng bộ quyền sở hữu Gói A / Gói B:** Gói A giữ bối cảnh thế giới, quái, Boss và nghi lễ `Dawn Beacons`. Gói B đồng sáng tác lore ngắn (1 dòng) cho `Hero`, 3 Class (`Marksman`, `Engineer`, `MechGunner`), vũ khí và `Fatebound`.

---

## 2. Nền tảng Deep Research (Thần thoại Tâm linh & Kể chuyện Bí ẩn)

> **Nguyên tắc học thuật:** Tách biệt rõ **tư liệu thần thoại / phương pháp thiết kế có thật** khỏi **tổng hợp hư cấu gốc của *Voxel Dawn***.

### 2.1. Cảm hứng thần thoại & nghi lễ gọi sáng xuyên văn hóa

| Truyền thống / Hình tượng | Chi tiết có thật được đối chiếu | Chuyển hóa gốc trong *Voxel Dawn* |
| :--- | :--- | :--- |
| **Ấn Độ (Hindu) — *Rahu* (La Hầu)** | Thực thể bị chém đầu sau khi uống *amrita*; đầu bất tử đuổi nuốt Mặt Trời/Mặt Trăng nhưng ánh sáng vẫn thoát ra qua vết cắt cổ. | Hình tượng **Nhật Thực Hai Mặt** của Boss cuối Hồi III (`SOL-RAHUL`) và vết nứt trên đĩa Mặt Trời khi Bình minh lóe sáng. |
| **Việt Nam & Đông Á — *Thiên Cẩu / Gấu ăn trăng* & Trống đồng Đông Sơn** | Dân gian lý giải nhật thực/nguyệt thực là thú trời nuốt sáng; người xưa đánh trống, đốt lửa để ép bóng tối nhả ánh sáng. Motif *Chim Lạc* & ngôi sao nhiều tia xoay quanh mặt trống đồng Đông Sơn gắn với nghi lễ chu kỳ mặt trời. | Nghi lễ **âm thanh & lửa** khi mở màn Boss (tiếng trống đồng trầm ngân trước `1.8s` intro), họa tiết mặt trời cổ dưới nền `Tế Đàn Nhật Quỹ` và ý tưởng Boss Hồi II (`Ashforged Cantor`). |
| **Ai Cập cổ đại — *Duat* (12 Giờ Đêm)** | Thần Mặt Trời *Ra* phải đi qua 12 tầng bóng tối dưới địa ngục mỗi đêm và chiến đấu với rắn hỗn mang *Apophis* trước khi tái sinh lúc bình minh. | Cấu trúc **sinh tồn qua từng đợt sóng đêm (Waves)** để chạm ngưỡng Bình minh — ánh sáng không tự nhiên đến mà phải được giữ qua từng canh giờ. |
| **Aztec — *New Fire Ceremony* & *Tzitzimime*** | Khi chu kỳ 52 năm khép lại, mọi bếp lửa bị dập tắt; nếu không thắp được *Ngọn Lửa Mới*, quái tinh tú *Tzitzimime* sẽ trút xuống kéo dài bóng đêm vĩnh viễn. | Vai trò sống còn của **4 `Dawn Beacons` (Tứ Trụ Khai Minh)**: người chơi phải chủ động dùng *Tàn Hỏa* thắp lại trận đồ ánh sáng ở bốn góc tế đàn. |
| **Nhật Bản — *Ama-no-Iwato* (Amaterasu)** | Nữ thần Mặt Trời tự giam mình trong hang đá khiến thế giới chìm trong đêm tối — khủng hoảng ánh sáng bắt nguồn từ bên trong thần giới chứ không chỉ do kẻ thù bên ngoài. | Cú lật (plot twist) lớn nhất của *Voxel Dawn*: Mặt Trời không hoàn toàn bị quái vật bên ngoài nuốt mất, mà bị **giữ lại sau một "Bầu Trời Giả"**. |

### 2.2. Kỹ thuật kể chuyện bí ẩn trong game

| Game tham chiếu | Kỹ thuật kể chuyện đã quan sát | Áp dụng tiết chế cho *Voxel Dawn* (team 2 người) |
| :--- | :--- | :--- |
| ***Hollow Knight*, *Dark Souls*, *Blasphemous*** | Kể chuyện "khảo cổ" / tối giản (*subtractive storytelling*): rải manh mối qua kiến trúc phế tích, mô tả vật phẩm ngắn, và để **chính động tác Boss kể bi kịch của nó** (như động tác *Hollow Knight* tự đâm mình hay cánh tay gãy của *Artorias*). | **Không dùng hộp thoại dài.** Kể chuyện qua hoa văn trên sàn đấu, 1 dòng mô tả trên `Fatebound`/Beacon, **1 câu thoại duy nhất khi Boss xuất hiện**, và Phase 2 lột xác để lộ mâu thuẫn nội tâm của Boss. |
| ***Genshin Impact*, *Honkai: Star Rail*, *Wuthering Waves*** | Mô-típ *"Bầu Trời Giả"* (*False Sky*), bí ẩn thần thánh nhuốm màu bi kịch, màn giới thiệu Boss mang tính sân khấu hóa (ánh sáng, nhịp trống, danh hiệu lớn) và tương phản giữa vẻ đẹp thiêng liêng với sự nứt vỡ. | Giữ **độ cô đọng 1.8s** chuẩn co-op an toàn (không chiếm camera người chơi), nhưng đầu tư mạnh vào **tương phản Đêm xanh tím → Trăng Máu đỏ thẫm → Bình minh vàng nứt vỡ**. |

---

## 3. Thế giới quan & Bí ẩn 2 tầng

### 3.1. Lớp bề nổi (Điều người chơi tin lúc mới vào Hồi I)
Thế giới cổ đại từng sống yên ổn dưới ánh sáng của **Nhật Thần (`Sol-Vael`)** và mạng lưới **Tứ Trụ Khai Minh (`Dawn Beacons`)**. Một đêm nọ, **Huyết Thực (Blood Moon)** đột ngột xé toạc bầu trời, đóng băng thời gian ở canh ba vĩnh viễn. Từ màn sương đỏ, lũ vong hồn tràn vào các tế đàn cổ.

Người chơi thuộc hội **Người Canh Lửa** cuối cùng — mang sứ mệnh gom **Tàn Hỏa (`Diamonds ◆`)**, thắp sáng đủ 4 `Dawn Beacons`, và hạ gục những **Hộ Vệ Tha Hóa** đang chặn đường gọi lại Bình minh.

### 3.2. Lớp sự thật ẩn (Hé lộ dần từ Hồi I → Hồi III, *không nói toạc từ đầu*)
1. **Dấu hiệu lạ #1 (Hồi I):** Trên bệ đá của `Dawn Beacons` khắc **cùng một ấn ký nhật thực nứt đôi** với áo giáp của `Crimson Warden`.
2. **Dấu hiệu lạ #2 (Kết thúc Hồi I):** Khi 4 `Dawn Beacons` bừng sáng gọi Bình minh sau màn `Victory`, vầng sáng vàng rực lên rồi thoáng hiện **một đường nứt mảnh trên vòm trời** như tấm kính.
3. **Sự thật cốt lõi (Hồi II–III):** Nền văn minh cổ đã dùng trận đồ *Khế Ước* trói **Nhật Thần** sau **"Bầu Trời Giả"** để khai thác nguồn sáng bất tận. **Trăng Máu** không phải kẻ xâm lược, mà là **vết thương rỉ máu của Vị Thần đang hấp hối**. Ba con Boss không phải quái vật vô tri — họ là **Tam Sứ Giả cổ xưa**, mỗi người chọn một lời thề bi kịch khác nhau trước sự thật đó.

### 3.3. Bảng ánh xạ Lore ↔ Cơ chế hiện tại (Zero breaking changes)

| Thành phần game hiện tại | Tên / Vai trò trong Lore | Chức năng kể chuyện |
| :--- | :--- | :--- |
| **`Dawn Beacons` (4 trụ góc sân)** | *Tứ Trụ Khai Minh* (lấy cảm hứng từ *Tứ Trấn* & nghi lễ *Lửa Mới*) | Người chơi góp *Tàn Hỏa* thắp sáng 4 góc để lập trận đồ xé màn đêm. |
| **`Diamonds ◆`** | *Tàn Hỏa / Mảnh Nhật Thạch* | Tàn dư ánh sáng còn kẹt trong quái; càng đánh liều trong Blood Moon càng thu được nhiều. |
| **`Fatebound` (`Split`, `Blast`, `Twinfire`, `Vampiric`)** | *Khế Ước Cổ Ấn* | Lời thề của người đi trước đọng trong vũ khí; mỗi mảnh kèm **1 dòng văn bia bí ẩn** *(đồng sáng tác cùng Gói B)*. |
| **`Walker` (xanh rêu — `atlas_walker_nightfiend.png`)** | *Hành Hương Mục Rữa* | Tín đồ cổ mãi đi tìm Mặt Trời đã mất, bị chướng khí màn đêm biến đổi. |
| **`Runner` (bóng đen mắt cam — `atlas_runner_crawler.png`)** | *Kẻ Mất Mắt* | Những kẻ nhìn thẳng vào vết nứt Trăng Máu nên bị bóng tối nuốt gương mặt, chỉ còn ánh lửa cam và móng vuốt. |
| **`Marksman` / `Engineer` / `MechGunner`** *(Gói B xác nhận)* | *Tam Hệ Người Canh Lửa* | Đề xuất khung chung: *Thợ Săn Tàn Ảnh*, *Kỹ Sư Đúc Ấn*, *Cơ Giáp Hợp Khế* (Gói B toàn quyền chỉnh tên & lore 1 dòng). |

---

## 4. Lộ trình 3 Hồi — 3 Boss lớn

| Hồi | Phiên bản | Bối cảnh (Map) | Boss & Danh hiệu | Lời thề & Bản sắc chiến đấu | Trạng thái |
| :---: | :---: | :--- | :--- | :--- | :---: |
| **Hồi I** | **v0.1** | **Tế Đàn Nhật Quỹ** (*The Outer Sundial*) — Phế tích vòng tròn đồng hồ mặt trời cổ, màu đêm xanh tím `#1C2130` | **`CRIMSON WARDEN`**<br>*Kẻ Gác Ngưỡng Huyết Thực* | Nguyên Tư Tế Trưởng thề **chặn mọi kẻ định mở lại Nhật Thực**. Đại liêm lửa đỏ + cột sáng từ trời xuống; Phase 2 nứt giáp lộ tia vàng–đỏ thần lực. | **🎯 Ưu tiên 100% hiện tại** |
| **Hồi II** | **v0.5** | **Đúc Xưởng Trống Đồng Tắt Lửa** (*The Hollow Kiln*) | **`ASHFORGED CANTOR`**<br>*Thợ Đúc Chuông Mù* | Người từng rèn nên `Dawn Beacons` và trống đồng gọi sáng; tự che mắt để không nhìn thấy Bầu Trời Giả. Chiến đấu bằng **sóng âm, chuông nện đất và mưa tro tàn**. | Khung thiết kế |
| **Hồi III** | **v1.0** | **Đỉnh Điện Bầu Trời Vỡ** (*The Sundered Zenith*) | **`SOL-RAHUL`**<br>*Tàn Ảnh Nhật Thực* | Hiện thân bị xé đôi giữa **Vầng Sáng Thần Thánh** và **Bóng Đen Nhật Thực**. Sân đấu luân chuyển giữa *Bình Minh chói lòa* và *Huyết Thực*. | Khung thiết kế |

---

## 5. Kênh kể chuyện ít chữ (Ngân sách vừa sức team 2 người)

Để phù hợp nhịp bắn top-down trên Roblox và khối lượng đồ án, toàn bộ Hồi I chỉ dùng **5 điểm chạm cốt truyện ngắn**:

1. **Hoa văn sàn đấu & ánh sáng (0 chữ):** Vòng đồng hồ mặt trời cổ dưới nền, 4 `Dawn Beacons` ở bốn góc, chuyển sắc Đêm xanh tím → Trăng Máu → Bình minh vàng.
2. **Màn giới thiệu Boss (1 câu duy nhất, ≤ 18 từ):** Hiện trong cửa sổ `1.0s–1.8s` của `Boss Intro`, không chặn điều khiển người chơi.
3. **Chuyển Phase 2 (1 câu duy nhất, ≤ 10 từ):** Hiện ngắn khi mắt Boss chuyển vàng–đỏ `RGB(255, 224, 64)`.
4. **Dòng mô tả vật phẩm (1 dòng/mảnh):** Đặt trên `Fatebound` / `Beacon` Tooltip *(cùng Gói B biên tập)*.
5. **Kết thúc Hồi I (hình ảnh gợi mở, 0 giải thích dài):** Khi `Victory`, cả 4 `Dawn Beacons` bùng lửa vàng đón bình minh, kèm 1 đường nứt nhật thực thoáng qua trên vầng sáng để khơi tò mò sang Hồi II.

---

## 6. Nguồn tham khảo đối chiếu

- **Rahu (Hindu mythology):** [Encyclopaedia Britannica — Rahu](https://www.britannica.com/topic/Rahu)
- **Thiên Cẩu / Gấu ăn trăng & trống đồng Đông Sơn:** Tư liệu dân gian Việt Nam & Bảo tàng Lịch sử Quốc gia (motif mặt trời, chim Lạc, nghi lễ cầu mùa/gọi sáng trên mặt trống đồng).
- **Egyptian Duat & Ra vs Apophis:** World History Encyclopedia / truyền thuyết 12 giờ đêm (*Book of Gates* / *Amduat*).
- **Aztec New Fire Ceremony (*Xiuhmolpilli*):** [Encyclopaedia Britannica — New Fire ceremony](https://www.britannica.com/topic/New-Fire-ceremony)
- **Amaterasu & *Ama-no-Iwato*:** Thần thoại Shinto Nhật Bản (*Kojiki* / *Nihon Shoki*).
- **Kể chuyện khảo cổ & sân khấu hóa Boss:** *Hollow Knight* (Team Cherry), *Dark Souls* (FromSoftware), *Blasphemous* (The Game Kitchen), *Genshin Impact* & *Honkai: Star Rail* (HoYoverse), *Wuthering Waves* (Kuro Games).
