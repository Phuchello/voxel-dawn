# Voxel Dawn — Hướng dẫn làm việc nhóm 2 người (GitHub + Roblox Studio + Rojo)

Mở [không gian trao đổi A/B](agents/README.md) trước khi làm tính năng liên quan cả hai gói. Mỗi chủ đề có file riêng cho từng bên để hỏi, phản hồi và ghi lại quyết định.

Tài liệu thống nhất quy trình Git/Rojo, **phân chia Gói A / Gói B** (cả 2 đều có thể code cùng AI agent), **quyền sở hữu file** để tránh xung đột merge, và tiêu chí bàn giao asset.

---

## 1. Kết nối GitHub & Toolchain

1. Mời thành viên tại: https://github.com/Phuchello/voxel-dawn/settings/access (`Add people`).
2. Máy thành viên chạy 1 lần:
   ```powershell
   git clone https://github.com/Phuchello/voxel-dawn.git
   cd voxel-dawn
   rokit trust rojo-rbx/rojo JohnnyMorganz/stylua Kampfkarren/selene
   rokit install
   ```
3. Cài plugin **Rojo 7.4.4** vào `%LOCALAPPDATA%\Roblox\Plugins` (từ release `v7.4.4` trên GitHub nếu `rojo plugin install` báo thiếu registry trước khi mở Studio).

---

## 2. Kết nối Roblox Studio & Test Co-op

- **Cách nhanh & miễn phí (qua app Roblox):** Publish place lên Roblox → **Game Settings → Permissions → Friends** → bạn kia bấm **Join** theo bạn.
- **Test trong Studio:** Kết bạn Roblox → bấm **Collaborate** góc trên phải → thêm nick bạn kia quyền **Edit** → dùng **Test → Team Test**.
- **Tự test 2 người trên 1 máy:** Tab **Test** → chọn **`2 Players`** → **Start**.
- **Lưu ý Group (`100 Robux`):** Chỉ cần tạo Roblox Group khi cả 2 cùng tự upload nhiều Animation riêng.

---

## 3. Quy tắc vàng tránh ghi đè khi dùng Rojo + Git

- **Không để 2 người cùng lúc nối `rojo serve` vào chung 1 Team Create place** khi đang ở 2 nhánh Git khác nhau.
- Mỗi người code trên **nhánh Git riêng** (`feat/goi-a-...`, `feat/goi-b-...`), test local bằng `rojo build -o build/VoxelDawn.rbxl` + `rojo serve`, chạy `stylua --check src` & `selene src`, rồi mở **Pull Request** merge vào `main`.
- Khi ghép co-op, **chỉ 1 người** pull `main` mới nhất và sync Rojo lên place Team Create chung.

---

## 4. Phân chia Gói A / Gói B (Demo v0.1)

**Đã hoàn thành nền tảng ở `d097900`:** Camera Top-Down 2.5D, `VoxelAssetRegistry`, Custom Voxel Hero, 2 súng, Dash, Auto-Fire, Wave 1–5, zombie melee, `Skip Wave (+20% ◆)`, Game Over/Restart, và fix `ArenaBootstrap` giữ nguyên `Lighting` tùy chỉnh.

### 🔴 Gói A — World & Enemy Systems (`~52%`)
Thứ tự làm: **`A1 Separation AI` → `Benchmark` → `A2 Boss Crimson Warden` → `A3 Arena & Lighting` → `A4 Dawn Beacons` → `A5 Blood Moon Mutator` → `Co-op Playtest`**

- [x] **A1:** Spatial-Grid **Separation AI** + lách thùng cover + telemetry (`AliveCount`, `SimStepMs`).
- [x] **A2:** Boss **`Crimson Warden`** (Wave 5 Blood Moon) — `Crimson Slam`, `Blood Charge`, `Blood Rain`, `Phase 2` gọi 4 `Runner`, co-op HP scaling, `BossHUD` & `BossTelegraphVFX`.
- [ ] **A3:** Arena chính thức `96×96` + ánh sáng Đêm / Blood Moon / Bình minh.
- [ ] **A4:** **Dawn Beacons** cơ bản (nạp Diamonds kích hoạt 4 trụ góc sân, gọi bình minh khi Boss chết).
- [ ] **A5:** **1 Blood Moon Mutator** (VD: *Crimson Fog*).
- [ ] **Asset Gói A:** `mob_walker`, `mob_runner`, `mob_boss_crimson_warden`, `env_prop_crate` + sân `Workspace/VoxelDawnArena`.
- [ ] **Benchmark:** Đo 30 / 50 / 100 zombie ghi vào [ARCHITECTURE.md](ARCHITECTURE.md).

### 🔵 Gói B — Player & Build Systems (`~48%`)

Bạn phụ trách Gói B đã nhận phần Diamonds, nâng cấp HP/Damage, Sentry Turret, 3 Class, 2 Fatebound, 3 Hero, 2 súng, model Turret và icon HUD. Nhánh dự kiến là `feat/turret-build`, mở PR vào `main`. Trước khi tích hợp, phản hồi [API chiến đấu và chọn mục tiêu](agents/topics/A-002-combat/A.md) và [thanh toán Diamonds](agents/topics/A-001-diamonds/A.md).

- [ ] **Nâng cấp trong trận (Diamonds):** Cột `BUY` `[C]` HP +20, `[V]` Damage +15%, `[Z]` Diamond Boost.
- [ ] **Sentry Turret:** Đặt bằng `[Q]`, tự xoay bắn zombie gần nhất, giới hạn `MaxTurrets` theo Class.
- [ ] **3 Class hoạt động thật:** Chọn `Marksman` / `Engineer` / `MechGunner` (đổi Voxel Hero rig + áp chỉ số + đánh dấu mục tiêu).
- [ ] **2 Fatebound hoạt động thật:** `Split` (không tự đệ quy) và `Blast` (đọc toàn bộ thông số từ `Fatebounds.luau`).
- [ ] **Asset Gói B:** `hero_marksman`, `hero_engineer`, `hero_mech_gunner`, `wpn_voxel_rifle`, `wpn_pixel_shotgun`, `turret_sentry`.
- [ ] **UI / SFX / VFX chiến đấu:** Đánh bóng HUD, icon pixel, âm thanh bắn/nạp đạn/hitmarker.

---

## 5. Quyền sở hữu File (Chống xung đột giữa 2 AI Agent)

| Phạm vi | File sở hữu |
| :--- | :--- |
| **🔴 Gói A độc quyền** | `src/server/ArenaBootstrap.luau`<br>`src/server/DummyTargetService.luau`<br>`src/server/WaveService.luau`<br>`src/server/BossService.luau`<br>`src/client/BossHUD.luau`<br>`src/client/BossTelegraphVFX.luau`<br>`src/shared/Config/Enemies.luau` |
| **🔵 Gói B độc quyền** | `src/server/WeaponService.luau`<br>`src/server/CharacterAppearanceService.luau`<br>*(mới)* `TurretService.luau`, `BuildService.luau`<br>`src/client/CombatHUD.luau`<br>`src/client/CombatVFX.luau`<br>`src/client/WeaponController.luau`<br>`src/client/TopDownCamera.luau`<br>`src/shared/Config/Weapons.luau`, `Classes.luau`, `Fatebounds.luau` |
| **🟡 File dùng chung** *(chỉ sửa tối thiểu, append-only)* | `src/shared/Config/GameConfig.luau`<br>`src/shared/Remotes.luau`<br>`src/shared/Assets/VoxelAssetRegistry.luau`<br>`src/server/init.server.luau`<br>`src/client/init.client.luau` |

---

## 6. Tiêu chí bàn giao Asset (Asset DoD) & Kiểm thử

Một model chỉ được đánh dấu hoàn thành khi:
- Đã import vào đúng thư mục `ReplicatedStorage/Assets/{Heroes,Weapons,Enemies,Turrets,Environment}/`.
- Đúng tên file (`mob_walker`, `hero_marksman`, ...), đúng tỷ lệ stud và **mặt trước hướng `-Z`**.
- Có đủ `PrimaryPart` (`Root` / `Body`) và part phụ bắt buộc (`WeaponMount`, `Muzzle`, hoặc attribute `IsEye = true` cho mắt quái).
- Đã bấm **Play** trong Studio xác nhận va chạm, kích thước và hiệu ứng chớp trắng chạy đúng.
- **File nguồn** (`.bbmodel`, `.vox`, `.png`) đã commit vào `assets/`.

**Phân công Playtest:** Cả 2 cùng test co-op; **Gói B** chủ trì ghi nhận lỗi trải nghiệm (cảm giác bắn, HUD, SFX); **Gói A** chủ trì đo hiệu năng/benchmark và cân bằng độ khó wave/boss.
