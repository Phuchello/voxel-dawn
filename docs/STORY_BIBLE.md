# Voxel Dawn — Story Bible (`Đêm Không Hồi Kết & Lời Nói Dối Sau Bình Minh`)

> **Trục cảm xúc xuyên suốt:** *"Người chơi chiến đấu để mang Bình Minh trở lại. Càng tiến gần chiến thắng, họ càng có lý do để nghi ngờ điều mình đang làm."*

---

## 1. Triết lý thiết kế: Mạch truyện cố định & "Chất lượng > Số lượng"

Từ phiên bản **v0.1**, *Voxel Dawn* vận hành trên **một mạch truyện cố định gồm 3 Hồi — 3 Boss lớn** thay vì ghép các cơ chế rời rạc.

- **Chất lượng > Số lượng:** Trước khi dựng code hay sprite cho Boss thứ 2, **Hồi I (`CRIMSON WARDEN`)** phải vượt qua đủ **6 cổng nghiệm thu** trong Roblox Studio (xem [docs/BOSS_01_CRIMSON_WARDEN.md](BOSS_01_CRIMSON_WARDEN.md)).
- **Khớp thực tế gameplay v0.1:** Không ép thay đổi kinh tế `Diamonds ◆` hoặc phá API đang dùng của Gói B (`WavePhase`). Mọi yếu tố cốt truyện bám sát code hiện hành trên `main`.
- **Đồng bộ quyền sở hữu Gói A / Gói B:** Gói A phụ trách thế giới, quái, Boss và nghi lễ `Dawn Beacons`. Gói B đồng sáng tác lore ngắn (1 dòng) cho `Hero`, 3 Class (`Marksman`, `Engineer`, `MechGunner`), vũ khí và `Fatebound`.

---

## 2. Nền tảng Deep Research (Tư liệu thần thoại & Tham chiếu thiết kế)

> **Nguyên tắc học thuật:** Tách biệt rõ **(a) tư liệu thần thoại / hiện vật có nguồn gốc trực tiếp**, **(b) tham chiếu thiết kế game định tính**, và **(c) phần tổng hợp hư cấu gốc của *Voxel Dawn***.

### 2.1. Tư liệu thần thoại & nghi lễ ánh sáng xuyên văn hóa

| Truyền thống / Hiện vật | Ghi nhận từ tư liệu gốc | Chuyển hóa hư cấu trong *Voxel Dawn* |
| :--- | :--- | :--- |
| **Hindu — *Rahu*** | Trong thần thoại Hindu, *Rahu* uống *amrita*, bị *Vishnu* chém đầu; chiếc đầu bất tử đuổi nuốt Mặt Trời/Mặt Trăng và ánh sáng thoát qua vết cắt cổ ([Britannica](https://www.britannica.com/topic/Rahu); [Following the Stars — The Met](https://resources.metmuseum.org/resources/metpublications/pdf/Following_the_Stars_Images_of_the_Zodiac_in_Islamic_Art.pdf)). | Cảm hứng cho motif **Nhật Thực Hai Mặt** và vết nứt trên đĩa Mặt Trời khi Bình minh lóe sáng ở cuối Hồi I. *(Tên Boss Hồi III đổi từ `SOL-RAHUL` sang **`SOL-VAEL`** để giữ bản sắc riêng của thế giới game.)* |
| **Việt Nam — Trống đồng Đông Sơn & dân gian gọi sáng** | Trống đồng Ngọc Lũ có hoa văn ngôi sao trung tâm và các vành chim/người đặc trưng văn hóa Đông Sơn ([Bảo tàng Lịch sử Quốc gia](https://baotanglichsu.vn/VI/Articles/1001/13602/gioi-thieu-bao-vat-quoc-gia-1-trong-djong-ngoc-lu-hien-vat-tieu-bieu-nhat-cua-nen-van-hoa-djong-son.html)). *Lưu ý học thuật:* Việc gắn trực tiếp trống đồng Đông Sơn với tích đánh đuổi Thiên Cẩu khi nhật thực cần nguồn khảo cổ riêng; **nhóm kết hợp hoa văn trống đồng Đông Sơn với mô-típ dân gian về việc đánh trống xua đuổi bóng tối để sáng tạo nghi lễ Khai Minh**. | Âm trống đồng trầm mở màn `Boss Intro`, họa tiết đồng hồ mặt trời cổ trên sàn `Tế Đàn Nhật Quỹ` và concept Boss Hồi II (`ASHFORGED CANTOR`). |
| **Ai Cập cổ đại — *Duat* / *Amduat*** | Mô tả **hành trình qua 12 giờ đêm của thế giới bên kia** (*Duat*), nơi thần Mặt Trời *Ra* đi qua hiểm nguy và hỗn mang (*Apophis*) trước khi tái sinh lúc bình minh ([Amduat Papyrus — The Met](https://www.metmuseum.org/art/collection/search/550898)). | Cấu trúc **sinh tồn qua từng đợt sóng đêm (Waves)** để tiến tới ngưỡng Bình minh. |
| **Aztec — *New Fire Ceremony* (*Xiuhmolpilli*)** | Ghi chép tại [Digital Florentine Codex — Book 7, Folio 17r (Getty)](https://florentinecodex.getty.edu/en/book/7/folio/17r) mô tả nghi lễ dập lửa cũ và thắp *Ngọn Lửa Mới* sau chu kỳ 52 năm để tiếp tục thế giới và tránh bóng tối vĩnh viễn. | Cảm hứng cho vai trò tinh thần của **4 `Dawn Beacons` (Tứ Trụ Khai Minh)**. |
| **Nhật Bản — *Amaterasu* & *Ama-no-Iwato*** | Thần thoại Shinto kể việc nữ thần Mặt Trời *Amaterasu* ẩn mình trong hang đá khiến thế gian chìm trong bóng tối, đòi hỏi nghi lễ tập thể để mời ánh sáng quay lại ([Encyclopedia of Shinto — Kokugakuin University](https://d-museum.kokugakuin.ac.jp/eos/detail/?id=9440)). | Cú lật cốt truyện: khủng hoảng bóng tối bắt nguồn từ bên trong thần giới, không chỉ do quái vật từ ngoài xâm nhập. |

### 2.2. Tham chiếu thiết kế kể chuyện game *(Định tính — chưa có phân tích timestamp video riêng)*

> Các ghi chú dưới đây là **định hướng thiết kế định tính** rút ra từ phong cách kể chuyện chung của từng tựa game; không trình bày như kết luận thực nghiệm đã đo bằng timestamp.

| Game tham chiếu | Đặc điểm riêng lẻ được tham khảo | Áp dụng tiết chế cho *Voxel Dawn* (team 2 người) |
| :--- | :--- | :--- |
| ***Hollow Knight*** / ***Dark Souls*** / ***Blasphemous*** | Kể chuyện tối giản kiểu "khảo cổ" qua phế tích, mô tả vật phẩm ngắn và động tác Boss mang dấu ấn bi kịch (*subtractive storytelling*). | **Không nhồi hộp thoại dài.** Rải manh mối qua hoa văn sàn đấu, mô tả 1 dòng trên vật phẩm, và chuyển biến Phase 2 của Boss. |
| ***Genshin Impact*** | Mô-típ *"Bầu Trời Giả"* (*False Sky*) và bí ẩn trật tự thần thánh mang âm hưởng ngộ đạo/bi kịch. | Vết nứt thoáng hiện trên vầng sáng lúc `Victory` Hồi I để gợi mở bí mật phía sau Bình minh. |
| ***Honkai: Star Rail*** | Sân khấu hóa màn giới thiệu Boss (tương phản ánh sáng, nhịp âm nhạc, danh hiệu lớn) và xung đột triết lý quy mô vũ trụ. | Giữ nhịp sân khấu hóa cô đọng trong **`1.80s`** an toàn co-op (không ép camera cả đội). |
| ***Wuthering Waves*** | Không khí thế giới hậu thảm họa xoay quanh dị thường tần số/cộng hưởng và các thực thể cổ xưa. | Tạo cảm giác bí ẩn, lạnh gáy và dồn nhịp cho màn chuyển giao từ đêm sang `Blood Moon`. |

---

## 3. Thế giới quan & Bí ẩn 2 tầng

### 3.1. Lớp bề nổi (Điều người chơi tin lúc mới vào Hồi I)
Thế giới cổ đại từng được soi rọi bởi **Nhật Thần (`Sol-Vael`)** và **Tứ Trụ Khai Minh (`Dawn Beacons`)**. Một đêm nọ, **Huyết Thực (Blood Moon)** xuất hiện, đóng băng thời gian ở canh ba vĩnh viễn. Người chơi là **Người Canh Lửa** thu gom **Tàn Hỏa (`Diamonds ◆`)** để đánh thức sức mạnh từ các `Dawn Beacons` và hạ gục Kẻ Gác Ngưỡng đang cản đường Bình minh.

> **Hài hòa giữa cốt truyện và gameplay v0.1:** Để giữ `Dawn Beacons` là lựa chọn chiến thuật mà không phải cân bằng lại toàn bộ kinh tế `Diamonds` ngay lúc này, **người chơi không bắt buộc phải mua đủ cả 4 trụ mới thắng Hồi I**:
> *"Mỗi Tàn Hỏa được dâng lên sẽ đánh thức một phần Tứ Trụ Khai Minh (ban vùng buff chiến thuật trong trận). Khi Kẻ Gác Ngưỡng ngã xuống và tế đàn sạch bóng vong hồn, phong ấn cuối cùng tan vỡ — cả bốn trụ tự cộng hưởng đón Bình Minh."*

### 3.2. Lớp sự thật ẩn (Hé lộ dần từ Hồi I → Hồi III, *không nói toạc từ đầu*)
1. **Dấu hiệu #1 (Hồi I):** Bệ đá `Dawn Beacons` và giáp ngực `CRIMSON WARDEN` mang **cùng một ấn ký nhật thực nứt đôi**.
2. **Dấu hiệu #2 (Kết thúc Hồi I):** Sau `Victory`, ánh Bình minh vàng bừng lên rồi thoáng lộ **một đường nứt mảnh** như vết rạn trên bầu trời.
3. **Sự thật cốt lõi (Hồi II–III):** Nền văn minh cổ từng dùng trận đồ *Khế Ước* giam **Nhật Thần** sau *"Bầu Trời Giả"* để khai thác ánh sáng vô tận. **Trăng Máu** là **vết thương rỉ máu của Vị Thần**. Tam Sứ Giả (3 Boss) không phải quái vật vô tri mà mang ba lời thề bi kịch khác nhau trước sự thật đó.

### 3.3. Bảng ánh xạ Lore ↔ Cơ chế hiện tại (Zero breaking changes)

| Thành phần game hiện tại | Tên / Vai trò trong Lore | Chức năng trong v0.1 |
| :--- | :--- | :--- |
| **`Dawn Beacons` (4 trụ góc sân)** | *Tứ Trụ Khai Minh* | Tùy chọn chiến thuật: nạp *Tàn Hỏa* để đánh thức sớm từng trụ lấy buff; tự cộng hưởng khi `Victory`. |
| **`Diamonds ◆`** | *Tàn Hỏa / Mảnh Nhật Thạch* | Tiền tệ trong trận kết tinh từ quái bị hạ; tăng thưởng trong `Blood Moon`. |
| **`Fatebound` (`Split`, `Blast`, `Twinfire`, `Vampiric`)** | *Khế Ước Cổ Ấn* | Mỗi mảnh kèm **1 dòng văn bia bí ẩn** *(chờ Gói B đồng sáng tác)*. |
| **`Walker` (`f3_curseddervish` — hào quang vàng, áo choàng đá cổ — `atlas_walker_nightfiend.png`)** | *Hành Hương Nhật Thực* | Tín đồ cổ đi tìm Mặt Trời đã mất, bị chướng khí màn đêm biến đổi (viền `1px` `#0A0812`, `68.2%` tương phản thân trên `#1C2130`). |
| **`Runner` (`f6_spiritwolf` — sói trắng bạc, mắt/cầu lửa cam đỏ — `atlas_runner_crawler.png`)** | *Sói Nhật Thực / Kẻ Săn Tàn Ảnh* | Linh thú nhìn thẳng vào vết nứt Trăng Máu nên bị bóng tối khắc ấn, lao nhanh theo đàn (viền `1px` `#0A0812`, `89.6%` tương phản thân). |
| **`Marksman` / `Engineer` / `MechGunner`** *(Gói B xác nhận)* | *Tam Hệ Người Canh Lửa* | Đề xuất khung chung: *Thợ Săn Tàn Ảnh*, *Kỹ Sư Đúc Ấn*, *Cơ Giáp Hợp Khế* (Gói B toàn quyền chỉnh). |

---

## 4. Lộ trình 3 Hồi — 3 Boss lớn

| Hồi | Phiên bản | Bối cảnh (Map) | Boss & Danh hiệu | Lời thề & Bản sắc chiến đấu | Trạng thái |
| :---: | :---: | :--- | :--- | :--- | :---: |
| **Hồi I** | **v0.1** | **Tế Đàn Nhật Quỹ** (*The Outer Sundial*) — Phế tích vòng tròn đồng hồ mặt trời cổ (`#1C2130`) | **`CRIMSON WARDEN`**<br>*Kẻ Gác Ngưỡng Huyết Thực* | Nguyên Tư Tế Trưởng thề **chặn mọi kẻ đánh thức Bình Minh**. Đại liêm lửa đỏ + cột sáng; Phase 2 lộ ánh vàng–đỏ thần lực. | **🎯 Ưu tiên 100% hiện tại** |
| **Hồi II** | **v0.5** | **Đúc Xưởng Trống Đồng Tắt Lửa** (*The Hollow Kiln*) | **`ASHFORGED CANTOR`**<br>*Thợ Đúc Chuông Mù* | Người từng rèn nên `Dawn Beacons` và trống đồng gọi sáng; tự che mắt để không nhìn thấy Bầu Trời Giả. Chiến đấu bằng **sóng âm, chuông nện đất và mưa tro tàn**. | Khung thiết kế |
| **Hồi III** | **v1.0** | **Đỉnh Điện Bầu Trời Vỡ** (*The Sundered Zenith*) | **`SOL-VAEL`**<br>*Tàn Ảnh Nhật Thực* | Nhật Thần bị xé đôi giữa **Vầng Sáng Thần Thánh** và **Bóng Đen Nhật Thực**. Sân đấu luân chuyển giữa *Bình Minh chói lòa* và *Huyết Thực*. | Khung thiết kế |

---

## 5. Kênh kể chuyện ít chữ & Bộ 3 câu thoại cô đọng

Trong trận đấu nhanh, mỗi câu thoại **≤ 7 từ** để người chơi đọc kịp trong `< 0.8s` mà không xao nhãng điều khiển:

| Thời điểm | Câu thoại trong trận (In-game) | Bản đầy đủ (Nhật ký Boss / Codex sau trận) |
| :--- | :--- | :--- |
| **Boss Intro (`1.0–1.8s`)** | ***"Đừng đánh thức Bình Minh."*** *(5 từ)* | *"Đừng thắp ngọn lửa ấy... Ngươi không biết thứ gì đang ngủ sau Bình Minh đâu."* |
| **Phase 2 (`≤ 50% HP`)** | ***"Thấy chưa? Ánh sáng đang chảy máu."*** *(7 từ)* | — |
| **Boss Defeat (`HP = 0`)** | ***"Ta đã cố giữ ngươi lại..."*** *(6 từ)* | — |

Ba câu tạo thành một **mạch kịch tính ngắn – gợi tò mò** mà chưa tiết lộ sớm toàn bộ bí mật Hồi II–III.

---

## 6. Tài liệu tham khảo đối chiếu

1. **Rahu (Hindu mythology):** [Encyclopaedia Britannica — Rahu](https://www.britannica.com/topic/Rahu)
2. **Rahu / Lunar nodes iconography:** [Following the Stars — Images of the Zodiac in Islamic Art (Metropolitan Museum of Art)](https://resources.metmuseum.org/resources/metpublications/pdf/Following_the_Stars_Images_of_the_Zodiac_in_Islamic_Art.pdf)
3. **Trống đồng Đông Sơn (Ngọc Lũ):** [Bảo tàng Lịch sử Quốc gia — Giới thiệu Bảo vật Quốc gia: Trống đồng Ngọc Lũ](https://baotanglichsu.vn/VI/Articles/1001/13602/gioi-thieu-bao-vat-quoc-gia-1-trong-djong-ngoc-lu-hien-vat-tieu-bieu-nhat-cua-nen-van-hoa-djong-son.html)
4. **Duat & hành trình 12 giờ đêm (*Amduat*):** [Amduat Papyrus — The Metropolitan Museum of Art](https://www.metmuseum.org/art/collection/search/550898)
5. **Aztec New Fire Ceremony (*Xiuhmolpilli*):** [Digital Florentine Codex — Book 7, Folio 17r (Getty Research Institute)](https://florentinecodex.getty.edu/en/book/7/folio/17r)
6. **Amaterasu & *Ama-no-Iwato*:** [Encyclopedia of Shinto — Kokugakuin University](https://d-museum.kokugakuin.ac.jp/eos/detail/?id=9440)
7. **Tham chiếu thiết kế game (định tính):** *Hollow Knight* (Team Cherry), *Dark Souls* (FromSoftware), *Blasphemous* (The Game Kitchen), *Genshin Impact* & *Honkai: Star Rail* (HoYoverse), *Wuthering Waves* (Kuro Games).
