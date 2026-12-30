# Voxel Dawn — Thiết kế Sảnh `EMBER CAMP` & Vòng đời trải nghiệm Co-op (`HUB_DESIGN.md`)

> **Mục đích:** Bổ sung mảnh ghép đang thiếu trong `GDD.md` (hiện mới có 1 dòng `Hub & Crafting — v0.5`) — thiết kế **Sảnh (`Ember Camp`)**, **luồng 30 giây đầu không menu**, **xử lý vào muộn / co-op đợi nhau**, và **kiến trúc kỹ thuật Roblox** để Gói A, Gói B và Mentor (Codex) chốt trước khi bắt tay code `v0.2`.
>
> **Phạm vi:** Tài liệu thiết kế thuần túy (chưa sửa `src/`). **Không** chặn việc merge cụm `v0.1` hiện tại (`PR #19`, `PR #21–#25`).

---

## 1. Tóm tắt điều hành & Vì sao phải thiết kế Sảnh sớm

Hiện tại người chơi vào game là rơi thẳng vào vòng lặp Wave. Cách này tiện để test combat ở `v0.1`, nhưng thiếu 5 mắt xích cơ bản của một game co-op ARPG/survival:

1. **Chỗ thở & tụ họp trước trận:** 2–4 người vào cùng thời điểm khác nhau cần nơi đứng chờ nhau thay vì để người vào trước chết giữa bầy quái.
2. **Thử súng/Class/Turret an toàn:** Cần `Training Dummy` đo DPS và phản hồi `Split` / `Blast` / `Sentry` trước khi vào Wave 1.
3. **Xử lý vào muộn (`Late-Join`):** Người vào giữa lúc đồng đội đang đánh Wave 3–5 hoặc Boss không nên bị quăng thẳng vào vùng sát thương.
4. **Điểm tựa kể chuyện sau mỗi lượt:** Theo `STORY_BIBLE.md`, quay về Sảnh sau `Victory` Hồi I là lúc thích hợp nhất để hé lộ vết nứt trên vầng sáng và mở nhật ký đầy đủ của `CRIMSON WARDEN`.
5. **Tôn trọng phân kỳ team 2 người:** Chia rõ 4 tầng để **không** phình phạm vi demo:
   - **`v0.1` (đang chốt):** Giữ nguyên luồng hiện tại, chỉ thống nhất thiết kế và hợp đồng trạng thái qua `A-012`.
   - **`v0.2` (Sảnh MVP nhẹ):** `Ember Brazier` + Cổng Bắc Ready 4 rune + `Training Dummy` + 3 bệ chọn Class + Bảng phím/Accessibility.
   - **`v0.5` (Full ARPG Hub):** `Chibi Wardrobe Mirror` (6 lớp `PR #18`), `Ember Forge` (`Crafting` + `DataStoreService`), `Eclipse Codex` & `Mode Board` (`B-006`).
   - **`v1.0` (Mở rộng công khai):** `Multi-Place` + `ReservedServerId`, nhiệm vụ ngày/tuần và bảng xếp hạng.

---

## 2. Deep Research: 5 game tham chiếu & Nguyên tắc 30 giây đầu

> **Lưu ý học thuật:** Các phân tích game dưới đây là **tham chiếu thiết kế định tính** từ cấu trúc Sảnh đã công bố và wiki/tài liệu cộng đồng (chưa kèm bài đo timestamp video riêng). Các thông số kích thước, thời gian đếm ngược và tọa độ của `Ember Camp` là **đề xuất thiết kế gốc của *Voxel Dawn***.

| Game tham chiếu | Đặc điểm Sảnh đáng học | Áp dụng cụ thể cho *Voxel Dawn* |
| :--- | :--- | :--- |
| ***Soul Knight*** (*Living Room*) | Sảnh gói gọn trong 1 cụm phòng đi bộ, không cần popup menu: giữa = chọn nhân vật, phải = *Forge* (Workshop), trái = *Cellar* (bảo tàng), trên = *Garden* + *Training Dummy* + *Level Portal*. | Vừa vào game là điều khiển nhân vật đi dạo ngay; mỗi tính năng gắn với 1 góc vật lý rõ ràng. |
| ***Soul Knight Prequel*** (*Chillstead Village*) | Có *Blacksmith*, *Training Dummy* thử combo/DPS, và *Portal* co-op dẫn vào hầm ngục/chế độ phụ. | Dùng chung 1 không gian cho chọn Class, thử `Split`/`Blast`/`Sentry`, và mở rộng `Forge` / `Mode Board` về sau. |
| ***Enter the Gungeon*** (*The Breach*) | Ban đầu Sảnh rất gọn và thưa; thắng hoặc cứu thêm NPC đến đâu mới mở thêm góc chức năng đến đó, tránh làm tân thủ ngợp. | `v0.2` chỉ mở 4 điểm thiết yếu; khóa/để trống vị trí `Wardrobe`, `Forge`, `Codex` đến `v0.5` thay vì nhồi đầy từ đầu. |
| ***Hades*** (*House of Hades*) | Biến việc **quay về Sảnh thành phần thưởng kể chuyện**, không phải hình phạt — mỗi lượt về có thay đổi môi trường/thoại mới. | Sau `Victory` Hồi I, sàn đá trung tâm Sảnh lộ **1 vệt nứt ánh vàng mờ** + mở bản thoại đầy đủ của `CRIMSON WARDEN` tại Bia Đá `CODEX`. |
| ***Pixel Zombie Arena*** (Roblox) | Luồng Roblox survival thực tế: chọn Class/vũ khí → bước vào cổng chọn Map/Mode → vào trận 1–4 người → hoàn thành quest/bảng xếp hạng. | Giữ luồng từ Sảnh đến trận nhanh, không chặn người chơi bằng nhiều lớp menu trước khi cầm súng. |

### Nguyên tắc "30 giây đầu không menu" (*Diegetic Onboarding*)

| Khoảng thời gian | Trải nghiệm người chơi | Mục tiêu thiết kế |
| :---: | :--- | :--- |
| **0–10s** | Xuất hiện quanh đống lửa ấm `Ember Brazier`, thấy ngay đồng đội đang đứng cùng và ánh sáng cổng Bắc phía trên. | Bỏ màn hình menu chắn ngang; xác nhận ngay điều khiển di chuyển và tinh thần co-op. |
| **11–20s** | Chạy thẳng lên cổng Bắc sẽ đi ngang **`Training Dummy`** đặt lệch nhẹ ngay trên lối đi. Bắn thử vài phát / đặt thử `Sentry` thấy số damage, DPS và hitmarker nhảy ngay. | Học cảm giác bắn, Dash và kỹ năng bằng hành động thật thay vì đọc hộp thoại hướng dẫn dài. |
| **21–30s** | Bước vào vòng đá 4 ấn ký trước **`THE OUTER SUNDIAL`**. Từng người bước vào bật sáng 1 rune (`1/2 READY`); đủ người đếm ngược `3s` → fade đen `0.3s` vào trận. | Đồng bộ Ready trực quan ngay trên sàn đấu, không cần popup "Ready Check". |

---

## 3. Vòng đời trận đấu đầy đủ (`Core Game Flow`) & 6 trường hợp ngoại lệ

```text
  [ Player Join ]
        │
        ├── (Đang Lobby) ──► Spawn tại EMBER CAMP (vùng an toàn)
        │                          │
        │                    Đủ người trong vòng Ready
        │                          ▼
        │                   ReadyCountdown (3s)  ◄── Rời vòng = Hủy ngay
        │                          │
        │                     Fade đen (0.3s)
        │                          ▼
        │               Intermission / Active (Wave 1–5)
        │                          │
        │                   Victory / GameOver
        │                    ├── [PLAY AGAIN]     ──► Wave 1 ngay
        │                    └── [RETURN TO CAMP] ──► Reset Arena + về Sảnh
        │
        └── (Late-Join khi Wave 1–5 đang chạy)
                   └──► Spawn an toàn tại EMBER CAMP
                        Cổng Bắc hiện "MATCH IN PROGRESS - WAVE X/5"
                        (Chờ ở Sảnh test Dummy, hoặc vào khi đội tới Intermission kế tiếp / quay về)
```

### Bảng xử lý 6 ngoại lệ Co-op bắt buộc

| STT | Tình huống | Hành vi chuẩn trên Server |
| :-: | :--- | :--- |
| 1 | **Solo (1 người)** | Bước vào vòng Ready tại cổng Bắc → đếm ngược `3s` → fade `0.3s` → vào Wave 1 ngay. |
| 2 | **Co-op 2–4 người ở Sảnh** | Mặc định cần **tất cả** người đang ở `Camp` đứng trong vòng Ready mới bắt đầu đếm ngược; bất kỳ ai rời vòng thì hủy đếm ngược ngay và cập nhật `X/Y READY`. |
| 3 | **Vào muộn giữa trận (`Late-Join`)** | Khi trận đang ở `Active` hoặc `Intermission` (Wave 1–5), người mới vào **spawn an toàn tại `Ember Camp`** (không rơi thẳng vào giữa Boss/bầy quái). Cổng Bắc hiển thị `"MATCH IN PROGRESS - WAVE X/5"`; người chơi có thể bấm `[E] JOIN NEXT INTERMISSION` để chờ ghép vào đầu đợt nghỉ kế tiếp hoặc ở lại Sảnh thử súng tới khi đội về. |
| 4 | **Người chơi thoát lúc đếm ngược** | Tính lại tổng số người đang ở `Camp`; nếu còn `0` người thì hủy đếm ngược và giữ `Lobby`. Nếu người còn lại đều đã đứng trong vòng thì tiếp tục đếm ngược bình thường. |
| 5 | **`Victory` / `GameOver` & Reset** | `PLAY AGAIN` giữ người chơi trong Arena và bắt đầu lại Wave 1. `RETURN TO CAMP` đưa cả đội về `Ember Camp`, đồng thời **dọn sạch** quái, `Boss`, `Beacon`, `Sentry`, vòng cảnh báo, và reset trạng thái Ready. |
| 6 | **Debug QA trong Studio** | Giữ cờ cấu hình Studio `START_IN_LOBBY = false` dành riêng cho script QA (vd. test thẳng Wave 5 / Boss Intro) để không phải chạy qua Sảnh mỗi lần kiểm thử. |

---

## 4. Thiết kế Sảnh `EMBER CAMP` (*Trại Tàn Hỏa*)

### 4.1. Tương phản mỹ thuật với Sân đấu
- **Ngoài sân đấu (`The Outer Sundial`):** nền đá tím lạnh `#1C2130` → đỏ Huyết Nguyệt → căng thẳng, cô lập.
- **Trong Sảnh (`Ember Camp`):** dùng lại gạch đền cổ pixel mật độ **`12 px/stud`** từ `atlas_env_package_a.png`, nhưng thắp sáng bằng **ánh lửa trại vàng-cam `#FFAE52`**, đèn lồng ấm và nhạc nền dịu → bước về Sảnh là thấy "nơi trú ẩn an toàn".

### 4.2. Sơ đồ không gian 1 màn hình (`48 × 38 studs`, tọa độ `(0, 0, 260)`)

Đặt `Ember Camp` cách tâm Arena `(0, 0, 0)` đúng **`260 studs`** về phía Nam để tách biệt hoàn toàn camera, ánh sáng, hiệu ứng, âm thanh và vùng raycast mà không cần màn hình chờ `TeleportService`.

```text
                      [ NORTH GATE: THE OUTER SUNDIAL ]
                         ( 4-Rune Ready Circle: X/Y )
                                      |
                             [ TRAINING DUMMY ]
                         ( DPS readout + Hit / Skill )
                                      |
  [ CLASS PEDESTALS ] -------- ( EMBER BRAZIER ) -------- [ WARDROBE MIRROR ] (v0.5)
  Marksman / Engineer          ( Safe Co-op Spawn )        [ EMBER FORGE ]    (v0.5)
  MechGunner                          |
                        [ CONTROLS & SETTINGS SIGN ]
                         [ ECLIPSE CODEX / MODES ] (v0.5)
```

### 4.3. Bảng phân khu theo phiên bản

| Phân khu | Chức năng chính | Gói phụ trách | Phiên bản |
| :--- | :--- | :---: | :---: |
| **`Ember Brazier`** | Điểm spawn an toàn trung tâm, hồi đầy HP/đạn, vùng bất tử, nguồn sáng lửa trại ấm. | 🔴 Gói A | `v0.2` |
| **`North Gate` (`THE OUTER SUNDIAL`)** | Vòng tròn 4 rune phát sáng theo từng người Ready; hiển thị trạng thái `STEP IN TO READY`, `X/Y READY`, `STARTING IN Xs`, hoặc `MATCH IN PROGRESS`. | 🔴 Gói A | `v0.2` |
| **`Training Dummy`** | Đặt ngay trên đường từ lửa trại lên cổng Bắc. Nhận raycast súng, `Sentry`, `Split`, `Blast`; hiển thị số damage + DPS tức thì. **Cô lập hoàn toàn** với `WaveService`, `Combo`, `Diamonds`. | 🔵 Gói B | `v0.2` |
| **`Class Pedestals` (3 bệ)** | Bệ xem và chọn `Marksman` / `Engineer` / `MechGunner` ngay trong Sảnh (giữ đồng bộ với thanh UI `#23` và trạng thái `LOCKED` khi vào trận). | 🔵 Gói B | `v0.2` |
| **`Controls & Settings Sign`** | Biển gỗ/đá gợi ý phím ngắn gọn (`WASD / LMB / Shift / Q / E`) + dùng chung 2 nút `Reduce Flashes` / `Reduce Shake`. | 🔴 Gói A | `v0.2` |
| **`Chibi Wardrobe Mirror`** | Phối 6 lớp nhân vật Chibi (`PR #18`) và mở khóa phụ kiện thưởng sau `Victory` Hồi I. | 🔵 Gói B | `v0.5` |
| **`Ember Forge`** | Rèn vũ khí / `Fatebound` cố định bằng nguyên liệu trận đấu + lưu `DataStoreService`. | 🔵 Gói B | `v0.5` |
| **`Eclipse Codex & Mode Board`** | Xem lại thoại đầy đủ của Boss (`STORY_BIBLE.md`), chọn Hồi I / II hoặc chế độ chơi (`B-006`). Sàn Sảnh hiện vệt nứt ánh vàng sau `Victory` Hồi I. | 🔴 A + 🔵 B | `v0.5` |
| **`Quests & Leaderboard`** | Nhiệm vụ ngày/tuần và bảng xếp hạng `Top Survivors`. | Cả hai | `v1.0` |

---

## 5. Bảng chữ hiển thị trong game chuẩn `A-010` (100% tiếng Anh ASCII)

Không dùng emoji hay ký tự trang trí đặc biệt để truyền đạt giá, sát thương hoặc trạng thái.

| Vị trí | Chuỗi mẫu (ASCII English) |
| :--- | :--- |
| Tên Sảnh | `EMBER CAMP` |
| Cổng Bắc (rảnh) | `THE OUTER SUNDIAL` / `STEP IN TO READY` |
| Cổng Bắc (chờ đủ đội) | `READY: 1 / 2` / `STARTING IN 3` |
| Cổng Bắc (đang có trận) | `MATCH IN PROGRESS - WAVE 3 / 5` / `[E] JOIN NEXT INTERMISSION` |
| Bia tập bắn | `TRAINING DUMMY` / `DPS: 142` / `[RESET]` |
| Bệ Class | `MARKSMAN` / `ENGINEER` / `MECHGUNNER` / `EQUIPPED` |
| Biển điều khiển | `WASD MOVE | LMB FIRE | SHIFT DASH | Q SENTRY | E BEACON` |
| Tủ đồ / Lò rèn / Codex (`v0.5`) | `WARDROBE` / `FORGE` / `CODEX` / `LOCKED - CLEAR ACT I` |
| Màn kết trận | `PLAY AGAIN` / `RETURN TO CAMP` |

---

## 6. Kiến trúc kỹ thuật Roblox (`Single-Place` → `Multi-Place`)

### 6.1. So sánh & Lộ trình chọn kiến trúc

| Tiêu chí | `Single-Place` (`v0.2` – `v0.5`) | `Multi-Place` + `ReservedServerId` (`v1.0`) |
| :--- | :--- | :--- |
| **Cách dựng** | Đặt `Ember Camp` tại `(0, 0, 260)` và `Arena` tại `(0, 0, 0)` trong cùng 1 Place. | Tách 1 Place Sảnh chung + sub-place Arena riêng cho từng đội `2–4` người. |
| **Chuyển cảnh** | Fade đen `0.3s`, **không** màn hình chờ mạng. | Có màn hình tải của `TeleportService`. |
| **Cô lập tài nguyên** | Chung CPU/bộ nhớ server; phải tự tách vùng AI/raycast/audio/lighting. | Tách biệt hoàn toàn mỗi trận 1 server riêng; chống người lạ vào phá trận. |
| **Test Studio** | Rất nhanh — bấm Play 2–4 client là test đủ luồng. | Cần publish place thật mới test `TeleportAsync` đầy đủ. |

> **Chuẩn API cho `v1.0` (theo Roblox Creator Docs):** Khi nâng lên `Multi-Place`, dùng **`TeleportService:TeleportAsync()`** kèm **`TeleportOptions.ReservedServerId = HttpService:GenerateGUID(false)`** (và bọc `pcall` + fallback UI báo lỗi khi dịch chuyển thất bại). **Không** dùng các API đã deprecated như `ReserveServer()` / `ReserveServerAsync()` / `TeleportToPrivateServer()`.

### 6.2. Hợp đồng kỹ thuật tối thiểu giữa Gói A & Gói B (`v0.2`)

- **Pha mới trong `WaveService`:** đề xuất thêm `WavePhase = "Lobby"` (chỉ khởi động khi `START_IN_LOBBY == true` hoặc ngoài chế độ QA trực tiếp).
- **Trạng thái vùng của người chơi:** attribute cục bộ trên `Player` — ví dụ `LocationZone = "Camp" | "Arena"` để client chuyển nhạc (`CombatAudio.SetMusicPhase("Camp")`), ánh sáng ấm/lạnh, và ẩn `BossHUD` / `MutatorPill` khi ở Sảnh.
- **Cô lập `Training Dummy`:** đặt ngoài `VoxelDawnEnemies` (ví dụ `Workspace/VoxelDawnCampProps/TrainingDummy`) nhưng cho phép `WeaponService` / `TurretService` raycast trúng qua filter riêng — đảm bảo **không** tăng `GetAliveCount()`, **không** cộng `Kills` / `Combo` / `Diamonds`, và **không** cản điều kiện thắng Wave.

---

## 7. Phân chia công việc & 6 Cổng nghiệm thu cho Sảnh `v0.2`

| Gói | Nhiệm vụ `v0.2` |
| :---: | :--- |
| **🔴 Gói A** | `HubBootstrap` + `PixelHubRenderer` (tái sử dụng `atlas_env_package_a.png`, lửa trại, cổng Bắc, biển phím), vòng Ready 4 rune, `WavePhase = "Lobby"`, xử lý `Late-Join`, fade `0.3s`, nhạc sảnh `Camp`. |
| **🔵 Gói B** | 3 bệ chọn `Class` đồng bộ UI `#23`, `Training Dummy` nhận damage/`Turret`/`Fatebound` + hiển thị DPS, nút `RETURN TO CAMP` trong `CombatHUD`. |

**6 Cổng nghiệm thu trước khi coi Sảnh `v0.2` hoàn tất:**
1. **Solo 30 giây:** Spawn quanh lửa trại → bắn `Training Dummy` → bước vào vòng Ready → vào Wave 1 trong `≤ 30s` mà không cần mở menu nào.
2. **Co-op 2 người:** Người 1 vào vòng hiện `READY: 1 / 2` (chưa đếm); người 2 bước vào bắt đầu đếm `3s`; 1 người bước ra hủy đếm ngay.
3. **Late-Join:** Trong lúc Wave 1–5 đang chạy, client thứ 2 vào game phải spawn an toàn tại `Ember Camp` (không mất máu, cổng hiện đúng Wave hiện tại).
4. **Cô lập Dummy:** Bắn chết/dồn DPS vào `Training Dummy` hoặc đặt `Sentry` cạnh Dummy không làm tăng `Kills`, `Combo`, `Diamonds` hay kẹt Wave.
5. **Reset sạch khi về Sảnh:** Nhấn `RETURN TO CAMP` sau `Victory` / `GameOver` đưa cả đội về Sảnh, dọn sạch quái/Beacon/Turret/cảnh báo cũ và chuyển lại ánh sáng/nhạc `Camp`.
6. **Chuẩn `A-010` & Responsive:** 100% nhãn chữ trong Sảnh là tiếng Anh ASCII, hiển thị sạch ở `1100×665`, `640×360` và màn dọc hẹp.

---

## 8. Tài liệu tham khảo

- **Roblox Creator Docs (nguồn kỹ thuật chính thức):**
  - [`TeleportService`](https://create.roblox.com/docs/reference/engine/classes/TeleportService) & [`TeleportAsync`](https://create.roblox.com/docs/reference/engine/classes/TeleportService#TeleportAsync)
  - [`TeleportOptions`](https://create.roblox.com/docs/reference/engine/classes/TeleportOptions) (`ReservedServerId`, `SetTeleportData`)
  - [`ProximityPrompt`](https://create.roblox.com/docs/reference/engine/classes/ProximityPrompt)
- **Tham chiếu thiết kế game (định tính):**
  - *Soul Knight* — Living Room / Workshop / Cellar / Garden (ChillyRoom; tham chiếu wiki cộng đồng)
  - *Soul Knight Prequel* — Chillstead Village (ChillyRoom; tham chiếu wiki cộng đồng)
  - *Enter the Gungeon* — The Breach (Dodge Roll)
  - *Hades* — House of Hades (Supergiant Games)
  - *Pixel Zombie Arena* (OMG – One More Games, Roblox)
