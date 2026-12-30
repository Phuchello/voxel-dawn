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
| Hình dáng & kích thước | Vuông phẳng `96×96` | **Bát giác `64×64` (`~3,840 studs²`, `-58%`)** | Chặt góc chết; **mục tiêu thử nghiệm framing chặt hơn** (chưa có phép đo chứng minh 100%; cần đo thực tế khi Hero đứng giữa lẫn sát mép sân trên cả `16:9` và màn hẹp `640×360` có HUD) |
| Wave 5 Blood Moon | Không đổi | **Thu hẹp viền nguy hiểm về `52×52`** | Tạo áp lực không gian rõ rệt khi Boss xuất hiện, chặn chiến thuật chạy vòng mép vô hạn. Lưu ý biên an toàn nằm ở `±26` trong khi vùng sáng Beacon `(±18, ±18)` bán kính `14` vươn tới `18 + 14 = 32 studs` (`6 studs` vượt mỗi mép): **quy ước thử nghiệm là cắt hiệu ứng & buff Beacon đúng tại biên an toàn `±26`** (vùng nguy hiểm Blood Moon luôn ưu tiên hơn ngoài `±26`; không được nhận buff trong `6 studs` ngoài mép) |
| 4 Dawn Beacon | `(±30, ±30)` cách `60` | **`(±18, ±18)` cách `36 studs` (4 vùng sáng riêng)** | Với bán kính `14 studs`, hai trụ kề cách nhau **`36 − 2×14 = 8 studs`** và cách tâm `(0, 0)` **`25.46 studs`** (`18√2`). Nghĩa là đây là **4 túi sáng độc lập có khe hở `8 studs`**, buộc người chơi di chuyển/dash giữa các trụ thay vì đứng im tại tâm. *(Nếu sau playtest muốn có vùng giao chung diện tích dương ở tâm `(0, 0)` mà vẫn giữ `r = 14 studs`, cần đặt trụ với `|x| = |z| < 14/√2 ≈ 9.90` — ví dụ `(±9, ±9)`, cách tâm `9√2 ≈ 12.73 < 14`; còn nếu đặt ở `(±12, ±12)` thì cách tâm `12√2 ≈ 16.97 > 14` nên chỉ hai trụ kề giao nhau mà tâm vẫn chưa sáng, muốn sáng tâm phải tăng bán kính `r ≥ 17 studs`.)* |
| Vật cản chiến thuật | 4 thùng giống nhau | **2 `TallSunPillar` + 2 `LowReliquaryBarricade`** | `TallSunPillar` (`x=±11, z=0`): chặn orb Pilgrim & **dừng/choáng Boss `Charge`** (vạch đỏ phải dừng cùng điểm hitbox server). `LowReliquaryBarricade` (`x=0, z=±13`): bắn xuyên qua, **làm chậm Sói** (xem ma trận tương tác ở mục 3) |
| Tầm bắn `VoxelRifle` | `120 studs` | **`44 studs` (`0.69×` sân)** | Buộc tiến gần trung tâm, giữ nhịp giao tranh sắc nét |
| Tầm bắn `PixelShotgun` | `55 studs` | **`22 studs` (`0.34×` sân)** | Đúng bản sắc cận chiến sát thương lớn (`Risk ↔ Reward`) |

## 3. Ma trận tương tác 6 đối tượng × 2 loại vật cản & Lộ trình thử nghiệm

> **Chưa đổi thông số mặc định.** Phải kiểm thử tách từng biến để biết chính xác yếu tố nào tạo ra thay đổi cảm giác chơi.

### Bảng tương tác bắt buộc khi đưa vật cản vào bản thử

| Đối tượng | `TallSunPillar` (`x=±11, z=0`) | `LowReliquaryBarricade` (`x=0, z=±13`) |
| --- | --- | --- |
| **Người chơi** | Chặn di chuyển (trượt quanh cột) | Chặn bước đi thường (trượt quanh rào) |
| **Eclipse Wolf** | Chặn di chuyển (vòng qua cột) | Làm chậm / ngắt đà vồ; **bắt buộc kiểm thử pathfinding & mép rào để Sói không kẹt đường** |
| **Đạn người chơi** | Bị chặn (không xuyên cột) | **Bắn xuyên qua được** |
| **Đạn Eclipse Pilgrim** | Bị chặn (dùng nấp cắt LoS) | Bay qua được (không che orb tầm cao) |
| **Sentry (ray / đạn)** | Bị chặn (không bắn xuyên cột) | **Kiểm tra ray Sentry bắn qua sạch**, tránh bị rào nuốt tia |
| **Boss Blood Charge** | **Dừng và gây choáng ngắn — bắt buộc: vạch đỏ telegraph phía client phải cắt dừng đúng cùng điểm với hitbox server** | Phá trượt qua hoặc đẩy lùi nhẹ (chốt khi playtest) |

### Lộ trình thử nghiệm cô lập biến (giữ nguyên wave & đội hình)

1. **Bước 1:** Nén sân **`96×96 → 64×64`** (giữ nguyên tầm bắn & không thu hẹp). Đo độ phủ khung hình khi Hero đứng giữa lẫn sát mép trên `16:9` và màn hẹp có HUD.
2. **Bước 2:** Bổ sung thu hẹp **Blood Moon `64×64 → 52×52`** (cắt buff/hiệu ứng sáng Beacon tại biên `±26`). **Bài kiểm tra bắt buộc sát mép:** đứng lần lượt tại **`25.5`, `26.0`, `26.5 studs`** để xác nhận người chơi **không bao giờ nhận đồng thời cả buff Dawn Beacon lẫn sát thương viền Blood Moon**.
3. **Bước 3:** Sau khi chốt bước 1–2 mới đổi tầm bắn **`VoxelRifle 120 → 44`** và **`PixelShotgun 55 → 22`**.

## 4. Đối chiếu trực quan Framing & Mật độ với chuẩn thể loại

![Bảng đối chiếu framing giữa 20MTD, EtG, PZA, SKP, Thronefall và Voxel Dawn v17](images/fig04_visual_reference_board.png)

Nhận xét từ bảng đối chiếu: chất lượng mỹ thuật Boss/Mob `v17` đã đủ nổi bật trên nền tối kiểu *20 Minutes Till Dawn* & *Enter the Gungeon*, nhưng mật độ chiến trường vẫn còn loãng so với *Soul Knight Prequel* / *Pixel Zombie Arena*. **Nén sân `96 → 64` + siết tầm bắn** là đòn bẩy rẻ nhất để lập tức tăng độ kịch tính lên gấp đôi mà không phải vẽ thêm hàng chục con quái.
