# Voxel Dawn

**Voxel Dawn** là đồ án game cá nhân / portfolio trên **Roblox**, kết hợp cảm giác bắn súng sinh tồn theo wave co-op (lấy cảm hứng từ *Pixel Zombie Arena*) với chiều sâu ghép Class & kích hoạt hiệu ứng bộ đồ *Fatebound* (lấy cảm hứng từ *Soul Knight Prequel*).

Người chơi cầm cự qua từng đợt quái và **Blood Moon** trong phong cách 3D Voxel/Pixel tối giản, rèn đồ từ nguyên liệu Boss và sống sót cho tới bình minh.

---

## Điểm nhấn kỹ thuật & thiết kế

- **TPS Voxel Co-op (1–4 người):** Góc nhìn thứ ba sau vai (shift-lock style), đặt turret phòng thủ và phối hợp đánh Boss.
- **Hybrid Class & Fatebound (Data-Driven):** Ghép 2 class cơ bản (`Marksman` + `Engineer`) thành class lai (`MechGunner`); hệ thống `Fatebound` (`Split`, `Twinfire`, `Blast`, `Vampiric`) thay đổi trực tiếp hành vi đạn.
- **Kiến trúc Client–Server rõ ràng:** Server quản lý logic, máu, wave, rớt đồ; Client đảm nhận camera, render tia đạn, hiệu ứng nổ và animation mượt 60 FPS.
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
│   ├── ARCHITECTURE.md       # Kiến trúc Client-Server, Data-Driven & kế hoạch tối ưu
│   └── ASSET_PIPELINE.md     # Quy chuẩn vẽ Voxel, ngân sách đa giác & workflow export
├── assets/                   # Nguồn asset nhẹ (.bbmodel, .vox, .png, audio)
│   ├── models/
│   ├── textures/
│   ├── ui/
│   └── audio/
└── src/
    ├── shared/               # Config Data-Driven (GameConfig, Weapons, Classes, Fatebounds, Enemies) & Remotes
    ├── server/               # Server entry point & logic authoritative
    └── client/               # Client entry point, TPS controls, render & UI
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

## Roadmap 5 mốc (MVP Vertical Slice)

- [ ] **Mốc 1 — Visual Lookdev & Asset Test:** Sàn arena nhỏ, 1 súng voxel, 1 zombie voxel, ánh sáng Đêm/Blood Moon & Bình minh.
- [ ] **Mốc 2 — TPS Combat Core:** Camera sau vai, ngắm bắn raycast, recoil, tracer, hitmarker và số damage.
- [ ] **Mốc 3 — Wave Loop & Tối ưu:** Spawn wave 50–100 zombie mượt (benchmark trước/sau), tiền trong trận và đặt thử 1 Turret.
- [ ] **Mốc 4 — Chất ARPG (MVP):** 2 Class cơ bản + 1 Hybrid Class (`MechGunner`) và 4 Fatebound (`Split`, `Twinfire`, `Blast`, `Vampiric`).
- [ ] **Mốc 5 — Hub, Blood Moon Boss & Data:** Boss `Crimson Warden` rớt nguyên liệu, sảnh rèn vũ khí, UI pixel đồng bộ và lưu dữ liệu người chơi.

---

## Tài liệu chi tiết

- [Game Design Document (`docs/GDD.md`)](docs/GDD.md)
- [Gameplay Deep Research (`docs/RESEARCH.md`)](docs/RESEARCH.md)
- [Collaboration Guide — Team 2 người (`docs/COLLABORATION.md`)](docs/COLLABORATION.md)
- [Architecture & Optimization (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Asset Pipeline (`docs/ASSET_PIPELINE.md`)](docs/ASSET_PIPELINE.md)
