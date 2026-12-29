# `assets/raw/` — Nơi thả Sprite Sheet Pixel vẽ tay tải từ itch.io (Hướng 1)

Thư mục này dùng để lưu **tạm file PNG gốc** tải từ các pack nghệ sĩ pixel vẽ tay (Clembod, CreativeKind, LuizMelo, 0x72, BDragon1727…) trước khi đóng gói bằng `tools/pack_pixel_sprites.py`.

## Quy tắc bắt buộc
1. **Kiểm tra giấy phép trước khi thả vào:** ưu tiên gói ghi rõ **CC0** hoặc **Free for commercial use & modification** (ghi credit vào [`CREDITS.md`](../../CREDITS.md)). **Tránh** gói `CC BY-ND` nếu cần đổi màu hoặc cắt ghép.
2. **Không commit file `.zip` nặng** hoặc file chưa kiểm chứng nguồn gốc.
3. Tạo thư mục con theo tên pack, ví dụ:
   - `assets/raw/bringer_of_death/Bringer-of-Death-SpritSheet.png`
   - `assets/raw/monsters_creatures/Skeleton/Walk.png`
   - `assets/raw/bdragon_vfx/explosion_32x32.png`

## Ví dụ chạy đóng gói & đổi màu

```powershell
# Boss — cắt 8 frame hàng 0, đổi sang bảng màu Blood Moon (giữ viền mực gốc), căn chân & gutter 1px
python tools/pack_pixel_sprites.py `
  --input assets/raw/bringer_of_death/Bringer-of-Death-SpritSheet.png `
  --name boss_walk --cell-w 140 --cell-h 93 --row 0 --frames 8 `
  --target-w 128 --target-h 128 --preset bloodmoon-boss --fps 10

# Quái Walker — giữ màu gốc hoặc đổi sang zombie-walker
python tools/pack_pixel_sprites.py `
  --input assets/raw/monsters_creatures/Walk.png `
  --name walker_walk --cell-w 48 --cell-h 48 --row 0 --frames 4 `
  --preset zombie-walker --fps 10 --flip-x
```

Kết quả tự xuất ra `assets/sprites/packed/`:
- `atlas_<name>.png` (`≤ 1024×1024`, viền đệm trong suốt `1px` đã kiểm tra `0` bleed)
- `atlas_<name>_manifest.json` (tọa độ `ImageRectOffset` / `ImageRectSize` chuẩn cho `ResampleMode.Pixelated`)
- `preview_<name>.png` (ảnh xem trước phóng `3×` nearest-neighbor kèm đường chuẩn chân)
