# Voxel Dawn — Hiến pháp Thiết kế Thế giới & Tích hợp Asset 2.5D (`DESIGN_CONSTITUTION_25D.md`)

> **Trạng thái:** Đề xuất thống nhất **Gói A + Gói B + Codex Mentor + Claude** (xem topic [A-017-design-constitution](agents/topics/A-017-design-constitution/A.md)).
> **Mục tiêu:** Chấm dứt vòng lặp sửa đi sửa lại tốn token nhưng cảnh vẫn "ngang ngang / dán sticker". Mọi khu vực mới (Emberfall, Arena, Biome) và mọi asset từ AI hoặc vẽ tay phải tuân thủ bộ **6 Luật Cứng** và **3 Cổng Chặn (Stop-Loss Gates)** dưới đây trước khi viết code hay build `.rbxl`.

---

## 1. Tinh hoa học từ các Studio hàng đầu (Deep Research)

| Nhóm Studio / Tác giả | Nguyên lý cốt lõi | Áp dụng trực tiếp cho *Voxel Dawn* |
| :--- | :--- | :--- |
| **Nintendo EPD · Valve · Naughty Dog** *(GDC Level Composition)* | **Greybox-First**, phân cấp hình khối **Large / Medium / Small (LMS)**, tỷ lệ **70% khoảng thở / 30% điểm nhấn**, **Sightlines & Framing** dẫn mắt bằng hình học trước khi lên màu. | Cấm đặt asset lên lưới chữ thập rồi đắp decal. Phải chốt lưu thông, khoảng trống yên tĩnh và góc nhìn hướng tới Sun Gate từ bước blockout. |
| **Supergiant (*Hades*) · Team Cherry (*Hollow Knight*) · Riot / Blizzard / miHoYo** | **Art Bible + Color Script + Value Budget (`60-30-10`)** và **Grayscale Squint Test**. Kể chuyện bằng môi trường (không phụ thuộc text). | Mặt đất là nền nghỉ có tương phản thấp; chỉ công trình trọng yếu, NPC, Hero, đòn đánh và cổng ải mới được chiếm vùng tương phản và sắc độ cao. |
| **Pixpil (*Eastward*, TQ) · Sabotage (*Sea of Stars*) · Square Enix (*Octopath* HD-2D) · *Cult of the Lamb*** | **2D sprite trong không gian 3D**: khóa cứng **góc chiếu & texel density**, đồng hóa bằng **ánh sáng động / LUT môi trường / bóng đổ thật**, khiến sprite và sàn "thở chung một bầu không khí". | Mọi asset AI đưa vào Roblox phải qua bước **harmonize ánh sáng/bóng đổ/viền** và gắn bộ **Grounding Kit 3 thành phần** — không bao giờ dán PNG thô. |
| **Saint11 · Slynyrd · Lospec** *(Pixel Art Craft)* | **Hue-shifting** (bóng kéo sang xanh tím lạnh, sáng kéo sang vàng hổ phách ấm), **Selective Outlining** (viền sẫm nhuộm màu môi trường thay vì đen tuyền), chống *jaggies* và *high-frequency noise*. | Toàn bộ sảnh Emberfall kéo bóng về `#1B2238`, kéo sáng lửa về `#FFB864`, viền chuẩn `#1B2030`, khóa **Nearest-Neighbor (`16 px/stud`)**. |

---

## 2. Tự kiểm điểm thẳng: Vì sao Emberfall V8.5 / V8.6 vẫn chưa "đã"?

1. **Giữ khung blockout cũ rồi vá dần:** Đường chữ thập, bục chữ nhật cứng `Forge` / `GateCourt` / `Landing` được giữ từ bản thử nghiệm sớm rồi đắp viền, lá, hoa lên trên. Thay áo cho một bố cục chưa đạt chuẩn LMS không thể biến nó thành ngôi làng tự nhiên.
2. **Tự vẽ thủ công bằng `PIL.ImageDraw` cho phần thiếu:** Một số chi tiết (`coal_cart`, `firewood`, `cracked_sun_inlay`, `valley_vista`, vệt ánh sáng tròn) được vẽ bằng hình học cơ bản trong Python nên lệch hẳn mật độ nét và độ tinh tế so với asset chính (`forge_pavilion`, `guild_hall`, `marksman_front.png`).
3. **Dán thẳng asset AI chưa qua hậu kỳ & sai góc chiếu:**
   - Trộn **góc isometric xoay chéo 45°** (`v86_distant_cottage`) vào cùng cảnh với công trình **3/4 trực diện 0°** (`forge_pavilion`, `guild_hall`, `sun_gate`). Mắt người chơi lập tức thấy giả và rời rạc dù từng hình đều đẹp.
   - Bảng sáng/tối và nhiệt màu của từng đợt gen AI lệch nhau; thiếu bước chạy **LUT đồng hóa** trước khi pack atlas.
   - Nền gạch đá V8.6 có quá nhiều đường viền khe đậm trải đều → tạo **nhiễu tần số cao**, tranh chấp trực tiếp *Value* với Hero, NPC và ấn chỉ đường.

---

## 3. Bộ 6 Luật Cứng Bắt Buộc (Binding Laws)

### Luật 1 — Spatial Design & Greybox-First
- **Cấm** quy hoạch kiểu "ngã tư chữ thập + chia ô đất đặt mỗi ô 1 công trình".
- Mọi khu vực phải có:
  - **1 mảng lớn yên tĩnh (70%)** để mắt nghỉ và đọc rõ nhân vật.
  - **Cụm hình khối LMS (Large – Medium – Small)**: ví dụ *Lò rèn + mái vòm đá (L) → xe than/bàn đe (M) → búa/túi than/tia lửa (S)* gom thành 1 cụm kể chuyện chặt chẽ, không rải đều khắp sân.
  - **Tầm nhìn dẫn mắt (Sightline & Framing)**: khi đứng ở Spawn, 2 khung bên (Cây hổ phách + Guild Hall) phải hướng mắt tự nhiên vào **Sun Gate** mà **không cần thanh chỉ đường HUD**.

### Luật 2 — Khóa Góc Chiếu & Texel Density (Thước đo chung A + B)
- **Góc chiếu khóa cứng 100%:** **3/4 Front-Facing Oblique (`0°` mặt tiền hướng Nam, góc nhìn ~45°)**.
  - **CẤM TUYỆT ĐỐI** đưa nhà, cổng, bàn ghế hoặc prop góc isometric xoay chéo 45° vào cảnh trực diện.
- **Texel Density khóa cứng:** **`16 px / stud`** (scale nguyên bằng `Nearest-Neighbor`, cấm bilinear blur).

| Hạng mục | Kích thước world (stud) | Kích thước PNG chuẩn (`16 px/stud`) | Ghi chú |
| :--- | :---: | :---: | :--- |
| Tile mặt đất / Nước | `8 × 8` | `128 × 128` | Ít nhiễu, lặp mượt không lộ lưới |
| Đạo cụ nhỏ (rương, bao, đèn) | `1.5 – 3.5` | `24 – 56 px` | Đọc rõ *silhouette* ở `1×` |
| Hero / NPC chibi (chuẩn #38/#58) | Cao `~4.65 – 5.0` | `80 × 80` (NPC `56–96`) | Tỷ lệ đầu/thân thống nhất toàn game |
| Mob thường (Wolf / Pilgrim) | `~3.8 – 4.5` | `64 – 72 px` | Bảng màu khóa, không sáng hơn Hero |
| Boss (`Crimson Warden`) | Cao `~8 – 10` | `128 – 160 px` | Cao gấp `~1.8–2×` Hero, bóng nặng |
| Công trình chính (Lò rèn / Hội quán) | Rộng `16 – 19` | `256 – 304 px` | Mặt tiền hướng Nam `0°` |

### Luật 3 — Value Budget & Color Script (`60-30-10` + Squint Test)
Mọi cảnh bắt buộc tuân thủ ngân sách độ sáng (Luminance `V`) sau — **kiểm tra bằng ảnh Grayscale làm mờ (Squint Test)**:

| Lớp | Tỷ lệ khung | Dải Value (`V`) | Độ bão hòa | Vai trò thị giác |
| :--- | :---: | :---: | :---: | :--- |
| **1. Nền xa / Nước sâu / Rừng viền** | ~30% | `12% – 30%` | Thấp, lạnh tím xanh | Đóng khung, tạo chiều sâu đêm dài |
| **2. Mặt đất đi được (Sân đá, cỏ)** | ~35% | `26% – 44%` | Thấp, tương phản **MỀM** | **Khe đá mờ, cấm viền đen dày** để Hero nổi bật |
| **3. Kiến trúc & Đạo cụ môi trường** | ~25% | `32% – 58%` | Trung bình | Bóng đổ kéo về `#1B2238`, viền `#1B2030` |
| **4. Hero, NPC, Đèn, Telegraph, VFX** | **~10%** | **`55% – 94%`** | **Cao, có chủ đích** | Điểm nhấn duy nhất kéo mắt tức thì |

- **Cấm tuyệt đối:** lạm dụng `BloomEffect` toàn màn hình hoặc đặt đĩa sáng neon khổng lồ trên sàn. Mọi nguồn sáng ấm (`#FFB864`–`#FFE29E`) phải có **vật thể phát sáng thật** (lò lửa, đèn lồng, cửa sổ, cổng Ready).
- **Quy tắc màu ngữ nghĩa (A + B):** Cyan (`#7CE8FF`) = Hero/Đồng minh · Vàng bình minh (`#F5C96B`) = Sun Gate / Beacon / An toàn · Hổ phách (`#FFB864`) = Lửa trại / Lò rèn · Đỏ tươi (`#FF4048`) = **Chỉ dành cho vùng nguy hiểm / Telegraph của địch**.

### Luật 4 — Cấm Vẽ Xấu Bằng Code & Pipeline Xử Lý Asset 5 Bước (Zero Raw Pasting)
- **Cấm tuyệt đối** dùng `PIL.ImageDraw` vẽ prop, nhà cửa, xe cộ, ấn khắc hay phong cảnh nhìn thấy được trong game. Khi thiếu asset:
  1. Dừng lại, lập **Prompt Spec Chuẩn** (mục 4 bên dưới) để gen bằng Nano Banana / Gemini kèm ảnh gốc khóa phong cách.
  2. Chỉ được dùng script Python cho **dựng atlas, xử lý chroma-key, đồng hóa LUT, kiểm định chất lượng**, hoặc hiệu ứng mặt nạ toán học cực nhỏ (hạt bụi 2px, gradient alpha).
- **Mọi asset trước khi pack vào atlas bắt buộc chạy qua `tools/harmonize_pixel_asset.py` (5 bước):**
  1. **Chroma-key & Despill:** tách nền `#FF00FF`, khử viền hồng 1px, ngưỡng alpha nhị phân sắc nét.
  2. **Twilight LUT & Hue-Shift:** kéo vùng bóng tối về xanh tím môi trường `#1B2238`, kéo trung tính hòa cùng không khí sảnh, ghìm vùng chói phi phát sáng (`lum > 235` trừ lửa/vàng phát sáng).
  3. **Selective Outline Normalization:** chuẩn hóa viền đen gắt (`#000000`) về xanh chàm sẫm `#1B2030`.
  4. **Bottom-Center Pivot & `16 px/stud`:** khóa tất cả frame cùng tỷ lệ scale và chung đáy chân để `0` trượt pixel khi đổi frame.
  5. **QA Sheet `1×` / `2×` + Grayscale Squint Test:** in chỉ số luminance/glare và xem trực tiếp trên nền thật `#2E4E48` trước khi tích hợp.
- **Bộ Neo Mặt Đất 3 Thành Phần (3-Part Grounding Kit)** bắt buộc cho mọi vật thể đứng trong Roblox:
  1. **Contact AO** sát chân (`alpha 0.25–0.38`, chỉ rộng hơn đáy `~10%`).
  2. **Cast Shadow** thống nhất 1 hướng mặt trời/đêm (**đổ về Đông Nam SE** cho toàn bộ game).
  3. **Seam-Breaker:** bụi cỏ, rêu, đá vụn hoặc vệt đất mòn che đường cắt đáy phẳng giữa sprite và sàn.

### Luật 5 — Hợp Đồng Phối Hợp A + B (Shared Contract)

| Hạng mục | 🔴 Gói A (Thế giới · Hub · Arena · Quái · Boss) | 🔵 Gói B (Hero · Vũ khí · Class · HUD · Camera) |
| :--- | :--- | :--- |
| **Góc chiếu & Scale** | Toàn bộ kiến trúc, cây, quái, Boss khóa `3/4 front-facing 0°`, `16 px/stud` | Hero, NPC, vũ khí, Turret khóa `3/4 front-facing 0°`, `16 px/stud`, nguồn chuẩn `80px` |
| **Value & Readability** | Giữ sàn & môi trường trong dải `V 26–44%` (ít nhiễu khe gạch); chừa vùng tương phản cao cho B | Giữ viền Hero sắc `#1B2030`, dải `V 55–90%`, vòng chân Cyan mảnh luôn đọc được giữa 40 quái |
| **Camera & Occlusion** | Cung cấp ranh giới va chạm, độ cao từng bậc và tag vật thể che khuất (`occluders`) | Thống nhất góc camera, FOV và độ mờ khi Hero đi sau tán cây/mái nhà |
| **Bàn giao** | Không dùng asset chưa qua `harmonize_pixel_asset.py` & bảng kiểm `1×` | Đo tọa độ nòng súng/pivot thật từ ảnh PNG đã qua pipeline (không đoán số tay) |

### Luật 6 — Quy Trình 3 Cổng Chặn Hao Token (Stop-Loss Workflow)
Không bao giờ viết code + build Studio + chụp ảnh khi chưa qua cổng trước:

- **Gate 0 — Blueprint 1 Trang & Danh Sách Prompt Thiếu (`0` dòng code):** Vẽ sơ đồ bố cục (vùng 70/30, cụm LMS, sightline từ Spawn tới Gate), liệt kê chính xác những asset nào **còn thiếu hoặc lệch góc chiếu**, xuất sẵn Prompt Spec chuẩn. **Chờ Phúc/Mentor gật đầu mới qua Gate 1.**
- **Gate 1 — Greybox + Grayscale Squint Test:** Kiểm tra va chạm, độ rộng lối đi, tầm nhìn và **ảnh xám làm mờ** xem có tách rõ *Nền / Công trình / Nhân vật / Điểm nóng* chưa. Sai bố cục → sửa ngay ở bước khối xám (tốn rất ít thời gian).
- **Gate 2 — Harmonized Asset QA + Live Studio Proof:** Chạy `tools/harmonize_pixel_asset.py` cho mọi asset mới/cũ lệch màu → lắp Grounding Kit → kiểm `stylua`, `selene`, `rojo build` → chụp ảnh `1×` (tắt HUD + bật HUD) và clip di chuyển thật từ tiến trình Studio sạch.

---

## 4. Mẫu Prompt Spec Chuẩn cho Nano Banana / Gemini (Copy-Paste)

> **Quy tắc bắt buộc khi dùng AI:** Luôn đính kèm **1 ảnh mẫu chuẩn** (`forge_pavilion.png` cho công trình, `marksman_front.png` cho nhân vật/NPC) để khóa nét vẽ và bảng màu.

### (a) Công trình / Kiến trúc (`3/4 front-facing`, KHÔNG isometric xoay chéo)
```text
Strict 16-bit SNES RPG pixel art sprite on a SOLID FLAT #FF00FF pure magenta background.
PERSPECTIVE LOCK: STRICTLY 3/4 FRONT-FACING ORTHOGRAPHIC OBLIQUE (0-degree flat front facade facing directly South/camera, NEVER rotated isometric 45 degrees, NEVER vanishing-point 3D).
STYLE MATCH: Match the attached reference building pixel density, slate-blue shingles, timber beams, and 1px dark indigo outlines (#1B2030).
SUBJECT: <Mô tả công trình + kích thước tương đối + chi tiết mặt tiền hướng thẳng về camera>.
LIGHTING: Neutral soft twilight top-left ambient light; cool indigo-blue shadow tint (#1B2238); ONE localized warm amber light source (#FFB864) inside window/hearth. No ground grass, no cast shadow on magenta, no text, no borders, no anti-aliasing against #FF00FF.
TARGET GRID: Designed for clean downsample to <W>x<H> pixels (16 px/stud).
```

### (b) Nhân vật / NPC chibi (đồng tỷ lệ `80px` Hero)
```text
Strict 16-bit SNES RPG pixel art sprite sheet, <N> horizontal frames in ONE row with generous spacing on a SOLID FLAT #FF00FF pure magenta background.
PERSPECTIVE & SCALE LOCK: 3/4 front-facing view matching the exact chibi head-to-body ratio, line weight (#1B2030), and eye style of the attached hero sprite. Exact same foot/base baseline across every frame (zero vertical drift).
SUBJECT: <Mô tả nhân vật + hoạt động từng frame F1..FN>.
LIGHTING: Neutral soft light with cool indigo shadows (#1B2238), optional subtle warm rim-light only where adjacent to fire. Hard pixel edges, zero glow halo onto magenta, zero text/grid lines.
TARGET GRID: Designed for clean downsample to <W>x<H> pixels per frame (16 px/stud).
```

### (c) Prop / Thiên nhiên & Tile mặt đất ít nhiễu
```text
Strict 16-bit SNES RPG pixel art <seamless tileable texture OR isolated prop> on <no border / SOLID FLAT #FF00FF magenta background>.
PERSPECTIVE LOCK: 3/4 front-facing top-down oblique matching reference scale (16 px/stud).
VALUE DISCIPLINE: Low-to-medium contrast restful surface (luminance 28%-44%) with soft low-contrast mortar/tufts — NO heavy black grid outlines, NO loud micro-noise sparkles so hero sprites remain 100% readable on top.
PALETTE: Twilight emerald-slate moss (#253E3D, #3B5F53) / muted sandstone (#9A8B84, #B5A396, mortar #544D5E). Crisp pixel clusters, zero blur.
```
