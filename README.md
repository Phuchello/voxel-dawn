# Voxel Dawn

[Trao đổi giữa hai agent](docs/agents/README.md) · [Phân công Gói A/B](docs/COLLABORATION.md)

**Voxel Dawn** là đồ án game cá nhân / portfolio (team 2 người) trên **Roblox**, kết hợp lối chơi sinh tồn theo wave góc nhìn từ trên xuống (lấy cảm hứng từ *Pixel Zombie Arena*) với chiều sâu ghép Class & kích hoạt hiệu ứng bộ đồ *Fatebound* (lấy cảm hứng từ *Soul Knight Prequel*).

Người chơi sử dụng góc nhìn **Top-Down / 2.5D Overhead** trên nền mô phỏng 3D phía server (cách dựng hình đang nghiêng về **2.5D Pixel Art** trong [A-006](docs/agents/topics/A-006-pixel-view/A.md), đối chiếu cùng bản 3D Voxel hiện tại), cầm cự qua từng đợt quái và **Blood Moon** cho tới bình minh.

---

## Trạng thái hiện tại (Implemented vs Planned)

| Hệ thống | Trạng thái | Ghi chú |
| :--- | :---: | :--- |
| Repo, Rokit, Rojo 7, StyLua, Selene | ✅ Đã hoàn thành | Đã verify build & lint |
| Bộ tài liệu (GDD, Research, Architecture, Asset Pipeline, Collab) | ✅ Đã hoàn thành | Đã soi trực tiếp video gameplay YouTube |
| Config Data-Driven (Weapons, Classes, Fatebounds, Enemies, GameConfig) | ✅ Đã hoàn thành | Cân bằng theo review, full data-driven |
| Hệ thống Drop-In Asset (`VoxelAssetRegistry`) & Custom Voxel Hero | ✅ Đã hoàn thành | Ẩn hoàn toàn avatar Roblox mặc định; thay model Blockbench không cần sửa code |
| Prototype Mốc 2 — Top-Down 2.5D Shooting Sandbox | ✅ Đã hoàn thành | Arena, Voxel Hero, 2 súng, Dash, Auto-Fire, VFX pooled |
| Mốc 3 — Wave 1–5 Survival Loop, Zombie Melee & Game Over/Restart | ✅ Đã hoàn thành | `Skip Wave (+20% ◆)`, hồi sinh co-op hết wave, giữ Lighting tùy chỉnh |
| Gói A (A1 + A2) — Separation AI & Boss `Crimson Warden` | ✅ Đã hoàn thành | Spatial-grid separation, lách thùng cover, telemetry, 3 chiêu telegraph + Phase 2 + Boss HUD |
| Gói A (A3–A5) — Dawn Beacons, Blood Moon Crimson Fog & API combat | ✅ Đã hoàn thành | Đã merge PR #5 (4 Beacon góc `±30`, chỉ báo mép sân, Crimson Fog, API cho Gói B) |
| Bộ Asset Kit Gói A & Danh mục nguồn 3D Voxel | 🟡 Đang test Studio | Đã merge PR #6 / #9 / #10 (5 model, 4 SFX, 2 icon; thùng `5.5×4.0×5.5` / `444` tris; Stack Worlds CC BY 4.0) |
| Gói B — Upgrades `[C][V][Z]`, Turret `[Q]`, 3 Class, `Split` & `Blast` | ⏳ Song song | Bạn kia triển khai trên nhánh riêng |
| Hub, Crafting, Destructible Cover, Bonded Turrets & DataStore | ⏳ v0.5+ | Theo roadmap 3 phiên bản trong `docs/GDD.md` |

---

## Điểm nhấn kỹ thuật & thiết kế

- **Top-Down / 2.5D Overhead (1–4 người):** Ngắm tự do bằng con trỏ chuột, `[X] Auto-Fire`, `[Shift] Dash` và nhìn bao quát bầy quái / vòng đỏ Boss giống cả *Pixel Zombie Arena* lẫn *Soul Knight Prequel*.
- **Hybrid Class & Fatebound (Data-Driven):** Ghép 2 class cơ bản (`Marksman` + `Engineer`) thành class lai (`MechGunner`); hệ thống `Fatebound` (`Split`, `Twinfire`, `Blast`, `Vampiric`) thay đổi trực tiếp hành vi đạn.
- **Kiến trúc Client–Server rõ ràng:** Server quản lý logic, máu, va chạm raycast, sát thương và zombie **Zero-Humanoid**; Client đảm nhận camera 2.5D, VFX Object Pooling (tracer, vỏ đạn, mảnh vỡ voxel) và UI.
- **Tối ưu hiệu năng ngay từ đầu:** Hướng tới Custom Enemy Simulation (không dùng `Humanoid` cho 100 zombie), Raycast/Shapecast kết hợp Object Pooling và batching dữ liệu mạng.
- **Quản lý mã nguồn chuyên nghiệp:** Tách code Luau (`--!strict`) qua **Rojo**, định dạng bằng **StyLua** và lint bằng **Selene**.

---

## Cấu trúc thư mục

```text
voxel-dawn/
├── README.md                 # Giới thiệu đồ án, cách cài đặt & roadmap
├── .gitignore                # Bỏ qua file build .rbxl/.rbxlx & file tạm
├── default.project.json      # Cấu hình Rojo (chỉ sync code, không đè map Studio)
├── rokit.toml                # Khóa phiên bản Rojo, StyLua, Selene
├── stylua.toml               # Quy chuẩn format code Luau
├── selene.toml               # Quy chuẩn lint Luau cho Roblox
├── docs/
│   ├── GDD.md                # Tài liệu thiết kế game (Gameplay, Class, Fatebound, MVP)
│   ├── RESEARCH.md           # Deep research kèm 5 ảnh chụp gameplay tham chiếu
│   ├── research/images/      # Ảnh tham chiếu đã cắt gọn (PZA, SKP, 20MTD, ETG, Thronefall)
│   ├── ASSET_SOURCES.md      # Danh mục nguồn 3D Voxel CC0/CC BY & hướng dẫn tự sinh
│   ├── ARCHITECTURE.md       # Kiến trúc Client-Server, Data-Driven & kế hoạch tối ưu
│   └── ASSET_PIPELINE.md     # Quy chuẩn vẽ Voxel, ngân sách đa giác & workflow export
├── assets/                   # Nguồn asset nhẹ (.obj/.mtl, .png, .wav) — phạm vi Gói A
│   ├── models/
│   ├── textures/
│   ├── ui/
│   └── audio/
└── src/
    ├── shared/               # Config Data-Driven (GameConfig, Weapons, Classes, Fatebounds, Enemies) & Remotes
    ├── server/               # Server entry point & logic authoritative
    └── client/               # Client entry point, Top-Down 2.5D controls, render & UI
```

---

## Cài đặt & chạy thử

1. **Cài đặt Rokit** (quản lý toolchain cho Roblox): làm theo hướng dẫn tại [github.com/rojo-rbx/rokit](https://github.com/rojo-rbx/rokit).
2. **Cài công cụ dự án:**
   ```powershell
   rokit install
   ```
3. **Chạy server đồng bộ Rojo:**
   ```powershell
   rojo serve
   ```
4. **Kết nối trong Roblox Studio:**
   - Cài plugin **Rojo** (cùng phiên bản major 7.x).
   - Mở place Roblox Studio của bạn, mở plugin Rojo và bấm **Connect**.
   - Code trong `src/` sẽ được sync vào:
     - `ReplicatedStorage.Shared`
     - `ServerScriptService.Server`
     - `StarterPlayer.StarterPlayerScripts.Client`

> **Lưu ý:** `default.project.json` cố ý không map `Workspace` và `Lighting` để Rojo không ghi đè map, ánh sáng hay model bạn dựng tay trong Studio.

---

## Quy ước Git & Commit

Sử dụng **Conventional Commits** để lịch sử Git rõ ràng, dễ theo dõi tiến độ đồ án:

- `feat:` thêm tính năng gameplay mới
- `perf:` tối ưu hiệu năng (FPS, bộ nhớ, băng thông mạng)
- `art:` thêm/cập nhật model voxel, texture, UI, ánh sáng
- `docs:` cập nhật tài liệu thiết kế, kiến trúc, README
- `fix:` sửa lỗi
- `chore:` cấu hình dự án, toolchain, bảo trì nhỏ

---

## Roadmap Demo v0.1

- [x] **Mốc 1 (Khung) — Repo, Docs & Research:** Thiết kế Data-Driven, soi trực tiếp gameplay YouTube, chốt góc nhìn Top-Down 2.5D.
- [x] **Mốc 2 (Prototype) — Top-Down Shooting Sandbox:** Arena mẫu, 2 súng cân bằng, zombie Zero-Humanoid, recoil/shake, tracer vàng, vỏ đạn đồng, chớp trắng, vỡ voxel, số damage nổi, `Dash`, `Auto-Fire`.
- [x] **Mốc 3 — Wave Loop & AI cơ bản:** 5 wave, AI đuổi & tấn công, Separation AI & `Crimson Warden` *(còn benchmark 30–50–100 quái & tối ưu `BulkMoveTo`)*.
- [ ] **Mốc 4 — Turret, Class & Fatebound:** 1 Turret, 3 Class cân bằng (`Marksman`, `Engineer`, `MechGunner`), `Split` + `Blast`.
- [ ] **Mốc 5 — Blood Moon Boss & Đánh bóng:** Boss `Crimson Warden` + vòng đỏ cảnh báo, ánh sáng bình minh, âm thanh & UI hoàn chỉnh.

---

## Tài liệu chi tiết

- [Game Design Document (`docs/GDD.md`)](docs/GDD.md)
- [Gameplay Deep Research (`docs/RESEARCH.md`)](docs/RESEARCH.md)
- [Collaboration Guide — Team 2 người (`docs/COLLABORATION.md`)](docs/COLLABORATION.md)
- [Architecture & Optimization (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Asset Pipeline (`docs/ASSET_PIPELINE.md`)](docs/ASSET_PIPELINE.md)
- [Asset Sources — 3D Voxel CC0 / CC BY (`docs/ASSET_SOURCES.md`)](docs/ASSET_SOURCES.md)
