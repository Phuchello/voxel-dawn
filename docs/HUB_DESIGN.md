# Voxel Dawn — Thiết kế Sảnh `EMBER CAMP` & Vòng đời trải nghiệm Co-op (`HUB_DESIGN.md`)

> **Mục đích:** Bổ sung mảnh ghép đang thiếu trong `GDD.md` (hiện mới có 1 dòng `Hub & Crafting — v0.5`) — thiết kế **Sảnh (`Ember Camp`)**, **luồng 30 giây đầu không menu**, **hợp đồng `MatchRoster` tách biệt người ở Sảnh với người đang đấu**, **xử lý vào muộn / đồng thuận kết trận**, và **kiến trúc kỹ thuật Roblox** để Gói A, Gói B và Mentor (Codex) chốt trước khi bắt tay code `v0.2`.
>
> **Phạm vi:** Tài liệu thiết kế thuần túy (chưa sửa `src/`). **Không** chặn việc merge cụm `v0.1` hiện tại (`PR #19`, `PR #21–#25`). Phiên bản **v2** đã cập nhật theo phản biện Mentor tại [PR #26](https://github.com/Phuchello/voxel-dawn/pull/26#issuecomment-8208673329).

---

## 1. Tóm tắt điều hành & Vì sao phải thiết kế Sảnh sớm

Hiện tại người chơi vào game là rơi thẳng vào vòng lặp Wave. Cách này tiện để test combat ở `v0.1`, nhưng thiếu 5 mắt xích cơ bản của một game co-op ARPG/survival:

1. **Chỗ thở & tụ họp trước trận:** 2–4 người vào cùng thời điểm khác nhau cần nơi đứng chờ nhau thay vì để người vào trước chết giữa bầy quái.
2. **Thử súng/Class an toàn:** Cần `Training Dummy` đo DPS trước khi vào Wave 1 (trong `v0.2` thu gọn chỉ **súng + DPS**; `Sentry` và `Fatebound` tập để Gói B chốt sau).
3. **Xử lý vào muộn (`Late-Join`):** Người vào giữa lúc đồng đội đang đánh Wave 1–5 hoặc Boss đứng riêng ở `Camp`, không tác động HP Boss, điều kiện thua, hay thưởng trận đang chạy.
4. **Điểm tựa kể chuyện sau mỗi lượt:** Theo `STORY_BIBLE.md`, quay về Sảnh sau `Victory` Hồi I là lúc thích hợp nhất để hé lộ vết nứt trên vầng sáng và mở nhật ký đầy đủ của `CRIMSON WARDEN`.
5. **Tôn trọng phân kỳ team 2 người:** Chia rõ 4 tầng để **không** phình phạm vi demo:
   - **`v0.1` (đang chốt):** Giữ nguyên luồng hiện tại, chỉ thống nhất thiết kế và hợp đồng trạng thái qua `A-012`.
   - **`v0.2` (Sảnh MVP nhẹ):** `Ember Brazier` + Cổng Bắc Ready 4 rune + `Training Dummy` (**súng + DPS**) + cổng tương tác dùng chung UI chọn Class `#23` + Bảng phím/Accessibility.
   - **`v0.5` (Full ARPG Hub):** `Chibi Wardrobe Mirror` (6 lớp `PR #18`), `Ember Forge` (`Crafting` + `DataStoreService`), `Eclipse Codex` & `Mode Board` (`B-006`), cân nhắc mở rộng `Sentry`/`Fatebound` tập.
   - **`v1.0` (Mở rộng công khai):** `Multi-Place` + `ReservedServerId`, nhiệm vụ ngày/tuần và bảng xếp hạng.

---

## 2. Deep Research: 5 game tham chiếu & Nguyên tắc 30 giây đầu

> **Lưu ý học thuật:** Các phân tích game dưới đây là **tham chiếu thiết kế định tính** từ cấu trúc Sảnh đã công bố và wiki/tài liệu cộng đồng (chưa kèm bài đo timestamp video riêng). Các thông số kích thước, thời gian đếm ngược và tọa độ của `Ember Camp` là **đề xuất thiết kế gốc của *Voxel Dawn***.

| Game tham chiếu | Đặc điểm Sảnh đáng học | Áp dụng cụ thể cho *Voxel Dawn* |
| :--- | :--- | :--- |
| ***Soul Knight*** (*Living Room*) | Sảnh gói gọn trong 1 cụm phòng đi bộ, không cần popup menu: giữa = chọn nhân vật, phải = *Forge* (Workshop), trái = *Cellar* (bảo tàng), trên = *Garden* + *Training Dummy* + *Level Portal*. | Vừa vào game là điều khiển nhân vật đi dạo ngay; mỗi tính năng gắn với 1 góc vật lý rõ ràng. |
| ***Soul Knight Prequel*** (*Chillstead Village*) | Có *Blacksmith*, *Training Dummy* thử combo/DPS, và *Portal* co-op dẫn vào hầm ngục/chế độ phụ. | Dùng chung 1 không gian cho chọn Class, thử súng trên Dummy, và mở rộng `Forge` / `Mode Board` về sau. |
| ***Enter the Gungeon*** (*The Breach*) | Ban đầu Sảnh rất gọn và thưa; thắng hoặc cứu thêm NPC đến đâu mới mở thêm góc chức năng đến đó, tránh làm tân thủ ngợp. | `v0.2` chỉ mở 4 điểm thiết yếu; khóa/để trống vị trí `Wardrobe`, `Forge`, `Codex` đến `v0.5` thay vì nhồi đầy từ đầu. |
| ***Hades*** (*House of Hades*) | Biến việc **quay về Sảnh thành phần thưởng kể chuyện**, không phải hình phạt — mỗi lượt về có thay đổi môi trường/thoại mới. | Sau `Victory` Hồi I, sàn đá trung tâm Sảnh lộ **1 vệt nứt ánh vàng mờ** + mở bản thoại đầy đủ của `CRIMSON WARDEN` tại Bia Đá `CODEX`. |
| ***Pixel Zombie Arena*** (Roblox) | Luồng Roblox survival thực tế: chọn Class/vũ khí → bước vào cổng chọn Map/Mode → vào trận 1–4 người → hoàn thành quest/bảng xếp hạng. | Giữ luồng từ Sảnh đến trận nhanh, không chặn người chơi bằng nhiều lớp menu trước khi cầm súng. |

### Nguyên tắc "30 giây đầu không menu" (*Diegetic Onboarding*)

| Khoảng thời gian | Trải nghiệm người chơi | Mục tiêu thiết kế |
| :---: | :--- | :--- |
| **0–10s** | Xuất hiện quanh đống lửa ấm `Ember Brazier`, thấy ngay đồng đội đang đứng cùng và ánh sáng cổng Bắc phía trên. | Bỏ màn hình menu chắn ngang; xác nhận ngay điều khiển di chuyển và tinh thần co-op. |
| **11–20s** | Chạy thẳng lên cổng Bắc sẽ đi ngang **`Training Dummy`** đặt lệch nhẹ ngay trên lối đi. Bắn thử vài phát thấy số damage, DPS và hitmarker nhảy ngay. | Học cảm giác bắn và Dash bằng hành động thật thay vì đọc hộp thoại hướng dẫn dài. |
| **21–30s** | Bước vào vòng đá 4 ấn ký trước **`THE OUTER SUNDIAL`**. Từng người bước vào bật sáng 1 rune (`1/2 READY`); đủ người đếm ngược `3s` → fade đen `0.3s` vào trận. | Đồng bộ Ready trực quan ngay trên sàn đấu, không cần popup "Ready Check". |

---

## 3. Vòng đời trận đấu đầy đủ (`Core Game Flow`) & Hợp đồng `MatchRoster` (P0)

```text
  [ Player Join ]
        │
        ├── (WavePhase == "Lobby") ──► Status = "Camp", LocationZone = "Camp"
        │                                     │
        │                    Chốt readyRoster lúc bắt đầu 3s (hoặc 10s Anti-AFK)
        │                                     ▼
        │                             ReadyCountdown (3s)  ◄── Rời vòng / rỗng = Hủy ngay
        │                                     │
        │                             Kiểm lại readyRoster tại t = 3.0s
        │                             Fade đen (0.3s) -> matchId += 1
        │                                     ▼
        │                      Intermission / Active (Wave 1–5)
        │                      (chỉ thành viên Playing / Downed thuộc matchId)
        │                                     │
        │                             Victory / GameOver
        │                        ├── Đồng thuận PLAY AGAIN -> Wave 1 ngay (matchId mới)
        │                        └── Khác ý / RETURN TO CAMP / hết 15s
        │                                -> cleanupMatchOnce(matchId) -> về Lobby
        │
        └── (Late-Join khi trận đang Active / Intermission)
                   └──► Status = "Camp", LocationZone = "Camp"
                        ├── Trước cutoff Wave 5: "[E] JOIN NEXT INTERMISSION" -> Status = "Queued"
                        │   (nhận vào đầu Intermission kế tiếp, max 4 người)
                        └── Sau cutoff Wave 5 (Intermission W5 đã khóa hoặc W5 Active):
                            ẩn nút join, hiện "WAIT FOR NEXT MATCH" (từ chối phía server)
```

### 3.1. Nguyên tắc P0: Tách người đang đấu khỏi người có mặt trên server

- **`WavePhase = "Lobby"` chỉ là pha toàn server khi không có trận đang chạy.** Khi P1 đang đánh Boss và P2 đứng tại `Ember Camp`, `WavePhase` vẫn là `"Active"` — P2 **không** được kéo toàn server về `"Lobby"`.
- **Trạng thái thành viên do Server quản lý (Gói A — `WaveService` / `MatchSessionService`):**
  - `matchId: number` tăng đơn điệu mỗi khi bắt đầu trận mới; mọi lệnh muộn (`SkipWave`, `RestartMatch`, `ReturnToCamp`, vote, thưởng) mang `matchId` cũ đều bị từ chối.
  - `PlayerMatchStatus = "Camp" | "Queued" | "Playing" | "Downed"`.
  - **`LocationZone = "Camp" | "Arena"`** là attribute **chỉ do server ghi** để client đọc và đổi nhạc/ánh sáng/HUD.
  - **Người `"Downed"` vẫn thuộc đội (`GetMatchParticipants()`); người `"Camp"` và `"Queued"` KHÔNG thuộc đội.**

### 3.2. Danh sách API dùng chung (Read-only) Gói A cung cấp cho Gói B

| Hàm | Giá trị trả về | Mục đích |
| :--- | :--- | :--- |
| `GetMatchId(): number` | ID trận hiện tại (`0` khi `Lobby`) | Chặn lệnh/vote/thưởng cũ. |
| `GetPlayerStatus(player): PlayerMatchStatus` | `"Camp" \| "Queued" \| "Playing" \| "Downed"` | Xác định quyền chọn Class, bắn tập, nhận thưởng. |
| `GetMatchParticipants(): { Player }` | Chỉ `"Playing"` + `"Downed"` của `matchId` | Khóa HP Boss, chia thưởng, vote cuối trận, kiểm `Victory`/`GameOver`. |
| `GetAliveParticipants(): { Player }` | Chỉ `"Playing"` có `HP > 0` | Mục tiêu AI, điều kiện thua (`#alive == 0` → `GameOver`). |
| `IsInMatch(player): boolean` | `status == "Playing" or status == "Downed"` | Lọc damage/target/HUD/remote trận. |
| `IsInCamp(player): boolean` | `status == "Camp" or status == "Queued"` | Mở chọn Class & quyền bắn thử Dummy tại Sảnh. |

### 3.3. Bắt buộc thay `Players:GetPlayers()` ở các điểm sau

| File | Vị trí hiện tại | Rủi ro nếu không sửa | Yêu cầu mới |
| :--- | :--- | :--- | :--- |
| `src/server/WaveService.luau` | `:233–255`, `:283`, `:376`, `:522`, `onPlayerAdded` | P1 gục + P2 ở `Camp` khiến đội không bao giờ `GameOver`; người mới vào tự khởi động trận. | Lọc đếm sống/respawn/skip/restart theo `GetMatchParticipants()` & `GetAliveParticipants()`. Khi `START_IN_LOBBY == true`, `onPlayerAdded` đặt `Camp` và không tự mở Wave. |
| `src/server/BossService.luau` | `:446` (`:601` nhánh ghép), `:75, :94, :246, :276` | P2 ở `Camp` làm tăng HP Boss và có thể bị Boss nhắm/đánh xuyên vùng. | Khóa `MaxHealth` theo `#GetMatchParticipants()` tại thời điểm Boss xuất hiện; lọc mọi vòng lặp mục tiêu/AoE theo `GetAliveParticipants()`. |
| `src/server/DummyTargetService.luau` | `:281, :517` | Quái thường nhắm vào người đang đứng ở `Camp`. | Chỉ nhắm và gây sát thương lên `GetAliveParticipants()`. |
| `src/server/WeaponService.luau` *(Gói B)* | `:91–94` (trên `#25`) | Hiện chỉ mở chọn Class ở `Intermission` Wave 1; không nhận `Lobby` hay `Camp`. | Mở chọn Class khi `IsInCamp(player)`; **khóa ngay** khi vào trận (kể cả `Late-Join`). Tách riêng quyền bắn tập Dummy khỏi combat thật. |
| `src/server/TurretService.luau` *(Gói B)* | `:131–134` (trên `#25`) | Không xử lý pha `Lobby` / vùng `Camp`. | Từ chối đặt `Sentry` thật trong `Camp` ở `v0.2` (tránh trộn trụ tập với trụ trận); xóa trụ khi đội đổi vùng. |

### 3.4. Quy tắc Ready, Anti-AFK, Late-Join Cutoff & Đồng thuận kết trận (P0)

| STT | Tình huống | Hành vi chuẩn trên Server |
| :-: | :--- | :--- |
| 1 | **Solo (1 người)** | Bước vào vòng Ready tại cổng Bắc → chốt `readyRoster = {P1}` → đếm ngược `3s` → kiểm lại → fade `0.3s` → Wave 1. |
| 2 | **Co-op 2–4 người & Chốt giữa Countdown** | Chốt `readyRoster` **ngay lúc bắt đầu đếm `3s`**. Người mới vào server giữa countdown ở lại `"Camp"`, **không** kéo đếm ngược về `0`. Ai trong `readyRoster` rời vòng hoặc đội rỗng → hủy đếm ngay. Server kiểm tra lại `readyRoster` ở `t = 3.0s` trước khi dịch chuyển. |
| 3 | **Chống 1 người AFK giữ cả server** | Nếu có `≥ 1` người đứng chờ trong vòng Ready đủ **`10s`** mà còn người khác ở `Camp` không vào vòng → server chỉ chốt `readyRoster` gồm **những người đang đứng trong vòng** và bắt đầu đếm `3s`; người AFK ở nguyên `"Camp"` an toàn. |
| 4 | **Vào muộn (`Late-Join`) & Cutoff Wave 5** | Giới hạn tối đa **`4` người/trận** (`#GetMatchParticipants() < 4`). Người ở `Camp` bấm `[E] JOIN NEXT INTERMISSION` chuyển sang `"Queued"` (rời game thì xóa khỏi hàng đợi ngay). Server chỉ nhận `"Queued"` vào trận ở **đầu `Intermission` kế tiếp**. **Cutoff Wave 5:** một khi `Intermission` trước Wave 5 đã khóa hoặc Wave 5 đang `Active`, không còn lượt `Intermission` kế → **ẩn nút join**, hiện **`"WAIT FOR NEXT MATCH"`**, và **từ chối server-side**. Người chỉ chờ ở `Camp`/`Queued` nhận **`0` thưởng trận/Victory**. |
| 5 | **Trang bị & kinh tế người vào trễ** | Khi `"Queued"` được nhận vào trận ở đầu `Intermission`, loadout Class hiện tại được **khóa ngay** (`LOCKED`). Kinh tế khởi điểm mặc định là `0 Kills`, `0 Combo`, **`0 Diamonds`** *(Gói B xác nhận nếu muốn cấp thêm Diamonds bắt kịp wave)*. |
| 6 | **Người cuối rời Arena khi có người ở Camp** | Khi `#GetMatchParticipants() == 0` mà server vẫn còn người ở `Camp`, server **hủy trận đang chạy**, gọi `cleanupMatchOnce(matchId)`, và đưa `WavePhase` về `"Lobby"`. |
| 7 | **Kết trận (`PLAY AGAIN` vs `RETURN TO CAMP`)** | Chỉ thành viên của `matchId` vừa kết thúc mới được bỏ phiếu (chặn lệnh từ `Camp` và lệnh `matchId` cũ). **Chỉ khi tất cả người chơi của trận đều chọn `PLAY AGAIN`** mới restart thẳng Wave 1. Nếu có người chọn `RETURN TO CAMP`, hai lựa chọn **khác nhau**, hoặc hết **`15s` chờ phiếu** → đưa cả đội về `Ember Camp` và chạy `cleanupMatchOnce(matchId)` **đúng một lần**. |
| 8 | **Debug QA trong Studio** | Giữ cờ `START_IN_LOBBY = false` dành riêng cho script QA (vd. test thẳng Wave 5 / Boss Intro) để không phải chạy qua Sảnh mỗi lần kiểm thử. |

---

## 4. Thiết kế Sảnh `EMBER CAMP` (*Trại Tàn Hỏa*)

### 4.1. Tương phản mỹ thuật & Cô lập sự kiện theo vùng
- **Ngoài sân đấu (`The Outer Sundial`):** nền đá tím lạnh `#1C2130` → đỏ Huyết Nguyệt → căng thẳng, cô lập.
- **Trong Sảnh (`Ember Camp`):** dùng lại gạch đền cổ pixel mật độ **`12 px/stud`** từ `atlas_env_package_a.png`, nhưng thắp sáng bằng **ánh lửa trại vàng-cam `#FFAE52`**, đèn lồng ấm và nhạc nền dịu.
- **Khoảng cách `260 studs` KHÔNG đủ để cô lập kỹ thuật:** tọa độ `(0, 0, 260)` chỉ tách không gian vật lý. **Không** cô lập được `Lighting`, HUD, `RemoteEvent` toàn server hay raycast. Do đó bắt buộc:
  - Server gửi event combat Arena (`BossIntroState`, `BossStateChanged`, `BossTelegraph`, `WaveStateChanged` riêng trận...) tới `GetMatchParticipants()` **hoặc** client lọc chặt theo `LocalPlayer:GetAttribute("LocationZone") == "Arena"`.
  - Khi ở `Camp`, client giữ ánh sáng ấm `Camp`, nhạc `bgm_camp`, và **ẩn hoàn toàn** `BossHUD`, `MutatorPill`, cảnh báo đòn Boss và rung camera của Arena.

### 4.2. Sơ đồ không gian 1 màn hình (`48 × 38 studs`, tọa độ `(0, 0, 260)`)

```text
                      [ NORTH GATE: THE OUTER SUNDIAL ]
                         ( 4-Rune Ready Circle: X/Y )
                                      |
                             [ TRAINING DUMMY ]
                       ( v0.2: Guns + Live DPS only )
                                      |
  [ CLASS PEDESTALS ] -------- ( EMBER BRAZIER ) -------- [ WARDROBE MIRROR ] (v0.5)
  ( Opens B2 #23 UI )          ( Safe Co-op Spawn )        [ EMBER FORGE ]    (v0.5)
                                      |
                        [ CONTROLS & SETTINGS SIGN ]
                         [ ECLIPSE CODEX / MODES ] (v0.5)
```

### 4.3. Bảng phân khu theo phiên bản

| Phân khu | Chức năng chính | Gói phụ trách | Phiên bản |
| :--- | :--- | :---: | :---: |
| **`Ember Brazier`** | Điểm spawn an toàn trung tâm, hồi đầy HP/đạn, vùng bất tử, nguồn sáng lửa trại ấm. | 🔴 Gói A | `v0.2` |
| **`North Gate` (`THE OUTER SUNDIAL`)** | Vòng tròn 4 rune phát sáng theo từng người Ready; hiển thị `STEP IN TO READY`, `X/Y READY`, `STARTING IN Xs`, `MATCH IN PROGRESS`, hoặc `WAIT FOR NEXT MATCH`. | 🔴 Gói A | `v0.2` |
| **`Training Dummy`** | **`v0.2` thu gọn chỉ súng + đo DPS.** Đặt ngoài `VoxelDawnEnemies` (`Workspace/VoxelDawnCampProps/TrainingDummy`), dùng quyền bắn tập riêng trong `WeaponService` để **không** đổi `Diamonds`, `Kills`, `Combo`, cấp nâng cấp, cooldown, mark hay proc, và dọn sạch trạng thái tập khi đổi vùng `Camp ↔ Arena`. *(Gói B chốt khi nào thêm `Sentry` & `Fatebound` tập.)* | 🔵 Gói B | `v0.2` |
| **`Class Pedestals` (3 bệ)** | Chỉ là **lối tương tác thế giới** gọi chung trạng thái/UI chọn Class của `#23` (tránh hai nguồn dữ liệu khác nhau). | 🔵 Gói B | `v0.2` |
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
| Cổng Bắc (đang trận, trước cutoff W5) | `MATCH IN PROGRESS - WAVE 3 / 5` / `[E] JOIN NEXT INTERMISSION` |
| Cổng Bắc (đã qua cutoff W5) | `MATCH IN PROGRESS - WAVE 5 / 5` / `WAIT FOR NEXT MATCH` |
| Bia tập bắn | `TRAINING DUMMY` / `DPS: 142` / `[RESET]` |
| Bệ Class | `MARKSMAN` / `ENGINEER` / `MECHGUNNER` / `EQUIPPED` |
| Biển điều khiển | `WASD MOVE \| LMB FIRE \| SHIFT DASH \| Q SENTRY \| E BEACON` |
| Tủ đồ / Lò rèn / Codex (`v0.5`) | `WARDROBE` / `FORGE` / `CODEX` / `LOCKED - CLEAR ACT I` |
| Màn kết trận | `PLAY AGAIN` / `RETURN TO CAMP` / `VOTING: 1 / 2` |

---

## 6. Kiến trúc kỹ thuật Roblox (`Single-Place` → `Multi-Place`)

### 6.1. So sánh lộ trình chọn kiến trúc

| Tiêu chí | `Single-Place` (`v0.2` – `v0.5`, 1 trận/server) | `Multi-Place` + `ReservedServerId` (`v1.0`) |
| :--- | :--- | :--- |
| **Cách dựng** | `Ember Camp` tại `(0, 0, 260)` và `Arena` tại `(0, 0, 0)` trong cùng 1 Place. | 1 Place Sảnh chung + sub-place Arena riêng cho từng đội `2–4` người. |
| **Chuyển cảnh** | Fade đen `0.3s`, **không** màn hình chờ mạng. | Có màn hình tải của `TeleportService`. |
| **Cô lập tài nguyên** | Chung CPU/bộ nhớ; bắt buộc tách `MatchRoster`, lọc remote & ánh sáng theo `LocationZone`. | Tách biệt hoàn toàn mỗi trận 1 server riêng; chống người lạ vào phá trận. |
| **Test Studio** | Rất nhanh — bấm Play 2–4 client là test đủ luồng. | Cần bản publish thật mới kiểm thử `TeleportAsync` đầy đủ. |

### 6.2. Yêu cầu an toàn & chống gian lận cho `Multi-Place` (`v1.0`)

Theo [Roblox Creator Hub — Teleporting between places](https://create.roblox.com/docs/projects/teleport):
- Dùng **`TeleportService:TeleportAsync()`** kèm **`TeleportOptions.ReservedServerId = HttpService:GenerateGUID(false)`** (không dùng `ReserveServer()` / `ReserveServerAsync()` / `TeleportToPrivateServer()` đã deprecated).
- Giữ **cùng một `ReservedServerId`** cho cả đội và khi thử lại; giới hạn số lần retry (vd. tối đa `2` lần).
- Bắt buộc lắng nghe **`TeleportService.TeleportInitFailed`** ngoài `pcall` bọc `TeleportAsync`, và xử lý timeout nếu chỉ một phần đội tới nơi (cho phép bắt đầu thiếu người sau thời gian chờ hoặc đưa phần đã tới về Sảnh).
- **Tuyệt đối không tin `TeleportData`** để cấp `Diamonds`, vật phẩm, quyền lợi hay phần thưởng:
  - Server đích xác minh roster theo `(matchId, UserId)` và hạn dùng (`expiresAt`) từ kho phía server (`MemoryStoreService` / `DataStoreService`).
  - Cấp thưởng `Victory` **idempotent đúng một lần theo khóa `(matchId, UserId)`**.
- Phải kiểm thử trọn vòng trên experience **đã publish** trước khi bật cho người chơi thật.

---

## 7. Phân chia công việc & 5 bài test 2-client bắt buộc (`v0.2`)

| Gói | Nhiệm vụ `v0.2` |
| :---: | :--- |
| **🔴 Gói A** | `HubBootstrap` + `PixelHubRenderer` (tái sử dụng `atlas_env_package_a.png`, lửa trại, cổng Bắc, biển phím), quản lý `MatchRoster` & API dùng chung, vòng Ready 4 rune + Anti-AFK `10s`, `Late-Join` + cutoff Wave 5, đồng thuận `PLAY AGAIN` / `RETURN TO CAMP` (`cleanupMatchOnce`), lọc `LocationZone`, nhạc `Camp`. |
| **🔵 Gói B** | 3 bệ chọn `Class` dùng chung UI `#23` + khóa loadout khi vào trận (kể cả `Late-Join`), `Training Dummy` (**súng + DPS**, tách quyền bắn tập khỏi ví/combo/cooldown/mark/proc), nút `RETURN TO CAMP` + hiển thị phiếu ở `CombatHUD`. |

**5 bài kiểm thử 2-client bắt buộc trước khi nghiệm thu Sảnh `v0.2`:**
1. **P1 gục, P2 ở `Camp`:** P1 bị hạ trong Arena khi P2 vẫn sống tại `Ember Camp` → vẫn phải kích hoạt `GameOver`; HP Boss tính theo đúng **1 người** (`GetMatchParticipants()`), không phải `2`.
2. **P2 vào giữa countdown `3s`:** P1 bắt đầu đếm `3s`; P2 join server ở giây `1.5` → countdown **không** reset về `0`, P2 ở lại `Camp` an toàn.
3. **P2 xin join sau cutoff Wave 5:** Khi `Intermission` Wave 5 đã khóa hoặc Wave 5 `Active`, cổng Bắc ẩn nút join, hiện `WAIT FOR NEXT MATCH`, và server từ chối request join.
4. **Phiếu kết trận khác nhau & lệnh cũ:** Hết trận, P1 bấm `PLAY AGAIN`, P2 bấm `RETURN TO CAMP` (hoặc 1 bên im lặng hết `15s`) → cả đội về `Ember Camp`, `cleanupMatchOnce(matchId)` chạy đúng 1 lần; mọi lệnh mang `matchId` cũ đều bị từ chối.
5. **Cô lập vùng khi vừa bắn tập vừa đánh Wave 5:** P1 đánh Wave 5 Blood Moon trong Arena, P2 bắn liên tục vào `Training Dummy` tại `Camp` → **0** thay đổi lên `Diamonds` / `Kills` / `Combo` / `Wave` của P1, và **0** rò rỉ ánh sáng đỏ Huyết Nguyệt, `BossHUD`, `MutatorPill` hay rung camera sang màn hình P2.

*(Ngoài ra giữ kiểm tra cơ bản: Solo 30 giây không menu & 100% nhãn chữ tiếng Anh ASCII chuẩn `A-010` hiển thị sạch ở `1100×665`, `640×360`, `360×400`, `360×512`, `360×640`.)*

---

## 8. Tài liệu tham khảo

- **Roblox Creator Docs (nguồn kỹ thuật chính thức):**
  - [Teleporting between places — Roblox Creator Hub](https://create.roblox.com/docs/projects/teleport) (`TeleportAsync`, `ReservedServerId`, `TeleportInitFailed`)
  - [`TeleportService`](https://create.roblox.com/docs/reference/engine/classes/TeleportService) & [`TeleportOptions`](https://create.roblox.com/docs/reference/engine/classes/TeleportOptions)
  - [`ProximityPrompt`](https://create.roblox.com/docs/reference/engine/classes/ProximityPrompt)
- **Tham chiếu thiết kế game (định tính):**
  - *Soul Knight* — Living Room / Workshop / Cellar / Garden (ChillyRoom; tham chiếu wiki cộng đồng)
  - *Soul Knight Prequel* — Chillstead Village (ChillyRoom; tham chiếu wiki cộng đồng)
  - *Enter the Gungeon* — The Breach (Dodge Roll)
  - *Hades* — House of Hades (Supergiant Games)
  - *Pixel Zombie Arena* (OMG – One More Games, Roblox)
