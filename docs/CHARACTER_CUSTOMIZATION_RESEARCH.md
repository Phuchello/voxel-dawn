# Voxel Dawn — Deep Research: Hệ thống Nhân vật Chibi Pixel & Tự Phối Trang Phục (`Paper-Doll`)

> **Mục tiêu:** Đưa phong cách **nhân vật chibi nhỏ gọn, dễ thương, tự build trang phục theo ý thích** (vibe *Roblox* × *Soul Knight* × *Cult of the Lamb*) vào *Voxel Dawn* mà vẫn **tối ưu hiệu năng**, **vừa sức team 2 người**, và **cộng hưởng mạnh với Boss hắc ám của Gói A**.
>
> **Ranh giới sở hữu:** Toàn bộ code/art của **Hero, Tủ đồ (Wardrobe UI), `WeaponMount` và DataStore** thuộc quyền sở hữu của **Gói B**. Tài liệu này do **Gói A** tổng hợp để hai bên và **Mentor (Codex)** thống nhất tỷ lệ, thẩm mỹ và móc thưởng từ Boss.

---

## 1. Tóm tắt điều hành (Executive Summary)

- **Thẩm mỹ tương phản gây nhớ:** *"Hero Chibi vuông mini (`42 px`: đầu `19 px` + thân/chân `23 px`, `~1:1.2` trong ô `48×48`) × Boss Dark Fantasy khổng lồ (`105.57 px @ 1.53×`)"* tạo đúng công thức **David vs Goliath**.
- **Giải luôn bài toán tỷ lệ PR #15:** Khi chốt Hero **`42 px`**, Boss ở mức **`1.53×`** (`105.57 px`) tự động cao gấp **`2.51×`** nhân vật — cực kỳ áp đảo mà **không cần kéo Boss lên `1.85×`** (tránh vỡ hạt *mixel*).
- **Kiến trúc gọn cho team 2 người:** Dùng **Paper-Doll 6 lớp `ImageLabel`** (gộp mặt vào `Body`, tách riêng `Hair`) + mẹo **Head-Bobbing** (đầu/mũ/tóc nhún `1–2 px` theo bước chân, không kéo raycast/`WeaponMount`) + **Grayscale `ImageColor3` Tinting** để mở rộng tổ hợp màu mà hạn chế vẽ lặp. *(Hiệu năng thực tế sẽ xác minh bằng bài benchmark ở Mục 3.)*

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

Học từ cách tách lưới đồng nhất của ***Stardew Valley*** (lưới cố định, tô màu trực tiếp), ***Terraria*** (xếp lớp giáp/vanity/thuốc nhuộm) và ***Soul Knight Prequel*** (tách rõ thân–đầu–vũ khí top-down), *Voxel Dawn* dùng 1 `BillboardGui` (`ResampleMode.Pixelated`, `LightInfluence = 0`, ô `48×48 px`, **Hero cao `42 px`** = đầu `19 px` + thân/chân `23 px`) gồm **tối đa 6 `ImageLabel`** (gộp **Face vào `Body`**, tách riêng **`Hair`** theo thống nhất với Mentor & `A-009/B.md`):

```text
[Hero BillboardGui — ô 48x48 px, thân Hero 42 px (~1:1.2)]
Hướng Nam (nhìn xuống — từ sau ra trước):
  ZIndex 1 · Back      (Áo choàng, khăn quàng, ba lô, cánh mini)
  ZIndex 2 · Body      (Thân chibi CÓ MẶT — giữ màu da và mắt cố định ở v0.1)
  ZIndex 3 · Outfit    (Áo khoác, hoodie, giáp mini grayscale -> nhuộm ImageColor3)
  ZIndex 4 · Hair      (Kiểu tóc riêng — nhuộm màu tự do)
  ZIndex 5 · Headgear  (Mũ tai mèo, mũ phù thủy, sừng Boss mini)
  ZIndex 6 · Weapon    (Súng quay độc lập theo góc chuột — WeaponMount của Gói B)

Hướng Bắc (nhìn lên — từ sau ra trước):
  ZIndex 1 · Weapon    (Đưa nòng súng ra sau thân/vai)
  ZIndex 2 · Body      (Lưng chibi KHÔNG MẮT)
  ZIndex 3 · Outfit    (Mặt sau áo/giáp)
  ZIndex 4 · Back      (Áo choàng/ba lô che lưng)
  ZIndex 5 · Hair      (Tóc gáy)
  ZIndex 6 · Headgear  (Mũ phía trên cùng)
```

*(**Hysteresis `±5°`:** khi hướng ngắm gần phương ngang, giữ nguyên bộ thứ tự `ZIndex` cũ trong dải `±5°` để tránh nhấp nháy lớp. Kiểm tra cả hai bên khi lật ngang để chắc chắn mũ không che mắt, áo choàng không cắt gáy và nòng súng vẫn đọc rõ.)*

### Ba kỹ thuật giảm công vẽ & Kế hoạch benchmark thực tế

1. **Head-Bobbing (`1–2 px` theo bước chân):**
   - Vẽ frame động cho `Body` + `Outfit`; các lớp **`Hair`, `Headgear`, `Back`** giữ ít frame và tự nhún `1–2 px` theo nhịp đầu (tuyệt đối **không** làm lệch raycast hay `WeaponMount`/`Muzzle`).
2. **Grayscale Base + `ImageColor3` Tinting:**
   - Vẽ phần cần tô màu bằng tông **trắng–xám sáng** (giữ riêng viền đen/tối `#101018`, vì trong phép nhân màu `#000 × RGB ≈ #000`).
   - Dùng `ImageLabel.ImageColor3` của Roblox để nhuộm nhiều màu áo/tóc **mà không cần upload thêm file PNG** (v0.1 giữ màu da và mắt cố định).
3. **Pack Atlas, Đồng bộ Hit-Flash & Kế hoạch Benchmark (chưa kết luận trước khi đo):**
   - Gộp phụ kiện vào **1–2 atlas `≤ 512×512`** (`1px` gutter, `ResampleMode.Pixelated`).
   - Giới hạn **`≤ 6 ImageLabel / người chơi`** (đồng bộ chớp trắng/mờ cùng lúc qua cả 6 lớp khi trúng đòn hoặc Dash).
   - **Kế hoạch benchmark bắt buộc trước khi chốt kiến trúc v0.5:** thử nghiệm ma trận **1 vs 4 Hero × 1 vs 6 lớp × 40 quái**; sau khi ảnh tải xong, chạy **3 lượt × 60 giây**, ghi **`p50` / `p95` frame time**, bộ nhớ ảnh, và số lượng instance sau **20 lần thay trang phục** liên tiếp.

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
- **Thưởng thắng trận Hồi I (chỉ mở khóa khi đạt `Victory`, KHÔNG dùng `BossDefeat` vì có thể còn `Runner` sống sau khi Boss gục):** mở khóa *Mũ Sừng Mini Kẻ Gác Ngưỡng* hoặc *Khăn Choàng Huyết Thực*.
- **Thưởng thắp đủ 4 `Dawn Beacons` trong 1 trận thắng (`Victory`):** mở khóa *Vương Miện Tàn Hỏa* (ánh vàng nhẹ).
- **4 biểu cảm mặt mini (vẽ trên lớp `Body`, v0.5):** Bình thường (`• •`) → Đang bắn (nhíu mày) → Trúng đòn (`>_<`) → Thắng `DAWN RECLAIMED` (`^_^`).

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
