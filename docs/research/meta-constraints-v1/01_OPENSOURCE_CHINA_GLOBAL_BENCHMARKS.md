# 01 — Nghiên cứu Game Mã Nguồn Mở & Thương Mại (Trung Quốc, Quốc tế, Việt Nam)

> **Dữ liệu có cấu trúc:** Xem toàn bộ danh mục máy đọc tại [data/opensource_benchmarks.json](data/opensource_benchmarks.json).
> Mỗi mục dưới đây tách bạch rõ **repo mã nguồn mở (`open_source`)** và **tài liệu phân tích game thương mại (`commercial_reference`)** để bảo đảm minh bạch khi bảo vệ đồ án.

---

## 1. Mã nguồn mở Quốc tế (kiến trúc, hiệu năng & framing)

| Dự án / Repo | Công nghệ & Giấy phép | Bài học cốt lõi cho Voxel Dawn | Thứ KHÔNG bê nguyên |
| --- | --- | --- | --- |
| [00-Evan/shattered-pixel-dungeon](https://github.com/00-Evan/shattered-pixel-dungeon) | Java / LibGDX · **GPL-3.0** · ~7,000+ stars | Lưới ô cực sạch, áp lực tài nguyên từng phòng, buồng Boss cô lập có silhouette & telegraph rõ | Nhịp đánh theo lượt & icon 16×16 quá nhỏ dưới đám đông 40 quái |
| [Anuken/Mindustry](https://github.com/Anuken/Mindustry) | Java / LibGDX (fork) · **GPL-3.0** · ~30,300+ stars | Phòng thủ theo wave dựa vào nút thắt không gian & bán kính phủ trụ; tách mô phỏng cốt lõi khỏi render | Hệ thống băng chuyền hậu cần phức tạp trong trận co-op ngắn 5 wave |
| [Orama-Interactive/Pixelorama](https://github.com/Orama-Interactive/Pixelorama) | Godot / GDScript · **MIT** *(đã cài sẵn)* | Chỉnh sửa theo bảng màu đánh chỉ mục (indexed palette) & onion-skin từng frame giữ liền viền | Dán ảnh AI mờ/loang thẳng vào atlas không qua quantize & despeckle |
| [Roo-Roo-Roo/survivors-roguelike-kit](https://github.com/Roo-Roo-Roo/survivors-roguelike-kit) | Unity 2D *(cựu kit thương mại mở nguồn)* | Tách cấu hình bảng wave khỏi dữ liệu nâng cấp & màn chọn nhân vật gọn | Lối chơi đi bộ thụ động thiếu kỹ năng chọn vị trí |
| [statico/godot-roguelike-example](https://github.com/statico/godot-roguelike-example) | Godot 4 | Cô lập phòng theo BSP & cây hành vi AI rõ trạng thái | Sinh hầm ngục ngẫu nhiên nhiều tầng quá tầm Demo v0.2 |
| [toarch7/nt-recreated-public](https://github.com/toarch7/nt-recreated-public) | GML / Node.js *(chỉ tham khảo mã, BYO assets)* | Camera nghiêng 30–50% theo chuột (*cursor-lead*), micro-juice kiểu Vlambeer (*hitstop, flash trắng, vỏ đạn, rung nhẹ*) | Tuyệt đối không dùng/sao chép asset gốc của *Nuclear Throne* |
| [BrotatoMods/Brotato-ContentLoader](https://github.com/BrotatoMods/Brotato-ContentLoader) | Godot GDScript · cộng đồng mod (100–1,800+ stars) | Khai báo vũ khí/item bằng dictionary +/- *trade-off* rõ; sân cố định `2000×1500` tối ưu *kiting* 360° | Mặt đất phẳng trơn thiếu câu chuyện môi trường |

---

## 2. Mã nguồn mở Trung Quốc (GitHub & Gitee — nhịp wave & *Soul Knight* loop)

| Dự án / Repo | Nền tảng | Bài học thiết kế |
| --- | --- | --- |
| [SSC-STUDIO/Rustgrave](https://github.com/SSC-STUDIO/Rustgrave) | GitHub · Godot 4 | Survival arena 2D phong cách hóa kiểu *Brotato × Vampire Survivors*, nhịp leo thang đám đông chặt và phản hồi hạt rõ |
| [Mocas-12/no-survivor-game](https://github.com/Mocas-12/no-survivor-game) | GitHub · Godot 4 / HTML5 | Vòng lặp sinh tồn gọn trong 1 khung hình trình duyệt: farm ngọc EXP → tiến hóa build ngay trong trận |
| [huyanjueluowei/SoulKnight](https://github.com/huyanjueluowei/SoulKnight) · [Final-Knight-](https://github.com/GAMECREATOR1010/Final-Knight-) · [WHU-HZY/Soul_Knight](https://github.com/WHU-HZY/Soul_Knight) | GitHub · Unity / C++ | Đổi 2 vũ khí + kỹ năng chủ động hồi chiêu; phòng chữ nhật có tường bao kín & cột che trong phòng; tách rõ màu đạn mình vs đạn đỏ quái |
| [arover77/instfun-game-pixel-zombie-survival](https://gitee.com/arover77/instfun-game-pixel-zombie-survival) | Gitee · H5 / Canvas | Sinh tồn zombie pixel ban đêm: cân bằng tài nguyên sửa **barricade** vs **nâng súng** ngay trong trận |

---

## 3. "Tinh hoa" thiết kế từ 5 game Roguelite Trung Quốc (phân tích thương mại)

> Lưu ý: đây là **tài liệu phân tích cơ chế (`commercial_reference`)** được cộng đồng dev Trung Quốc (*Indienova, Zhihu, Bilibili*) mổ xẻ sâu — Voxel Dawn chỉ học **cơ chế & nguyên lý**, tuyệt đối không sao chép code/art.

1. ***Warm Snow* (暖雪 — BadMudStudio) — Đỉnh cao ràng buộc ô gắn (4-Slot Relic Binding):**
   - Mỗi *Thánh vật* khi gắn vào 1 trong 4 ô (**Core / Power / Agility / Efficacy**) sẽ biến đổi thành **4 hành vi hoàn toàn khác nhau**. Cùng một món đồ, đổi ô là đổi lối chơi → bùng nổ chiều sâu mà không cần vẽ hàng trăm item rác.
   - *Đề xuất cho Voxel Dawn:* Rút gọn thành **3-Slot Eclipse Seal Binding** (`Weapon / Dash / Beacon-Turret`) cho 4 `Fatebounds` sẵn có → **`12` biến thể lối chơi thực sự**.
2. ***Soul Knight* & *Soul Knight Prequel* (元气骑士 — ChillyRoom) — Phòng gọn `15×15` & Hybrid Class:**
   - Phòng chữ nhật tường bao kín ép người chơi đọc đạn và dùng cột che; kết hợp *Dual-Class → Hybrid Class* và bộ kích hoạt *Fatebound* (`1/3`, `2/3`, `3/3`).
3. ***Otherworld Legends* (战魂铭人 — ChillyRoom) — Cảm giác va chạm 2.5D Pixel (*顿帧*):**
   - Đánh mạnh ở **khựng frame (*hitstop*) cực chuẩn, dư ảnh ngắn, đồng bộ âm thanh** và công thức ghép đồ ẩn trong sân hẹp khiến từng cú né đều mang tính đối kháng.
4. ***Magicraft* (魔法工艺 — Wave Game) — Chuỗi kích hoạt logic & tận dụng địa hình:**
   - Phép thuật chạy theo chuỗi nhân quả (`Bắn → Tách → Biến đổi → Nổ`), đồng thời **tường và cột tham gia trực tiếp vào cơ chế** (dội đạn, nghẽn luồng).
   - *Đề xuất cho Voxel Dawn:* Cột `TallSunPillar` phải **chặn cầu lửa Pilgrim và làm Boss `Charge` bị choáng khi húc trúng**; rào thấp `LowReliquaryBarricade` cho đạn người chơi bắn xuyên nhưng làm chậm Sói.
5. ***Gunfire Reborn* (枪火重生 — Duoyi) — Tam giác phối hợp Co-op:**
   - Sức mạnh đến từ 3 tầng nhân với nhau (*Ascension × Scroll × Gemini Weapon*) cùng phản ứng nguyên tố khuyến khích đồng đội **đánh dấu → kích nổ**.
   - *Đề xuất cho Voxel Dawn:* `Solar Brand` + `Detonate` kết nối `Marksman / MechGunner / Engineer`.

---

## 4. Tinh hoa thiết kế game Âu/Mỹ (`commercial_reference` — Kỷ luật không gian & Push–Pull)

Nếu game **Trung Quốc** mạnh nhất ở **độ sướng khi build nổ combo**, thì game **Âu/Mỹ** mạnh nhất ở **kỷ luật không gian chặt, vòng lặp ép chấp nhận rủi ro (*push–pull*) và độ sắc của từng phản hồi nhỏ**:

| Game | Triết lý ràng buộc cốt lõi | Bài học áp thẳng cho Voxel Dawn |
| --- | --- | --- |
| ***Hades*** (Supergiant) | Khóa 4 ô cố định (*Attack / Special / Dash / Cast*) + *Privileged Status* (chỉ nhân mạnh dmg khi mục tiêu dính **2 trạng thái khác nhau**) + *Duo Boons* | Móc nối trực tiếp `Solar Brand` + `Detonate` giữa 2 nguồn khác nhau thay vì spam 1 nút |
| ***Dead Cells*** (Motion Twin) | Ràng buộc **3 màu chỉ số** (*Brutality / Tactics / Survival*) — nâng dàn trải là thua; vũ khí nhân dmg theo trạng thái (`+60%` lên mục tiêu chảy máu/độc) | Ép người chơi chọn hướng build rõ & *trade-off* cứng theo từng Class |
| ***Tiny Rogues*** (RubyDev) | Micro-arena khóa gọn **1 màn hình** dày đạn + mạng lưới passive/on-hit sâu kiểu ARPG | Không có chỗ chạy vòng tròn mãi → buộc *micro-dodge* và chọn *Eclipse Seal* hợp tình huống |
| ***Hyper Light Drifter*** (Heart Machine) | **Chém cận chiến mới hồi đạn súng** (*push–pull resource loop*) + đa dash có cái giá rõ | Muốn nạp nhanh/kích hoạt Turret mạnh phải chấp nhận rủi ro (vd: *Active Reload* chuẩn nhịp, đứng trong Beacon sáng) |

---

## 5. Nền móng thư viện Roblox Luau mã nguồn mở (MIT — dùng trực tiếp, không viết từ số 0)

> **Lưu ý pháp lý & kỹ thuật:** Không bê code Java / Godot / Unity (nhất là **GPL-3.0** như *Mindustry* / *Shattered Pixel Dungeon*) sang Roblox Luau. Thay vào đó, **giữ nguyên khung Voxel Dawn hiện có** (`main` + `PR #30`: đã chạy 40 quái ở `59.9 FPS`) và **cắm chọn lọc** các module **MIT** chuẩn dưới đây vào `src/shared/Vendor/` (hoặc Wally) sau khi thống nhất với Gói B & Mentor:

| Thư viện Luau | Giấy phép & Ưu tiên | Thay thế / bổ sung cho phần nào trong Voxel Dawn? | Lợi ích thực tế |
| --- | --- | --- | --- |
| [Sleitnick/RbxUtil](https://github.com/Sleitnick/RbxUtil) (`Trove`, `Signal`, `Spring`) | **MIT** · *Khuyên dùng v0.2* | Dọn rác Wave/VFX/callback & nội suy camera/HUD | `Trove` chặn triệt để leak connection/đạn khi Restart; `Spring` mượt hơn `Lerp` thô |
| [Sleitnick/RBXCameraShaker](https://github.com/Sleitnick/RBXCameraShaker) | **MIT** · *Khuyên dùng v0.2* | Thay công thức rung đơn trong `TopDownCamera.luau` | Xếp lớp rung (*micro-punch* súng, *impact* Boss Slam, *rumble* Blood Rain) ăn khớp với `ReduceCameraShake` |
| [EtiTheSpirit/FastCastRedux](https://github.com/EtiTheSpirit/FastCastRedux) | **MIT** · *Tùy chọn v0.2+* | Đạn xuyên, đạn dội cột, cầu lửa Pilgrim phức tạp | Pipeline đạn raycast + pierce/bounce có sẵn, khỏi tự viết vật lý đạn |
| [MadStudioRoblox/ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) | **MIT** · *Cho Sảnh Ember Camp* | Lưu Boss Card, Class, trang bị & Dawn Shards | Chuẩn DataStore có *session-locking* chống mất/nhân bản đồ co-op |
| [Ukendio/jecs](https://github.com/Ukendio/jecs) | **MIT** · *Chưa cần gấp (v0.5+)* | ECS hiệu năng cao cho Luau | Chỉ cân nhắc nếu mở lên `100+` quái + nhiều buff/debuff phức tạp |

---

## 6. Bối cảnh Việt Nam & lý thuyết Micro-Juice Quốc tế

- **Hệ sinh thái mã nguồn mở Việt Nam:** Các repo công khai (VD: [greenraygames/vietquoctruyenky](https://github.com/greenraygames/vietquoctruyenky), [ndt08075-a11y/Free-Source-Game-Collection](https://github.com/ndt08075-a11y/Free-Source-Game-Collection)) chủ yếu chia sẻ kiến trúc frontend/H5 học tập; phần lớn indie thương mại VN đóng mã nguồn. **Lợi thế khác biệt lớn nhất của Voxel Dawn** trước biển game pixel fantasy AI đại trà là **chất liệu văn hóa Đông Sơn** (hoa văn trống đồng, nghi lễ phong ấn Khai Minh, bi kịch Bình Minh chảy máu).
- **Lý thuyết Game Feel (*The Art of Screenshake* — Jan Willem Nijman, Vlambeer):** Chi tiết nhỏ tạo cảm giác "đã tay": *camera lead* theo chuột, *hitstop* tiết chế (chỉ sprite/hiệu ứng, không khóa input), chớp trắng giữ nguyên viền đen, vỏ đạn văng, rung micro giảm dần — tất cả kết hợp với không gian **chật đủ để tạo áp lực**.

---

## 7. Kết luận nghiên cứu (Phân biệt nguồn thật vs Đề xuất)

- **Đã xác minh từ nguồn:** kích thước phòng *Isaac* (`13×7`), *Soul Knight* (`15×15` base editor), *Brotato* (`2000×1500` units, `Old` thu còn `~67%`), cơ chế 4 ô *Warm Snow*, tam giác co-op *Gunfire Reborn*, hitstop 2.5D *Otherworld Legends*, mô hình *push–pull* / *slot lock* (*Hades*, *Dead Cells*, *Tiny Rogues*, *Hyper Light Drifter*), kiến trúc phòng/cột *Mindustry* & *Shattered Pixel Dungeon*, và 5 thư viện Luau **MIT** sẵn sàng tích hợp.
- **Đề xuất riêng của Voxel Dawn (cần duyệt tại `A-014`):** nén sân `96×96 → 64×64` (thu `52×52` ở Blood Moon), đưa 4 Beacon vào `(±18, ±18)`, `3-Slot Eclipse Seal Binding`, *trade-off* cứng từng Class, **5 cổng chống AI-slop**, và cắm chọn lọc `RbxUtil` (`Trove` + `Spring`) + `RBXCameraShaker` (+ `ProfileStore` cho sảnh).
