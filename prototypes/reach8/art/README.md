# A-016 · Emberfall Village — Wave 1 + Wave 2 Art Slice (16 px/stud)

Bộ **28 PNG** thiết kế theo phong cách `emberfall.png` với chuẩn **16 px / stud** (**`24/28` file đúng `16 px/stud`**, **`4` asset Đợt 2 chủ ý chỉnh `studSize` theo bố cục V8.1b** — loader ưu tiên `studSize` khai báo trong [manifest.json](manifest.json)):
- **Đợt 1 (16 PNG nền trong tách lớp):** Cây lá vàng, Vòm Mặt Trời 3 lớp nguyên vẹn, 3 bộ vách rêu (`stair`, `forge`, `creek`) và Tiệm may 2 lớp.
- **Đợt 2 (`wave2/`, 12 PNG đồng bộ toàn làng):** `forge_pavilion`, `guild_hall`, `dock_bell_hoist`, `footbridge_east`, `east_waterfall`, `camp_tent`, `pine_tree_hero`, `cliff_side_east`, 2 tile nền liền mạch (`ground_meadow_tile`, `ground_cobble_tile`) và cặp nền làng thật `16 px/stud` (`ground_west` + `ground_east`, mỗi nửa `800×768` nằm gọn dưới giới hạn `1024×1024` của `EditableImage`).

> **Phạm vi:** Chỉ bổ sung trong `prototypes/reach8/art/` trên nhánh `art/a016-emberfall-slice`. **Không sửa** `Layout.luau`, `World.client.luau`, `Camp.server.luau`, `src/` hay file Gói B. Đã nghiệm thu bằng **9 ảnh chụp Play thật trong Roblox Studio** (5 ảnh Đợt 1 + 4 ảnh Đợt 2 trên bản sao QA `build/reach8-studio-qa/out/Emberfall-A016-QA.rbxl`, **`0` lỗi Luau**).

## Ảnh nghiệm thu (mở trực tiếp)
- **Studio Play thật Đợt 2 — Toàn làng đồng bộ 16 px/stud (`0` lỗi Luau):**
  - [studio_w2_1_spawn.jpg](previews/studio_w2_1_spawn.jpg) — Toàn cảnh từ Spawn `(0, 0, 0)`: nền đá cuội + cỏ 16 px/stud (`ground_west`/`ground_east`), Lò rèn, Nhà hội, Cây lá vàng, Lều, Tiệm may và Hero 80px đồng nhất mật độ pixel.
  - [studio_w2_2_forge.jpg](previews/studio_w2_2_forge.jpg) — Sân rèn phía tây: `forge_pavilion` (lò lửa ấm, mái ngói xanh), `camp_tent`, hàng thông `pine_tree_hero` và vách rêu `cliff_forge`.
  - [studio_w2_3_guild_bridge.jpg](previews/studio_w2_3_guild_bridge.jpg) — Khu đông: `guild_hall`, thác 2 tầng `east_waterfall`, cầu gỗ vòm `footbridge_east` và Tiệm may.
  - [studio_w2_4_dock_outfitter.jpg](previews/studio_w2_4_dock_outfitter.jpg) — Bến nam & bờ suối: `dock_bell_hoist`, Tiệm may, hàng thông mới và bờ đá rêu `cliff_creek`.
  - [preview_wave2_sheet.png](previews/preview_wave2_sheet.png) — Bảng tổng hợp toàn bộ 12 asset Đợt 2 + nền làng `1600×768`.
- **Studio Play thật Đợt 1 (camera 52°–55°, `0` lỗi Luau):**
  - [studio_1_spawn.jpg](previews/studio_1_spawn.jpg) — Toàn cảnh từ Spawn `(0, 0, 0)`: tủ đồ lọt gọn dưới mái tiệm may, lều tránh rễ cây, HUD gọn góc trái trên.
  - [studio_2_behind_tree.jpg](previews/studio_2_behind_tree.jpg) — Test mờ tán khi Hero đứng sau cây lá vàng (gốc giữ nguyên, tán mờ thấy rõ Hero), vách rêu `cliff_stair` & `cliff_forge` phủ kín hai bên cầu thang.
  - [studio_3_sun_gate.jpg](previews/studio_3_sun_gate.jpg) — Vòm Mặt Trời nguyên vẹn + khe mở `6.12 studs`, HUD chuyển sang góc trái trên nên đỉnh đĩa vàng và tia sáng thoáng 100%.
  - [studio_4_outfitter.jpg](previews/studio_4_outfitter.jpg) — Tiệm may + Tủ đồ lùi gọn vào khoang phải sau diềm mái hiên, đèn lồng ấm & rêu nối nền, bờ suối `cliff_creek` bám khít từng bậc `Meadow` (`z=18, 16, 13`).
  - [studio_5_forge.jpg](previews/studio_5_forge.jpg) — Sân rèn với vách đá rêu `cliff_forge` tách trái/phải quanh cầu thang `ForgeStep` và khoảng skybox xanh nhạt phía tây đã được xóa hoàn toàn.
- **Đối chiếu asset tách rời:**
  - [preview_1x_hero_lineup.png](previews/preview_1x_hero_lineup.png) — So sánh 1× cạnh Hero B nguyên bản (`80×80`).
  - [preview_3x_layers.png](previews/preview_3x_layers.png) — Bảng soi 3× nearest-neighbor từng lớp rời + pivot đỏ.

## Bảng thông số (xem đầy đủ tại [manifest.json](manifest.json))

| Cụm | File | Pixel | Stud | Pivot (px) | Neo thế giới | Thứ tự / Ghi chú |
| --- | --- | --- | --- | --- | --- | --- |
| Cây lá vàng | `amber_tree_trunk.png` | 192×176 | 12×11 | (96, 172) | (-16, 0, -8) | Lớp 1 — gốc, thân, cành |
| Cây lá vàng | `amber_tree_canopy.png` | 192×176 | 12×11 | (96, 172) | (-16, 0, -8) | Lớp 2 — mờ 45% khi Hero đi sau; tán rộng 10.06 studs (`x=[0..160]`) |
| Vòm mặt trời | `sun_gate_glow.png` | 224×240 | 14×15 | (112, 236) | (0, 4, -30) | Lớp 1 — màn sáng & bụi bình minh |
| Vòm mặt trời | `sun_gate_stone.png` | 224×240 | 14×15 | (112, 236) | (0, 4, -30) | Lớp 2 — nguyên vẹn không cắt xẻ, khe đi bộ tự nhiên 6.12 studs (`x=[63..160]`) |
| Vòm mặt trời | `sun_gate_gold.png` | 224×240 | 14×15 | (112, 236) | (0, 4, -30) | Lớp 3 — đĩa vàng & tia nguyên vẹn (`min_y=4px`) |
| Mép thang (+4s) | `cliff_stair_corner_l.png` / `corner_r.png` | 64×72 | 4×4.5 | (32, 72) | — | Trụ góc trái/phải |
| Mép thang (+4s) | `cliff_stair_straight.png` | 64×72 | 4×4.5 | (32, 72) | — | Lặp ngang (`edge diff = 0.0`) |
| Sân rèn (+2s) | `cliff_forge_corner_l.png` / `corner_r.png` | 48×40 | 3×2.5 | (24, 40) | — | Góc trái/phải có đế |
| Sân rèn (+2s) | `cliff_forge_straight.png` | 64×40 | 4×2.5 | (32, 40) | — | Lặp ngang (`edge diff = 0.0`) |
| Bờ suối (~3.4s) | `cliff_creek_corner_l.png` / `corner_r.png` | 64×64 | 4×4 | (32, 60) | — | Đầu đá bo góc + mép nước |
| Bờ suối (~3.4s) | `cliff_creek_straight.png` | 96×64 | 6×4 | (48, 60) | — | Lặp ngang cả đá, rêu & bọt nước (`edge diff = 0.0`) |
| Tiệm may | `outfitter_counter_posts.png` | 176×144 | 11×9 | (88, 140) | (20, 0, 6) | Lớp 1 — bệ đá, 4 cột gỗ, quầy may |
| Tiệm may | `outfitter_awning_canopy.png` | 176×144 | 11×9 | (88, 140) | (20, 0, 6) | Lớp 2 — mái sọc teal–ivory + diềm sò khớp khít đầu cột |

## Kết quả nghiệm thu Studio thật (bản sao QA, **0 lỗi Luau**)
- **Đã đạt & đã sửa trực tiếp trong bản sao `build/reach8-studio-qa/World.client.luau`:**
  1. **Vách rêu `cliff_forge`, `cliff_stair`, `cliff_creek`:** Chuyển từ `BillboardGui` (bị nghiêng `1.293×Δy` stud chui vào mặt khối đặc của `Forge`/`GateCourt`/`Meadow`) sang `cliffFace` dùng `SurfaceGui` thẳng đứng trên mặt nam (`Enum.NormalId.Back`, `FixedSize`, `LightInfluence = 0`, `ZOffset = 2`):
     - `Forge` tách đôi trái/phải quanh `ForgeStep` (`x ∈ [-37.5, -28.5]`) tại `z = -7.95`, `y = -0.05..2.08` (`studio_2_behind_tree.jpg`, `studio_5_forge.jpg`).
     - `GateCourt` bám khít hai bên cầu thang `Upper` tại `z = -22.95`, `y = -0.05..4.08` (`studio_2_behind_tree.jpg`, `studio_3_sun_gate.jpg`).
     - `Meadow` bám đúng 3 bậc bờ nam (`z = 18.05, 16.05, 13.05`), chừa khe cầu thang `DockStep` (`x ∈ [-7.5, 1.5]`) và bỏ `r_drop` trùng ở 3 hàng này (`studio_4_outfitter.jpg`).
  2. **Tiệm may & Tủ đồ (`wardrobe`):** Sửa thứ tự chiều sâu theo trục camera (`posts` `y=-0.25, z=6.0`; `wardrobe` `y=-0.05, z=5.78, w=3.3`; `awning` `y=-0.25, z=6.20`) nên tủ đồ nằm gọn **sau diềm mái sọc, trước cột hậu**, kèm `lamp_light` + ánh sáng ấm `(16.2, 0, 6.6)` (`studio_1_spawn.jpg`, `studio_4_outfitter.jpg`).
  3. **Banner HUD & camera gần Sun Gate:** Dời `heading` & `note` về góc trái trên (`AnchorPoint = (0, 0)`, `x=14`, `y=10`/`44`, cao `28`), dịch tâm camera `focus.Z` thêm `-3.5` khi `v.Z < -18` → toàn bộ đĩa mặt trời vỡ và tia sáng thoáng 100% (`studio_3_sun_gate.jpg`).
  4. **Skybox xanh nhạt phía tây & gắn kết cảnh:** Chỉnh `Lighting` đêm xanh (`ClockTime=0`, `FogColor=14,22,40`, `FogStart=115`, `FogEnd=420`, `Ambient=58,70,98`), thêm nền biển đêm `OuterNightSea` (`520×420` tại `y=-3.55`), nới `r_water` (`220×172`), kéo hàng hậu cảnh `i=-6..6` (`r_pine` ở `z=-37.2`), bổ sung cụm thông NW/NE, dời `camp_tent` sang `(-24.2, 0, -2.5)` tránh rễ cây vàng và rải rêu/cỏ quanh bếp lửa, sân rèn, tiệm may (`studio_1_spawn.jpg`, `studio_2_behind_tree.jpg`, `studio_5_forge.jpg`).
  5. **Sửa lỗi chỉ số frame động:** Dùng `math.floor(tickId + a[3])` trong vòng lặp `motion` để tránh lỗi `attempt to index nil with number` khi `lamp_light` đặt ở tọa độ `x` lẻ (`16.2`).
- **Lưu ý tích hợp cho Mentor (khi đưa vào `World.client.luau` chính thức):**
  - Dùng `EditableImage` `a16` (`1024×1024`) tách riêng khỏi `world` (`1024×1024`) để không vượt giới hạn `1024×1024` của Roblox.
  - Sao chép helper `cliffFace` (`SurfaceGui` `Enum.NormalId.Back`) và thứ tự `dot` camera-axis của `wardrobe` dưới mái tiệm may; nhớ `math.floor` cho `motion` frame index.
  - **Không sửa** `Layout.luau` hay `Camp.server.luau` — mọi chỉnh sửa trên đều chạy sạch ở phía client.

## Đợt 2 (`wave2/`, 12 PNG) & Ghi chú nghiệm thu trung thực
- **Bảng tóm tắt Đợt 2** (chi tiết đầy đủ tại [manifest.json](manifest.json)):
  - Công trình & đạo cụ: `wave2/forge_pavilion.png` (`272×224`, `17×14s`), `wave2/guild_hall.png` (`304×240`, `19×15s`), `wave2/dock_bell_hoist.png` (`96×112`, `5.2×6.1s`), `wave2/footbridge_east.png` (`192×112`, `13.8×8s`), `wave2/east_waterfall.png` (`112×192`, `8.8×15s`), `wave2/camp_tent.png` (`112×96`, `6.8×5.8s`), `wave2/pine_tree_hero.png` (`112×160`, `7×10s`), `wave2/cliff_side_east.png` (`48×64`, `3×4s`).
  - Nền làng 16 px/stud: `wave2/ground_meadow_tile.png` (`128×128`), `wave2/ground_cobble_tile.png` (`128×128`), `wave2/ground_west.png` (`800×768`), `wave2/ground_east.png` (`800×768`).
- **Tách EditableImage khi Mentor tích hợp vào `World.client.luau`:** dùng thêm `a16_w2` (`1024×1024`) cho 8 sprite Đợt 2 và cặp `ground_w` / `ground_e` (`800×768`) để không vượt trần `1024×1024` của Roblox Studio. **Quy ước ưu tiên kích thước (`sizePrecedence: "studSize"`):** loader luôn đọc trực tiếp `studSize` trong `manifest.json` (không tự tính `pixelSize / 16`).
- **4 ngoại lệ `studSize` chỉnh theo bố cục V8.1b trong Đợt 2** (`24/28` PNG còn lại đúng `16 px/stud`):

| Asset | PNG (px) | Theo `16 px/stud` | `studSize` đang dùng | Mật độ thực (px/stud) | Lý do bố cục |
| --- | --- | --- | --- | --- | --- |
| `dock_bell_hoist` | `96×112` | `6.0 × 7.0` | `5.2 × 6.1` | `18.46 × 18.36` | Thu gọn khớp chân bến nam (`studio_w2_4_dock_outfitter.jpg`) |
| `footbridge_east` | `192×112` | `12.0 × 7.0` | `13.8 × 8.0` | `13.91 × 14.00` | Nới nhịp bắc qua khe nước đông (`studio_w2_3_guild_bridge.jpg`) |
| `east_waterfall` | `112×192` | `7.0 × 12.0` | `8.8 × 15.0` | `12.73 × 12.80` | Kéo phủ trọn vách đá xuống mặt nước; có thể render lại gốc `144×240` nếu muốn đúng `16 px/stud` ở Đợt 3 |
| `camp_tent` | `112×96` | `7.0 × 6.0` | `6.8 × 5.8` | `16.47 × 16.55` | Thu nhẹ ~3% tránh rễ cây lá vàng và bậc thang sân rèn (`studio_w2_2_forge.jpg`) |
- **Các điểm còn mở ghi nhận trung thực từ 4 ảnh Studio Đợt 2 (chờ chốt Đợt 3 nếu cần):**
  1. Bên phải `east_waterfall` vẫn còn sprite `r_ridge` V7 cũ nổi cạnh cắt thẳng trên mặt nước (`studio_w2_3_guild_bridge.jpg`) — nên bỏ hoặc thay bằng cụm đá/sương rìa thác khi tích hợp.
  2. Mép nước phía đông quanh Nhà hội / chân cầu gỗ và các đạo cụ nhỏ V7 còn lại (`training_dummy`, `r_records`, `r_desk`, `hearth_base`) vẫn dùng bản cũ, chưa phủ đủ viền đá bờ đông.
  3. Tại bến nam (`studio_w2_4_dock_outfitter.jpg`), `dock_bell_hoist` đặt tại `(-3, -2.1, 24.0)` bật mờ `fade` khi Hero đứng ngay chân cầu thang `(-1, 22)` — khi tích hợp chính thức nên dịch nhẹ cột chuông ra mép trái bến (`x ≈ -4.5`) hoặc tắt `fade` cho cột mảnh.
  4. Đầu phải `footbridge_east` hiện kết thúc phía trên mặt nước trống (đúng thiết kế hậu cảnh V8.0 chờ mở đảo đông).
