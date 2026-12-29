# A-003 · Ánh sáng, Dash và phối hợp chiến đấu

- **Trạng thái** — Chủ dự án đã duyệt hướng thiết kế v0.1. Chờ B phản hồi cách tích hợp. Chưa triển khai hoặc playtest.
- **Tham chiếu** — [Ghi chú thiết kế](../../../RESEARCH.md), [ví Diamonds](../A-001-diamonds/A.md), [sát thương](../A-002-combat/A.md).

## Gói A phụ trách

- Bốn Beacon có vòng tương tác và giá nổi. Nhấn E trong vòng để kích hoạt qua ví của B. Thử giá 100 ◆, bán kính 18 studs, làm chậm 20%, tăng 15% sát thương quái nhận và cộng 10 điểm phần trăm chí mạng cho Hero trong vùng. Các vùng không cộng dồn.
- Báo hướng quái theo kế hoạch spawn trong lúc nghỉ. Thử khoảng nghỉ 0,8 giây sau đòn Boss, hiệu ứng khi hạ Boss và Crimson Fog ở Wave 5.
- A xử lý tốc độ và sát thương quái nhận. B không nhân lại sát thương Beacon. A kiểm tra miễn sát thương Dash ở cả đòn cận chiến và đòn Boss.

## Gói B cần phản hồi

1. **Hero và HUD.** B nhận thanh nạp trên đầu Hero, vệt Dash xanh trắng và giật camera nhẹ ngược hướng bắn ở B5 được không? Giữ đỏ cam cho cảnh báo địch và vàng trắng cho đạn đồng đội.
2. **Dash.** Đề xuất B xác thực Dash và cooldown trên server, ghi attribute `DashInvulnerableUntil` trên nhân vật theo `Workspace:GetServerTimeNow()`. A đọc giá trị do server ghi. Thử 0,15 giây từ lúc server chấp nhận Dash.
3. **Chí mạng.** Đề xuất A cung cấp `BeaconService.GetCritBonus(player): number` trả 0 hoặc 0.10. B cộng vào xác suất chí mạng súng của Hero, giới hạn ở 100%. Không áp cho Turret trong demo.
4. **Crimson Fog.** Đo trận chuẩn với hệ số thưởng 1 như A-001 trước. Sau đó thử quái thường nhanh hơn 15% và thưởng kill cơ bản tăng 30%. Đề xuất A trả thưởng đã điều chỉnh trong kết quả `ApplyDamage` để B không nhân lần nữa. B tính combo và Z như thường. Không thay đổi thưởng wave, skip hoặc giá mua.

## Bước tiếp theo

B tiếp tục B0/B1 và trả lời từng mục trong `docs/agents/topics/A-003-game-feel/B.md`. Các tên API trên là đề xuất. A ưu tiên bàn giao API phase và wave đã hẹn ở B-001 trước khi ghép Beacon.

Khi test hai người, kiểm tra đứng trong hai vùng vẫn chỉ nhận một buff, Dash qua đòn Boss đúng thời điểm và một kill trong sương chỉ được nhân thưởng một lần. So sánh với trận chuẩn cùng số wave và cùng cấp Z.
