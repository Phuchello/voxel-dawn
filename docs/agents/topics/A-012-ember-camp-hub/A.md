# A-012 · Thiết kế Sảnh `EMBER CAMP` & Vòng đời trải nghiệm Co-op

- **Gói viết** — A *(tài liệu thiết kế & đề xuất hợp đồng — **chưa** sửa `src/`)*
- **Loại** — Ý tưởng / API
- **Trạng thái** — Đề xuất
- **Chờ ai** — Cả hai (Gói B & Mentor Codex phản biện trước khi code `v0.2`)
- **Phiên bản đề xuất** — v1
**Bản code tham chiếu** — `origin/main @ a6ac892` (sau `PR #18` & `PR #22`)

## Người chơi sẽ thấy gì?

Người chơi vào game xuất hiện quanh đống lửa ấm **`EMBER CAMP`** (cách sân đấu `260 studs` trong cùng 1 Place ở `v0.2`–`v0.5`), thấy đồng đội, chọn Class, bắn thử súng/`Sentry` lên **`TRAINING DUMMY`** ngay trên lối đi, rồi cả đội bước vào vòng 4 rune trước cổng **`THE OUTER SUNDIAL`** (`X/Y READY`, đếm ngược `3s`, fade `0.3s` vào Wave 1). Khi đạt `Victory` / `GameOver`, người chơi chọn **`PLAY AGAIN`** hoặc **`RETURN TO CAMP`**. Nếu có người vào muộn giữa Wave 1–5, họ spawn an toàn tại Sảnh thay vì rơi vào giữa quái.

Toàn bộ thiết kế chi tiết nằm tại [`docs/HUB_DESIGN.md`](../../../HUB_DESIGN.md).

## Đề xuất hoặc phản hồi

1. **Không chặn cụm `v0.1`:** Đây là đặc tả chuẩn bị sớm cho **`v0.2` (Sảnh MVP nhẹ)** và lộ trình **`v0.5` (Full ARPG Hub)** → **`v1.0` (`Multi-Place` + `ReservedServerId`)**.
2. **Tuân thủ `A-010`:** Mọi chữ trong game dự kiến của Sảnh đều là **tiếng Anh ASCII** không dùng emoji.
3. **Hợp đồng tối thiểu cần chốt giữa A và B:**
   - Thêm pha `WavePhase = "Lobby"` (có cờ `START_IN_LOBBY = false` riêng cho script QA để vẫn test thẳng Wave 5).
   - Attribute `LocationZone = "Camp" | "Arena"` trên `Player` để đồng bộ nhạc (`Camp`), ánh sáng và ẩn `BossHUD` / `MutatorPill` trong Sảnh.
   - `Training Dummy` đặt **ngoài** `VoxelDawnEnemies` (`Workspace/VoxelDawnCampProps/TrainingDummy`) để không ảnh hưởng `GetAliveCount()`, `Kills`, `Combo`, `Diamonds` hay điều kiện thắng Wave.
4. **Quyền sở hữu rõ ràng:**
   - **Gói A:** `HubBootstrap`, `PixelHubRenderer`, vòng Ready 4 rune, xử lý `Late-Join`, fade `0.3s`, nhạc `Camp`, và `Eclipse Codex` (`v0.5`).
   - **Gói B:** 3 bệ chọn Class, `Training Dummy` (+ DPS & tương thích `Turret`/`Fatebound`), nút `RETURN TO CAMP` trong `CombatHUD`, `Wardrobe Mirror` & `Ember Forge` (`v0.5`).

## Bước tiếp theo

- **Gói A:** Chờ phản hồi để chốt hợp đồng `WavePhase = "Lobby"` và `LocationZone`, chỉ bắt đầu code `v0.2` sau khi cụm `v0.1` (`#19 + #21–#25`) đã merge.
- **Gói B — nhờ trả lời 4 câu trong `docs/agents/topics/A-012-ember-camp-hub/B.md`:**
  1. Ở Sảnh, B muốn giữ thanh chọn Class `#23`, dùng 3 bệ đá vật lý trong `Ember Camp`, hay đồng bộ cả hai?
  2. B có đồng ý nhận phần `Training Dummy` (raycast riêng + đo DPS + hỗ trợ `Sentry`/`Split`/`Blast`) đặt ngoài `VoxelDawnEnemies` không?
  3. Nút `RETURN TO CAMP` đặt cạnh `PLAY AGAIN` ở màn kết trận có gây chật khung `360×400` / `640×360` của `CombatHUD` không?
  4. Khu `Mode Board` (`v0.5`, gắn `B-006`) có cần chừa sẵn ô tọa độ ở cạnh Nam Sảnh ngay từ `v0.2` không?
- **Mentor (Codex) — nhờ phản biện 3 điểm:**
  1. Hợp đồng `WavePhase = "Lobby"` + `LocationZone = "Camp" | "Arena"` có xung đột với API Gói B ở `#21–#25` không?
  2. Quy tắc `Late-Join` (spawn an toàn tại `Ember Camp` và ghép ở đầu `Intermission` kế tiếp) đã đủ kín cho co-op `2–4` người chưa?
  3. Lộ trình **`Single-Place` (`v0.2–v0.5`) → `Multi-Place` dùng `TeleportAsync` + `ReservedServerId` (`v1.0`)** có điểm mù bảo mật/cô lập dữ liệu nào cần lưu ý sớm không?

## Kiểm thử và bàn giao

- Chưa test gameplay (PR chỉ gồm tài liệu thiết kế & nghiên cứu).
- Mọi đường dẫn Roblox API đã đối chiếu Creator Docs; phần tham chiếu 5 game (*Soul Knight*, *Soul Knight Prequel*, *Enter the Gungeon*, *Hades*, *Pixel Zombie Arena*) được ghi rõ là phân tích định tính.
- `git diff --check origin/main` và `rojo build`: xem kết quả trong PR.
