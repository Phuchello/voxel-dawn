# Voxel Dawn — Danh mục nguồn Asset CC0 & Tự build

Tài liệu tổng hợp toàn bộ nguồn asset miễn phí bản quyền sạch (**CC0**) đã kiểm chứng trực tiếp + hướng dẫn tự build bằng **Python Generator** (`tools/`) và **Blockbench** / **MagicaVoxel**.

---

## 1. Kho có sẵn — 100% CC0 (Kenney — `kenney.nl`)

Toàn bộ pack dưới đây miễn phí thương mại, không cần ghi công; 3D có sẵn `.glb`/`.fbx`/`.obj` + `.png`, âm thanh `.ogg`, UI `.png`/`.svg`.

### Nhân vật & Zombie
- [Blocky Characters](https://kenney.nl/assets/blocky-characters) *(ưu tiên số 1)* — 20 nhân vật khối vuông kiểu voxel (lính, robot, zombie).
- [Animated Characters Survivors](https://kenney.nl/assets/animated-characters-survivors) — 8 nhân vật người sống sót & zombie.
- [Animated Characters Retro](https://kenney.nl/assets/animated-characters-retro) — 10 nhân vật phong cách retro PS1.
- [Mini Characters](https://kenney.nl/assets/mini-characters) — 40 nhân vật chibi dễ đọc từ góc Top-Down.
- [Graveyard Kit](https://kenney.nl/assets/graveyard-kit) — 90 đạo cụ nghĩa địa, zombie/ma mini, hàng rào sắt.

### Vũ khí & Turret
- [Blaster Kit](https://kenney.nl/assets/blaster-kit) — 40 súng sci-fi khối đậm, màu tương phản cao.
- [Tower Defense Kit](https://kenney.nl/assets/tower-defense-kit) — 160 mảnh trụ súng, pháo, tường chắn.

### Sân Arena & Môi trường
- [Mini Arena](https://kenney.nl/assets/mini-arena) — 20 mô-đun sàn/tường arena nhỏ gọn.
- [City Kit (Industrial)](https://kenney.nl/assets/city-kit-industrial) — 40 nhà kho, container, bồn chứa (vibe *Cargo Ship*).
- [Retro Urban Kit](https://kenney.nl/assets/retro-urban-kit) — 120 mảnh phố retro, hẻm, thùng rác.
- [Survival Kit](https://kenney.nl/assets/survival-kit) — 80 đạo cụ sinh tồn, thùng gỗ, hàng rào, lửa trại.
- [Space Kit](https://kenney.nl/assets/space-kit) — 150 mảnh căn cứ sci-fi & đèn/trụ năng lượng.

### Giao diện (UI) & Tâm ngắm
- [UI Pack - Pixel Adventure](https://kenney.nl/assets/ui-pack-pixel-adventure) — 500 khung, nút, thanh trượt pixel.
- [Crosshair Pack](https://kenney.nl/assets/crosshair-pack) — 200 tâm ngắm `64×64`.
- [Game Icons](https://kenney.nl/assets/game-icons) — 105 icon HUD trắng sắc nét.

### Âm thanh (SFX)
- [Impact Sounds](https://kenney.nl/assets/impact-sounds) — 130 âm trúng đạn, va đập, gỗ/kim loại.
- [Sci-fi Sounds](https://kenney.nl/assets/sci-fi-sounds) — 70 âm laser, súng, turret.
- [Interface Sounds](https://kenney.nl/assets/interface-sounds) — 100 âm click UI, xác nhận, báo lỗi.

---

## 2. Nguồn mở rộng (mở trực tiếp trên trình duyệt)

- **itch.io (nhớ bỏ tag `CC0` cứng, lọc **`3D` + `Voxel` + `Free`** để không chỉ thấy sprite 2D):**
  - https://itch.io/game-assets/free/tag-3d/tag-voxel
  - Tìm **`zaddyfi`** (*Voxel Zombie Apocalypse* — kiểm tra bản sampler CC0) & **`maxparata`** (https://maxparata.itch.io — Robot/Dungeon/Character 3D; nhớ đọc kỹ CC0 vs CC-BY trên từng pack).
- **Quaternius (CC0, `.glb`/`.fbx`):** https://quaternius.com (*Zombie Apocalypse Kit*, *Ultimate Guns Pack*, *Sci-Fi Essentials*).
- **Poly Pizza (lọc CC0):** https://poly.pizza
- **GitHub CC0 Voxel:** [tommyettinger/PixVoxelAssets](https://github.com/tommyettinger/PixVoxelAssets), [enkisoftware/voxel-models](https://github.com/enkisoftware/voxel-models).
- **SFX & Nhạc nền retro:** [sfxr.me](https://sfxr.me) (jsfxr tạo `.wav` trong 5 giây), [opengameart.org](https://opengameart.org) (lọc **CC0**).

---

## 3. Tự build nhanh ngay trong repo (`tools/`)

Dự án đi kèm bộ script Python 3.12 thuần (không cần cài thêm thư viện ngoài). Mặc định script **chỉ sinh asset thuộc phạm vi Gói A** để không đụng vào phần sở hữu của Gói B:

```powershell
# Mặc định: chỉ sinh asset Gói A
python tools/generate_all_assets.py

# Tùy chọn (nếu Gói B muốn sinh thêm mẫu tham khảo để xem trước)
python tools/generate_all_assets.py --all
```

Kết quả mặc định trong `assets/` trên nhánh `art/voxel-asset-kit` (**chỉ Gói A**):
- `assets/models/<id>/<id>.obj` (+ `.mtl` + `voxel_palette.png`) — **5 model Voxel 3D Gói A** (`mob_walker`, `mob_runner`, `mob_boss_crimson_warden`, `dawn_beacon`, `env_prop_crate`) đã cắt mặt ẩn (hidden-face culling).
- `assets/audio/*.wav` — **4 SFX retro Gói A** (`sfx_zombie_death`, `sfx_beacon_on`, `sfx_boss_slam`, `sfx_boss_defeat`, 44.1 kHz, 16-bit mono PCM).
- `assets/ui/*.png` — **2 icon pixel `64×64` Gói A** (`ui_beacon`, `ui_boss_skull`) sắc nét có viền tối.

> **Lưu ý sở hữu:** Các file mẫu cho Gói B (`hero_*`, `wpn_*`, `turret_sentry`, SFX/icon của Player & Build) không commit trong `assets/` của nhánh này; Gói B toàn quyền chọn Kenney CC0, Blockbench hoặc chạy `--all` nếu muốn dùng làm bản nháp.
>
> **Quy trình Blockbench → Roblox Studio:**
> 1. Chỉnh model trực tiếp trên web tại https://web.blockbench.net (hoặc mở `.obj` có sẵn để tô/sửa thêm).
> 2. Xuất **`.glb`** cho model tĩnh/nhúng sẵn texture (dùng `.fbx` nếu có rig/xương qua Blender).
> 3. Trong Roblox Studio: **Trang chủ (Home) → Nhập 3D (Import 3D)**. Nếu model bị xám, thêm **`SurfaceAppearance`** vào `MeshPart` và gán texture PNG vào `ColorMap`.
> 4. Xem chi tiết tên model và vị trí thả vào `ReplicatedStorage/Assets/` trong [assets/models/IMPORT_GUIDE.md](../assets/models/IMPORT_GUIDE.md).
