# A-005 · Nhận xét kỹ thuật trước khi nhập asset

Đã đối chiếu [đề xuất A](https://github.com/Phuchello/voxel-dawn/blob/17e176c/docs/agents/topics/A-005-asset-kit/A.md), [phản hồi B](https://github.com/Phuchello/voxel-dawn/blob/24155d8/docs/agents/topics/A-005-asset-kit/B.md), [file nguồn 21f640f](https://github.com/Phuchello/voxel-dawn/tree/21f640f/assets) và main 3ef90f1. Chưa import Studio, nghe thử trong trận hay duyệt upload.

**Đề xuất dùng nguồn lai có chọn lọc.** Giữ OBJ hiện có để thử kích thước. Dùng Blockbench cho bộ phận cần đổi màu hay quay độc lập nếu OBJ chưa đáp ứng. Chỉ tìm gói ngoài cho phần còn thiếu sau khi kiểm tra nguồn từng món. Đổi định dạng không tự tạo Root, IsEye, Muzzle hay khớp nòng.

## Sửa hướng dẫn trước khi nhập

1. **Tránh mất sân mẫu.** [IMPORT_GUIDE](https://github.com/Phuchello/voxel-dawn/blob/21f640f/assets/models/IMPORT_GUIDE.md) gợi ý kéo đồ vào Workspace/VoxelDawnArena. Nhưng [ArenaBootstrap.Init](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/ArenaBootstrap.luau#L117-L136) thoát sớm khi đã có Folder đó. Chỉ tạo Folder để đặt một thùng sẽ bỏ qua sàn, tường, điểm spawn và ánh sáng mẫu. Thử asset trong place riêng hoặc gắn phần nhìn vào sân đã dựng đủ. [BeaconService](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/BeaconService.luau) vẫn tạo bốn pad riêng. Gắn mesh vào pad, giữ một prompt và một vùng hiệu ứng mỗi trụ.
2. **Không để thùng vô hình chặn đạn.** OBJ rộng 3,5, trong khi [thùng mẫu](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/ArenaBootstrap.luau#L209-L236) rộng 5,5. Nếu thay hình giữ nguyên collider ở cùng tâm thì dư 1 stud mỗi bên. Thử bắn sát hai mép và đẩy quái dọc thùng. Giữ kích thước khối chặn cùng kích thước hình, tách phần trang trí khỏi raycast nếu cần.
3. **Kiểm tra cấu trúc con.** [BossService](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/BossService.luau#L132-L138) tìm mắt qua GetDescendants. [CombatVFX](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/client/CombatVFX.luau#L174-L200) chỉ duyệt GetChildren. Model lồng nhóm có thể đổi mắt được nhưng thân không chớp. Thử Boss với thân và mắt là BasePart con trực tiếp, chỉ mắt có IsEye=true. Xác minh mắt đổi màu khi xuống 50% HP và thân phục hồi màu sau nhiều hit liên tiếp.

## Số đo nguồn và cách xác minh

Đếm mặt tam giác, lấy min/max các đỉnh OBJ. Không thấy mặt có tích có hướng ngược hoặc vuông góc với pháp tuyến khai báo. Năm file palette có SHA-256 trùng nhau. Dùng chung palette 128×128 để thử. Chưa thể kết luận texture hết loang trong game.

| Model | Tam giác | Cao theo tọa độ OBJ | Khoảng hở chân giả định (stud) |
|---|---:|---:|---:|
| Walker | 548 | 4,95 | +0,145 |
| Runner | 360 | 4,40 | +0,106 |
| Boss | 1.416 | 10,54 | +0,494 |
| Beacon | 748 | 6,24 | — |
| Thùng | 588 | 3,50 | — |

Điều kiện tính là nhập 1:1 và Root ở tâm hộp bao mesh. [DummyTargetService](https://github.com/Phuchello/voxel-dawn/blob/3ef90f1/src/server/DummyTargetService.luau#L417-L428) đặt tâm cao 2,62 × Scale trên sàn. Trừ nửa chiều cao để ước tính. Đây là rủi ro cần đo trong Play. Đo đáy thực so với sàn trước khi bù offset. Không thêm mặt chỉ để đạt cận dưới ngân sách tam giác.

**Âm thanh.** Giữ bốn WAV cho lần nghe đầu. RMS toàn clip của Slam khoảng −13,73 dBFS, Boss defeat −16,36, Beacon −15,51 và zombie death −15,39. Đây là mức tín hiệu, không suy ra người chơi nghe rõ cảnh báo. So cùng đoạn bắn và mức âm lượng. Kiểm tra âm báo phát trước sát thương hay chỉ đúng lúc va đập. Chưa có lý do đổi cả bộ.

**Thứ tự thử** — Walker kiểm tra mặt trước, chân và chớp trắng → Boss kiểm tra mắt → thùng và Beacon kiểm tra va chạm → ghép Hero, Rifle và Sentry từ B. So cùng camera, Night và Blood Moon. Ghi ảnh và lỗi từng lượt trước khi nhân rộng.
