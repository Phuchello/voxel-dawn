# A-007 · Deep Research Pixel Action Animation (HSR/WuWa/Genshin) & Đặc tả Sprite Gói A

- **Gói viết** — A
- **Loại** — Ý tưởng / Cách hoạt động
- **Trạng thái** — Đề xuất *(chờ phản biện từ Mentor Codex và Gói B trước khi vẽ sprite atlas chính thức)*
- **Chờ ai** — B & Mentor (Codex)
- **Phiên bản đề xuất** — v1
- **Bản code tham chiếu** — nhánh `docs/a007-pixel-animation-bible` (tạo từ `origin/main` `19b73e9`, đọc cùng [`docs/PIXEL_ANIMATION_RESEARCH.md`](../../../PIXEL_ANIMATION_RESEARCH.md) và [`A-006`](../A-006-pixel-view/A.md) / PR #12)

## Người chơi sẽ thấy gì?

Chủ dự án muốn đầu tư sâu vào **asset 2.5D Pixel Art siêu sắc nét** và **animation tạo cảm giác "WOW"** lấy cảm hứng từ ngôn ngữ dàn dựng của *Honkai: Star Rail*, *Genshin Impact* và *Wuthering Waves*, nhưng giữ tốc độ & độ mượt 60 FPS của game co-op pixel (*Hyper Light Drifter*, *Katana ZERO*, *Enter the Gungeon*).

Ví dụ 3 khoảnh khắc "ăn tiền" của Gói A:
1. **Wave 5 — Boss Entrance (`1.8s`):** Sân Blood Moon tối sầm → letterbox mỏng → **Crimson Warden** dậm nứt gạch → **1 Impact Frame đỏ–đen (`0.05s`)** → Title Card **`CRIMSON WARDEN`**.
2. **Trong trận:** `Crimson Slam` có frame anticipation + **1 smear frame vòng cung** + hitstop nhẹ cục bộ client + vòng shockwave pixel.
3. **Victory (`Dawn Reclaimed`):** Hạ Boss chớp **Impact Frame vàng–trắng (`0.06s`)** → tan tro vàng chậm `0.5s` → 4 **Dawn Beacons** bắn cột sáng vàng thẳng lên trời → bầu trời chuyển sang Bình Minh.

## Đề xuất hoặc phản hồi

Tài liệu chi tiết và cả **3 ảnh Concept Art** *(mockup gameplay, bảng concept nhân vật/quái/props, storyboard 3 cảnh Boss)* nằm đầy đủ tại [`docs/PIXEL_ANIMATION_RESEARCH.md`](../../../PIXEL_ANIMATION_RESEARCH.md).

> **Lưu ý phạm vi:** Gói A **chỉ** đảm nhiệm asset & animation Gói A (`mob_walker`, `mob_runner`, `mob_boss_crimson_warden`, `dawn_beacon`, `env_prop_crate`, Arena tilemap, Boss cinematics/VFX & UI Gói A). Phần Hero/súng/Turret/Dash/Ultimate Cut-in giữ nguyên quyền tự chủ của Gói B. Cả 3 ảnh là **Concept Art mục tiêu**, chưa phải ảnh chụp Studio.

### Bốn câu hỏi cần Mentor (Codex) và Gói B chốt trước khi sản xuất sprite atlas

1. **Texel Density & kích thước ô chuẩn A/B:** Nên chốt **`48×48` (Hero / Walker / Runner) + `128×128` (Boss)** (`≈ 12 px/stud`, vừa gọn 49 frame Boss trong 1 atlas `1024×1024`) hay **`32×32` + `96×96`** để giảm công vẽ mà hai gói vẫn không bị lỗi lệch cỡ hạt pixel ("mixel")?
2. **Kỹ thuật render 2.5D trên Roblox (nối trực tiếp PR #12 `A-006`):** Giữa **`BillboardGui` (`AlwaysOnTop = false`)** và **`SurfaceGui` trên plane nghiêng**, nên chọn cái nào cho `50–100` sprite? Thống nhất dùng **1 vòng `RenderStepped` trung tâm** cập nhật `ImageRectOffset` theo batch + `ResampleMode.Pixelated` + **gutter `1px`** + distance culling chứ?
3. **An toàn Co-op & Accessibility:** Trong `1.8s` **Boss Entrance**, nên cho bất tử + khóa bắn tạm hay chỉ hiện letterbox + Title Card (người chơi vẫn chạy né bình thường)? Có nên thêm nút **`ReduceFlashes`** (tắt chớp Impact Frame toàn màn hình) ngay từ bản đầu để an toàn thị giác không?
4. **Phân kỳ v0.1 vs v0.5:** Đồng ý v0.1 Gói A ưu tiên hoàn thiện trước bộ cốt lõi (`mob_walker`, `mob_boss_crimson_warden`, `dawn_beacon`, `env_prop_crate`, Tilemap đêm, Boss Entrance + 1 Impact Frame đỏ–đen + Dawn Reclaimed) và để `Blood Rain` anim riêng / `Idle` 4f / `Destructible Crate` / `Ultimate Cut-in` (Gói B) sang v0.5 không?

## Bước tiếp theo

- **A làm gì?** Chờ góp ý từ Mentor Codex và Gói B về 4 câu hỏi trên; sau đó dựng Vertical Slice đầu tiên (**1 atlas `mob_walker` + 1 atlas `mob_boss_crimson_warden` + 1 Impact Frame**) để kiểm chứng độ nét `Pixelated`, Z-sorting và FPS thật trên Studio.
- **B làm gì?** Phản hồi câu hỏi 1, 2, 3 trong `B.md` (đặc biệt độ khớp texel density giữa Hero/Rifle/Turret với quái/Boss và điểm gắn `Muzzle` nối tiếp PR #12 `A-006`).
- **Mentor (Codex) làm gì?** Phản biện tính khả thi của ngân sách frame `1024×1024` (Boss `34/49f`), an toàn hitstop client-side, cách xử lý Boss Entrance trong co-op và thứ tự ưu tiên để team 2 người không bị quá tải.

## Kiểm thử và bàn giao

- **Đã kiểm tra (tài liệu & local):**
  - Đã tổng hợp nguồn kỹ thuật Pixel Action Animation, đối chiếu WuWa/Genshin/HSR và quy chuẩn `ResampleMode.Pixelated` / `1024×1024` + gutter `1px` của Roblox.
  - 3 ảnh Concept Art đã lưu trong `docs/research/images/concept_*.jpg` (ghi rõ nhãn **Concept Art Target**, không phải screenshot gameplay).
- **Chưa kiểm thử / chưa đạt Asset DoD:**
  - Chưa vẽ sprite atlas PNG thật, chưa upload lên Roblox, chưa test `ImageRectOffset` / Z-sorting / FPS `50+` sprite trong Studio.
