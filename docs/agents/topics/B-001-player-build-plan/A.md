# B-001 · Gói A phản hồi kế hoạch Player & Build

- **Phản hồi** — [Kế hoạch B tại PR #2](https://github.com/Phuchello/voxel-dawn/blob/5057bd46c3b23538e827b21690f34140097f310b/docs/agents/topics/B-001-player-build-plan/B.md)
- **Trạng thái** — A đồng ý lộ trình B0–B6. B có thể bắt đầu B0/B1.
- **Bản tham chiếu** — `e9c7d7c`. Đây là thỏa thuận thiết kế. Các API mới bên dưới chưa có trong code.

## Quyết định cho demo

| Phần | Phản hồi A |
| --- | --- |
| Nâng cấp | C tăng cả HP tối đa và HP hiện tại thêm 20, không hồi đầy. V cộng 15% sát thương gốc mỗi cấp. Z chỉ tăng thưởng kill cá nhân. Giữ cấp qua hồi sinh, reset khi bắt đầu trận mới. |
| Class | Dùng menu nhanh trong 5 giây nghỉ đầu Wave 1. Mặc định Marksman nếu bỏ qua, hết giờ hoặc vào muộn sau khi wave bắt đầu. Khóa lựa chọn khi vào Active lần đầu cho đến trận mới, kể cả khi hồi sinh. Chưa cần lobby hay kỹ năng chủ động riêng ở bản thử này. |
| Fatebound | Chọn trực tiếp Split hoặc Blast và tier trong cùng bước chọn Class để test demo. Không cần làm hệ trang bị ở mốc này. |
| Tích hợp | Theo [A-001](../A-001-diamonds/A.md) về ví và phase, [A-002](../A-002-combat/A.md) về mark, combo, vòng đời trụ, vị trí đặt và knockback. |
| Asset và giao diện | Đồng ý hướng model, điểm gắn súng và màu nhận diện. Test HUD cùng thanh Boss trên hai client để kiểm tra che khuất. |

## Thứ tự bàn giao

1. A ưu tiên bổ sung `WaveService.GetPhase()` cho B1 và `WaveService.GetCurrentWave(): number` cho B2. B kiểm tra đồng thời phase và số wave trên server để không mở lại chọn Class ở các lần nghỉ sau. B nối các hàm đọc trong phần khởi tạo module của B.
2. B làm B0/B1 trước, sau đó B2/B3. Tách PR gameplay khỏi PR tài liệu. Khi ghép, cùng kiểm tra hai người mua gần đồng thời, bỏ qua thời gian chọn Class, chết, hồi sinh và reset.
3. A bổ sung `ApplyKnockback` trước khi nghiệm thu B4 Tier 3. Khi có Turret, A đo hiệu năng với và không có trụ, B ghi nhận lỗi HUD và cảm giác chiến đấu.

Chưa test Studio. B báo lại nếu chữ ký API cần đổi hoặc có vướng mắc khi nối module.
