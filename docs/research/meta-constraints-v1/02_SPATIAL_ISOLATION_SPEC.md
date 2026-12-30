# 02 — Đặc tả Cô lập Không gian: Nén Sân `96×96 → 64×64` (`-58%` Diện Tích)

![Blueprint so sánh sân 96x96 hiện tại và Bát giác Solar Sanctum 64x64 đề xuất](images/fig01_arena_compression_blueprint.png)

> **Dữ liệu bảng so sánh:** [data/spatial_metrics_comparison.csv](data/spatial_metrics_comparison.csv).

## 1. Kiểm toán định lượng lỗi không gian hiện tại (`main` / `v17`)

Đo trực tiếp từ `src/shared/Config/GameConfig.luau` và `Weapons.luau`:

| Thông số | Giá trị hiện tại | Hệ quả gameplay |
| --- | --- | --- |
| Kích thước sân (`ARENA_SIZE`) | `96×96 studs` (`9,216 studs²`) | Lớn hơn khung hình `16:9` thực tế (~`82×50 studs`) → **4 góc sân thành vùng chết trống trải** |
| Vị trí 4 Dawn Beacon | `(±30, ±30)` — cách nhau **`60 studs`** | Quầng sáng rời rạc, không ghép thành tuyến phòng thủ hay điểm tụ co-op |
| Vật cản (`CoverCrate`) | `4` thùng nhỏ nằm rời | Chỉ cản đạn thuần túy, không tạo tương tác địa hình với Boss hay Sói |
| Tầm bắn `VoxelRifle` / `PixelShotgun` | `120` / `55 studs` (`1.25×` / `0.57×` cả map!) | Bắn trúng quái ngoài màn hình mà không chịu rủi ro; biến `Shotgun` thành súng tầm trung |

So chiếu với chuẩn ngành (đã xác minh):
- ***The Binding of Isaac*:** khóa cứng `13×7` ô trọn trong 1 khung hình.
- ***Soul Knight*:** phòng chuẩn `15×15` ô có tường bao & cột che gần.
- ***Brotato*:** sân cố định `2000×1500` units (tướng `Old` ép nhỏ còn `~67%` để đẩy căng thẳng né tránh).
- ***Warm Snow* / *Otherworld Legends*:** sân courtyard nhỏ vừa `1–1.3×` màn hình, ép người chơi dùng *dash* & chọn góc áp sát.

## 2. Đề xuất cô lập: Bát giác Solar Sanctum `64×64` + Thu hẹp Blood Moon `52×52`

| Hạng mục | Hiện tại | Đề xuất `A-014` | Lý do thiết kế |
| --- | --- | --- | --- |
| Hình dáng & kích thước | Vuông phẳng `96×96` | **Bát giác `64×64` (`~3,840 studs²`, `-58%`)** | Chặt góc chết, **100% sân đọc trọn trong 1 khung hình `16:9`** có tường đá & vực sâu bao quanh |
| Wave 5 Blood Moon | Không đổi | **Thu hẹp viền nguy hiểm về `52×52`** | Tạo áp lực không gian rõ rệt khi Boss xuất hiện, chặn chiến thuật chạy vòng mép vô hạn |
| 4 Dawn Beacon | `(±30, ±30)` cách `60` | **`(±18, ±18)` cách `36 studs`** | Bán kính sáng `14 studs` giao thoa nhẹ ở trung tâm → tạo **vùng an toàn chung & năng lượng cho Turret** |
| Vật cản chiến thuật | 4 thùng giống nhau | **2 `TallSunPillar` + 2 `LowReliquaryBarricade`** | `TallSunPillar` (`x=±11, z=0`): chặn cầu lửa Pilgrim & **làm Boss `Charge` bị choáng**. `LowReliquaryBarricade` (`x=0, z=±13`): đạn mình bắn qua được, **làm chậm đường vồ Sói** |
| Tầm bắn `VoxelRifle` | `120 studs` | **`44 studs` (`0.69×` sân)** | Buộc tiến gần trung tâm, giữ nhịp giao tranh sắc nét |
| Tầm bắn `PixelShotgun` | `55 studs` | **`22 studs` (`0.34×` sân)** | Đúng bản sắc cận chiến sát thương lớn (`Risk ↔ Reward`) |

## 3. Đối chiếu trực quan Framing & Mật độ với chuẩn thể loại

![Bảng đối chiếu framing giữa 20MTD, EtG, PZA, SKP, Thronefall và Voxel Dawn v17](images/fig04_visual_reference_board.png)

Nhận xét từ bảng đối chiếu: chất lượng mỹ thuật Boss/Mob `v17` đã đủ nổi bật trên nền tối kiểu *20 Minutes Till Dawn* & *Enter the Gungeon*, nhưng mật độ chiến trường vẫn còn loãng so với *Soul Knight Prequel* / *Pixel Zombie Arena*. **Nén sân `96 → 64` + siết tầm bắn** là đòn bẩy rẻ nhất để lập tức tăng độ kịch tính lên gấp đôi mà không phải vẽ thêm hàng chục con quái.
