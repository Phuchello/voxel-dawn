# Voxel Dawn — Danh mục nguồn Asset CC0 & Tự build

Các liên kết dưới đây là nguồn tham khảo. Bộ mẫu Gói A trong repo được tạo bằng mã Python trong `tools/`. Trước khi thêm tài nguyên bên ngoài, kiểm tra giấy phép của đúng gói và lưu thông tin nguồn cùng file.

---

## 1. Các gói Kenney để đối chiếu

Kiểm tra định dạng có sẵn trên trang của từng gói trước khi chọn mẫu cho Studio.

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

## 2. Nguồn 2D Pixel Art Sprite Sheets & VFX vẽ tay (Hướng 1 — ưu tiên cho `A-006`/`A-007`)

> **Quy trình sử dụng:** Tải PNG gốc về [`assets/raw/`](../assets/raw/README.md) → kiểm tra kỹ mục license trên trang tải (ưu tiên **CC0** hoặc gói cho phép sửa màu / thương mại; **tránh `CC BY-ND`**) → ghi credit vào [`CREDITS.md`](../CREDITS.md) → chạy `python tools/pack_pixel_sprites.py` (hoặc `tools/unpack_duelyst_cc0.py` cho bộ `.plist` của Duelyst) để đổi bảng màu Blood Moon/Dawn, căn chân, chèn gutter `1px` và xuất manifest cho Roblox Studio.

### ✅ Đã tải & đóng gói sẵn cho Gói A (`CC0-1.0` Public Domain)
- **[Duelyst Open-Source Art — Counterplay Games](https://github.com/open-duelyst/duelyst)** (**CC0-1.0**, đã xác minh qua GitHub API) — sprite vẽ tay AAA kèm smear arc & VFX sắc nét:
  - `mob_boss_crimson_warden` ← `units_boss_chaosknight` (`atlas_boss_crimson_warden_combat.png` + `atlas_boss_crimson_warden_states.png`, 73 frames; mặc định `1.53×` = `8.80` studs, kèm mốc thử `1.85×` trong Studio; marker `cleaveImpactFrame: 19`, `pillarImpactFrame: 27`)
  - `mob_walker` ← `units_f4_nightfiend` (chuyển tông xanh zombie HSV, `atlas_walker_nightfiend.png`, 65 frames; mục tiêu `48 px @ 0.84×`)
  - `mob_runner` ← `units_f4_crawler` (chuyển tông crimson-coral tương phản cao, giữ viền tối 1px, nâng tỷ lệ `>=2:1` trên `#1C2130` từ `10.8%` → `73.8%`, `atlas_runner_crawler.png`, 39 frames; mục tiêu `42 px @ 1.31×`)
  - `dawn_beacon` ← `units_f3_obelyskgoldenflame` (`atlas_dawn_beacon_obelysk.png`, 46 frames; `1.00×`)
  - VFX Gói A ← `fx_impactred`, `fx_blood_explosion`, `fx_fireslash` (`atlas_vfx_package_a.png`, 46 frames; `blood_burst_big_14` là frame tan biến trong suốt chủ đích từ sheet gốc)
  - Đã xuất kèm [`assets/sprites/package_a/atlas_manifest.json`](../assets/sprites/package_a/atlas_manifest.json) (v1.2.0) và bảng xem trước [`docs/assets/preview_duelyst_package_a.png`](assets/preview_duelyst_package_a.png).
  - **Môi trường, Ấn ký & UI Gói A (PR #19 overhaul, `tools/pack_env_ui_atlases.py`):**
    - `atlas_env_package_a.png` (`512×512`, `18.4 KB`): 4 gạch đền cổ tím chàm `64×64` + viền đinh đồng + ấn ký nhật quỹ Dong Son × Duelyst (`f3_runes` + `f4_runes`, `192×192` alpha trắng) + hòm thánh tích `66×48` (`12 px/stud`, lấy cảm hứng bảng màu `tiles/item_treasurechest`) + glow pool (`decals/glow`). Xem [`docs/assets/preview_env_ui_package_a.png`](assets/preview_env_ui_package_a.png).
    - `atlas_ui_package_a.png` (`512×256`, `9.7 KB`): cặp bracket đỏ thẫm (`ui/bracket_enemy`), huy hiệu khiên Boss (`ui/icon_hp`), crest `vs_crest`, diamond badge (đã đồng bộ màu vàng đồng/đỏ thẫm) và 4 góc hoa văn `16×16`.
  - **Âm thanh thật Gói A (`assets/audio/`, tổng `1.86 MB` `.ogg` Vorbis):** 11 SFX chiến đấu thật + 3 track BGM crossfade `55s` (`bgm_night` ← `music_battlemap_duskfall`, `bgm_bloodmoon` ← `music_battlemap_abyssian`, `bgm_dawn` ← `music_battlemap_risensun2`).
- **[Sleitnick/RbxCameraShaker](https://github.com/Sleitnick/RbxCameraShaker)** (**MIT**) — tích hợp vào `src/shared/ThirdParty/CameraShaker/` cho rung camera mượt chuẩn EZ Camera Shake (`TopDownCamera.ShakePreset`).

### Boss & Hiệp sĩ Dark Fantasy (nguồn bổ sung)
- [Bringer Of Death (Free) — Clembod](https://clembod.itch.io/bringer-of-death-free) — Boss hắc ám có animation chém & smear mượt *(kiểm tra license trên trang itch.io trước khi dùng)*.
- **NightBorne Warrior (Free)** & **Necromancer (Free)** — `CreativeKind` trên itch.io *(hiệu ứng năng lượng & đòn đánh rõ nét — kiểm tra điều khoản trang tải)*.
- **Hooded Knight Boss** — `ozanoyunbozan` trên itch.io.
- **Black Knight Pixel Art** — `Pixel Moon` trên itch.io.

### Quái & Dungeon 2.5D Top-Down
- [Monsters Creatures Fantasy — LuizMelo](https://luizmelo.itch.io/monsters-creatures-fantasy) & [Monsters Creatures Fantasy 2](https://luizmelo.itch.io/monsters-creatures-fantasy-2) — đủ bộ Idle/Walk/Attack/Hit/Death vẽ tay.
- [16x16 DungeonTileset II — 0x72](https://0x72.itch.io/16x16-dungeon-tileset-ii) — chuẩn viền đen top-down kinh điển (kiểm tra license & ghi credit).

### VFX Smear / Impact / Khói / Nổ
- **BDragon1727** — *Free Effect Bullet Impact Explosion 32×32*, *Free Smoke FX Pixel 2* (itch.io).
- **pimen** — *20 Smears & 5 Thrust pixel art animations* (itch.io).
- **nyknck** & **ansimuz** (*Legacy Collection*) — VFX nổ, tia lửa, khói pixel (itch.io).

---

## 3. Nguồn 3D Voxel tuyển chọn từ YouTube, GitHub & Cộng đồng (đã lọc bỏ smooth low-poly)

> **Quy tắc ghi công (`CREDITS.md`):** Mọi tài nguyên yêu cầu ghi công (`CC BY 4.0` hoặc creator credit) **bắt buộc** được ghi rõ tên tác giả, link và giấy phép trong `CREDITS.md` (và mục Credits trong game) trước khi chốt bản phát hành. Kiểm tra lại giấy phép ở từng trang tải trước khi nhập vào Studio.

- **Stack Worlds (PlayDrop)** — *(ưu tiên hàng đầu)*
  - Xem trước 3D: https://playdrop-ai.github.io/stack-worlds/
  - Repo tải: https://github.com/playdrop-ai/stack-worlds
  - Video YouTube: https://www.youtube.com/watch?v=_cgMQmkbHUo
  - Nội dung: **5,615+ model 3D voxel** (`.GLB`, `.VOX`, `.PNG`), 150 rig chỉnh được và 548 icon UI.
  - Giấy phép: **CC BY 4.0** cho artwork · **MIT** cho công cụ/code trên GitHub.
  - Mẫu credit bắt buộc: `Art from Stack Worlds by PlayDrop Inc. and contributors, CC BY 4.0.` *(bổ sung mô tả thay đổi nếu team chỉnh sửa model).*
- **Max Parata (`monogon`)** — *⚠️ hạn chế chỉnh sửa (`CC BY-ND 4.0`)*
  - Zombies: https://maxparata.itch.io/voxelzombieapocalypse (*Voxel Apocalypse : Zombies*)
  - Robots/Mechas: https://maxparata.itch.io/voxel-mechas (*Voxel Robot / Mechas*)
  - Giấy phép: **`CC BY-ND 4.0` ([NoDerivatives](https://creativecommons.org/licenses/by-nd/4.0/))** — hạn chế phân phối tác phẩm đã chỉnh sửa. Vì Voxel Dawn cần đổi palette, tách mắt (`IsEye`) và chỉnh hình khối đồng bộ, **không ưu tiên** nguồn này cho asset cần tùy biến nếu chưa có quyền bổ sung.
- **PixelForge 3D** — *8 bộ micro-voxel starter kit `$0.00`*
  - Kho tải: https://pixelforge3d.itch.io/ · Video YouTube: https://www.youtube.com/watch?v=0DOWmc968bA
  - Kiểm tra điều khoản bản quyền từng kit trước khi đưa vào bản cuối.
- **Voxel Assets** — *70 props & vũ khí 3D voxel RPG*
  - Kho tải: https://voxel-assets.itch.io/3d-rpg-asset-pack-1 · Video YouTube: https://www.youtube.com/watch?v=SzkVP_GHdSU
  - *(Mô tả video chưa nêu rõ giấy phép — cần kiểm tra lại trên trang itch.io trước khi dùng.)*
- **Cộng đồng Roblox *(chỉ tham khảo & bắt buộc lọc script lạ)***:
  - **VantaSystems** (YouTube: https://www.youtube.com/watch?v=h8n6qCZWVz8) — tham khảo cơ chế tường voxel phá hủy cho v0.5.
  - **Aldrenis studio** (YouTube: https://www.youtube.com/watch?v=5i81D8KaLwA) — 20 sân voxel `.rbxm` (credit `@Sspeki`, miễn phí dùng cho game Roblox, không bán lại pack).
  - **Roblox DevForum — *Shatterbox*** — thư viện Client-Server Voxel Destruction mã nguồn mở (để dành tham khảo v0.5).
  - **Cảnh báo bảo mật:** Nếu tải `.rbxm` từ nguồn ngoài/Discord, **xóa sạch mọi `Script`/`LocalScript`/`ModuleScript` lạ** trước khi ghép vào place chính.
- **Âm thanh Pixel bổ sung:**
  - **Kronbits — 200 Free SFX** (https://kronbits.itch.io/freesfx) — **CC0 đã xác nhận**, SFX arcade 8-bit/retro.
  - **JDSherbert — Pixel UI SFX** (https://jdsherbert.itch.io/pixel-ui-sfx-pack) — *(chưa đủ căn cứ ghi CC0)* có file giấy phép riêng theo từng phiên bản; kiểm tra đúng file license trước khi dùng.
  - **Alkakrab — Castle Tales Free Pixel Fantasy Music Pack** (https://alkakrab.itch.io/castle-tales-free-pixel-fantasy-music-pack) — cho phép sử dụng thương mại đối với pack được dẫn; kiểm tra điều khoản riêng nếu dùng pack khác.

---

## 4. Nguồn mở rộng (mở trực tiếp trên trình duyệt)

- **itch.io (nhớ bỏ tag `CC0` cứng, lọc **`3D` + `Voxel` + `Free`** để không chỉ thấy sprite 2D):**
  - https://itch.io/game-assets/free/tag-3d/tag-voxel
  - Tìm **`zaddyfi`** (*Voxel Zombie Apocalypse* — kiểm tra bản sampler CC0). Lưu ý các gói của **`maxparata`** nêu ở mục 2 dùng **`CC BY-ND 4.0`** (không ưu tiên cho model cần chỉnh sửa).
- **Quaternius (CC0, `.glb`/`.fbx`):** https://quaternius.com (*Zombie Apocalypse Kit*, *Ultimate Guns Pack*, *Sci-Fi Essentials*).
- **Poly Pizza (lọc CC0):** https://poly.pizza
- **GitHub CC0 Voxel:** [tommyettinger/PixVoxelAssets](https://github.com/tommyettinger/PixVoxelAssets), [enkisoftware/voxel-models](https://github.com/enkisoftware/voxel-models).
- **SFX & Nhạc nền retro:** [sfxr.me](https://sfxr.me) (jsfxr tạo `.wav` trong 5 giây), [opengameart.org](https://opengameart.org) (lọc **CC0**).

---

## 5. Tự build nhanh ngay trong repo (`tools/`)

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
