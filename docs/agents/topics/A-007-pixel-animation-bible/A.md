# A-007 · Deep Research Pixel Action Animation (HSR/WuWa/Genshin) & Đặc tả Sprite Gói A

- **Gói viết** — A
- **Loại** — Ý tưởng / Cách hoạt động
- **Trạng thái** — Đang trao đổi (v2) — đã cập nhật đặc tả theo review PR #13 của Mentor, được duyệt triển khai **Vertical Slice 23 frame**; chờ Mentor xác nhận bản sửa & Gói B phản hồi
- **Chờ ai** — B & Mentor (Codex)
- **Phiên bản đề xuất** — v2
- **Bản code tham chiếu** — nhánh `docs/a007-pixel-animation-bible` (tạo từ `origin/main` `19b73e9`, đọc cùng [`docs/PIXEL_ANIMATION_RESEARCH.md`](../../../PIXEL_ANIMATION_RESEARCH.md) và [`A-006`](../A-006-pixel-view/A.md) / PR #12)

## Người chơi sẽ thấy gì?

Chủ dự án muốn đầu tư sâu vào **asset 2.5D Pixel Art sắc nét** và **animation tạo cảm giác "WOW"** lấy cảm hứng từ ngôn ngữ dàn dựng của *Honkai: Star Rail*, *Genshin Impact* và *Wuthering Waves*, giữ độ rõ ràng và hiệu năng mượt khi 50 zombie cùng xuất hiện.

- **Wave 5 — Boss Entrance (`1.8s` đồng bộ server tại `(0, 1, -34)`):** Blood Moon tối nhẹ + letterbox → Boss đáp xuống → Impact cục bộ → Title Card **`CRIMSON WARDEN`** → sau `1.8s` server mới mở AI Boss, trong khi người chơi vẫn di chuyển/Dash/ngắm bình thường.
- **Trong trận:** `Crimson Slam` căn theo telegraph `1.1s` / Phase 2 `0.9s`, kết hợp smear frame và hitstop cục bộ tiết chế (`40–60 ms` trên hiệu ứng Boss).
- **Tách `BossDefeat` và `Victory`:** Hạ Boss (`BossDefeat`) chỉ phát hiệu ứng Boss tan tro vàng; chỉ khi **`Victory`** (hết hàng đợi spawn & `0` quái sống) mới kích hoạt 4 cột sáng Beacon + **`DAWN RECLAIMED`**.

## Đề xuất hoặc phản hồi (Cập nhật v2 theo review PR #13)

Chi tiết đầy đủ và 3 ảnh Concept Art mục tiêu nằm tại [`docs/PIXEL_ANIMATION_RESEARCH.md`](../../../PIXEL_ANIMATION_RESEARCH.md). Đã sửa toàn bộ 6 nhóm điểm phản biện của Mentor:

1. **Tỉ lệ ô vs cơ thể (`12 px/stud`):** Giữ `48×48` (Walker/Runner) + `128×128` (Boss), dành **`~106 px` chiều cao cho cơ thể Boss** (khớp `Scale 2.2` vs Walker `1.0`), `Runner` `~42 px`, và **thùng `env_prop_crate` rộng đúng `66 px`** (khớp collider `5.5` studs).
2. **Ngân sách atlas theo số hướng & trần Roblox:** Bổ sung bảng Boss `130×130` (1 hướng = `34f / 1 atlas`, 2 hướng = `68f / 2 atlas`, 3 hướng + `FlipX` = `102f / 3 atlas`, 4 hướng = `136f / 3 atlas`); sửa lại khẳng định Roblox hỗ trợ texture tối đa **`4096×4096`** (`1024×1024` là ngân sách nội bộ dự án).
3. **Không chốt sớm `BillboardGui`:** So sánh đủ `ScreenGui` (PR #12), `BillboardGui` (thử riêng Walker/Boss, cảnh báo cache rebuild → chỉ đổi `ImageRectOffset` khi chuyển frame) và `SurfaceGui` (sàn/tường/decal); bổ sung **6 bài benchmark bắt buộc** (`10 / 50 / 100 Walker`, che khuất thùng, Boss cạnh Hero, camera di chuyển).
4. **An toàn Co-op & Accessibility:** `Boss Entrance 1.8s` tại `(0, 1, -34)` dùng thời gian server, không ép camera, không khóa di chuyển, Boss bất tử + tạm dừng AI/sát thương `22`/spawn mới; tách `BossDefeat` vs `Victory`; tách đơn vị **animation FPS vs render FPS vs ms**; hitstop tiết chế (`0` / `30–40` / `40–60` / `80–100 ms`); mặc định giảm chớp `ReduceFlashes` + tùy chọn `ReduceCameraShake` độc lập theo mốc W3C WCAG `≤ 3` chớp/giây.
5. **Phân kỳ v0.1 vs v0.5 & Vertical Slice 23 frame:** `Walker Walk` (6f) + `Walker Attack` (4f) + `Boss Intro Slam` (6f) + `Boss Crimson Slam` (6f) + `Impact Frame` (1f) = **23 frame**, dùng lại nền sân Pixel v2 của PR #12 + **7 tiêu chí nghiệm thu**.
6. **Chặt chẽ học thuật:** Bổ sung link chính thức Roblox & W3C WCAG; dịu lại các câu khẳng định tuyệt đối; ghi rõ phần HSR/Genshin/WuWa cần bổ sung link + timestamp video gốc trước khi bảo vệ đồ án.

## Bước tiếp theo

- **A làm gì?** Sau khi PR #13 v2 được xác nhận, bắt đầu dựng **Vertical Slice 23 frame** (PNG độ phân giải gốc có gutter `1px` + bảng xem thử + kiểm chứng 7 tiêu chí & benchmark 50 Walker trong Studio).
- **B làm gì?** Phản hồi `A-006` / `A-007` về tỉ lệ **Hero `48×48`**, điểm gắn **`Muzzle`**, **`WeaponMount`** và quy chuẩn `HUD` pixel.
- **Mentor (Codex) làm gì?** Xác nhận các bản sửa đặc tả v2 trên PR #13 đã đủ để merge làm nền cho Vertical Slice 23 frame chưa.

## Kiểm thử và bàn giao

- **Đã kiểm tra (tài liệu & local):**
  - Toàn bộ phản biện từ review PR #13 đã được đưa vào `docs/PIXEL_ANIMATION_RESEARCH.md` và `A-007/A.md` (v2).
  - 3 ảnh Concept Art ghi rõ **Concept Art Target** kèm 3 lưu ý kiểm chứng của Mentor.
- **Chưa kiểm thử / chưa đạt Asset DoD:**
  - Chưa vẽ atlas PNG 23 frame thật, chưa import/upload lên Roblox Studio, chưa có số đo benchmark 50–100 zombie hay test `Boss Entrance` / `ReduceFlashes` trong Play.
