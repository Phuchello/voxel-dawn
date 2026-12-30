# Voxel Dawn — Ghi công & Giấy phép Tài nguyên (`CREDITS.md`)

Tất cả tài nguyên bên ngoài được **nhập thực tế vào game** (ảnh sprite, VFX, âm thanh, nhạc nền, model 3D) **phải** được ghi đầy đủ vào bảng dưới đây trước khi phát hành / nộp đồ án.

> **Quy tắc kiểm tra:**
> - **CC0:** Được dùng & chỉnh sửa tự do (vẫn khuyến khích ghi nguồn để minh bạch đồ án).
> - **CC BY 4.0:** Được dùng & chỉnh sửa, **bắt buộc ghi rõ tên tác giả + giấy phép + mô tả thay đổi** (cả trong repo và mục Credits trong game).
> - **CC BY-ND 4.0:** **KHÔNG** ưu tiên cho asset cần đổi màu, tách mắt hoặc chỉnh hình khối.

## Bảng theo dõi tài nguyên

| Asset / Pack | Tác giả | Nguồn (URL) | Giấy phép đã xác minh | Thay đổi đã thực hiện | Phạm vi | Trạng thái |
| :--- | :--- | :--- | :--- | :--- | :---: | :---: |
| *Duelyst Open-Source Art* (`boss_chaosknight`, `f3_obelyskgoldenflame`, `fx_impactred`, `fx_blood_explosion`, `fx_fireslash`) | Counterplay Games | https://github.com/open-duelyst/duelyst | **CC0-1.0** (Public Domain — xác minh qua GitHub API) | Tách frame từ `.plist`/`.png`, crop theo union bbox giữ cố định chân, chèn gutter trong suốt `1px`, đóng gói `≤ 1024×1024` + `atlas_manifest.json` v1.3.0, đánh dấu frame va chạm Boss `f19`/`f27` bằng [`tools/unpack_duelyst_cc0.py`](tools/unpack_duelyst_cc0.py) | Gói A | ✅ Đã đóng gói |
| *Bộ quái Hồi I gốc — Hành Hương Nhật Thực & Kẻ Mất Mắt* (`atlas_walker_nightfiend.png`, `atlas_runner_crawler.png`) | Nhóm Voxel Dawn (`tools/build_clean_mobs.py`) | Trong repo | Tự tạo (original pixel art) | Thiết kế mới theo lối *Hollow Knight* × *Soul Knight* (4–5 mảng màu sạch + viền `2px` `#0A0812`), thay thế sprite quái con Duelyst nhiều chi tiết vụn để dọn bầy dễ đọc (`88.2%` / `83.2%` WCAG `>=2:1` phần thân trên `#1C2130`) | Gói A | ✅ Đã kiểm thử Studio |
| *Duelyst Environment, Runes & UI* (`tiles/item_treasurechest`, `runes/f3_runes`, `runes/f4_runes`, `decals/glow`, `ui/bracket_enemy`, `ui/vs_crest`, `ui/icon_hp`, `ui/diamond_main_menu_container`) | Counterplay Games | https://github.com/open-duelyst/duelyst | **CC0-1.0** (Public Domain — xác minh qua GitHub API) | Ghép ấn ký Dong Son × Duelyst (`192×192` alpha trắng để tint `ImageColor3`), gạch đền cổ tím chàm `64×64` (4 biến thể + viền đinh đồng), hòm thánh tích `66×48` (`12 px/stud`), glow pool lượng tử hóa, và khung UI BossHUD (đổi màu cyan sang vàng đồng/đỏ thẫm) bằng [`tools/pack_env_ui_atlases.py`](tools/pack_env_ui_atlases.py) | Gói A | ✅ Đã đóng gói |
| *Duelyst Combat SFX & Adaptive BGM* (11 SFX: `f4_juggernaut`, `f4_blacksolus`, `f4_daemongate`, `f4_crawler`, `f4_general`, `spell_daemoniclure`, `spell_firefall`, `spell_soulshatterpact`, `spell_amplification`, `victory_match` + 3 BGM: `music_battlemap_duskfall`, `music_battlemap_abyssian`, `music_battlemap_risensun2`) | Counterplay Games | https://github.com/open-duelyst/duelyst | **CC0-1.0** (Public Domain — xác minh qua GitHub API) | Chuyển từ `.m4a` sang `.ogg` Vorbis nhỏ gọn (`assets/audio/`, tổng `1.86 MB`; 3 track BGM cắt loop fade `55s` @ `80kbps`) để upload Roblox Asset Manager | Gói A | ✅ Đã đóng gói |
| *RbxCameraShaker* (`init.luau`, `CameraShakeInstance.luau`, `CameraShakePresets.luau`) | Stephen Leitnick (port từ EZ Camera Shake — Road Turtle Games) | https://github.com/Sleitnick/RbxCameraShaker | **MIT** (kèm `LICENSE` trong `src/shared/ThirdParty/CameraShaker/`) | Vendor vào `src/shared/ThirdParty/CameraShaker/`, format theo `.stylua.toml`, tích hợp preset rung mượt (`Intro`, `Slam`, `Charge`, `PhaseShift`, `Death`, `Rain`) tuân thủ `ReduceCameraShake` | Gói A | ✅ Đã tích hợp |
| *Stack Worlds* | PlayDrop Inc. and contributors | https://github.com/playdrop-ai/stack-worlds | **CC BY 4.0** (art) · **MIT** (code) | *(Chưa nhập — mẫu credit chuẩn: "Art from Stack Worlds by PlayDrop Inc. and contributors, CC BY 4.0.")* | Tham khảo | ⏳ Chưa dùng |
| *Bộ mẫu Python nội bộ* (`tools/`) | Nhóm Voxel Dawn | Trong repo | Tự tạo | — | Gói A | ✅ Đang thử |

*(Khi bạn thả pack sprite vẽ tay từ itch.io vào `assets/raw/` và đóng gói bằng `tools/pack_pixel_sprites.py`, thêm 1 dòng tương ứng vào bảng trên kèm đường dẫn pack và giấy phép đọc trực tiếp trên trang tải.)*
