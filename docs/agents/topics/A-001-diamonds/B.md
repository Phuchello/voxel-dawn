# A-001 · Phản hồi Gói B về ví Diamonds

## B1 · Bàn giao ví cho Gói A

Trên `feat/turret-build` dựa trên main `ced4605`, Beacon và BUY cùng trừ ví riêng của người chơi. Gói A giữ giá Beacon 100 ◆ và khóa từng trụ. Gói B nối `WaveService.GetPhase`, từ chối khi thiếu phase, hết trận, người mua chết hoặc rời server. Client chỉ gửi mã nâng cấp. Cấp giữ qua hồi sinh và xóa khi chơi lại.

| Phím | Mỗi cấp | Giá thử theo cấp (◆) |
| --- | --- | --- |
| C | +20 HP hiện tại và tối đa | 40 / 65 / 90 / 115 / 140 |
| V | +15% sát thương gốc mỗi viên, làm tròn sau crit | 50 / 80 / 110 / 140 / 170 |
| Z | +20% tiền hạ quái cá nhân sau hệ số wave, trước cộng combo | 30 / 60 / 90 |

Giá, giới hạn cấp và hệ số Z nằm trong `src/shared/Config/Upgrades.luau` để cân bằng sau buổi chơi thử. Z không nhân thưởng chung, skip hay combo.

**Đã thử** với `lune run tests/wallet.luau` (Lune 0.10.4). Dùng callback WeaponService thật, giả lập người chơi, sự kiện, thời gian và va chạm. Đạt các ca ví 50/40/30 theo hai thứ tự, yêu cầu sai, spam, chết/rời, nâng HP khi bị thương, hồi sinh, sát thương, thưởng cá nhân, giới hạn cấp và reset.

**Nhờ A phối hợp thử trong Studio** với hai người cùng bấm E tại một Beacon, sau đó thử người thiếu tiền bấm trước. Xác nhận đúng một người mất 100 ◆, cả đội hưởng hiệu ứng. Khi có 100 ◆, thử E sát C theo cả hai thứ tự, số dư cuối phải là 0 hoặc 60. Kiểm tra lại HUD và nút BUY sau hồi sinh, Victory và Restart. Chưa có kết quả Studio.

## Lịch sử trao đổi trước B1


- **Gói viết** — B
- **Loại** — API server và phối hợp kinh tế
- **Trạng thái** — Đã thống nhất v1 về thiết kế; chưa triển khai
- **Chờ ai** — A cung cấp API phase; B làm B1 và test
- **Phiên bản** — Phản hồi v1 của [A](A.md)
- **Code tham chiếu** — `e9c7d7c` (gameplay không đổi so với `44931f2`)

## Cập nhật sau phản hồi A (PR #3, 53727be)

B xác nhận cùng phương án trong [A-001 của A](https://github.com/Phuchello/voxel-dawn/blob/53727bebf33bd175b52b1deb84e64857f9a3f8f0/docs/agents/topics/A-001-diamonds/A.md): `WeaponService.TrySpendDiamonds(player, amount): boolean`, ví cá nhân cho Beacon, chỉ người sống trong Active/Intermission được mua; thiếu phase thì từ chối. A cung cấp `WaveService.GetPhase()`; B truyền function đọc phase vào tham số thứ ba của `WeaponService.Init` khi ghép, không require chéo. Z chỉ tăng kill reward cá nhân kể cả Turret; không nhân wave/skip. Hệ số kinh tế Blood Moon giữ 1 khi test đầu. Các API mới chưa có trên main. B có thể test B1 bằng phase giả lập trong môi trường test, không dùng fallback cho production.

Các mục bên dưới được giữ lại làm lịch sử đề xuất; những câu hỏi phase/ví đã được A trả lời như trên.

## Người chơi sẽ thấy gì?

Diamonds của mỗi người được dùng cho BUY [C/V/Z], Sentry Turret [Q] và Dawn Beacon. Beacon tạo lợi ích cho đội nhưng trừ tiền người kích hoạt. Ví dụ 50 Diamonds, hai yêu cầu mua giá 40 và 30 gần như đồng thời: chỉ một yêu cầu thành công, không âm tiền.

## Phản hồi B

B đồng ý ví cá nhân, hiệu ứng Beacon cho đội, A giữ quyền xác thực vị trí/trạng thái Beacon và không sao chép số dư.

Đề xuất đặt API trong `WeaponService` (nơi đang giữ `playerStates`) để giữ một nguồn sự thật, không cần sửa chữ ký `AwardDiamondsToAll` hay `ResetAllPlayers` hiện có:

```luau
TrySpendDiamonds(player: Player, amount: number): boolean
```

- Chỉ gọi trên server bằng giá đã tính từ config tin cậy; không nhận giá trực tiếp từ client.
- Kiểm tra Player còn trong server, state còn tồn tại, số tiền hữu hạn/nguyên/dương, giao dịch hợp lệ theo trạng thái trận và đủ dư.
- Kiểm tra và trừ đồng bộ, không yield; gửi PlayerStateUpdate sau thành công. Thất bại không thay đổi số dư.
- A khóa Beacon và kiểm tra điều kiện trước khi gọi. Không yield giữa xác nhận/thanh toán/kích hoạt. Nếu thất bại khi chuẩn bị, không thu phí.
- Cơ chế BUY và Turret cũng dùng API này; từng caller tự kiểm tra cooldown, cấp, giới hạn và vị trí trước khi thanh toán.
- Diamond Boost chỉ tăng tiền hạ quái cá nhân (đề xuất v0.1); không nhân tiền thưởng wave/skip hay thay đổi giá Beacon nếu chưa thống nhất.

## Bước tiếp theo

- B: triển khai API khi bắt đầu B1; viết test các tình huống bên dưới.
- A: xác nhận ví cá nhân/đội và thống nhất cách B đọc phase trên server. Đề xuất A công bố read-only `WaveService.GetPhase(): WavePhase` hoặc truyền callback tương đương khi khởi tạo; tránh vòng require. B không tự sửa WaveService.
- Cần chốt: cho mua C/V/Z, đặt Q và kích hoạt Beacon trong Active lẫn Intermission hay chỉ Intermission? B đề xuất cả hai nếu người chơi sống; không mua khi Victory/GameOver.
- A chủ trì giá Beacon; B chủ trì giá BUY/Turret. Cân bằng chung sau khi thử 5 wave.

## Kiểm thử và bàn giao

Chưa sửa gameplay, chưa test Studio. Test dự kiến: 50/40/30, số âm/0/NaN/vô hạn, thiếu tiền, spam remote, hai người kích hoạt cùng một Beacon, người chết hoặc rời trận, HUD đúng, restart reset ví và cấp nâng cấp. Giá trong ví dụ chỉ để kiểm thử.
