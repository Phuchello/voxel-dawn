# 04 — Quy chuẩn 5 Cổng Chống AI-Slop & Micro-Detail Bắt Buộc (Gates A–E)

![Bảng bằng chứng AI-slop đã sửa từ v15 sang v17 và 5 cổng kiểm định bắt buộc trước merge](images/fig03_anti_slop_quality_gates.png)

> **Phạm vi sử dụng:** **Checklist QA dùng linh hoạt theo phạm vi từng PR** *(chưa áp dụng chặn cứng toàn bộ cho mọi PR)*. Ưu tiên số 1 khi đánh giá vẫn là **ảnh `1×` trên nền thật, chân neo ổn định, chuyển động có trọng tâm và kiểm tra trực tiếp trong Studio**; số đếm màu thô chỉ mang tính tham khảo cho tới khi thống nhất cách đo.

## Vì sao cần bộ cổng định lượng?

Những lỗi khiến game trông "rẻ / đậm mùi AI / thiếu chăm chút" thường là những chi tiết rất nhỏ bị bỏ sót khi chỉ nhìn lướt:
- Bờm Sói trắng chói (`153` màu pha đục) lạc quẻ trên nền đền tím than (`v15` → đã sửa còn `16` màu tím tro ấm ở `v16`).
- Vòng lặp biến dạng *forward-scatter* làm rách dọc `2 px` trên áo choàng Boss & cắt cổ chân (`v16` → đã sửa bằng *inverse pull-sampling* ở `v17`).
- Mảnh đỏ rác `178 px` lơ lửng trên `rain_windup` F1/F12 & nét vẽ thẳng kiểu MS-Paint đè lên sprite Boss (`v17` đã gỡ sạch).
- Halo sau cổ dùng đĩa đỏ đặc `decal_boss_aura` làm nặng hình (`v17` đã chuyển sang `decal_rain_sigil` rỗng tâm).
- Chụp ảnh nghiệm thu trên tiến trình Studio bị cũ/hỏng bề mặt 3D (`#191A1F`) mà không mở tiến trình mới sạch.

## 5 Cổng checklist QA (áp dụng theo phạm vi PR)

> **Lưu ý chuẩn đo số màu (`alpha = 255`) từ phản biện Mentor:** Đo thực tế trên toàn atlas `v17` cho Sói `16`, Walker/Pilgrim `111`, Boss combat `165` màu RGB đục; ảnh nguồn chính diện không mũ của `#33/#34` có `1,378` và `1,327` màu đục. **Trước khi dùng ngưỡng `≤ 24` màu làm điều kiện chặn**, nhóm cần thống nhất rõ phạm vi đo (**theo từng frame, toàn atlas hay bảng màu gốc**, và **tách riêng frame hit-flash / lớp VFX / rim-tint**).

| Cổng | Tiêu chí tham chiếu theo phạm vi | Cách kiểm chứng |
| --- | --- | --- |
| **Gate A — Palette & Glare** | Hướng mục tiêu: mob `≤ 16–24` màu theo bảng gốc, Boss `≤ 24` màu khóa (chưa chặn cứng theo toàn atlas khi chưa tách VFX/hit-flash). **`lum > 235` ≤ `0.5%`** (trừ *hit-flash*). Tương phản `run ≥ 2.0:1` so với nền `#1C2130` đạt **`≥ 25%`**. Cấm wash hồng/be bẩn lên sprite | Script Python quét atlas PNG + **ưu tiên soi ảnh `1×` trên nền `#1C2130`** |
| **Gate B — Silhouette, Seams & Outline** | Mọi frame (kể cả *hit-flash*) giữ nguyên **viền đen `1 px #0A0812`**. Chỉ dùng *inverse pull-sampling* khi biến dạng: **`v_cape_gaps = 0`**, **`h_leg_gaps = 0`**, **`0` mảnh rác nổi tách rời** | Script đếm thành phần liên thông + soi zoom `2×` từng dải atlas |
| **Gate C — Zero MS-Paint Overlays** | Cấm vẽ đè vòng tròn phẳng, tia thẳng chéo, *speed lines* ngang kiểu MS-Paint trực tiếp lên sprite nhân vật. Mọi vòng nổ, tia sáng, hào quang lớn phải dùng **VFX atlas riêng trong engine** (`vfx_boss_skills`, `decal_rain_sigil`, `telegraph_ring_outer`) | Soi trực tiếp atlas Boss/Mob ở kích thước `1×` và `2×` |
| **Gate D — Fairness & Hitbox Truth** | Mọi vạch telegraph khớp đúng hình học sát thương server tới **`0.01 stud`** (Sói `3.8w`, `overshoot = 0.0000`; Boss Charge `7.2w`). Telegraph luôn hiển thị kể cả khi `HideSecondaryVFX = true`. Đạn quái dọn sạch khi hết wave | Harness `--verify-p0` (cổng bắt buộc `SUMMARY=ALL_PASS`, tắt `ForceField`) |
| **Gate E — Clean Code & Fresh Studio Proof** | `stylua --check` = `0`, `selene` = `0 errors / 0 warnings`, `rojo build` = `0`, `hardcoded-paths` = `0`, `git merge-tree` với gói kia = `0` xung đột. Ảnh live **bắt buộc chụp từ tiến trình Studio mới sạch** (`0` lỗi Luau, thấy trọn 3D) | Log CLI + `2` ảnh chụp live liên tiếp gắn vào PR |

## Quy tắc phụ cho Gói B & Sảnh (khi tích hợp A + B)

- **Hero sprite & Vũ khí (`PR #32` / V6.1):** kiểm tra đúng **Gate A & B** (khóa `≤ 20–24` màu, viền `#0A0812`, đo lại tọa độ nòng súng khớp ảnh thật — không tin số ghi tay như lỗi Shotgun `x=44` vs `x=39`).
- **Tỷ lệ khung hình:** khi đặt Hero cạnh Boss `116 px` (`1.32×`) & Sói `46 px`, đảm bảo mắt đọc rõ *silhouette* ngay giữa đám đông `40` quái trong sân `64×64`.
- **Chống trôi ngữ cảnh giữa các agent:** mọi PR mỹ thuật hoặc cơ chế mới bắt buộc ghi rõ **đã qua cổng nào / chưa qua cổng nào** ngay đầu mô tả PR.
