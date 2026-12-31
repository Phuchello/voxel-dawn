# Prompt sinh 28 Keyframe PNG thật cho `Milestone 1` (Nano Banana 3)

> **Quy tắc chung:** **Chỉ xuất PNG** (không GIF). Nền **magenta phẳng tuyệt đối `#FF00FF`** (hoặc nền trong suốt), không kẻ lưới, không chữ/số, hướng mặt **phải (`+X`)**, giữ nguyên viền tối `1px` sắc nét. Dùng đúng 4 ảnh concept tại `build/VD-A-01/` làm ảnh tham chiếu (`Image Reference`).

Lưu 4 sheet xuất ra vào thư mục `build/VD-A-01/sheets/` rồi chạy lệnh cắt & căn mốc chân tự động bằng [`tools/slice_animation_sheet.py`](../tools/slice_animation_sheet.py).

---

## 1. `eclipse_pilgrim_walk_6f.png` (Ref: `build/VD-A-01/Eclipse_Pilgrim.png`)
- **Bố cục:** 1 hàng ngang **6 frame cách đều**, cùng tỉ lệ và chân thẳng hàng.
- **Prompt:**
  > 2D pixel art sprite sheet using the exact character from `Eclipse_Pilgrim.png`. Pure flat solid `#FF00FF` magenta background, no floor lines, no text, no grid. One single horizontal row of 6 evenly spaced non-overlapping frames facing RIGHT at identical scale and feet baseline. Hunched ivory-burgundy hooded pilgrim, glowing amber-orange vertical eye slit (NO cyan), broken golden halo behind hood, hands cradling dark eclipse orb with thin golden rim. Real 6-frame eerie dragging walk cycle: (1) contact right, shoulders forward, halo lags back; (2) down weight sink, orb pulled closer, tattered cloth dips; (3) passing, ribbons whip slightly up; (4) contact left, hunch forward; (5) low drag, rear tails trail furthest back; (6) push-forward recovery. Crisp 1px dark `#0A0812` outline, hard pixel edges, no blur.
- **Lệnh cắt:**
  ```powershell
  python tools/slice_animation_sheet.py --input build/VD-A-01/sheets/eclipse_pilgrim_walk_6f.png --cols 6 --rows 1 --target-height 54 --entity mob_walker --clip run
  ```

## 2. `eclipse_wolf_run_6f.png` (Ref: `build/VD-A-01/Eclipse_Wolf.png`)
- **Bố cục:** 1 hàng ngang **6 frame cách đều**, cùng tỉ lệ.
- **Prompt:**
  > 2D pixel art sprite sheet using the exact character from `Eclipse_Wolf.png`. Pure flat solid `#FF00FF` magenta background, no floor lines, no text, no grid. One single horizontal row of 6 evenly spaced non-overlapping frames facing RIGHT at identical scale. Low predatory dark-indigo/charcoal wolf (NOT all white), spiky silver-gold mane, crimson crescent shoulder brand, amber-gold eyes. Real 6-frame quadruped gallop cycle: (1) hind legs coiled tight under belly; (2) explosive hind push-off; (3) full airborne horizontal stretch, legs extended; (4) front paws reaching & striking ground; (5) weight compressed on front shoulders, hind legs swinging forward, ears pinned; (6) gathering transition into Frame 1. Tail & mane trail with inertia. Crisp 1px `#0A0812` outline, hard pixels, no blur.
- **Lệnh cắt:**
  ```powershell
  python tools/slice_animation_sheet.py --input build/VD-A-01/sheets/eclipse_wolf_run_6f.png --cols 6 --rows 1 --target-height 34 --entity mob_runner --clip run
  ```

## 3. `crimson_warden_slam_8f.png` (Ref: `build/VD-A-01/Crimson_Warden.png`)
- **Bố cục:** Lưới **4 cột × 2 hàng (8 frame)**, cùng tỉ lệ & chân thẳng hàng mỗi hàng.
- **Prompt:**
  > 2D pixel art sprite sheet using the exact character from `Crimson_Warden.png`. Pure flat solid `#FF00FF` magenta background, no floor lines, no text, no grid. Clean 4x2 grid (8 evenly spaced non-overlapping frames) facing RIGHT at identical scale. Heavy dark-iron gothic knight boss, cracked bronze sun-disc crown behind helm, fiery T-visor, cracked golden sun sigil on chest, tattered crimson cape, massive flaming scythe. **CRIMSON SLAM 8 keyframes**: Row 1 (1) heavy ready stance knees bent; (2) lifting scythe high over rear shoulder; (3) peak overhead wind-up straight ABOVE crown (unmistakable vertical silhouette); (4) peak hold leaning back, blade blazing. Row 2 (5) explosive downward cleave with bold crimson-gold pixel smear arc; (6) heavy ground impact, scythe embedded deep in floor, crouched low, cape whipped forward; (7) straining heavy pull-out wrenching scythe from ground; (8) grounded recovery stance. Crisp 1px `#0A0812` outline, hard pixels, no blur.
- **Lệnh cắt:**
  ```powershell
  python tools/slice_animation_sheet.py --input build/VD-A-01/sheets/crimson_warden_slam_8f.png --cols 4 --rows 2 --target-height 69 --entity mob_boss_crimson_warden --clip slam
  ```

## 4. `crimson_warden_charge_rain_8f.png` (Ref: `build/VD-A-01/Crimson_Warden.png`)
- **Bố cục:** Lưới **4 cột × 2 hàng (8 frame)** — hàng 1 = `BLOOD CHARGE`, hàng 2 = `BLOOD RAIN`.
- **Prompt:**
  > 2D pixel art sprite sheet using the exact character from `Crimson_Warden.png`. Pure flat solid `#FF00FF` magenta background, no floor lines, no text, no grid. Clean 4x2 grid (8 evenly spaced non-overlapping frames) facing RIGHT at identical scale. Row 1 **BLOOD CHARGE (horizontal lunge silhouette)**: (1) low crouched sprinter stance; (2) scythe pulled FAR BACK horizontally behind rear hip; (3) explosive dash leaning 30 deg forward, cape streaming horizontally; (4) heavy boot-skid brake leaning back. Row 2 **BLOOD RAIN (vertical staff summon silhouette)**: (5) shifting scythe vertical beside body; (6) planting scythe butt straight down like a staff; (7) raising free left gauntlet skyward as cracked sun-disc halo behind helm splits apart into floating shards; (8) peak skyward channeling pose. Crisp 1px `#0A0812` outline, hard pixels, no blur.
- **Lệnh cắt (chia 2 hàng thành 2 clip `charge_windup` và `rain_windup` sau khi cắt 4×2).**
