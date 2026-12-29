# Voxel Dawn — Deep Gameplay Research

Tài liệu tổng hợp nghiên cứu chuyên sâu về **Pixel Zombie Arena** (Roblox — *OMG / One More Games*) và **Soul Knight Prequel** (*ChillyRoom*) từ các hướng dẫn gameplay, wiki cộng đồng và video phân tích, nhằm rút ra công thức kết hợp tối ưu cho **Voxel Dawn**.

---

## 1. Phân tích Pixel Zombie Arena (Roblox — OMG / One More Games)

### 1.1. Core Loop & Nhịp độ Wave
- **Chế độ chơi:** Solo hoặc co-op đội hình tối đa **4 người chơi** phòng thủ trước từng đợt zombie pixel.
- **Mốc leo độ khó:** Vượt qua các wave tăng dần; đạt **Wave 20** sẽ mở **Hard Mode** và các **Blood Moon Bosses** với hiệu ứng môi trường áp lực hơn.
- **Tối ưu nhịp farm (`Auto-Skip Wave`):** Khi đội hình phòng thủ đã vững, người chơi có thể bật **Auto-Skip** để bỏ qua thời gian nghỉ giữa wave, giúp trận đấu dồn dập và tăng tốc cày tài nguyên.

### 1.2. Chiến thuật phòng thủ (Choke Points & Deployables)
- Ở wave cao, chỉ chạy bắn thôi sẽ nhanh bị áp đảo. Người chơi giỏi tận dụng **điểm nghẽn (choke points)** để xây **2 hàng Turret** (hàng trước bào máu bầy quái, hàng sau dự phòng hỏa lực).
- **Landmines** và chướng ngại vật được dùng để xóa cụm quái chạy nhanh hoặc kìm chân Boss khi tuyến trước lung lay.
- Tài nguyên trong trận luôn cần dự phòng một phần để **dựng lại nhanh turret** ngay khi bị Boss phá hủy.

### 1.3. Kinh tế 2 tầng
| Tầng | Tiền tệ | Cách kiếm | Mục đích sử dụng |
| :--- | :--- | :--- | :--- |
| **Trong trận (In-Match)** | **Diamonds** | Nhặt trực tiếp từ zombie chết (có hỗ trợ *Diamond Boost*) | Mua/nâng cấp súng mid-match (VD: *Syringe Pistol*, *Shrink Ray*, *Landfall*), đặt/thay turret, nâng máu tối đa |
| **Ngoài trận (Meta / Lobby)** | **Cash**, Clan Tokens | Hoàn thành wave, daily/weekly quest, raid, codes | Mở class mới, nâng cấp chỉ số vĩnh viễn, mở crate / pet tăng sát thương kỹ năng |

### 1.4. Class, Skill, Ultimate & Raids
- **Vai trò rõ rệt:** Từ class khởi đầu (*Survivor*) vẫn đủ sức leo mid-game nếu đặt turret khéo, tới các class chuyên biệt như **Marksman** (sát thương tầm xa), **Engineer / Mechanist / Technician** (chủ lực turret & buff team), **Dragon Slayer** (DPS dồn boss) và **Titan** (robot tank với bộ kỹ năng *Jump Jet*, *Swarm*, biến hình Ultimate).
- **Overclock & Combo:** Canh nhịp kích hoạt **Ultimate / Overclock** cùng đồng đội là chìa khóa hạ nhanh Boss máu dày.
- **Raids & Clan Bosses:** Tách riêng khỏi wave thường (VD: *Rotten Forest – Thornhorn*, *Overseer*), đòi hỏi phối hợp đội hình support + DPS trong thời gian giới hạn để săn vật phẩm/crate hiếm.

### 1.5. Thiết kế Map tiêu biểu
- **Rooftops:** Sân mái nhà mở vừa phải, dễ đọc hướng quái và tập làm quen xếp đội hình 2 hàng turret.
- **Cargo Ship:** Bố cục tuyến tính với các container tạo hành lang hẹp → cực kỳ phát huy hiệu quả của mìn & phễu hỏa lực turret.
- **Subway:** Tầm nhìn ngắn, zombie áp sát từ nhiều góc → ép người chơi chọn vũ khí khống chế và phối hợp chặt với đồng đội.

### 1.6. Camera, Điều khiển & HUD
- **Góc nhìn & Điều khiển:** TPS / hơi nghiêng trên vai; PC dùng `WASD` + chuột ngắm & `Left-Click` bắn (giữ chuột phải xoay camera / hoặc shift-lock); Mobile dùng joystick ảo + nút bắn hoặc auto-fire.
- **HUD tinh gọn:** Gồm **Wave Counter / Timer**, **HP / Shield**, **Cash / Diamonds**, **ô Cooldown kỹ năng**, nút **Auto-Skip** và menu Quest / Settings / Codes gọn ở góc.

---

## 2. Phân tích Soul Knight Prequel (ChillyRoom)

### 2.1. Hệ thống Dual-Class → Hybrid (Prestige) Class
- Người chơi khởi đầu với **1 class cơ bản**.
- Đến mốc level sớm (**Lv 5**) chọn thêm **class phụ**, và tại **Lv 8** hai class hợp nhất thành **Hybrid Class** (VD: *Warrior + Thief → Assassin*).
- Khi hợp nhất sẽ mở khóa **cả 2 cây kỹ năng gốc cộng thêm nhánh kỹ năng lai độc quyền**, tạo chiều sâu build nhân vật rất lớn. *(Trong bản gốc lựa chọn này là vĩnh viễn trên mỗi nhân vật; trên Roblox mình nên cho đổi lại ở Hub với chi phí hợp lý để người chơi thích thử nghiệm build).*

### 2.2. Ba chỉ số cốt lõi (`STR / DEX / INT`)
- **STR (Strength):** Tăng máu tối đa và sát thương vật lý (hợp tanker / cận chiến).
- **DEX (Dexterity):** Tăng sát thương vật lý, độ chính xác, né tránh và chí mạng (rất hợp xạ thủ / súng).
- **INT (Intelligence):** Tăng năng lượng, hồi năng lượng và sát thương kỹ năng / triệu hồi (rất hợp build turret / phép).

### 2.3. Hệ thống Fatebound & Các Combo "phá đảo"
Mỗi món trang bị (vũ khí, giáp, phụ kiện) mang các **Fatebound node**; gom đủ mốc (2 món / 3 món) sẽ kích hoạt hiệu ứng thay đổi hẳn lối chơi. Gồm **Fatebound thường** và **Boss Spirit** (từ bộ đồ riêng của từng Boss).

| Phong cách build | Combo Fatebound tiêu biểu | Cơ chế tương tác |
| :--- | :--- | :--- |
| **Xạ thủ / Đạn đạo** | **Multishot + Split + Backlash** | Bắn thêm nhiều viên cùng lúc → đạn trúng tách tia phủ kín màn hình → có xác suất lặp lại đòn/kỹ năng |
| **Cận chiến / AoE** | **Twin Novae + Blowout** | Mở rộng mạnh bán kính sóng/chiêu vòng → mỗi cú trúng gây thêm nổ lan xóa quái cực nhanh |
| **Triệu hồi / Turret** *(Rất đáng học)* | **Bonded Summons + Field Marshal** | **Bonded Summons** cho turret/minion **kế thừa Fatebound của vũ khí đang cầm lúc đặt** (tận dụng được mẹo *snapshotting* buff trước khi đặt); **Field Marshal** tăng số lượng turret tối đa & sức mạnh |

### 2.4. Boss Cards, Rèn đồ & Endgame Loop
- **Boss Cards:** Đánh Boss ngoài rớt đồ đặc trưng còn có tỉ lệ rớt **Boss Card** để về làng rèn đúng món đồ/set mong muốn → **giảm ức chế RNG** và giữ động lực săn Boss lặp lại.
- **Valkyrie Tower (Endgame):** Leo tầng tính giờ để kiếm lông vũ và **Boons** gắn trực tiếp vào kỹ năng chủ động, biến đổi thêm cách đánh ở cuối game.

---

## 3. Chiến lược kết hợp vào Voxel Dawn & Giải quyết xung đột thiết kế

### Xung đột 1 — Mua súng trong trận (PZA) vs Mang đồ cày được từ Hub (SKP)
- **Vấn đề:** Nếu vào trận ai cũng mua lại súng từ đầu bằng Diamonds như PZA thì việc cày **Boss Card** và rèn súng có **Fatebound** ở Hub sẽ mất ý nghĩa. Ngược lại, nếu không có gì để mua bằng Diamonds thì mất chất phòng thủ kinh tế sôi động của PZA.
- **Giải pháp cho Voxel Dawn:**
  - **Tầng vĩnh viễn (Hub):** Người chơi mang **Hybrid Class**, **Vũ khí chính**, **Giáp** và **Phụ kiện** (chứa **Fatebound**) vào trận.
  - **Tầng trong trận (Diamonds):** Diamonds rớt từ zombie dùng để:
    1. Đặt, sửa chữa và nâng cấp **Sentry Turret** & **Landmines**.
    2. Mua **Field Overclock** (nâng bậc tạm thời trong trận cho vũ khí đang cầm: +sát thương, +tốc bắn, +tốc nạp).
    3. Nâng cấp **HP tối đa / Giáp tạm** để bám trụ các wave Blood Moon.

### Xung đột 2 — "Át chủ bài" tạo bản sắc riêng (*Bonded Turrets*)
- Kết hợp trực tiếp trụ súng của *Pixel Zombie Arena* với *Bonded Summons* của *Soul Knight Prequel*:
  - Khi người chơi dùng **MechGunner** (hoặc kích hoạt dòng Fatebound **Bonded Turrets** ở bản mở rộng sau MVP), **Sentry Turret kế thừa luôn hiệu ứng đạn** (`Split`, `Blast`, `Vampiric`, ...) của vũ khí đang trang bị tại thời điểm đặt trụ.
  - Đứng giữa bầy zombie nhìn 2 hàng turret đồng loạt bắn ra đạn tách tia & nổ lan chính là khoảnh khắc "signature" khiến **Voxel Dawn** khác biệt hẳn với các game wave survival thường trên Roblox.

### Xung đột 3 — Hiệu năng khi gom Đông quái + Đạn tách tia + Nhiều Turret
- **Quy tắc chống nổ đệ quy:** Tia phụ sinh ra từ `Split` **không bao giờ** kích hoạt lại `Split` (hoặc giới hạn tối đa 1 bậc tách).
- **Giới hạn & Pooling:** Tất cả tracer, muzzle flash, hạt nổ, số damage bay đều tái sử dụng qua **Object Pooling** và có trần số hiệu ứng hiển thị mỗi frame.
- **Tối ưu mạng:** Gom cập nhật zombie thành 1 batch (`EnemyBatchUpdate`) ở `SERVER_SIM_HZ = 20`; không gửi riêng lẻ từng tia phụ từ server nếu client có thể tự dựng lại từ dữ liệu gọn.

---

## 4. Đặc tả kỹ thuật áp dụng ngay cho Mốc 2 (TPS Combat Core)

Những điểm nghiên cứu trên ảnh hưởng trực tiếp tới cách dựng **Mốc 2** để sau này cắm Mốc 3 & Mốc 4 không phải đập đi viết lại:

1. **Camera TPS & Parallax Correction:**
   - Camera lệch vai phải gọn gàng, hỗ trợ bật/tắt khóa chuột (shift-lock style) mượt.
   - Bắn chuẩn ở cự ly gần: **raycast bước 1 từ tâm camera** để tìm điểm ngắm 3D thực tế (`aimPoint`), rồi **raycast bước 2 từ đầu nòng súng tới `aimPoint`** để tính va chạm & vẽ tia đạn đúng hướng.
2. **Game Feel ("bắn đã tay"):**
   - Camera kick / độ giật nhẹ khi xả súng + tâm ngắm nở nhẹ theo độ tản (`SpreadDeg`).
   - Tia đạn (**tracer** pooled), chớp nòng (**muzzle flash**), **hitmarker** đổi màu khi chí mạng hoặc hạ gục, **số damage nổi** rõ ràng, âm thanh bắn & nạp đạn đúng nhịp.
3. **Hook sẵn cho Fatebound ở lõi bắn súng:**
   - Pipeline bắn tách thành hàm sinh danh sách tia (`pellets`, `spreadDeg`, `isEcho`, `splitDepth`) và hàm xử lý trúng đích (`onHit` trả về damage/crit/kill).
   - Ở Mốc 2 chỉ chạy `isEcho = false`, `splitDepth = 0`; tới **Mốc 4** chỉ cần cắm `Multishot` / `Split` / `Twinfire` / `Blast` / `Vampiric` vào đúng hook này là chạy ngay.

---

## 5. Nguồn tham khảo chính

- *Pixel Zombie Arena* — Roblox Game Page, Wiki cộng đồng (`pixelzombiearena.wiki`, `pixel-zombie-arena.wiki`, `pixelzombiearena.com`), hướng dẫn trên Pro Game Guides & Games.gg, và video review/gameplay về class *Titan*, *Engineer/Mechanist*, chiến thuật turret *Rooftops / Cargo Ship / Subway* và raid *Rotten Forest / Overseer*.
- *Soul Knight Prequel* — Fandom Wiki (Stats, Fatebounds, Boss Cards, Valkyrie Tower, *Bonded Summons*), DotGG guide, Gameplay.tips và thảo luận build cộng đồng trên Reddit (*Multishot + Split + Backlash*, *Twin Novae + Blowout*, *Field Marshal + Bonded Summons snapshotting*).
