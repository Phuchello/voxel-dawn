# Voxel Dawn — Deep Research: Hệ thống Nhân vật Chibi Pixel & Tự Phối Trang Phục (`Paper-Doll`)

> **Mục tiêu:** Đưa phong cách **nhân vật chibi nhỏ gọn, dễ thương, tự build trang phục theo ý thích** (vibe *Roblox* × *Soul Knight* × *Cult of the Lamb*) vào *Voxel Dawn* mà vẫn **tối ưu hiệu năng**, **vừa sức team 2 người**, và **cộng hưởng mạnh với Boss hắc ám của Gói A**.
>
> **Ranh giới sở hữu:** Toàn bộ code/art của **Hero, Tủ đồ (Wardrobe UI), `WeaponMount` và DataStore** thuộc quyền sở hữu của **Gói B**. Tài liệu này do **Gói A** tổng hợp để hai bên và **Mentor (Codex)** thống nhất tỷ lệ, thẩm mỹ và móc thưởng từ Boss.

---

## 1. Tóm tắt điều hành (Executive Summary)

- **Thẩm mỹ tương phản gây nhớ:** *"Hero Chibi nhỏ cute (`38–42 px`) × Boss Dark Fantasy khổng lồ (`106 px @ 1.53×`)"* không hề lệch tông — ngược lại còn tạo đúng công thức **David vs Goliath** của các tựa game indie thành công.
- **Giải luôn bài toán tỷ lệ PR #15:** Khi thu nhỏ Hero về **`40–42 px`**, Boss ở mức **`1.53×`** (`105.57 px`) tự động cao gấp **`2.51–2.64×`** nhân vật — cực kỳ áp đảo mà **không cần kéo Boss lên `1.85×`** (tránh vỡ hạt *mixel*).
- **Kiến trúc tối ưu cho team 2 người:** Dùng **Paper-Doll 6 lớp `ImageLabel`** + mẹo **Head-Bobbing** (đầu/mũ/tóc tĩnh tự nhún `1–2 px` theo bước chân) + **Grayscale `ImageColor3` Tinting** → giảm phần lớn công vẽ sprite mà vẫn cho phép người chơi tự phối **hàng trăm combo màu & phụ kiện**.

---

## 2. Nghiên cứu thẩm mỹ & Đối chiếu tỷ lệ Chibi *(Tham chiếu định tính)*

> **Lưu ý học thuật:** Các đối chiếu game dưới đây là **tham chiếu thiết kế định tính** về phong cách và kiến trúc hiển thị, chưa kèm bài đo timestamp video riêng.

### 2.1. Sức hút của *"Hero nhỏ cute × Thế giới / Boss hắc ám"*

| Game tham chiếu | Đặc điểm tương phản | Bài học áp dụng cho *Voxel Dawn* |
| :--- | :--- | :--- |
| ***Hollow Knight*** | Nhân vật nhỏ xíu, mắt to tối giản đối đầu cổ thần khổng lồ. | Tăng mạnh cảm giác thành tựu khi né đòn và hạ gục `CRIMSON WARDEN`. |
| ***Cult of the Lamb*** | Tạo hình dễ thương, đầu to thân nhỏ đặt giữa nghi lễ & Boss rùng rợn. | Tạo bản sắc độc đáo, khó lẫn giữa rừng game bắn zombie trên Roblox. |
| ***Enter the Gungeon*** / ***Soul Knight*** | Tỷ lệ đầu:thân **`~1:1`**, di chuyển nảy nhịp rõ ràng. | **Dễ theo dõi vị trí bản thân** giữa 30–50 quái; né *Blood Charge* / *Blood Rain* trực quan hơn. |

### 2.2. Hai hướng tạo hình Chibi để team lựa chọn (Gói B chốt)

| Tiêu chí | Phương án A — Chibi Tròn (`1:1`) | Phương án B — Chibi Vuông Mini (`1:1.2`) |
| :--- | :--- | :--- |
| **Cảm hứng gần nhất** | *Soul Knight*, *Cult of the Lamb*, *Enter the Gungeon* | *Roblox R6 Mini*, *Pixel Zombie Arena* |
| **Ấn tượng thị giác** | Mềm mại, cực cute, mắt to biểu cảm tốt | Bụi bặm, quen thuộc với người chơi Roblox, dễ đọc vai/áo |
| **Công vẽ phụ kiện** | Rất ít (mũ/tóc tròn dễ khớp trên cùng template đầu) | Ít (dạng khối vuông đối xứng trái/phải) |
| **Khớp nền Dark Fantasy** | Tương phản mạnh, rất "indie" | Đồng điệu trực tiếp với phong cách arcade bắn súng |

---

## 3. Kiến trúc kỹ thuật Paper-Doll 6 lớp trên Roblox

Học từ cách tách lưới đồng nhất của ***Stardew Valley*** (lưới cố định, tô màu trực tiếp), ***Terraria*** (xếp lớp giáp/vanity/thuốc nhuộm) và ***Soul Knight Prequel*** (tách rõ thân–đầu–vũ khí top-down), *Voxel Dawn* có thể dựng 1 `BillboardGui` (`ResampleMode.Pixelated`, `LightInfluence = 0`) gồm **tối đa 6 `ImageLabel`**:

```text
[Hero BillboardGui — 1 khung vuông chuẩn (vd. 40×40 hoặc 48×48 px)]
 ├── ZIndex 1 · Back      (Áo choàng, khăn quàng, ba lô, cánh mini)
 ├── ZIndex 2 · Body      (Thân chibi grayscale → đổi màu da bằng ImageColor3)
 ├── ZIndex 3 · Outfit    (Áo khoác, hoodie, giáp mini grayscale → tô màu tự do)
 ├── ZIndex 4 · Face/Hair (Mắt biểu cảm + Kiểu tóc grayscale → đổi màu tóc)
 ├── ZIndex 5 · Headgear  (Mũ tai mèo, mũ phù thủy, sừng Boss mini)
 └── ZIndex 6 · Weapon    (Súng quay độc lập theo góc chuột — WeaponMount của Gói B)
```

*(Lưu ý khi hỗ trợ góc nhìn sau lưng / Bắc: đảo `ZIndex` của `Back` / `Hair` lên trước `Face` khi hướng nhìn là `North` để không bị lỗi mũ/khăn xuyên mặt.)*

### Ba kỹ thuật giúp nhân số combo mà tốn rất ít công vẽ

1. **Head-Bobbing (`1–2 px` theo bước chân):**
   - Chỉ cần vẽ **4–6 frame động cho `Body` + `Outfit`** (chân/thân).
   - Toàn bộ **`Face`, `Hair`, `Headgear`, `Back`** chỉ cần **1–2 frame tĩnh**, code tự dịch `Position` theo trục Y `1–2 px` khớp từng nhịp bước → **tiết kiệm ~70–80% số frame phải vẽ**! Thêm 1 chiếc mũ mới = chỉ vẽ 1 hình tĩnh.
2. **Grayscale Base + `ImageColor3` Tinting:**
   - Vẽ phần cần tô màu bằng tông **trắng–xám sáng** (giữ riêng viền đen/tối `#101018`, vì trong phép nhân màu `#000 × RGB ≈ #000`).
   - Dùng `ImageLabel.ImageColor3` của Roblox để nhuộm vô hạn màu da, tóc, áo **mà không cần upload thêm file PNG**!
3. **Pack Atlas + Đồng bộ Hit-Flash + Giới hạn Overdraw:**
   - Gộp phụ kiện vào **1–2 atlas `≤ 512×512`** (`1px` gutter, `ResampleMode.Pixelated`) để giảm số lần nạp texture.
   - Giữ cứng **`≤ 6 ImageLabel / người chơi`** (đội 4 người co-op = tối đa `24 ImageLabel`, rất nhẹ).
   - Khi người chơi trúng đòn hoặc bật Dash invulnerability, chạy hàm chớp sáng/mờ **đồng loạt qua cả 6 layer** để tránh lỗi thân chớp trắng còn mũ đứng yên.

---

## 4. Lưu trữ DataStore, Mạng & Vệ sinh bộ nhớ *(Cơ sở Roblox API)*

- **Schema lưu trữ siêu gọn (`< 500 bytes` / người chơi):** Lưu `Id` vật phẩm và mảng RGB làm tròn 3 chữ số thay vì `Color3` userdata nặng (giới hạn `DataStoreService` tối đa 4 MB/key):
  ```lua
  type CosmeticColor = { number } -- { r, g, b } trong [0, 1], làm tròn 3 chữ số
  type HeroLoadout = {
  	Body: string,
  	SkinColor: CosmeticColor,
  	Hair: string,
  	HairColor: CosmeticColor,
  	Outfit: string,
  	OutfitColor: CosmeticColor,
  	Headgear: string?,
  	Back: string?,
  }
  ```
- **Throttle / Debounce khi kéo bảng màu (`≥ 0.1s`):** Chỉ preview cục bộ trên client trong lúc chọn màu, chỉ gửi `RemoteEvent` đồng bộ server khi ngừng kéo hoặc nhấn *Lưu / Xác nhận*.
- **Vệ sinh VRAM:** Khi tháo phụ kiện, gán `Image = ""` ngay; nếu có `ViewportFrame` / UI Preview trong Tủ đồ thì **ngắt vòng lặp animation khi người chơi đóng menu**.

---

## 5. Cộng hưởng trực tiếp với Gói A (`PR #15` & `STORY_BIBLE.md`)

### 5.1. So sánh tỷ lệ hiển thị (`12 px/stud` — số liệu từ `PR #15 @ fcc447a`)

| Thực thể | Chiều cao hiển thị | So với Hero **`40 px`** | So với Hero **`42 px`** | So với Hero **`48 px`** (cũ) |
| :--- | :---: | :---: | :---: | :---: |
| **`Runner` (`1.31×`)** | `42.0 px` (`3.50 studs`) | `1.05×` | `1.00×` | `0.88×` |
| **`Walker` (`0.84×`)** | `48.0 px` (`4.00 studs`) | `1.20×` | `1.14×` | `1.00×` |
| **`Dawn Beacon` (`1.00×`)** | `50.0 px` (`4.17 studs`) | `1.25×` | `1.19×` | `1.04×` |
| **`CRIMSON WARDEN` (`1.53×` mặc định)** | **`105.57 px`** (`8.80 studs`) | **`2.64×`** 🔥 | **`2.51×`** 🔥 | `2.20×` |
| **`CRIMSON WARDEN` (`1.85×` test)** | `127.65 px` (`10.64 studs`) | `3.19×` | `3.04×` | `2.66×` |

> **Kết luận quan trọng:** Nếu chọn **Hero Chibi `40–42 px`**, Boss ở mức **`1.53×`** đã tạo cảm giác áp đảo **`2.51–2.64×`** cực đẹp mà không cần phóng Boss lên `1.85×` — giữ độ nét hạt pixel đồng đều hơn giữa các nhân vật!

### 5.2. Gắn trang phục vào mạch truyện *Voxel Dawn* (Động lực chơi lại v0.5)
- **Thưởng hạ Boss Hồi I (`CRIMSON WARDEN`):** mở khóa *Mũ Sừng Mini Kẻ Gác Ngưỡng* hoặc *Khăn Choàng Huyết Thực*.
- **Thưởng thắp đủ 4 `Dawn Beacons` trong 1 trận:** mở khóa *Vương Miện Tàn Hỏa* (ánh vàng nhẹ).
- **4 biểu cảm mặt mini (1–2 frame nhỏ xíu):** Bình thường (`• •`) → Đang bắn (nhíu mày) → Trúng đòn (`>_<`) → Thắng `DAWN RECLAIMED` (`^_^`).

---

## 6. Phân kỳ thực thi (vừa sức team 2 người)

| Phiên bản | Phạm vi đề xuất | Trạng thái |
| :--- | :--- | :---: |
| **v0.1 (Demo hiện tại)** | **1 base chibi** + `2–3` kiểu tóc/mũ + đổi màu cơ bản (không chặn milestone demo bằng Shop/DataStore). | Chờ Gói B chốt |
| **v0.5 (Tủ đồ hoàn chỉnh)** | Wardrobe UI xem trực tiếp, `4–6` món mỗi slot, bảng màu RGB, thưởng phụ kiện Boss/Beacon, lưu `DataStore`. | Khung tương lai |

---

## 7. Tài liệu tham khảo

- **Roblox Creator Docs:** [`ImageLabel`](https://create.roblox.com/docs/reference/engine/classes/ImageLabel) (`ImageRectOffset`, `ImageRectSize`, `ImageColor3`, `ResampleMode.Pixelated`), [`BillboardGui`](https://create.roblox.com/docs/reference/engine/classes/BillboardGui), [`DataStoreService`](https://create.roblox.com/docs/reference/engine/classes/DataStoreService).
- **Tham chiếu thiết kế game (định tính):** *Stardew Valley* (ConcernedApe), *Terraria* (Re-Logic), *Soul Knight* & *Soul Knight Prequel* (ChillyRoom), *Hollow Knight* (Team Cherry), *Cult of the Lamb* (Massive Monster), *Enter the Gungeon* (Dodge Roll).
