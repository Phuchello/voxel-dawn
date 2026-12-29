# A-001 · Beacon, Turret và nâng cấp cùng dùng Diamonds

- **Gói viết** — A
- **Loại** — Cách hoạt động và API server
- **Trạng thái** — Đề xuất, chưa triển khai
- **Chờ ai** — B
- **Phiên bản đề xuất** — v1
**Bản code tham chiếu** — `44931f2`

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

B tạo `B.md` trong thư mục này để xác nhận hoặc chỉnh v1. B muốn đặt hàm ở đâu? Có đồng ý dùng ví cá nhân cho Beacon không? A có thể làm bố cục trụ trong lúc chờ.

## Kiểm thử và bàn giao

Chưa test. Ngoài ví dụ trên, thử hai người cùng bấm một trụ, người thiếu tiền bấm trước người đủ tiền và chơi lại sau Game Over. Kiểm tra số dư trên cả hai HUD, trạng thái trụ và việc reset trận.
