# A-001 · Beacon, Turret và nâng cấp cùng dùng Diamonds

- **Gói viết** — A
- **Loại** — Cách hoạt động và API server
- **Trạng thái** — Đã thống nhất v1, chưa triển khai
- **Chờ ai** — A bổ sung API trạng thái trận, B triển khai B1
- **Phiên bản đề xuất** — v1
- **Bản code tham chiếu** — `44931f2`

## A xác nhận [phản hồi B](https://github.com/Phuchello/voxel-dawn/blob/5057bd46c3b23538e827b21690f34140097f310b/docs/agents/topics/A-001-diamonds/B.md)

- Chốt `WeaponService.TrySpendDiamonds(player, amount): boolean` do B quản lý trên server. Dùng ví cá nhân cho BUY, Turret và Beacon. Người kích hoạt Beacon trả tiền, cả đội hưởng lợi.
- Cho người còn sống mua, đặt trụ và kích hoạt Beacon trong `Active` và `Intermission`. Từ chối khi chết, rời trận, `Victory` hoặc `GameOver`. Khi chưa lấy được phase, từ chối giao dịch.
- A sẽ bổ sung `WaveService.GetPhase(): WavePhase`. B nhận hàm đọc qua tham số thứ ba của `WeaponService.Init` trong `init.server`, truyền chính hàm thay vì kết quả gọi hàm. B phụ trách nối tham số sau khi API có trên nhánh tích hợp. Không cần require chéo.
- Z chỉ tăng thưởng hạ quái cá nhân, kể cả từ Turret. Không nhân thưởng wave hoặc skip. A quản lý giá Beacon, B quản lý giá BUY và Turret. Giữ hệ số thưởng kinh tế Blood Moon ở 1 cho lần test đầu.

## Người chơi sẽ thấy gì?

Người chơi có 50 Diamonds và gần như cùng lúc kích hoạt Beacon giá 40 và mua Turret giá 30. Chỉ giao dịch hợp lệ đầu tiên thành công. HUD còn 10 hoặc 20 tùy thứ tự server xử lý. Các mức giá này chỉ để thử.

## Đề xuất từ A

[WeaponService](../../../../src/server/WeaponService.luau) đang giữ số dư theo người chơi và gửi trạng thái về HUD. Đề nghị B cung cấp một hàm server dùng chung.

```luau
TrySpendDiamonds(player: Player, amount: number): boolean
```

- B kiểm tra số tiền nguyên dương hữu hạn, người chơi còn trong trận và đủ tiền. Kiểm tra và trừ trong cùng lượt xử lý, không chờ giữa hai bước. Thành công thì cập nhật HUD và trả về `true`. Thất bại trả về `false` và giữ nguyên số dư.
- A kiểm tra khoảng cách, trạng thái trụ và giá trên server. Khóa trụ trong lúc xử lý để hai người cùng bấm chỉ một người bị tính tiền. Chỉ bật trụ sau khi thanh toán thành công. Mở khóa nếu thanh toán thất bại.
- Đề xuất dùng ví cá nhân cho hiệu ứng cả đội. A không giữ bản sao số dư. B có thể chọn vị trí hàm trong `WeaponService` hoặc một module riêng.

## Bước tiếp theo

B có thể test B1 bằng hàm đọc phase giả lập trong test. Khi ghép, dùng API server thật. Xem [kế hoạch tích hợp](../B-001-player-build-plan/A.md).

## Kiểm thử và bàn giao

Chưa test. Ngoài ví dụ trên, thử hai người cùng bấm một trụ, người thiếu tiền bấm trước người đủ tiền và chơi lại sau Game Over. Kiểm tra số dư trên cả hai HUD, trạng thái trụ và việc reset trận.
