# Voxel Dawn — Deep Gameplay Research

Tài liệu tổng hợp nghiên cứu trực tiếp từ **video gameplay thực tế trên YouTube** (kèm ảnh chụp khung hình tham chiếu đã cắt gọn trong `docs/research/images/`), hướng dẫn gameplay và wiki cộng đồng của **Pixel Zombie Arena** (Roblox — *OMG / One More Games*), **Soul Knight Prequel** (*ChillyRoom*), **20 Minutes Till Dawn**, **Enter the Gungeon** và **Thronefall**.

---

## 0. Phân tách Góc nhìn Gameplay & Cách dựng hình (tránh chốt nhầm)

> **Nguyên tắc quan trọng:** **Top-Down 2.5D là góc nhìn. 2.5D Pixel Art Sprite hay 3D Voxel là cách dựng hình.** Đây là hai quyết định riêng biệt — không suy từ ảnh *Pixel Zombie Arena* / *Soul Knight Prequel* rằng bắt buộc phải dựng nhân vật bằng voxel 3D.

- **Phần đã thống nhất (Gameplay & Backend):**
  - **Góc nhìn:** **Top-Down / 2.5D Overhead** *(KHÔNG phải TPS sau vai)*.
  - **Hệ thống mô phỏng 3D phía server:** Va chạm, raycast, AI **Zero-Humanoid**, Wave, Boss và Dawn Beacons vẫn chạy trên backend 3D authoritative hiện tại.
  - **Nhân vật:** **Không** dùng avatar Roblox mặc định.
- **Phần đang mở (Mỹ thuật & Camera — đang nghiêng về 2.5D Pixel Art):**
  - **Hướng ưu tiên thử nghiệm ([`A-006`](agents/topics/A-006-pixel-view/A.md)):** **2.5D Pixel Art** — camera gần trực giao, Hero / zombie / Boss dạng **sprite pixel viền đen** có animation nhiều hướng (thấy rõ mặt & biểu cảm), sân tilemap pixel có chiều sâu nhẹ 2.5D, HUD pixel đồng bộ, ánh sáng tiết chế. Xem thêm tài liệu deep research **animation, Boss cinematics (HSR/Genshin/WuWa) & đặc tả sprite Gói A** tại [`docs/PIXEL_ANIMATION_RESEARCH.md`](PIXEL_ANIMATION_RESEARCH.md) và [`A-007`](agents/topics/A-007-pixel-animation-bible/A.md).
  - **Hướng đang có trên `main` (để đối chiếu):** 3D Voxel với camera `TopDownCamera.luau` (`38 / 22 / 45°`) — hiện đang bị nhận xét là *"quá 3D"* (thấy mặt trên khối nhiều hơn mặt nhân vật).
- **Quy ước màu tín hiệu (Visual Hierarchy):**
  - **Nền sân đêm:** xanh–tím tối dịu, ít nhiễu để nổi chủ thể.
  - **Đạn đồng đội & tia súng:** vàng–trắng sáng.
  - **Dash / di chuyển né:** xanh–trắng.
  - **Đòn Boss & nguy hiểm (Slam / Charge / Blood Rain):** **đỏ–cam độc quyền**.
  - **Dawn Beacons / vùng an toàn:** **vàng–cam ấm**.

```mermaid
flowchart LR
    PZA["Pixel Zombie Arena<br/>(Wave, Diamonds, BUY [C][V][Z],<br/>SKILLS [Q][E][R], COMBO, Skip +20%)"]
    SKP["Soul Knight Prequel<br/>(Hybrid Class, Fatebound,<br/>Telegraph đỏ, Boss Cards)"]
    SIG["Bản sắc Voxel Dawn<br/>(Dawn Beacons, Blood Moon Mutators,<br/>Mô phỏng 3D + thử nghiệm pixel A-006)"]

    PZA --> LOOP["Top-Down 2.5D Co-op Survival ARPG<br/>(Sinh tồn & giành lại ánh sáng)"]
    SKP --> LOOP
    SIG --> LOOP
```

---

## 1. Phân tích *Pixel Zombie Arena* (Quan sát trực tiếp trên YouTube)

![Pixel Zombie Arena — Top-Down 2.5D HUD, Auto Turret, Wrecker Boss và Hit Flash](research/images/ref_pza_gameplay.png)
*Khung hình tham chiếu: `Ricoko Tutorial & Showcase` — [Pixel Zombie Arena Roblox Best Way to Get high Wave and Money Faster For Beginners!](https://www.youtube.com/watch?v=4cRefxalxIk) tại **`2:09`**.*

- **Học gì:** **Nhân vật & zombie dạng sprite pixel có viền đen, thấy rõ mặt** trên sân công nghiệp nhiều chi tiết; góc nhìn từ trên xuống hơi nghiêng bao quát sân; HUD mua nhanh `[C][V][Z]` bên trái và đặt trụ `[Q][E][R]` + `[Shift] DASH` bên phải; thanh Wave, nút vàng `Waiting 1/2`, biểu tượng kim cương `+20%` và thanh máu Boss `Wrecker` ở giữa phía trên; chớp trắng ngắn khi zombie trúng đạn; số damage viền đen + **`COMBO x27`**.
- **Không lấy gì:** Ảnh PZA không yêu cầu dựng nhân vật bằng voxel 3D — ngược lại cho thấy độ dễ đọc rất cao của sprite pixel viền đen trên sân 2.5D (rất hợp hướng thử nghiệm [`A-006`](agents/topics/A-006-pixel-view/A.md)). Trong Demo v0.1 không dàn hàng chục Tesla Coil dày đặc gây rối màn hình.

**Nguồn video đã soi trực tiếp:**
- *Pixel Zombie Arena Roblox Best Way to Get high Wave and Money Faster For Beginners!* — `Ricoko Tutorial & Showcase` (`https://www.youtube.com/watch?v=4cRefxalxIk`)
- *The new Strategy to Survive 500+ Waves! (FULL GUIDE)* — `UmbyOP | Pixel Zombie Arena` (`https://www.youtube.com/watch?v=ypRuw6V5_q8`)
- *Pixel Zombie Arena Guide! (Codes, Best Classes & Best Weapons, Best Strategy) ROBLOX* — `ItzVexo` (`https://www.youtube.com/watch?v=ysPSrHu-S-8`)

### 1.1. Góc nhìn & Điều khiển thật
- **Camera:** Góc nhìn **từ trên xuống hơi nghiêng (Steep Top-Down / 2.5D Overhead)** cố định nhìn xuống mặt sân lát gạch vuông — **không** phải TPS sau vai.
- **Ngắm & Bắn:** Di chuyển `WASD` + **con trỏ chuột ngắm tự do** với tâm ngắm pixel `+` (có 4 vạch ngoài), kết hợp nút bật/tắt **`[X] ON/OFF AUTO FIRE`** ở góc dưới phải và **`[Shift] DASH`** để né.

### 1.2. Cảm giác bắn & Phản hồi hình ảnh (Game Feel)
- **Tia đạn & hiệu ứng nòng:** Tia đạn vàng sáng kéo dài bay về phía con trỏ, chớp nòng tròn trắng và **vỏ đạn đồng nhỏ văng ra bên cạnh** nhân vật. Các trụ/súng nặng có thêm tia **laser đỏ** hoặc đạn plasma trắng–xanh.
- **Trúng đạn & nổ:** Zombie bị trúng **chớp trắng ngắn** (bị đốt thì phủ cam), vụ nổ rocket/lựu đạn tạo vòng tròn pixel cam–vàng đồng tâm kèm sóng xung kích.
- **Số damage & Combo:** Số pixel viền đen bật to ngay trên mục tiêu (đỏ/cam cho đòn thường, vàng sáng cho chí mạng), kèm bộ đếm **`COMBO` (`x28`, `x951`)** bên phải và popup xanh dương `+Diamonds`.
- **Thanh máu:** Thanh xanh lá nhỏ nổi trên đầu zombie thường; Boss (như *Wrecker*) có thanh máu đỏ kèm icon đầu lâu ngay dưới thanh Wave trên giữa màn hình.

### 1.3. Kinh tế trong trận, Nâng cấp & Đặt Turret (HUD-driven)
Không cần chạy về sạp đồ giữa wave — mọi thao tác mua/đặt đều gắn phím tắt trực tiếp trên HUD:
- **Cột `BUY` bên trái (dùng Diamonds):**
  - `[C]` **HP +20** (tăng dần tới max level)
  - `[V]` **Damage +15%**
  - `[Z]` **Diamond Boost** (cộng dồn để farm nhanh hơn)
- **Cột `SKILLS` bên phải (dùng Diamonds):**
  - Loadout phòng thủ cơ bản: `[Q]` **Barricade**, `[E]` **Landmine**, `[R]` **Auto Turret** (giá tăng dần theo số lượng đã đặt).
  - Loadout theo class (VD: *Titan*): `[Q]` **Jump Jet**, `[E]` **Rocket Swarm**, `[R]` **Titan**.
- **Ultimate `[T]`:** Vòng tròn sạc phần trăm (`100%`) ngay trên thanh máu dưới giữa màn hình.
- **Thanh Wave (trên giữa):** Hiện `WAVE`, số zombie còn lại + đồng hồ đếm ngược, kèm nút vàng **`Skipping (+20% Diamonds)`** thưởng thêm kim cương khi bỏ qua thời gian nghỉ.
- **Chiến thuật wave cao:** Xây 2 hàng turret ở điểm nghẽn, dùng mìn chặn cụm quái nhanh và giữ sẵn Diamonds để thay nhanh trụ bị Boss phá.
- **Map tiêu biểu:** *Rooftops* (mở, dễ học xếp turret), *Cargo Ship* (hành lang container hẹp, cực hợp mìn & phễu hỏa lực), *Subway* (tầm nhìn ngắn, áp sát nhiều hướng).

---

## 2. Phân tích *Soul Knight Prequel* (Quan sát trực tiếp trên YouTube)

![Soul Knight Prequel — Sân gạch 2.5D, nhân vật có đường viền rõ, cột sáng loot và cụm nút kỹ năng](research/images/ref_skp_gameplay.png)
*Khung hình tham chiếu: `Kosh` — [RANGER CLASS BUILD GUIDE // SOUL KNIGHT PREQUEL](https://www.youtube.com/watch?v=Cz-HsKswJjQ).*

- **Học gì:** **Nhân vật dạng sprite pixel** tách chủ thể rất tốt trên nền gạch 2.5D có chiều sâu nhẹ; đường viền/mảng màu giúp Hero nổi bật; cột sáng phân độ hiếm đồ rơi; ý tưởng **Hybrid Class** (3 tab cây kỹ năng) và **Fatebound** (`1/3`, `2/3`, `3/3`).
- **Không lấy gì:** Không bê nguyên layout nút cảm ứng di động của mobile vào PC Demo v0.1 (chỉ ưu tiên phím tắt PC gọn nhẹ trước).

**Nguồn video đã soi trực tiếp:**
- *Soul Knight Prequel Ss5 Awakening Vindicator Build 200B Overall Damage* — `KsoulToknightS` (`https://www.youtube.com/watch?v=3FMMtE82svo`)
- *Fatebound Tutorial: Learn how to play and build your character!* — `Thanatos` (`https://www.youtube.com/watch?v=tj_Itre6FZI`)
- *How to Build Ranger for End Game NOW!!* — `Soulbomer` (`https://www.youtube.com/watch?v=d0ZQkUJ0MKQ`)
- *RANGER CLASS BUILD GUIDE // SOUL KNIGHT PREQUEL* — `Kosh` (`https://www.youtube.com/watch?v=Cz-HsKswJjQ`)

### 2.1. Góc nhìn & Phản hồi chiến đấu
- **Góc nhìn:** Cả hai game đều nhìn từ trên xuống. Khung hình tĩnh không đủ để kết luận góc nghiêng, FOV hay cách dựng hình giống nhau.
- **Số damage:** Chữ pixel viền đen đậm; đòn **chí mạng có icon ngọn lửa đỏ** bên trái số; hồi máu hiện chữ đỏ `+HP`; tiêu diệt hiện `EXP` xanh dương & vàng `+Gold`.
- **Cảnh báo đòn Boss (Telegraphing):** Rất rõ ràng trên mặt đất bằng **vòng tròn đỏ bán trong suốt** và **vạch laser đỏ cảnh báo** trước khi sát thương nổ ra — phối hợp cực hợp với nút `[Shift] DASH`.
- **Đồ rớt trên sân:** Sprite trang bị kèm **cột ánh sáng theo độ hiếm** (xanh lá, xanh dương, vàng…), sao lấp lánh và bảng tên đồ nổi trên mặt đất.

### 2.2. Hệ thống Class lai & Fatebound UI
- **Dual-Class → Hybrid Class:** Chọn 1 class gốc → chọn class phụ (Lv 5) → hợp nhất thành **Hybrid Class** (Lv 8), mở khóa cả 2 nhánh kỹ năng gốc lẫn nhánh kỹ năng lai.
- **UI cây kỹ năng Hybrid (rất đáng học):** 3 tab màu ở trên (**Class gốc 1 | Class lai ở giữa | Class gốc 2**), mỗi kỹ năng có 4 ô nhỏ bên dưới (`0/4`–`4/4`, xanh cho passive, cam/đỏ cho active).
- **UI Fatebound:** Danh sách `Active` bên phải có icon + **thanh 3 nấc (`1/3`, `2/3`, `3/3`)**, rê chuột vào hiện rõ từng mốc `(1)/(2)/(3)-Piece Set`, và hiện thông báo ngay khi kích hoạt đủ bộ.
- **Combo Fatebound nổi bật:**
  - *Xạ thủ / Đạn đạo:* **Multishot + Split + Backlash**
  - *Cận chiến / AoE:* **Twin Novae + Blowout**
  - *Triệu hồi / Turret:* **Bonded Summons** (turret kế thừa Fatebound của vũ khí đang cầm lúc đặt) + **Field Marshal** (tăng số lượng & sức mạnh turret).
- **Boss Cards & Valkyrie Tower:** Đánh Boss rớt thẻ về làng rèn đúng bộ đồ mong muốn (giảm RNG); leo tháp mở Boons cường hóa kỹ năng.

---

## 3. Chiến lược kết hợp vào *Voxel Dawn* (Chốt Phương án A)

- **Góc nhìn & dựng hình:** Chốt góc nhìn **Top-Down / 2.5D Overhead** trên nền logic server 3D (Zero-Humanoid, raycast, separation AI) — dễ đọc 30–50 zombie, dễ đặt turret/mìn bằng `[Q][E][R]` và dễ né vòng đỏ Boss bằng `[Shift] DASH`. Cách thể hiện hình ảnh **đang nghiêng về 2.5D Pixel Art Sprite** (đối chiếu qua [`A-006`](agents/topics/A-006-pixel-view/A.md)) để gần nhất với cảm giác thị giác của cả *Pixel Zombie Arena* lẫn *Soul Knight Prequel*.
- **Kinh tế 2 tầng (tránh xung đột PZA × SKP):**
  - **Vĩnh viễn (Hub — sau Demo v0.1):** Mang **Hybrid Class**, **Vũ khí**, **Giáp/Phụ kiện (Fatebound)** và rèn đồ bằng **Boss Card**.
  - **Trong trận (Diamonds):** Dùng đặt/sửa **Barricade, Landmine, Auto Turret**, mua nâng cấp tạm (`[C]` HP, `[V]` Damage, `[Z]` Diamond Boost) và **Field Overclock**.
- **Cơ chế signature dự kiến (*Bonded Turrets*):** Turret kế thừa hiệu ứng Fatebound từ vũ khí của người chơi (`Split`, `Blast`, `Vampiric`).
- **Quy tắc hiệu năng bắt buộc:** Tia phụ từ `Split` **không** tự kích hoạt đệ quy; tracer, vỏ đạn, mảnh voxel chết và số damage đều dùng **Object Pooling**; zombie chạy dạng **Zero-Humanoid** (mô phỏng nhẹ + CFrame).

---

## 4. Đặc tả kỹ thuật áp dụng ngay cho Mốc 2 (Top-Down Prototype)

1. **Camera Top-Down 2.5D (`TopDownCamera.luau`):**
   - Góc nhìn cao ổn định (`CAMERA_HEIGHT = 38`, `CAMERA_BACK_OFFSET = 22`, `CAMERA_FOV = 45`), trượt nhẹ theo hướng trỏ chuột (`CAMERA_LOOK_AHEAD`), có **camera shake/recoil** mượt.
   - Tính điểm ngắm chuẩn trên mặt phẳng ngang tầm thân nhân vật; tắt `AutoRotate` để nhân vật xoay mặt mượt theo con trỏ chuột.
   - Tích hợp **`[Shift] DASH`** có hồi chiêu rõ ràng.
2. **Game Feel ("60 giây bắn đã tay" — `CombatVFX.luau` & `CombatHUD.luau`):**
   - **Tâm ngắm pixel `+`** chạy theo chuột có hiệu ứng nở tâm khi bắn + **hitmarker X** đổi màu vàng khi chí mạng/hạ gục.
   - **Tia đạn vàng pooled**, **chớp nòng**, **vỏ đạn đồng văng**, **zombie chớp trắng** khi trúng đạn (lưu màu gốc an toàn), **vỡ khối voxel** khi chết, **số damage nổi** đậm viền đen (chí mạng nổi bật vàng) và **`COMBO xN`**.
   - Hỗ trợ **`[X] AUTO FIRE`**, **`[1]/[2]` đổi súng**, **`[R]` nạp đạn** và tự động nạp khi hết băng.
3. **Hook sẵn cho Fatebound:**
   - Pipeline bắn (`computeShotRays`) nhận sẵn `pellets`, `spreadDeg`, `splitDepth` để ở Mốc 4 cắm `Split` / `Blast` / `Twinfire` / `Vampiric` trực tiếp từ config mà không hardcode.

## 5. Ánh sáng, Đọc đòn & Tín hiệu chiến đấu (Có ảnh minh họa)

Hướng thiết kế v0.1 đã duyệt dựa trên quan sát gameplay thực tế và ghi chú thành viên dự án. Xem [A-003](agents/topics/A-003-game-feel/A.md) để phối hợp triển khai.

### 5.1. *20 Minutes Till Dawn* — Nền đêm, mắt sáng rìa tối & vòng sáng ấm

![20 Minutes Till Dawn — Nền đêm xanh-tím, mắt quái phát sáng ở rìa tối và quầng sáng ấm quanh nhân vật](research/images/ref_20mtd_night.png)
*Khung hình tham chiếu: `No commentary dog` — [20 Minutes Till Dawn Gameplay part 1 - 4K 60FPS no commentary](https://www.youtube.com/watch?v=N7xs8kCgt_E&t=352s) tại **`5:52`** (đồng hồ trong trận `16:53 Survive!`).*

- **Học gì:** Nền đêm xanh–tím tối giúp **mắt quái phát sáng ở rìa tối** cực dễ đọc trước khi quái áp sát; quầng sáng ấm quanh Hero/Beacon định hướng an toàn; chớp trắng trúng đạn + số damage trắng–vàng nổi rõ trên đám đông; chỉ hiện thanh nạp đạn cạnh Hero khi đang nạp.
- **Không lấy gì:** Không dùng màn hình quá tối tới mức mất chi tiết thùng cover / hướng di chuyển dưới Blood Moon.

### 5.2. *Enter the Gungeon* — Silhouette Boss, tương phản phòng & hiệu ứng chiến đấu

![Enter the Gungeon — Tương phản phòng Boss, silhouette rõ, chớp lửa nòng và thanh máu Boss phía dưới](research/images/ref_etg_boss.png)
*Khung hình tham chiếu: `Levas` — Enter the Gungeon - All Bosses & Endings (màn đấu Boss *Gatling Gull*).*

- **Quan sát từ ảnh tĩnh:** Nền phòng tối tách rõ ánh sáng nến ấm, silhouette Boss nổi bật giữa phòng, chớp lửa nòng rõ, thanh máu Boss đặt tách biệt phía dưới.
- **Quyết định thiết kế riêng của *Voxel Dawn* *(không suy ra từ ảnh tĩnh)*:** Giữ tông đỏ–cam độc quyền cho đòn Boss vs đạn đồng đội vàng–trắng vs Dash xanh–trắng; thêm **khoảng nghỉ ngắn (`0.8s` recovery)** sau `Crimson Slam` và `Blood Charge` để người chơi kịp xả đạn phản công; phát hiệu ứng vỡ sáng ngắn khi hạ Boss.
- **Không lấy gì:** Không giữ mật độ đạn bullet-hell dày đặc che khuất vòng cảnh báo `Slam`/`Charge`/`Rain`.

### 5.3. *Thronefall* — Dấu báo hướng quái & vòng tương tác giá tiền

![Thronefall — Dấu báo hướng quái ở mép phải bản đồ, vòng tròn giá nâng cấp trên công trình và tooltip nâng cấp](research/images/ref_thronefall_telegraph.png)
*Khung hình tham chiếu: `MasakoTeam` — [Thronefall Walkthrough & Gameplay Part 1 - Tutorial | No Commentary](https://www.youtube.com/watch?v=MmLX8CSzKYs) tại **`4:29`**.*

- **Học gì:** Trước khi wave bắt đầu, dùng **biểu tượng đỏ ở mép phải bản đồ báo hướng quái sắp tới** *(con số bên trong biểu tượng khá nhỏ trên ảnh tĩnh)*; tại công trình/Beacon, hiện **các vòng tròn biểu thị chi phí nâng cấp** và tooltip gọn giúp người chơi ra quyết định nhanh không cần mở menu.
- **Không lấy gì:** Không lấy phong cách low-poly phẳng mịn — giữ mỹ thuật pixel đồng bộ của *Voxel Dawn*.

| Game tham khảo | Ứng dụng trực tiếp vào *Voxel Dawn* |
| --- | --- |
| *20 Minutes Till Dawn* | Mắt quái sáng rìa tối, nền xanh–tím, quầng đèn cam ấm (Beacon), thanh nạp trên đầu Hero khi đang nạp. |
| *Enter the Gungeon* | Tương phản phòng Boss, silhouette rõ, hiệu ứng chiến đấu nổi bật *(quy ước màu đỏ–cam & nghỉ `0.8s` là thiết kế riêng của Voxel Dawn)*. |
| *Thronefall* | Dấu báo hướng quái ở mép sân *(số quái dựa theo kế hoạch spawn thật của server)*; vòng tương tác + giá trên công trình/Beacon. |

Khi test co-op, thử nạp đạn và Dash trong vùng Beacon lúc Boss ra đòn. Kiểm tra người chơi vẫn nhìn rõ ranh giới sát thương và tâm ngắm khi camera giật nhẹ.

Để v0.5 thử Boss vô hiệu hóa Beacon, hiệu ứng kích hoạt khi nạp đạn và vật chắn có thể bị phá hủy.

## 6. Thiết kế Class, Hybrid Class & Phối hợp Co-op

Tổng hợp từ nghiên cứu thiết kế *Soul Knight Prequel* (Wiki/Cộng đồng), *SYNTHETIK*, *Heroes of Hammerwatch* và mô hình phối hợp **Top-Down Co-op Triad**. Dùng làm tham khảo cho [A-004](agents/topics/A-004-class-mechanics/A.md) mà không làm phình phạm vi Demo v0.1.

### 6.1. *Soul Knight Prequel* — Vòng lặp kỹ năng Hybrid Class
- **Ranger (`Archer + Thief`):** Cơ động `Dash` → gắn mark / bleed → xả đạn chí mạng liên hoàn.
- **Artillerist (`Archer + Pyromancer`):** Bắn tốc độ cao tích stack nhiệt/cháy → kích nổ AoE diện rộng.
- **Bastion (`Archer + Aegis`):** Đổi phòng thủ thành sát thương (*Armored to the Teeth*), chốt vị trí (*Human Bunker*) kết hợp trụ cơ khí (*Automech Arbalest*).

### 6.2. *SYNTHETIK* & *Heroes of Hammerwatch* — Bản sắc từ ràng buộc & micro-events
- Class hay không chỉ cộng `%` chỉ số mà được định hình bởi **ràng buộc và nhịp chơi** (tầm bắn, nạp đạn, vị trí đứng, loại giáp).
- Nội tại và trang bị gắn với **micro-events** như `OnDash`, `OnReloadComplete`, `OnEnemyMarked`, hoặc đứng trong vùng buff ánh sáng.
- **Active Reload** (*SYNTHETIK*): biến thao tác nạp đạn thành nhịp nhấn đúng thời điểm để nhận buff — ứng viên rất tốt cho v0.5+.
- Co-op thực thụ nghĩa là hành động của Class này **mở điều kiện kích hoạt lợi thế** cho Class kia (aura, chia sẻ mục tiêu đánh dấu, bọc hậu tuyến Turret).

### 6.3. Top-Down Co-op Triad (Khung mở rộng 6 Class ở v1.0)
- **Tank (`Vanguard` — dự kiến v1.0):** Kiểm soát **vị trí (*where*)**, giữ aggro và che cho tuyến sau.
- **Engineer:** Kiểm soát **khu vực (*area*)**, đặt Turret & tạo vùng hủy diệt tại điểm nghẽn.
- **Marksman:** Xử lý **mục tiêu ưu tiên (*threats*)**, dồn sát thương chí mạng lên Elite/Boss.
- Ghép thêm 1 class gốc `Vanguard` vào cặp `Marksman` + `Engineer` sẽ mở ra **3 Gốc + 3 Lai**: `MechGunner` (v0.1), `Dawnbreaker` (`Marksman + Vanguard`), `Bastion` (`Engineer + Vanguard`).
