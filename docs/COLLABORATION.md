# Voxel Dawn — Hướng dẫn làm việc nhóm 2 người (GitHub + Roblox Studio + Rojo)

Tài liệu hướng dẫn cách thêm bạn cùng làm vào dự án **Voxel Dawn** để cả 2 chỉnh map, code và test co-op mượt mà, không bị ghi đè dữ liệu của nhau.

---

## 1. Thêm thành viên vào GitHub (Code & Asset nguồn)

1. Mở trang phân quyền repo:
   https://github.com/Phuchello/voxel-dawn/settings/access
2. Bấm **Add people** → nhập **username GitHub** của bạn kia → chọn **Add to this repository**.
3. Bạn kia mở email hoặc thông báo GitHub bấm **Accept Invitation**.

### Checklist cài máy cho bạn kia (chỉ làm 1 lần)
1. Cài **Git**, **VS Code**, **Roblox Studio** và **Rokit**.
2. Chạy các lệnh sau:
   ```powershell
   git clone https://github.com/Phuchello/voxel-dawn.git
   cd voxel-dawn
   rokit trust rojo-rbx/rojo JohnnyMorganz/stylua Kampfkarren/selene
   rokit install
   rojo plugin install
   ```

---

## 2. Thêm thành viên vào Roblox Studio (Map & Test Co-op)

### Cách 1: Nhanh & miễn phí (Khuyên dùng ngay lúc đầu)
1. Hai bạn **kết bạn trên Roblox** trước.
2. Chủ dự án mở place trong Roblox Studio → **File → Publish to Roblox** để lưu thành Experience trên tài khoản Roblox.
3. Bấm nút **Collaborate** (góc trên bên phải Studio) → tìm username Roblox của bạn kia → cấp quyền **Edit** → bấm **Save**.
4. Cả hai có thể cùng vào sửa map, chỉnh ánh sáng và chạy **Play** test chung hoàn toàn miễn phí.

### Cách 2: Khi nào nên tạo Roblox Group (`100 Robux`)?
- Với place cá nhân, **Animation** riêng chỉ chạy cho mọi người khi do **chính chủ Experience** upload.
- Nếu sau này cả 2 đều tự làm & upload nhiều Animation/Asset khác nhau, nên tạo **Roblox Group** (`100 Robux`) rồi chuyển Experience sang Group để cả 2 đều upload asset dùng chung không bị lỗi quyền.

---

## 3. Quy tắc vàng để Rojo + Team Create không ghi đè nhau

> **KHÔNG để 2 người cùng lúc bật `rojo serve` kết nối vào chung 1 Team Create place** khi đang làm ở 2 nhánh Git khác nhau — Rojo sẽ liên tục ghi đè script của nhau!

### Chia luồng làm việc mượt nhất cho 2 người
- **Nếu 1 người chuyên Code & 1 người chuyên Map/Asset:**
  - Người làm **Map/Asset** dựng trực tiếp trong Team Create (hoặc vẽ bằng Blockbench/MagicaVoxel rồi commit file nguồn vào `assets/`).
  - Người làm **Code** bật `rojo serve` để sync script.
  - Vì [default.project.json](../default.project.json) **không** map `Workspace` và `Lighting`, hai bên gần như không bao giờ giẫm chân nhau.
- **Nếu cả 2 cùng viết Code:**
  - Mỗi người tách **branch riêng** (`feat/<ten-viec>`), tự chạy `rojo build -o build/VoxelDawn.rbxl` để test trên file **local** + `rojo serve`.
  - Làm xong mở **Pull Request** review & merge vào `main`.
  - Chỉ **1 người** (hoặc người giữ bản mới nhất) `git pull` nhánh `main` rồi kết nối Rojo sync vào place **Team Create chung** để cả 2 vào test co-op.

---

## 4. Quy trình Git hằng ngày (4 bước gọn nhẹ)

```powershell
# 1. Lấy code mới nhất từ main
git checkout main
git pull

# 2. Tạo nhánh riêng cho phần việc mới
git checkout -b feat/ten-tinh-nang

# 3. Lưu thay đổi & đẩy lên GitHub
git add .
git commit -m "feat: mo ta ngan gon"
git push -u origin feat/ten-tinh-nang

# 4. Lên GitHub mở Pull Request -> Merge vào main -> quay lại bước 1
```
