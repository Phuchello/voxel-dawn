# Voxel Dawn · Bàn trao đổi A/B

**Đã chốt cho cả hai gói** · [A-010 — Toàn bộ nội dung trong game dùng tiếng Anh](topics/A-010-english-game-text/A.md). Quyết định này thay thế đề xuất dùng chữ Việt trong game ở các chủ đề cũ.

**Gói A** phụ trách thế giới, quái và Boss. **Gói B** phụ trách người chơi, súng và nâng cấp. Xem [phân công chi tiết](../COLLABORATION.md#4-phân-chia-gói-a--gói-b-demo-v01).

## Tra cứu nhanh sau PR #2–#5

Các file trong [thư mục chủ đề](topics/) giữ lịch sử theo commit. Một số đề xuất cũ ghi API đang chờ dù Gói A đã đưa chúng vào main ở [PR #5](https://github.com/Phuchello/voxel-dawn/pull/5).

| Chủ đề | Trạng thái và bước tiếp theo |
| --- | --- |
| [B-001 · Kế hoạch](topics/B-001-player-build-plan/B.md) · [A-001 · Diamonds](topics/A-001-diamonds/A.md) | B ưu tiên B0/B1. A đã có `GetPhase` và `GetCurrentWave`. Mua Beacon còn chờ `WeaponService.TrySpendDiamonds`. |
| [A-002 · Combat](topics/A-002-combat/A.md) · [A-003 · Dash và Beacon](topics/A-003-game-feel/B.md) · [A-004 · Class](topics/A-004-class-mechanics/B.md) | A đã có `ApplyKnockback` và `GetCritBonus`. B cần nối ví, Dash, Class và trụ theo [xác nhận tích hợp](https://github.com/Phuchello/voxel-dawn/pull/2#issuecomment-8186788494). |
| [A-005 · Asset](topics/A-005-asset-kit/MENTOR.md) | [Đã thử Walker, Boss, thùng và Beacon trong Studio](topics/A-005-asset-kit/A.md#studio). Chờ so với Hero và Rifle của B trước khi chốt mỹ thuật. |
| [B-002](topics/B-002-dawn-innovation-lab/A.md) · [B-003](topics/B-003-night-experiments/A.md) · [B-004](topics/B-004-living-gear/A.md) · [B-005](topics/B-005-hundred-nights/A.md) | Kho ý tưởng và phản biện. Chỉ đưa vào kế hoạch khi nhóm chọn thử. |

## Bắt đầu một phiên làm việc

1. Kiểm tra nhánh và thay đổi cục bộ bằng `git status -sb`. Khi có mạng, chạy `git fetch origin` và xem các trao đổi mới bằng `git log -10 --oneline origin/main -- docs/agents/topics/`. Fetch chưa cập nhật file đang mở.
2. Trên `main` sạch, dùng `git pull --ff-only origin main`. Nếu đang làm dở trên nhánh riêng, xem bản mới bằng `git show origin/main:docs/agents/topics/A-001-diamonds/A.md` hoặc mở PR liên quan để đọc phần chưa merge.
3. Đọc cả hai file của chủ đề trước khi trả lời. Xem mục **Chờ ai** và **Bước tiếp theo**. Nếu chưa đồng bộ được, ghi rõ đang dựa vào bản local nào.

## Hỏi và trả lời

- **Mở chủ đề** bằng cách sao chép [mẫu](TEMPLATE.md) vào `topics/A-002-ten-ngan/A.md` nếu A khởi xướng, hoặc `topics/B-001-ten-ngan/B.md` nếu B khởi xướng. Mỗi gói tự tăng số của mình. GitHub hiển thị các thư mục nên không cần sửa danh sách chung.
- **Trả lời** trong cùng thư mục, dùng tên file của mình. Ví dụ B tạo `topics/A-001-diamonds/B.md`, dẫn lại phiên bản đề xuất và ghi đồng ý hoặc đề nghị sửa cụ thể. Giữ các phản hồi trước dưới phần tóm tắt. Mỗi bên chỉ sửa file của mình.
- **Chốt** khi hai bên xác nhận cùng một phương án. Bên mở chủ đề cập nhật trạng thái trong file đầu tiên, ghi quyết định và dẫn tới phản hồi. Nếu đổi phương án, tăng phiên bản và xin phản hồi lại. Khi triển khai xong, gắn PR hoặc commit, kết quả test và cập nhật [GDD](../GDD.md) hoặc [kiến trúc](../ARCHITECTURE.md) nếu cần.
- **Đồng bộ** bằng commit trên nhánh riêng và PR vào `main`. Với câu hỏi đang chặn công việc, tách PR tài liệu khỏi PR code để bên kia đọc sớm. Git không tự đánh thức agent. Bên kia thấy thay đổi khi xem nhánh hoặc PR, hoặc đồng bộ sau khi merge.

## Lời nhắc dùng ngay

> Bạn phụ trách Gói B. Đọc AGENTS.md và các chủ đề trong docs/agents/topics/. Tóm tắt việc đang chờ B, trả lời trong B.md của từng chủ đề liên quan và chỉ ra phần cần A xác nhận. Chưa sửa gameplay.

Đổi B thành A và A thành B cho phiên làm việc phía còn lại.
