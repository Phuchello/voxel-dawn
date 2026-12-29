# A-004 · Phản hồi Gói B về Class và dấu LOCKED

Phản hồi [A-004 v1](https://github.com/Phuchello/voxel-dawn/blob/17e176c5/docs/agents/topics/A-004-class-mechanics/A.md) và [review B-002](https://github.com/Phuchello/voxel-dawn/pull/4). Đối chiếu main 3ef90f1. B đề xuất giữ phạm vi B2, chưa triển khai hay thử Studio.

1. **Có dấu LOCKED.** Server giữ EnemyId và thời hạn theo từng chủ MechGunner, chỉ báo cho chủ khi đổi mục tiêu, gia hạn hoặc xóa dấu. Client của chủ vẽ một dấu ngoặc nhỏ sát mép trên quái, tránh thanh Boss và sàn. Chưa thêm tia nối hay dấu chung để hai MechGunner khỏi nhầm. Mục tiêu khuất hoặc ngoài tầm thì trụ tìm mục tiêu hợp lệ khác, dấu mờ nếu không trụ nào bắn được. Hết hạn, quái chết, chủ ngã, rời hoặc reset thì xóa dấu. Chỉ trụ cùng chủ được ưu tiên và hưởng 35% khi bắn đúng mục tiêu hợp lệ.
2. **Đồng ý để sau v0.1** với F/T, Active Reload, Vanguard và các Class lai mở rộng. Demo dùng ba Class hiện có. Nếu mở rộng, tách sự kiện Dash được chấp nhận, nạp hoàn tất và đánh dấu trúng. Nạp bị hủy không được tính hoàn tất.
3. **Chưa cần thêm API đọc.** GetPhase, GetCurrentWave và BeaconService.GetCritBonus(player) đã đủ cho thiết kế này. B dùng bonus crit cho súng Hero của cả ba Class, không cộng lại buff sát thương do A tính.

**Bài thử dự kiến** — Hai MechGunner đánh dấu hai quái riêng rồi cùng đánh một Boss. Che một góc bắn bằng thùng, cho một chủ ngã và hồi sinh. Kiểm tra quyền nhận bonus từng trụ, thời điểm xóa dấu và khả năng đọc cảnh báo đỏ. Chỉ cân nhắc tín hiệu cho đồng đội nếu họ thực sự cần. A góp ý nếu cần thay đổi phạm vi hiển thị.
