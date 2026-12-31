# Voxel Dawn — Ghi công & Giấy phép Tài nguyên (`CREDITS.md`)

Tất cả tài nguyên bên ngoài được **nhập thực tế vào game** (ảnh sprite, VFX, âm thanh, nhạc nền, model 3D) **phải** được ghi đầy đủ vào bảng dưới đây trước khi phát hành / nộp đồ án.

> **Quy tắc kiểm tra:**
> - **CC0:** Được dùng & chỉnh sửa tự do (vẫn khuyến khích ghi nguồn để minh bạch đồ án).
> - **CC BY 4.0:** Được dùng & chỉnh sửa, **bắt buộc ghi rõ tên tác giả + giấy phép + mô tả thay đổi** (cả trong repo và mục Credits trong game).
> - **CC BY-ND 4.0:** **KHÔNG** ưu tiên cho asset cần đổi màu, tách mắt hoặc chỉnh hình khối.

## Bảng theo dõi tài nguyên

| Asset / Pack | Tác giả | Nguồn (URL) | Giấy phép đã xác minh | Thay đổi đã thực hiện | Phạm vi | Trạng thái |
| :--- | :--- | :--- | :--- | :--- | :---: | :---: |
| *Duelyst Open-Source Art* (`boss_chaosknight`, `f3_curseddervish`, `f6_spiritwolf`, `f3_obelyskgoldenflame`, `fx_impactred`, `fx_blood_explosion`, `fx_fireslash`) | Counterplay Games | https://github.com/open-duelyst/duelyst | **CC0-1.0** (Public Domain — xác minh qua GitHub API) | Tách frame từ `.plist`/`.png`, crop theo union bbox giữ cố định chân, chèn gutter trong suốt `1px`, đóng gói `≤ 1024×1024` + `atlas_manifest.json` v1.4.1; nâng sáng giáp & lửa/viền rim `CRIMSON WARDEN` (`32.4% → 58.8%` states, `65.7% → 78.2%` combat, `1.65×`) bằng [`tools/enhance_boss_presence.py`](tools/enhance_boss_presence.py); nâng sáng nhẹ `f3_curseddervish` (`Walker` — `68.2%` thân), đổi màu cầu quỹ đạo sang cam-đỏ cho `f6_spiritwolf` (`Runner` — `89.6%` thân) + viền tối `1px` `#0A0812` tách bầy bằng [`tools/pack_lore_mobs_cc0.py`](tools/pack_lore_mobs_cc0.py) | Gói A | ✅ Đã kiểm thử Studio |
| *Duelyst Environment, Runes & UI* (`tiles/item_treasurechest`, `runes/f3_runes`, `runes/f4_runes`, `decals/glow`, `ui/bracket_enemy`, `ui/vs_crest`, `ui/icon_hp`, `ui/diamond_main_menu_container`) | Counterplay Games | https://github.com/open-duelyst/duelyst | **CC0-1.0** (Public Domain — xác minh qua GitHub API) | Ghép ấn ký Dong Son × Duelyst (`192×192` alpha trắng để tint `ImageColor3`), gạch đền cổ tím chàm `64×64` (4 biến thể + viền đinh đồng), hòm thánh tích `66×48` (`12 px/stud`), glow pool lượng tử hóa, và khung UI BossHUD (đổi màu cyan sang vàng đồng/đỏ thẫm) bằng [`tools/pack_env_ui_atlases.py`](tools/pack_env_ui_atlases.py) | Gói A | ✅ Đã đóng gói |
| *Duelyst Combat SFX & Adaptive BGM* (11 SFX: `f4_juggernaut`, `f4_blacksolus`, `f4_daemongate`, `f4_crawler`, `f4_general`, `spell_daemoniclure`, `spell_firefall`, `spell_soulshatterpact`, `spell_amplification`, `victory_match` + 3 BGM: `music_battlemap_duskfall`, `music_battlemap_abyssian`, `music_battlemap_risensun2`) | Counterplay Games | https://github.com/open-duelyst/duelyst | **CC0-1.0** (Public Domain — xác minh qua GitHub API) | Chuyển từ `.m4a` sang `.ogg` Vorbis nhỏ gọn (`assets/audio/`, tổng `1.86 MB`; 3 track BGM cắt loop fade `55s` @ `80kbps`) để upload Roblox Asset Manager | Gói A | ✅ Đã đóng gói |
| *Stack Worlds* | PlayDrop Inc. and contributors | https://github.com/playdrop-ai/stack-worlds | **CC BY 4.0** (art) · **MIT** (code) | *(Chưa nhập — mẫu credit chuẩn: "Art from Stack Worlds by PlayDrop Inc. and contributors, CC BY 4.0.")* | Tham khảo | ⏳ Chưa dùng |
| *Bộ mẫu Python nội bộ* (`tools/`) | Nhóm Voxel Dawn | Trong repo | Tự tạo | — | Gói A | ✅ Đang thử |
| *`pixel-art-fixer`* (tùy chọn build-time qua `VOXEL_DAWN_PIXEL_FIXER_DIR`) | Retro-Diffusion | https://github.com/Retro-Diffusion/pixel-art-fixer | **MIT** | Tích hợp tùy chọn vào [`tools/build_pr30_sprites.py`](tools/build_pr30_sprites.py) để phát hiện lưới & tái tạo pixel thật trước khi lượng tử hóa palette (có fallback `LANCZOS` nếu chưa cài) | Gói A (`PR #30 v18`) | ✅ Đã tích hợp |
| *`ai-sprite-animator`* (pipeline video nền xanh → sprite sheet) | Isa Greco (`isabellagreco1997`) | https://github.com/isabellagreco1997/ai-sprite-animator | **MIT** | Dùng cùng `pixel-art-fixer` để trích 3 strip `1:1` native: `Crimson Warden run 8f` (`15_warden_walk_video_8f_128.png`), `Crimson Warden idle 10f` (`14_warden_idle_video_10f_128.png`), và `Eclipse Wolf run 8f` (`23_wolf_run_video_8f_96x64.png`) | Gói A (`PR #30 v20–v21`) | ✅ Đã tích hợp |

## Tài nguyên tự sinh của dự án (v2.3.0 — tách biệt khỏi nguồn CC0-1.0)

| Atlas / Nhóm asset | Nguồn | Giấy phép / Tình trạng | Xử lý kỹ thuật | Phạm vi |
| :--- | :--- | :--- | :--- | :---: |
| `atlas_boss_crimson_warden_states.png`, `atlas_boss_crimson_warden_combat.png` (`90f`), `atlas_walker_nightfiend.png` (`42f`), `atlas_runner_crawler.png` (`46f`), `atlas_vfx_boss_skills.png`, `atlas_vfx_boss_cinematics.png`, `atlas_vfx_boss_floor.png` | Bộ ảnh Gemini / Nano Banana 3 do chủ dự án tạo | **Project-Owned (non-CC0, AI-assisted)** | Khóa palette, xóa nền `#FF00FF`, viền `1px`, chuẩn hóa gutter `1px` & đóng gói `≤ 1024×1024` bằng [`tools/build_pr30_sprites.py`](tools/build_pr30_sprites.py) và [`tools/build_boss_vfx_assets.py`](tools/build_boss_vfx_assets.py) | Gói A (`PR #30`) |
| `atlas_env_package_a.png` (`1024×1024`, `73 rects`: 60 PNG *Solar Sanctuary* + `glow_pool` cũ) | Bộ ảnh Gemini *Solar Sanctuary* do chủ dự án cung cấp (nhánh `art/a-environment-kit`) + `glow_pool` từ OpenDuelyst | **Mixed: Project-Owned (60 PNGs) + CC0-1.0 (legacy `glow_pool`)** | Chuẩn hóa `12 px/stud`, `8 FPS` cho đạo cụ động (`burning_bowl`, `lamp_light`, `gate_light`, `beacon_pulse`), tích hợp vào [`PixelArenaRenderer.luau`](src/client/PixelArenaRenderer.luau) | Gói A (`PR #30`) |

> **Lưu ý giấy phép:** Phần ghi công **CC0-1.0 (OpenDuelyst)** ở bảng trên **chỉ áp dụng cho các asset legacy** (`glow_pool`, `atlas_vfx_package_a.png`, `atlas_ui_package_a.png`, `atlas_dawn_beacon_obelysk.png`, và bộ SFX/BGM trong `assets/audio/`), **không** cấp giấy phép CC0 cho hai bộ asset Gemini do dự án tự cung cấp.

## Emberfall V9.3 — Environment Asset Kit (Tách rõ CC0 vs Project-Owned Nano Banana)

| Atlas / Nhóm asset | Tác giả / Nguồn | Giấy phép / Tình trạng | Xử lý kỹ thuật | Phạm vi |
| :--- | :--- | :--- | :--- | :---: |
| *Emberfall V9.3 Bespoke Kit A–J* (`v93_waterfall_cliff`, `v93_waterfall_curtain`, `v93_plunge_pool`, `v93_riverbank_segment`, `v93_mossy_rocks`, `v93_river_reeds`, `v93_pine_cluster`, `v93_cottage_garden`, `v93_terrain_ledge`, `v93_valley_backdrop`) | Bộ ảnh Nano Banana (`image-generator`) tạo theo V9.3 Master Style Prompt | **Project-Owned (non-CC0, AI-assisted)** | Xóa nền, chuẩn hóa pixel grid nearest-neighbor, Twilight LUT, alpha sạch & đóng gói atlas bằng `prototypes/reach8/harmonize_v93_kit.py` + `build.py` (không dùng `PIL.ImageDraw` vẽ artwork) | Gói A (`V9.3`) |

*(Các pack không cho phép phân phối lại hoặc trả phí như Cainos Village `$39.99`, Mana Seed `$19.98–$29.99` cấm GenAI, Pixel Frog Tiny Swords và Game Endeavor Mystic Woods **không** được commit vào repo; xem phân tích chi tiết tại [`docs/art/EMBERFALL_V93_ASSET_RESEARCH.md`](docs/art/EMBERFALL_V93_ASSET_RESEARCH.md).)*

*(Khi bạn thả pack sprite vẽ tay từ itch.io vào `assets/raw/` và đóng gói bằng `tools/pack_pixel_sprites.py`, thêm 1 dòng tương ứng vào bảng trên kèm đường dẫn pack và giấy phép đọc trực tiếp trên trang tải.)*
