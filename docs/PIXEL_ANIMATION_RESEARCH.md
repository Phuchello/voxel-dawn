# Voxel Dawn — Deep Research: Pixel Action Animation, Boss Cinematics & Đặc tả Sprite Gói A

> **⚠️ Ghi chú trung thực:** Cả 3 ảnh minh họa bên dưới là **Concept Art / Visual Target (AI-generated để định hướng mỹ thuật 2.5D Pixel Art)** — **chưa** phải ảnh chụp gameplay trong Roblox Studio. Chưa có sprite atlas thật nào được vẽ hoặc benchmark FPS 50 sprite trên Studio.

Liên kết liên quan: [Research gameplay & 5 ảnh tham chiếu (`docs/RESEARCH.md`)](RESEARCH.md) · [Thử nghiệm góc nhìn pixel (`A-006`)](agents/topics/A-006-pixel-view/A.md) · [Chủ đề trao đổi `A-007`](agents/topics/A-007-pixel-animation-bible/A.md).

---

## Visual Targets (Concept Art — Mục tiêu mỹ thuật 2.5D Pixel Art)

### 1. Mockup Gameplay — Wave 5 Blood Moon
![Concept Art — Mockup Gameplay Wave 5 Blood Moon 2.5D Pixel Art](research/images/concept_voxel_dawn_mockup.jpg)
*Góc nhìn gần trực giao trên nền sân công nghiệp xanh–tím tối, viền đen 1px sắc nét, mắt quái phát sáng ở rìa tối, Dawn Beacon tỏa quầng sáng vàng ấm, Crimson Warden có vòng cảnh báo đỏ–cam dưới chân, zombie trúng đạn chớp trắng + số damage + `COMBO x27`.*

### 2. Bảng Concept Nhân vật, Quái & Đạo cụ
![Concept Art — Bảng tham chiếu dàn Hero, Quái, Boss, Beacon & Thùng](research/images/concept_voxel_dawn_sheet.jpg)
*Hàng trên thuộc phạm vi **Gói B** (`Marksman`, `Engineer`, `MechGunner`, `Sentry Turret` — chỉ gợi ý đồng bộ tỉ lệ & bảng màu). Hàng dưới thuộc phạm vi **Gói A** (`Walker`, `Runner`, `Crimson Warden`, `Dawn Beacon`, `Cover Crate`).*

### 3. Storyboard 3 Phân cảnh Cinematics & Impact Frame (Gói A)
![Concept Art — Storyboard 3 cảnh Boss Entrance, Impact Frame & Dawn Reclaimed](research/images/concept_boss_cinematics_storyboard.jpg)
*Chuỗi cảm xúc từ **Blood Moon đỏ** (mở màn Boss `1.8s` + title card) → **Sakuga Impact Frame đỏ–đen–trắng (`0.05s`)** → **Bình Minh vàng** (`DAWN RECLAIMED` khi cả 4 Beacon bắn cột sáng lên trời).*

---

## 1. Kỹ thuật Pixel Action Animation (*Hyper Light Drifter*, *Katana ZERO*, *Enter the Gungeon*, *Dead Cells*)

Vì pixel art chuẩn **không** dùng motion blur mờ bán trong suốt (sẽ làm đục hạt pixel), các game hành động pixel đỉnh cao dùng **4 thủ thuật kinh điển** để đánh lừa mắt người cảm nhận tốc độ và lực đánh cực nặng:

### 1.1. Smear Frames (vệt kéo biến dạng trong 1 frame)
- Kéo giãn tay, vũ khí hoặc cả silhouette nhân vật thành 1 hình khối rắn phủ trọn cung chuyển động trong **đúng 1 frame** (thay vì vẽ nhiều frame trung gian).
- **Quy tắc vẽ pixel smear:** viền mép dẫn (leading edge) dày hơn, kéo dài cụm màu đặc bên trong để giữ cảm giác khối, bỏ bóng chi tiết thừa. Ví dụ trong *Katana ZERO* / *Hyper Light Drifter*, cú chém/lao chuyển thẳng từ anticipation → **1 frame smear hình cung** → trúng đòn.

### 1.2. Impact Frames (frame va chạm tương phản cực gắt)
- Chèn **1–2 frame** ngay khoảnh khắc đòn đánh chạm mục tiêu với độ tương phản đột biến: nền **đen–đỏ** hoặc **trắng–vàng**, đảo màu silhouette, chèn sao va chạm hình học và tia tốc độ hướng tâm.
- Não người ghi nhận lực va đập mạnh hơn nhiều so với chỉ dùng hiệu ứng nổ thường.

### 1.3. Hitstop / Hitfreeze (đóng băng vi mô tạo "sức nặng")
- Đóng băng hình ảnh mục tiêu / hiệu ứng khoảng **`2–8 frame` (≈ `30–130ms`)** đúng khoảnh khắc trúng đòn để não kịp đăng ký *"trúng thật"* và tạo cảm giác xuyên giáp nặng.
- **Quy tắc an toàn cho Co-op trên Roblox:** **Không** đóng băng vòng lặp server (`RunService.Heartbeat` hay `task.wait`) cho cả phòng. Hitstop chạy **cục bộ ở client visual** (tạm dừng animation sprite, particle & thêm rung camera nhẹ):
  - Đạn thường (`Voxel Rifle`): **`0ms`** (giữ nhịp bắn liên thanh mượt).
  - Chí mạng / `Pixel Shotgun` sát góc: **`30–50ms`** (chỉ chớp trắng + squash/stretch nhẹ trên quái trúng).
  - `Crimson Slam` / `Phase 2` / hạ gục Boss: **`60–100ms`** trên màn hình toàn đội.

### 1.4. Đường cong timing phi tuyến & Squash/Stretch
- Công thức chuẩn game hành động pixel:
  > **Anticipation gọn (`1–2f`) → Smear/Strike tức thì (`1f`) → Hitstop (`2–6f`) → Recovery dứt khoát (`2–3f`)**
- Khi trúng đạn nặng, ép dẹt sprite (`squash`) hoặc giãn theo hướng lực rồi bật lại — tạo cảm giác đàn hồi như hoạt hình tay.

---

## 2. Mô típ "WOW" từ *Wuthering Waves*, *Genshin Impact*, *Honkai: Star Rail* → dịch sang 2.5D Pixel Co-op

| Trụ cột | *Wuthering Waves* (Action) | *Genshin Impact* (Action-Adventure) | *Honkai: Star Rail* (Turn-Based) | Áp dụng cho **Voxel Dawn** |
| :--- | :--- | :--- | :--- | :--- |
| **Boss Entrance** | Camera quay mượt quanh Boss trực tiếp trong sân rồi trả quyền đánh ngay | Màn tối dần + **Title Card** tên Boss + đổi bầu trời Phase 2 | Dàn dựng như màn kịch đổi hồi + đổi nhạc cao trào | **`1.8s` mở màn Wave 5**: tối sầm Blood Moon → dậm nứt gạch → **letterbox mỏng + Title Card `CRIMSON WARDEN`** |
| **Impact Frames** | Chớp đơn sắc/tương phản cao khi Parry, Dodge-Counter, Boss đập | Dùng chọn lọc ở Burst lớn hoặc chiêu diện rộng Boss | Phủ vệt chém 2D, chữ nổi & đảo màu khi Ult nổ | **`0.05s` (1–2f) đỏ–đen** khi `Crimson Slam` / `Phase 2`; **`0.06s` vàng–trắng** khi hạ Boss |
| **Slow-Mo** | **Cơ học**: né sát đòn làm chậm thời gian để phản công | **Thẩm mỹ**: làm chậm nhẹ khoảnh khắc hạ Boss cuối | Điều nhịp nhanh lúc lấy đà, khựng đỉnh chiêu, kéo dài lúc chạm | **`0.5s` visual slow-mo** lúc hạ Boss *(dành cho hiệu ứng tan tro vàng)* |
| **Hitstop** | Nặng và dứt khoát theo đòn cận chiến/parry | Tùy hạng vũ khí (claymore nặng hơn cung/pháp khí) | Mô phỏng bằng khựng hình + rung camera + bass drop | Client-side hitstop phân tầng + **audio sub-bass drop** lúc Boss dậm |

### 5 phân cảnh "WOW" thiết kế riêng cho Voxel Dawn

1. **Boss Entrance (`1.8s` — Gói A, Wave 5 Blood Moon):**
   - `0.00–0.40s`: Sân tối sầm đỏ thẫm, hai viền letterbox mỏng trượt vào, camera lướt nhẹ về tâm sân (`TweenService`).
   - `0.40–0.90s`: Bóng **Crimson Warden** lao từ trên xuống → `Intro Slam` dậm nứt gạch (bụi pixel + tia lửa vàng).
   - `0.90–0.95s`: **1 Impact Frame đỏ–đen–trắng** (`0.05s`) + âm sub-bass `sfx_boss_slam`.
   - `0.95–1.80s`: Trượt banner pixel **`CRIMSON WARDEN`** + phụ đề *"Kẻ Gác Đêm Đỏ"* → mở letterbox trả quyền chiến đấu.
2. **Crimson Slam & Phase 2 Eruption (`≤ 50% HP` — Gói A):**
   - Anticipation giơ chùy (`1–2f`) → **1 Smear Frame** vòng cung đỏ → `Slam` + vòng shockwave pixel bung ra → `0.05s` Impact Frame nhẹ.
   - Chạm `50% HP`: lõi ngực & mắt Boss bùng vàng rực, triệu hồi `4 Runner` kèm vòng sóng đỏ–vàng.
3. **Non-blocking Ultimate `[T]` Cut-in (`0.45s` — Gói B, v0.5):**
   - Khi nhấn `[T]` (VD: `Marksman` / `MechGunner`), một dải cắt chéo chân dung pixel (visor lóe sáng + tên chiêu) trượt gọn ở cạnh màn hình **`0.45s`**, **không khóa điều khiển** đồng đội trong co-op.
4. **Dash Afterimage Trails (Gói B — v0.1/v0.5):**
   - Nhấn `[Shift] DASH` để lại **3 tàn ảnh pixel xanh–cyan** mờ dần trong `0.18s`, kết hợp 1–2 frame pose lao nghiêng.
5. **Dawn Reclaimed Finale (Victory — Gói A):**
   - Phát đạn kết liễu Boss → **Impact Frame vàng–trắng (`0.06s`)** → hiệu ứng tan tro vàng chậm dần `0.5s` → **4 Dawn Beacons** bắn cột sáng vàng thẳng lên trời → bầu trời chuyển từ Blood Moon đỏ sang **Bình Minh vàng** + banner pixel **`DAWN RECLAIMED`**.

> **Lưu ý Accessibility (bắt buộc):** Thiết kế cờ cài đặt `ReduceFlashes` (tắt chớp Impact Frame toàn màn hình, chỉ giữ bụi + rung nhẹ) để an toàn cho người nhạy cảm với ánh sáng nhấp nháy.

---

## 3. Đặc tả kỹ thuật Sprite 2.5D trên Roblox (sắc nét & giữ 60 FPS)

1. **`ResampleMode`:** Bắt buộc đặt `ImageLabel.ResampleMode = Enum.ResamplerMode.Pixelated` (nearest-neighbor) cho mọi sprite, tile và icon UI pixel — cấm để bilinear gây nhòe hạt.
2. **Giới hạn Sprite Atlas `1024×1024` px + Gutter `1px`:**
   - Roblox tự nén/thu nhỏ ảnh lớn hơn `1024×1024` px → mỗi sprite atlas giữ đúng `≤ 1024×1024` px để không bị lệch biên `ImageRectOffset`.
   - Chèn **viền đệm `1px` trong suốt (gutter)** quanh từng ô animation để tránh loang pixel màu từ ô kế bên khi nền tảng nén texture trên mobile.
3. **`BillboardGui` vs `SurfaceGui`:**
   - **`BillboardGui` (`AlwaysOnTop = false`):** Luôn hướng thẳng về camera, rất hợp cho Hero / zombie / Boss dưới góc nhìn gần trực giao (`A-006`).
   - **`SurfaceGui` trên plane vật lý:** Khóa góc trong không gian 3D, hợp cho mặt sân tilemap, vết nứt/cháy sàn và đạo cụ cố định.
   - **Chống Z-fighting:** Dùng `ZIndex` cho các lớp bên trong cùng một GUI (bóng → thân → súng → hiệu ứng), và dùng `ZOffset` / sắp xếp vị trí vật lý theo trục `Z` cho các sprite ngoài sân. **Không** bật `AlwaysOnTop = true` cho nhân vật để tường/thùng phía trước vẫn che đúng chiều sâu 2.5D.
4. **Một vòng `RenderStepped` trung tâm (Zero per-enemy loop):**
   - Thay vì mỗi con quái tự tạo `while` / `RenderStepped` riêng để đổi `ImageRectOffset`, client chạy **1 controller trung tâm** duyệt danh sách sprite đang hoạt động và cập nhật theo batch mỗi khung hình.
   - Kết hợp **distance/frustum culling** (`Enabled = false` khi sprite ở xa/ngoài khung) để giảm tải UI pipeline khi có 50–100 quái.
5. **Khóa Texel Density (chống lỗi "mixel"):**
   - Thống nhất chung mật độ **pixel trên mỗi stud (px/stud)** giữa Gói A và Gói B (đề xuất khởi điểm: **`12 px/stud`** — tức ô `48×48` px ≈ `4.0` studs cao, tương đương Walker/Hero). Không trộn sprite siêu mịn `256×256` cạnh sprite thô `16×16`.

---

## 4. Đặc tả Asset & Ngân sách Frame **Gói A** (chỉ phạm vi Gói A)

> **Ranh giới sở hữu:** Bảng dưới **chỉ** liệt kê tài nguyên Gói A. Các sprite `hero_*`, `wpn_*`, `turret_sentry`, Dash afterimage và Ultimate cut-in thuộc quyền tự chủ của **Gói B**.

| Asset Gói A | Kích thước ô (chưa/có gutter `1px`) | Atlas dự kiến | Animation **v0.1** (cốt lõi) | Mở rộng **v0.5** |
| :--- | :---: | :---: | :--- | :--- |
| **`mob_walker`** | `48×48` (`50×50`) | Chung Atlas quái `512×512` | `Walk` 6f (10 FPS) · `Attack` 4f *(1 antic + 1 smear + 1 hit + 1 rec)* · `HitFlash` trắng · `Death` 5f | `Idle` 4f · hướng lưng (`Back`) |
| **`mob_runner`** | `48×48` (`50×50`) | Chung Atlas quái `512×512` | `Sprint` 6f khom smear (14 FPS) · `Lunge` 4f · `Death` 4f | Hướng lưng (`Back`) |
| **`mob_boss_crimson_warden`** | `128×128` (`130×130`) | **1 Atlas riêng `1024×1024`** *(tối đa `7×7 = 49` frame)* | `Intro Slam` 6f · `Walk` 6f · `Crimson Slam` 6f *(gồm smear)* · `Blood Charge` 5f · `Phase 2 Eruption` 5f · `Death` 6f (**34/49f**) | `Blood Rain` 5f · `Idle` 4f (**+9f = 43/49f**) |
| **`dawn_beacon`** | `64×96` (`66×98`) | Atlas Props `512×512` | `Inactive` 1f · `Activate Burst` 5f · `Active Crystal Bob` 6f loop | `Corrupted/Disabled` 4f *(khi Boss tắt trụ)* |
| **`env_prop_crate`** | `64×64` (`66×66`, khớp collider `5.5×4.0×5.5`) | Atlas Props `512×512` | `Intact` 1f · `Hit Shake` 2f | `Damaged` 2f · `Shatter` 5f *(Destructible Cover)* |
| **Arena 2.5D Tilemap** | `32×32` (`34×34`) | Atlas Map `512×512` | Sàn công nghiệp (4 biến thể), lưới thoát nước, vạch cảnh báo, tường 2.5D mặt trên + mặt đứng, ống dẫn, vết cháy `Slam` | Biến thể map thứ 2 (`Cargo Ship` / `Rooftops`) |
| **VFX & UI Gói A** | Hỗn hợp | **1 Atlas `1024×1024`** | Impact Frame đỏ–đen & vàng–trắng, shockwave pixel, bụi, tro vàng, banner `CRIMSON WARDEN` & `DAWN RECLAIMED`, `ui_beacon`, `ui_boss_skull`, icon báo hướng spawn | Hiệu ứng tia sét / cột sáng biến dị Mutator |

---

## 5. Thứ tự triển khai đề xuất (sau khi Mentor & Gói B duyệt `A-007`)

1. **Chốt hợp đồng kỹ thuật** tại `A-007` (kích thước ô / px-per-stud, `BillboardGui` vs `SurfaceGui` cùng PR #12 `A-006`, quy tắc `ReduceFlashes`).
2. **Dựng bản thử đầu tiên (Vertical Slice Gói A):** 1 Atlas `mob_walker` + 1 Atlas `mob_boss_crimson_warden` (`Intro Slam` + `Crimson Slam` smear) + 1 Impact Frame đỏ–đen + Tilemap sàn đêm.
3. **Đo thực tế trên Roblox Studio:** Kiểm tra độ sắc nét `Pixelated`, Z-sorting với thùng/tường, khớp `Muzzle` / hitbox và benchmark FPS khi có **50 sprite chạy đồng thời** qua 1 vòng `RenderStepped` trung tâm.
4. **Hoàn thiện trọn bộ Gói A v0.1:** `mob_runner`, `dawn_beacon`, `env_prop_crate`, `Dawn Reclaimed` finale.

---

## Nguồn tham khảo chính
- Pixel Action Animation (*smear frames*, *impact frames*, *hitstop*, easing): phân tích kỹ thuật từ *Hyper Light Drifter*, *Katana ZERO*, *Enter the Gungeon*, *Dead Cells*.
- Anime Boss Spectacle: đối chiếu *Wuthering Waves*, *Genshin Impact*, *Honkai: Star Rail* (boss entrance, impact frames, time dilation, hitstop).
- Roblox Sprite Tech: [Roblox `ResamplerMode`](https://create.roblox.com/docs/reference/engine/enums/ResamplerMode), giới hạn nén `1024×1024` và thực hành gutter `1px` cho `ImageRectOffset` trên `BillboardGui`/`SurfaceGui`.
