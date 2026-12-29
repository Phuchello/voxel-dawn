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

---

## 5. Phân chia công việc cho Team 2 người (Demo v0.1)

### Việc cần làm ngay sau Mốc 2 (bản `92b1f00`)

Đã có camera top-down, hai súng, Dash, Auto-Fire, HUD, combo và Diamonds. Zombie đã biết đuổi theo người gần nhất nhưng còn dừng cách người chơi và tự hồi sinh. Dùng model tạm của `VoxelAssetRegistry` trong lúc chờ bản vẽ.

**Mục tiêu buổi ghép đầu tiên** là chơi thử hai người trong 60 giây, có thể mất máu, dọn hết một wave và chơi lại khi cả đội thua.

| Thứ tự | Người 1 · Gameplay (`feat/survival-loop`) | Người 2 · Hình ảnh (`art/arena-walker`) |
|---|---|---|
| 1 | [ ] Trong `DummyTargetService`, cho Walker vào tầm đánh, gây sát thương có hồi chiêu và bỏ qua người đã chết. | [ ] Làm `mob_walker`, thử trong `ReplicatedStorage/Assets/Enemies`. Kiểm tra hướng mặt, chân chạm sàn và đạn trúng đúng thân. |
| 2 | [ ] Tạo `WaveService` quản lý số quái theo đợt, tắt hồi sinh vô hạn. Chỉ kết thúc wave khi đã sinh đủ và không còn quái sống. | [ ] Dựng sàn 96 × 96, tâm X/Z = 0, mặt sàn Y = 1, có SpawnLocation. Đặt trong **Folder** `Workspace/VoxelDawnArena` để thay sân mẫu. |
| 3 | [ ] Gửi wave và số quái còn lại qua `WaveStateChanged`, nối với `CombatHUD`. Xử lý cả đội chết và reset trận. | [ ] Làm `hero_marksman` và `wpn_voxel_rifle` trong `Assets/Heroes` và `Assets/Weapons` dưới ReplicatedStorage. Kiểm tra nòng súng khi xoay. Lưu file nguồn vào `assets/`. |

**Khi ghép** chạy Studio với hai client. Cả hai phải thấy cùng wave, nhận thưởng đúng một lần mỗi lần hạ quái và chơi lại được mà không còn quái cũ. Người 1 đồng bộ Rojo. Người 2 kiểm tra model trong Team Create. Chỉ mở rộng lên 5 wave sau khi qua bài thử này.

**Lưu ý cho map** tuy đã có sân riêng, `ArenaBootstrap.Init()` vẫn gọi `configureLighting()` trước khi kiểm tra sân. Người 1 cần cho phép giữ ánh sáng Studio trước khi người 2 chỉnh màu cuối. Giữ đường đi trên sân thông thoáng vì AI hiện di chuyển thẳng.

### Phương án A — Chuyên môn hóa rõ rệt *(Khuyên dùng)*

| Vai trò | Phạm vi sở hữu | Việc chính cho Demo v0.1 |
| :--- | :--- | :--- |
| **Người 1 — Gameplay & Systems Dev** | `src/` (Luau, Rojo, Git) | • Vòng lặp 5 Wave, AI đuổi & tấn công, `COMBO` & Diamonds<br>• Cột nâng cấp `[C][V][Z]` + nút `Skip Wave (+20% Diamonds)`<br>• Logic Turret, 3 Class cân bằng, Fatebound (`Split`, `Blast`)<br>• Boss `Crimson Warden` + vòng đỏ cảnh báo + Benchmark tối ưu |
| **Người 2 — Voxel Art, Map & Game Feel** | `assets/`, `Workspace`, `Lighting`, `ReplicatedStorage/Assets/` | • Dựng **10 asset ưu tiên** trong [ASSET_PIPELINE.md](ASSET_PIPELINE.md) (Blockbench / MagicaVoxel)<br>• Thiết kế mặt sân Arena đẹp thay `ArenaBootstrap`, chỉnh ánh sáng Đêm / Blood Moon / Bình minh<br>• Tìm/chỉnh SFX bắn súng, nạp đạn, hitmarker, vỡ voxel, icon UI pixel |

> **Lợi thế:** Người 1 không bao giờ động vào `ReplicatedStorage/Assets/` hay `Workspace` thật của Người 2; Người 2 không bao giờ gây xung đột code `.luau` của Người 1.

### Phương án B — Chia theo tính năng *(Nếu cả 2 đều muốn vừa code vừa vẽ)*
- **Người A:** Wave System + Zombie AI + Boss + vẽ `mob_*` & map arena.
- **Người B:** Turret + Class/Fatebound + HUD + vẽ `hero_*` & `wpn_*`.
- Luôn dùng branch Git riêng (`feat/...`) và ghép bằng **Pull Request**.

### Lịch đồng bộ 4 chặng gọn (Demo v0.1)

| Chặng | Người 1 (Code) | Người 2 (Art / Map / Audio) | Điểm ghép |
| :---: | :--- | :--- | :--- |
| **1** | Hoàn thành bài thử 1 wave rồi mở rộng lên 5 wave, giới hạn 40 quái cùng lúc | Hoàn thành Walker, sân, nhân vật và súng theo bảng trên | Test 2 người, kiểm tra chuyển wave và reset trận |
| **2** | Cột `[C][V][Z]` + `Turret` + `Split` & `Blast` | `wpn_pixel_shotgun`, `mob_runner`, `turret_sentry` + SFX bắn/nổ | Test build combo + turret |
| **3** | 3 Class (`Marksman`, `Engineer`, `MechGunner`) + Boss `Crimson Warden` | `hero_engineer`, `hero_mech_gunner`, `mob_boss_crimson_warden` + ánh sáng Blood Moon/Bình minh | Test trọn 5 wave đánh Boss |
| **4** | Benchmark 30–50–100 quái, fix bug, tối ưu FPS | Icon HUD, đánh bóng VFX/âm thanh, quay clip demo portfolio | Phát hành **Demo v0.1** |
