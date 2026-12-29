# A-007 · Vertical Slice 23 Frame Pixel Art Gốc (Gói A)

Bộ sprite pixel art **nguyên bản** được vẽ bằng mã pixel số nguyên thuần (`tools/generate_vertical_slice_sprites.py`) — **không** anti-aliasing, **không** blur, **không** sinh bằng AI raster. Bảng màu giới hạn rõ ràng, viền mực `1px` `#12141E` từng lớp bộ phận, mật độ thống nhất **`12 px/stud`**, viền đệm trong suốt **`1px` gutter** quanh từng ô.

## Danh sách file

| File | Kích thước | Nội dung |
| --- | :---: | --- |
| `atlas_walker_vs.png` | `512×128` | Hàng 0: `Walk` (`6f`, `48×48`, `10 FPS`) · Hàng 1: `Attack` (`4f`, `48×48`, `12 FPS`) |
| `atlas_boss_vs.png` | `1024×512` | Hàng 0: `IntroSlam` (`6f`, `128×128`) · Hàng 1: `CrimsonSlam` (`6f`, `128×128`) |
| `impact_crimson_slam.png` | `128×128` | `1` frame burst đỏ–đen–trắng cục bộ quanh Boss *(tắt khi bật `ReduceFlashes`)* |
| `atlas_manifest.json` | JSON | Tọa độ `ImageRectOffset` / `ImageRectSize`, FPS, `FlipXAllowed`, `groundBaselineY` cho cả 23 frame |
| `preview_vertical_slice_sheet.png` | Showcase | Bảng xem trước phóng `2×–3×` nearest-neighbor + đối chiếu tỉ lệ **1:1 `Walker` vs `Crimson Warden`** |

## Nhập & kiểm tra trên Roblox Studio

1. Upload `atlas_walker_vs.png`, `atlas_boss_vs.png`, `impact_crimson_slam.png` qua Asset Manager.
2. Đặt **`ImageLabel.ResampleMode = Enum.ResamplerMode.Pixelated`** cho mọi sprite.
3. Đọc tọa độ cắt frame trực tiếp từ `atlas_manifest.json` (chỉ cập nhật `ImageRectOffset` khi thực sự đổi frame).
4. **7 tiêu chí nghiệm thu trước khi vẽ hàng loạt** (theo `A-007`):
   - Sprite rõ nét ở kích thước chơi thật.
   - Không trượt chân khi di chuyển.
   - Không cắt mất vũ khí / sừng Boss.
   - Thứ tự che khuất (trước/sau thùng) chính xác.
   - Khớp damage & telegraph (`1.1s` / Phase 2 `0.9s`).
   - Có số đo benchmark **50 zombie** (`frame time` trung vị, P95, bộ nhớ, cấu hình máy).
   - Gói B xác nhận tỉ lệ `Hero`, `Muzzle`, `WeaponMount`.

> **Trạng thái hiện tại:** Đã kiểm tra tự động (0 gutter bleed, 0 pixel anti-aliasing lệch bảng màu, 0 lỗi build Rojo). **Chưa upload / benchmark trong Roblox Studio.**
