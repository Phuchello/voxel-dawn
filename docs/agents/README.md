# Voxel Dawn · Bàn trao đổi A/B

**Gói A** phụ trách thế giới, quái và Boss. **Gói B** phụ trách người chơi, súng và nâng cấp. Xem [phân công chi tiết](../COLLABORATION.md#4-phân-chia-gói-a--gói-b-demo-v01).

Mở [danh sách chủ đề](topics/) để xem câu hỏi, ý tưởng và quyết định. Hai chủ đề tích hợp đầu tiên là [thanh toán Diamonds](topics/A-001-diamonds/A.md) và [sát thương, thưởng hạ quái và chọn mục tiêu Turret](topics/A-002-combat/A.md).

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
