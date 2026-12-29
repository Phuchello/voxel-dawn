# Voxel Dawn — Đặc tả Kỹ thuật & Nghiên cứu: Pixel Action Animation, Boss Cinematics & Sprite Gói A (v2)

> **⚠️ Ghi chú trung thực:** Cả 3 ảnh minh họa bên dưới là **Concept Art / Visual Target (AI-generated để định hướng mỹ thuật 2.5D Pixel Art)** — **chưa** phải ảnh chụp gameplay trong Roblox Studio. Chưa có sprite atlas PNG gốc nào được vẽ hoặc benchmark 50 sprite trên Studio.

Liên kết liên quan: [Research gameplay & 5 ảnh tham chiếu (`docs/RESEARCH.md`)](RESEARCH.md) · [Thử nghiệm góc nhìn pixel (`A-006`)](agents/topics/A-006-pixel-view/A.md) · [Chủ đề trao đổi `A-007`](agents/topics/A-007-pixel-animation-bible/A.md).

---

## Visual Targets (Concept Art — Mục tiêu mỹ thuật 2.5D Pixel Art)

### 1. Mockup Gameplay — Wave 5 Blood Moon
![Concept Art — Mockup Gameplay Wave 5 Blood Moon 2.5D Pixel Art](research/images/concept_voxel_dawn_mockup.jpg)

### 2. Bảng Concept Nhân vật, Quái & Đạo cụ
![Concept Art — Bảng tham chiếu dàn Hero, Quái, Boss, Beacon & Thùng](research/images/concept_voxel_dawn_sheet.jpg)
*Hàng trên thuộc phạm vi **Gói B** (`Marksman`, `Engineer`, `MechGunner`, `Sentry Turret` — chỉ gợi ý đồng bộ bảng màu & phong cách). Hàng dưới thuộc phạm vi **Gói A** (`Walker`, `Runner`, `Crimson Warden`, `Dawn Beacon`, `Cover Crate`).*

### 3. Storyboard 3 Phân cảnh Cinematics & Impact Frame (Gói A)
![Concept Art — Storyboard 3 cảnh Boss Entrance, Impact Frame & Dawn Reclaimed](research/images/concept_boss_cinematics_storyboard.jpg)
*Minh họa nhịp cảm xúc **Blood Moon đỏ** → **Impact Frame cục bộ** → **Bình Minh vàng** (`DAWN RECLAIMED` chỉ phát khi chuyển sang trạng thái `Victory`, tách biệt khỏi `BossDefeat` — xem Mục 2).*

> **Ba lưu ý kiểm chứng sau review PR #13:**
> 1. **Tiết chế chi tiết khi sản xuất sprite thật:** Ảnh concept có mật độ chi tiết giáp và nền khá dày; khi 50 zombie cùng xuất hiện, sprite thật phải ưu tiên mảng màu rõ và silhouette sạch để không nhiễu mắt.
> 2. **Tỉ lệ Boss chưa khớp giữa các ảnh AI:** Boss trong bảng nhân vật và trong mockup gameplay đang lệch tỉ lệ — sẽ chốt duy nhất theo **chiều cao cơ thể pixel gốc** (Mục 4).
> 3. **Ảnh AI không chứng minh chất lượng pixel thật:** Bắt buộc kiểm chứng bằng file PNG độ phân giải gốc (`48×48`, `128×128`), đường viền và chuyển động thực tế trong Studio.

---

## 1. Nguyên lý Pixel Action Animation *(phân biệt nguyên lý vs thông số đề xuất)*

Các game hành động pixel (*Hyper Light Drifter*, *Katana ZERO*, *Enter the Gungeon*, *Dead Cells*) **thường** kết hợp 4 thủ thuật sau để tạo cảm giác tốc độ và lực va đập *(đây là tổng hợp nguyên lý phổ biến, không phải quy tắc tuyệt đối cho mọi game pixel)*:

### 1.1. Smear Frames (vệt kéo biến dạng)
- Thay vì lạm dụng motion blur bán trong suốt (dễ làm đục hạt pixel), họa sĩ **thường** kéo giãn tay, vũ khí hoặc silhouette thành hình khối rắn phủ cung chuyển động trong **1–2 smear frame** tùy tốc độ đòn.
- Giữ mép dẫn (leading edge) rõ nét và cụm màu đặc bên trong để giữ cảm giác khối.

### 1.2. Impact Frames (frame va chạm tương phản cao)
- Chèn thoáng qua frame có độ tương phản đột biến (đen–đỏ, trắng–vàng, tia/ngôi sao hình học) đúng thời điểm va chạm nặng.
- Trong *Voxel Dawn*, v0.1 ưu tiên **Impact cục bộ quanh Boss** để vẫn giữ an toàn thị giác cho người chơi.

### 1.3. Phân tách đơn vị thời gian *(tránh nhầm animation FPS vs render FPS)*
- **Animation FPS** (VD: `10 FPS` = **`100 ms/frame`** sprite).
- **Render FPS** (VD: `60 FPS` ≈ **`16.67 ms/frame`** màn hình).
- **Thời lượng hiệu ứng (ms/s):**
  - `0.05s` (`50 ms`) ≈ **`3` render frame** ở 60 FPS (bằng nửa frame của anim 10 FPS).
  - `0.06s` (`60 ms`) ≈ **`3–4` render frame** ở 60 FPS.

### 1.4. Hitstop / Hitfreeze *(thông số đề xuất cho Voxel Dawn v0.1 — client-side)*
Chỉ áp dụng **cục bộ ở visual của client**, **tuyệt đối không** dừng input người chơi, camera ngắm, vòng lặp mô phỏng server hay đồng hồ cảnh báo đòn đánh:

| Tình huống | Thời lượng đề xuất | Phạm vi đóng băng visual |
| :--- | :---: | :--- |
| `Voxel Rifle` thường | **`0 ms`** | Không khựng — giữ nhịp bắn liên thanh |
| `Pixel Shotgun` / Crit | **`30–40 ms`** | Chỉ trên sprite mục tiêu trúng đòn |
| `Crimson Slam` | **`40–60 ms`** | Chỉ trên hiệu ứng Boss *(căn theo telegraph `1.1s` / Phase 2 `0.9s`)* |
| `Boss Death` | **`80–100 ms`** | Chỉ trên animation kết liễu Boss |

### 1.5. Đường cong timing phi tuyến *(đề xuất cho anim tấn công)*
`Anticipation gọn (1–2 frame anim) → Smear/Strike (1–2 frame anim) → Hitstop cục bộ → Recovery dứt khoát`.

---

## 2. Mô típ dàn dựng từ *Wuthering Waves*, *Genshin Impact*, *Honkai: Star Rail*

> *Ghi chú nguồn:* Bảng dưới là **tổng hợp mô típ dàn dựng** ở mức thiết kế (chưa trích dẫn timestamp video gốc từng tựa game — cần bổ sung link + timestamp trước khi dùng để bảo vệ đồ án; các mốc gameplay đã có ảnh & timestamp nằm ở [`docs/RESEARCH.md`](RESEARCH.md)).

| Trụ cột | *Wuthering Waves* | *Genshin Impact* | *Honkai: Star Rail* | Ứng dụng đề xuất cho **Voxel Dawn** |
| :--- | :--- | :--- | :--- | :--- |
| **Boss Entrance** | Chuyển cảnh mượt vào trận trực tiếp | Màn tối dần + **Title Card** + đổi bầu trời Phase 2 | Dàn dựng như đổi hồi + nhạc cao trào | **`1.8s` mở màn Wave 5** tại đúng vị trí spawn `(0, 1, -34)`, không khóa người chơi |
| **Impact Frames** | Tương phản cao khi Parry / Dodge-Counter / Boss đập | Dùng chọn lọc ở Burst/đòn diện rộng | Phủ vệt 2D, chữ nổi, đảo màu khi Ult nổ | **1 Impact Frame cục bộ quanh Boss** khi `Crimson Slam` / `Intro Slam` |
| **Slow-Mo** | Cơ học né sát đòn làm chậm thời gian | Thẩm mỹ lúc hạ Boss cuối | Điều nhịp nhanh lấy đà, chậm lúc chạm | **Visual slow-mo nhẹ** khi Boss tan tro *(không làm chậm server)* |
| **Hitstop** | Nặng theo đòn cận chiến / parry | Tùy hạng vũ khí (claymore nặng) | Khựng hình + rung camera + bass drop | Hitstop client-side tiết chế theo bảng Mục 1.4 + sub-bass `sfx_boss_slam` |

### 2.1. **Boss Entrance (`1.8s`) — an toàn cho Co-op (khớp `WaveService.luau:305` & `BossService.luau:338`)**
Trên code hiện tại, `WaveService` chuyển sang `Active` rồi spawn Boss tại **`(0, 1, -34)`** *(không phải tâm sân)*, và `BossService` lập tức bắt đầu AI + có thể gây `22` damage cận chiến. Vì vậy **không** được chỉ làm cutscene phía client:

| Thời gian (đồng bộ server time) | Diễn biến |
| :---: | :--- |
| `0.0–0.4s` | Chuyển màu Blood Moon, letterbox nhẹ |
| `0.4–0.9s` | Boss đáp xuống tại **`(0, 1, -34)`**, bụi và gạch nứt |
| `0.9–1.0s` | Impact cục bộ quanh Boss |
| `1.0–1.8s` | Hiện banner tên **`CRIMSON WARDEN`** |
| **Sau `1.8s`** | Server chính thức kích hoạt AI Boss & chiến đấu |

- **Luật bắt buộc trong `1.8s`:**
  - Người chơi **vẫn di chuyển, Dash và ngắm bình thường**.
  - **Không** ép camera cả đội về một vị trí.
  - Server **trì hoãn AI Boss, sát thương cận chiến (`22 dmg`) và lượt spawn quái mới**.
  - Boss **chưa nhận sát thương** trong `1.8s`.
  - Đồng bộ bằng **thời gian server** để xử lý đúng cả client vào muộn.

### 2.2. **Tách `BossDefeat` khỏi `Victory` (khớp `WaveService.luau:422`)**
Hiện `WaveService` chỉ chuyển `Victory` khi **hết hàng đợi spawn VÀ không còn quái sống**. Do đó:
- **`BossDefeat`:** Chỉ phát hiệu ứng **Boss tan thành tro vàng** + hitstop `80–100 ms` trên animation chết *(trận vẫn tiếp tục nếu còn `Runner`/`Walker`)*.
- **`Victory`:** Mới kích hoạt **4 cột sáng Dawn Beacons**, chuyển bầu trời bình minh và hiện banner **`DAWN RECLAIMED`**.

### 2.3. Accessibility: `ReduceFlashes` & `ReduceCameraShake` (bắt buộc từ v0.1)
- Mặc định **bật chế độ giảm chớp toàn màn hình (`ReduceFlashes`)** ngay từ v0.1; ưu tiên impact cục bộ quanh Boss.
- Cung cấp công tắc **`ReduceCameraShake` độc lập**.
- Lấy nguyên tắc **`≤ 3` lần chớp/giây** của [W3C WCAG 2.1 — Three Flashes](https://www.w3.org/WAI/WCAG21/Understanding/three-flashes) làm mốc tham khảo, kiểm tra **tổng hợp các hiệu ứng xuất hiện cùng lúc** (đặc biệt chớp đỏ Blood Moon).

---

## 3. Đặc tả kỹ thuật Sprite 2.5D trên Roblox & Kế hoạch Benchmark

### 3.1. Thông số texture & atlas
- **`ResampleMode`:** Đặt `Enum.ResamplerMode.Pixelated` cho mọi sprite, tile và icon pixel ([Roblox `ResamplerMode`](https://create.roblox.com/docs/reference/engine/enums/ResamplerMode)).
- **Giới hạn atlas:** Roblox hiện hỗ trợ texture tối đa **`4096×4096`** tùy thiết bị/tài nguyên ([Roblox Texture Specifications](https://create.roblox.com/docs/art/modeling/texture-specifications)). Dự án vẫn chọn **`1024×1024` làm ngân sách nội bộ** để dễ kiểm soát bộ nhớ và cần kiểm chứng riêng đường tải ảnh GUI.
- **Gutter:** Chèn viền đệm **`1px` trong suốt** quanh từng ô frame để tránh loang pixel khi nền tảng nén texture trên mobile.

### 3.2. So sánh 3 hướng Renderer *(chưa chốt `BillboardGui` trước khi benchmark)*

| Tiêu chí | `ScreenGui` *(PR #12 hiện tại)* | `BillboardGui` *(cần thử riêng)* | `SurfaceGui` *(đạo cụ mặt phẳng)* |
| :--- | :---: | :---: | :---: |
| Kiểm soát pixel nguyên | Tốt | Cần kiểm chứng | Phụ thuộc góc nhìn |
| Sắp xếp trước/sau | Chủ động (`Y` màn hình) | Theo không gian 3D | Theo không gian 3D |
| Che khuất bởi vật cản 3D | Phải tự xử lý | Có hỗ trợ | Có hỗ trợ |
| Kế thừa PR #12 | Cao | Trung bình | Thấp |
| Phù hợp | Nhân vật, HUD *(bản đối chứng)* | Thử nghiệm trên Walker & Boss | Sàn, tường, vết nứt, vết cháy |

- **Lưu ý hiệu năng [`BillboardGui`](https://create.roblox.com/docs/reference/engine/classes/BillboardGui):** Roblox có cơ chế cache `BillboardGui`; khi thuộc tính phần tử bên trong thay đổi, giao diện có thể phải dựng lại. Do đó **chỉ đổi `ImageRectOffset` khi animation thực sự chuyển frame**, và một vòng `RenderStepped` trung tâm **chưa đủ** chứng minh hiệu năng tốt nếu thiếu số đo thật.

### 3.3. Sáu bài Benchmark bắt buộc trước khi chốt renderer
Ghi rõ **frame time trung vị, P95, bộ nhớ và cấu hình máy thử**:
1. **10 Walker:** Kiểm tra hình ảnh & chuyển động.
2. **50 Walker:** Hướng tới `60 FPS` trên máy thử.
3. **100 Walker:** Đo giới hạn & độ ổn định.
4. **Walker đi trước / sau thùng:** Đúng thứ tự che khuất.
5. **Boss đứng cạnh Hero:** Không lệch mật độ pixel.
6. **Camera di chuyển:** Không rung, nhòe hoặc nhấp nháy pixel.

---

## 4. Đặc tả Asset & Ngân sách Frame **Gói A** *(đã hiệu chỉnh tỉ lệ & số hướng)*

> **Ranh giới sở hữu:** Bảng dưới **chỉ** thuộc Gói A. `hero_*`, `wpn_*`, `turret_sentry`, Dash afterimage và Ultimate cut-in thuộc quyền tự chủ của **Gói B**.

### 4.1. Phân biệt kích thước ô sprite vs kích thước cơ thể (chuẩn khởi điểm **`12 px/stud`**)

| Asset Gói A | `Scale` trong game | Kích thước ô (chưa gutter) | Cơ thể thực tế / ghi chú tỉ lệ |
| :--- | :---: | :---: | :--- |
| **`mob_walker`** | `1.0` | `48×48` (`4.0` studs) | Cơ thể cao **`~48 px`** (làm mốc chuẩn) |
| **`mob_runner`** | `0.88` | `48×48` (`4.0` studs) | Cơ thể cao **`~42 px`**, dáng khom nhanh |
| **`mob_boss_crimson_warden`** | `2.2` | `128×128` (`10.67` studs) | Dành **`~106 px` chiều cao cho cơ thể** (khớp `2.2×` Walker); phần dư cho sừng, chùy, smear & biên chuyển động |
| **`dawn_beacon`** | — | `64×96` (`5.33×8.0` studs) | Trụ đá + tinh thể nổi |
| **`env_prop_crate`** | `5.5` studs | `68×68` *(hoặc `72×72`)* | Thân thùng rộng đúng **`66 px`** (`5.5 × 12 px/stud`) khớp collider `5.5×4.0×5.5` |

### 4.2. Ngân sách Atlas Boss theo số hướng (`130×130` px gồm gutter `1px` → tối đa `7×7 = 49` ô / atlas `1024×1024`)

| Phương án hướng cho Boss | Tổng số frame | Số atlas `1024×1024` tối thiểu |
| :--- | :---: | :---: |
| **1 hướng** | `34` | **`1`** |
| **2 bộ hướng riêng** | `68` | **`2`** |
| **3 bộ hướng riêng (lật trái/phải)** | `102` | **`3`** |
| **4 hướng riêng** | `136` | **`3`** |

- **Quy ước tiết kiệm cho v0.1:**
  - Dùng chung **1 hướng** cho `Intro Slam`, `Phase 2 Eruption`, `Death`.
  - Chỉ mở rộng nhiều hướng cho **`Walk`** và các đòn cần thể hiện rõ phương hướng. Ghi rõ animation nào **được phép lật ngang (`FlipX`)**.
  - Áp dụng nguyên tắc tương tự cho `Walker` và `Runner` khi mở rộng hướng ở v0.5.

### 4.3. Phân kỳ v0.1 vs v0.5 (đã chốt cùng Mentor)

| Hạng mục | **v0.1** | **v0.5** |
| :--- | :---: | :---: |
| `Walker`, `Runner` | ✅ | |
| `Crimson Warden` *(mô hình 1 hướng cốt lõi)* | ✅ | |
| `Dawn Beacon`, `Crate` (`66 px`) | ✅ | |
| Tilemap đêm | ✅ | |
| `Boss Entrance` (`1.8s`, đồng bộ server) | ✅ | |
| **1 Impact Frame** cục bộ | ✅ | |
| `Dawn Reclaimed` đơn giản (gắn `Victory`) | ✅ | |
| `ReduceFlashes` + `ReduceCameraShake` | ✅ | |
| `Blood Rain` animation riêng | | ✅ |
| `Idle` 4 frame | | ✅ |
| `Destructible Crate` | | ✅ |
| `Ultimate Cut-in` *(Gói B)* | | ✅ |
| Cinematic nâng cao | | ✅ |

---

## 5. Phạm vi **Vertical Slice 23 Frame** (được Mentor duyệt bắt đầu)

**Dùng lại nền sân Pixel v2 của PR #12** để kiểm chứng trước — chưa cần vẽ toàn bộ tilemap mới.

| Asset / Animation | Số frame | Ghi chú |
| :--- | :---: | :--- |
| **`Walker` — Walk** | `6` | Chạy ở ~10 FPS, kiểm tra không trượt chân |
| **`Walker` — Attack** | `4` | 1 anticipation + 1 smear + 1 hit + 1 recover |
| **`Boss` — Intro Slam** | `6` | Đáp xuống `(0, 1, -34)` trong `0.4–0.9s` |
| **`Boss` — Crimson Slam** | `6` | Căn theo telegraph `1.1s` / Phase 2 `0.9s` |
| **Impact Frame** | `1` | Hiệu ứng cục bộ quanh Boss, tắt được bằng `ReduceFlashes` |
| **Tổng cộng** | **`23`** | Đủ kiểm chứng chất lượng pixel & pipeline animation |

### 7 tiêu chí nghiệm thu trước khi sản xuất hàng loạt
1. Sprite rõ nét ở kích thước chơi thực tế (`ResampleMode.Pixelated`).
2. Không trượt chân khi di chuyển.
3. Không bị cắt mất vũ khí hoặc sừng Boss ở mọi frame.
4. Thứ tự che khuất (trước/sau thùng) chính xác.
5. Animation khớp thời điểm gây damage và telegraph (`1.1s` / `0.9s`).
6. Có số đo **benchmark 50 zombie** (frame time trung vị, P95, bộ nhớ, cấu hình máy).
7. **Gói B xác nhận** tỉ lệ Hero, `Muzzle` và `WeaponMount` trong `A-006`/`A-007`.

---

## Nguồn tham khảo & phần cần bổ sung trước bảo vệ đồ án
- **Roblox Official Docs (đã kiểm chứng):**
  - [Roblox Texture Specifications](https://create.roblox.com/docs/art/modeling/texture-specifications) *(giới hạn `4096×4096` tùy thiết bị)*
  - [Roblox `BillboardGui`](https://create.roblox.com/docs/reference/engine/classes/BillboardGui) *(cơ chế cache & chi phí dựng lại)*
  - [Roblox `ResamplerMode`](https://create.roblox.com/docs/reference/engine/enums/ResamplerMode) *(nearest-neighbor `Pixelated`)*
- **Accessibility (đã kiểm chứng):**
  - [W3C WCAG 2.1 — Understanding Three Flashes or Below Threshold](https://www.w3.org/WAI/WCAG21/Understanding/three-flashes)
- **Tham chiếu gameplay đã có ảnh & timestamp trong repo:** [`docs/RESEARCH.md`](RESEARCH.md).
- **Cần bổ sung trước khi bảo vệ đồ án:** Link video gốc + timestamp cụ thể cho từng nhận xét về *HSR / Genshin / WuWa* và các bài phân tích chuyên sâu về *smear / hitstop / impact frame*.
