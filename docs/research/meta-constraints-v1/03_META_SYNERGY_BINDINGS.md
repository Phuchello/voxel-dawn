# 03 — Đặc tả Ràng buộc Meta: *Trade-Off* Cứng, 3-Slot Eclipse Seal & Cộng hưởng Co-op

![Ma trận ràng buộc meta: 3-Slot Eclipse Seal Binding, Class Trade-offs và Tam giác khắc chế](images/fig02_meta_synergy_matrix.png)

> **Dữ liệu máy đọc:** [data/meta_constraint_matrix.json](data/meta_constraint_matrix.json).
> *(Tất cả cơ chế dưới đây là **giả thuyết thử nghiệm chưa chốt mặc định** cho vòng tích hợp sau khi chốt `PR #30` + `#32`/V6.1 — chưa sửa file code Gói B.)*

## 1. Nguyên tắc vàng: "Không có sức mạnh miễn phí"

Game roguelite có chiều sâu không phải vì có nhiều nút bấm hay nhiều dòng chỉ số, mà vì **mỗi lựa chọn đều khóa đi một lựa chọn khác**:
- Chọn `Marksman` → mất khả năng đặt Turret tự động.
- Chọn *dồn kim cương nâng súng sớm* → chấp nhận sân tối & Turret yếu trong Blood Moon.
- Gắn `Blast` vào ô `Dash` → đổi khả năng nổ lan tầm xa lấy phản đòn thoát vây.

## 2. Ràng buộc cứng theo Class (thay cho *stat boost* phẳng)

Đối chiếu `src/shared/Config/Classes.luau`: hiện cả 3 Class đều đặt được Turret (`1 / 3 / 2`) và bắn súng bình thường (`1.22 / 1.0 / 1.08×`). Đề xuất siết bản sắc:

| Class | Bản sắc | Điểm mạnh cốt lõi | Ràng buộc cứng (*Trade-off*) |
| --- | --- | --- | --- |
| **Marksman** | Xạ thủ dứt điểm đơn mục tiêu | Chí mạng cao nhất; *Active Reload* chuẩn nhịp bắn **xuyên 1 mục tiêu** | **`MaxTurrets = 0`** — không thể thả DPS tự động; buộc đọc góc bắn & tựa đồng đội |
| **Engineer** | Kiến trúc sư vùng sáng | `MaxTurrets = 3`; Turret nằm trong vùng sáng Dawn Beacon tăng **`+40%` FireRate + khiên** | **Sát thương súng cá nhân `×0.82`**; Turret đặt ngoài vùng sáng tụt còn `60%` tốc bắn |
| **Mech Gunner** | Lai cơ động kích hoạt combo | Dash/di chuyển làm mới dấu ấn **`Solar Brand`** (`+35%` sát thương đội & Turret) | Burst đơn phát thấp hơn Marksman; ít Turret hơn Engineer (`MaxTurrets = 2`) |

> **Quy trình A/B test bắt buộc trước khi chốt:**
> - **Thử riêng** phương án **Marksman `MaxTurrets = 0`** (hiện tại là `1`) và **thử riêng** phương án **Engineer sát thương súng `×0.82`** trước khi áp cả hai cùng lúc.
> - **Chỉ số đo ở cả solo lẫn co-op:** thời gian dọn wave, tỷ lệ sát thương từ súng vs. trụ, và số lần gục.

## 3. *3-Slot Eclipse Seal Binding* (học từ *Warm Snow* `4-Slot Relic` — **lộ trình `v0.2`**)

> **Thời điểm triển khai:** **dời sang `v0.2`** sau khi đã ổn định luồng chọn Class và lưu trạng thái qua replay.

Giữ nguyên đúng **4 `Fatebounds` đã có** (`Split`, `Blast`, `Twinfire`, `Vampiric`), nhưng thay vì cộng thẳng một kiểu, người chơi chọn **1 trong 3 ổ gắn (`Seal Slot`)** để biến đổi hoàn toàn hành vi → **`4 × 3 = 12` biến thể lối chơi**:

| Fatebound | Ô `Weapon` (Tấn công) | Ô `Dash` (Cơ động) | Ô `Beacon / Turret` (Kiểm soát vùng) |
| --- | --- | --- | --- |
| **Split** | Đạn trúng tách 2 mảnh chéo (`45% / 75%`, cấm tách đệ quy) | Dash để lại 2 mũi kim ánh trăng cắt ngang xé đàn Sói đuổi theo | Turret trong Beacon sáng bắn đạn chĩa đôi bịt kín nút thắt |
| **Blast** | Hạ gục/Crit kích nổ hỏa diệm (`6–8 studs`) | Kết thúc Dash phát sóng xung kích hất văng Sói áp sát | Beacon đã thắp phát xung đẩy lùi mỗi `6s` dọn áp lực cận chiến |
| **Twinfire** | `25% / 50%` cơ hội bắn thêm phát *echo* miễn phí | Dash nạp ngay `35%` băng đạn + `0.8s` bắn *echo* liên thanh | Turret tự bắn bồi 1 viên *echo* mỗi khi người chơi trúng mục tiêu có dấu ấn |
| **Vampiric** | Hút `4% / 8%` máu khi bắn trúng (dư thành khiên tạm) | Né chuẩn xuyên vùng telegraph hồi `+6 HP` & nhả sương vàng | Đứng trong Beacon sáng từ từ hồi khiên từ năng lượng hạ quái của Turret |

## 4. Tam giác khắc chế quái & Địa hình tham gia cơ chế

1. **`Eclipse Pilgrim` (Pháp sư tầm xa):** bắn cầu đỏ chậm rõ nét từ sau lưng Sói → **Khắc chế:** nấp sau `TallSunPillar` để cắt tầm nhìn, hoặc dùng Dash + Shotgun áp sát.
2. **`Eclipse Wolf` (Sói vồ móc sườn):** telegraph rộng `3.8 studs` trừng phạt người chơi đứng im giữ Beacon → **Khắc chế:** đặt `LowReliquaryBarricade` làm chậm đường vồ, hoặc `Dash + Blast`.
3. **`Crimson Warden` (Boss ép không gian):** thu hẹp biên Blood Moon `64×64 → 52×52` → **Khắc chế:** nhử Boss `Charge` đâm vào `TallSunPillar` để mở cửa sổ choáng ngắn, dồn `Solar Brand + Detonate`. *(Chi tiết tương tác 6 đối tượng × 2 vật cản — gồm đồng bộ điểm dừng vạch đỏ `Charge` và kiểm tra ray `Sentry` / không kẹt đường `Sói` — xem bảng ở [02_SPATIAL_ISOLATION_SPEC.md](02_SPATIAL_ISOLATION_SPEC.md).)*

## 5. Cộng hưởng Co-op & Lưỡng nan `Ánh Sáng vs Tham Lam`

- **`Mark + Detonate` (kiểu *Gunfire Reborn*):** `Marksman`/`MechGunner` gắn `Solar Brand` → Turret của `Engineer` hoặc crit `Shotgun` kích nổ sóng nhỏ + thưởng thêm Diamonds.
- **`Light vs. Greed`:** Tiêu Diamonds sớm để thắp **Dawn Beacons** giúp mở vùng sáng, cường hóa Turret & ổn định đội hình; ngược lại nhịn thắp để dồn tiền nâng súng cho DPS bùng nổ hơn nhưng cả đội phải chịu áp lực sân tối & bị ép hẹp trong Blood Moon.
