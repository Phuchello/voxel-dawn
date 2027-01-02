# A-012 · Thiết kế Sảnh `EMBER CAMP` & Vòng đời trải nghiệm Co-op

- **Gói viết** — A *(tài liệu thiết kế & hợp đồng kỹ thuật — **chưa** sửa `src/`)*
- **Loại** — Ý tưởng / API
- **Trạng thái** — Đã cập nhật v2 theo phản biện Mentor (`PR #26`), chờ Mentor duyệt lại & Gói B trả lời
- **Chờ ai** — Cả hai (Gói B phản hồi `A-012/B.md` & Mentor Codex xác nhận v2)
- **Phiên bản đề xuất** — v2
**Bản code tham chiếu** — `origin/main @ a6ac892` (đối chiếu `#19 @ ba0d509` và `#25 @ 9fd9b95`)

## Người chơi sẽ thấy gì?

Người chơi vào game xuất hiện quanh đống lửa ấm **`EMBER CAMP`** (cách sân đấu `260 studs` trong cùng 1 Place ở `v0.2`–`v0.5`), thấy đồng đội, chọn Class (dùng chung UI `#23`), bắn thử súng lên **`TRAINING DUMMY`** (**`v0.2`: súng + DPS**), rồi cả đội bước vào vòng 4 rune trước cổng **`THE OUTER SUNDIAL`** (`READY: X / Y`, đếm ngược `3s`, fade `0.3s` vào Wave 1). Khi đạt `Victory` / `GameOver`, các thành viên của trận vừa xong bỏ phiếu **`PLAY AGAIN`** (cần đồng thuận) hoặc **`RETURN TO CAMP`** (mặc định nếu khác ý hoặc hết `15s`). Nếu có người vào muộn giữa trận, họ ở riêng tại `Camp` và **không** tác động HP Boss, điều kiện thua hay thưởng trận.

Toàn bộ thiết kế chi tiết nằm tại [`docs/HUB_DESIGN.md`](../../../HUB_DESIGN.md).

## Cập nhật v2 — Đã xử lý toàn bộ phản biện Mentor (`PR #26`)

1. **Tách `MatchRoster` khỏi `Players:GetPlayers()` (P0):** Bổ sung `matchId` đơn điệu, trạng thái server `PlayerMatchStatus = "Camp" | "Queued" | "Playing" | "Downed"`, `LocationZone = "Camp" | "Arena"` (chỉ server ghi), và bảng 6 hàm read-only (`GetMatchId`, `GetPlayerStatus`, `GetMatchParticipants`, `GetAliveParticipants`, `IsInMatch`, `IsInCamp`). Ghi rõ các call site phải lọc ở `WaveService`, `BossService`, `DummyTargetService`, `WeaponService`, `TurretService`.
2. **Cô lập `Lighting`/HUD/Remote theo vùng:** Xác nhận rõ khoảng cách `260 studs` **không** đủ cô lập kỹ thuật; server gửi event trận theo `GetMatchParticipants()` hoặc client lọc theo `LocationZone == "Arena"`.
3. **Ready, Anti-AFK & Late-Join Cutoff Wave 5 (P0):** Chốt `readyRoster` tại lúc bắt đầu `3s` (không reset khi có người join giữa countdown); thêm chống AFK `10s`; khóa cutoff sau `Intermission` trước Wave 5 (hiện `WAIT FOR NEXT MATCH`, từ chối server-side); tối đa `4` người/trận; người cuối rời Arena → hủy trận về `Lobby`.
4. **Đồng thuận kết trận & `cleanupMatchOnce(matchId)`:** Chỉ thành viên trận vừa xong được vote; đồng thuận `PLAY AGAIN` mới restart; khác ý / `RETURN TO CAMP` / hết `15s` → về `Camp`, chặn lệnh cũ theo `matchId`.
5. **Thu gọn `Training Dummy` `v0.2` & tương thích Class B2:** `v0.2` chỉ súng + DPS (tách quyền bắn tập khỏi ví/combo/cooldown/mark/proc, dọn khi đổi vùng); 3 bệ Class chỉ là lối tương tác gọi chung UI `#23` và khóa khi vào trận kể cả `Late-Join`.
6. **Siết an toàn `Multi-Place` `v1.0`:** Giữ cùng `ReservedServerId` khi retry (có giới hạn), lắng nghe `TeleportInitFailed`, xử lý tới nơi thiếu người, xác minh roster từ kho server (không tin `TeleportData`), và cấp thưởng idempotent theo `(matchId, UserId)`.
7. **Bổ sung 5 bài test 2-client bắt buộc** (P1 gục / P2 ở `Camp`, join giữa countdown, join sau cutoff Wave 5, vote khác nhau / lệnh cũ, cô lập `Camp` vs Wave 5).

## Bước tiếp theo

- **Gói A:** Chờ Mentor duyệt hợp đồng v2 và Gói B phản hồi trước khi mở PR code `v0.2` (sau khi cụm `v0.1` merge).
- **Gói B — nhờ trả lời trong `docs/agents/topics/A-012-ember-camp-hub/B.md`:**
  1. Xác nhận tận dụng UI `#23` làm nguồn dữ liệu duy nhất, 3 bệ đá tại `Ember Camp` chỉ mở cùng bộ chọn Class đó (mở khi `IsInCamp`, khóa khi vào Arena kể cả `Late-Join`)?
  2. Xác nhận `v0.2` `Training Dummy` chỉ cần **súng + DPS** trước (tách quyền bắn tập khỏi ví/combo/cooldown/mark/proc), và khi nào B muốn thêm `Sentry` / `Fatebound` tập?
  3. Mức kinh tế khởi điểm cho người `Late-Join` (mặc định `0 Diamonds` hay có hỗ trợ bắt kịp wave)?
  4. Nút `RETURN TO CAMP` + hiển thị phiếu cạnh `PLAY AGAIN` ở màn kết trận có vừa khung `360×400` / `640×360` của `CombatHUD` không, và có cần chừa ô `Mode Board` (`B-006`) ở cạnh Nam Sảnh?
- **Mentor (Codex):** Nhờ kiểm tra lại bản v2 (`HUB_DESIGN.md`) xem các lỗ hổng P0/P1 đã khép kín để duyệt merge tài liệu `PR #26`.

## Kiểm thử và bàn giao

- Chưa test gameplay (PR chỉ gồm tài liệu thiết kế & hợp đồng API).
- Tham chiếu `TeleportAsync` + `ReservedServerId` + `TeleportInitFailed` đã dẫn link trực tiếp [Roblox Creator Hub](https://create.roblox.com/docs/projects/teleport); các dòng file nguồn đã đối chiếu `#19 @ ba0d509` và `#25 @ 9fd9b95`.
- `git diff --check origin/main` và `rojo build`: xem kết quả trong PR.

## QA7b · Đề nghị B đối chiếu

[Mẫu camera và các ca co-op](qa7b/README.md). Nhờ B xác nhận thời điểm nhả camera và quyền thưởng khi Downed.
