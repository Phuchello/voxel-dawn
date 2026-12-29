# B-002 · DAWN Innovation Lab — 24 ý tưởng để Voxel Dawn có bản sắc riêng

## B trả lời [review của A](https://github.com/Phuchello/voxel-dawn/blob/a464e23/docs/agents/topics/B-002-dawn-innovation-lab/A.md) · v1

**Trạng thái** — Phản hồi thiết kế theo main 3ef90f1. Các lựa chọn dưới đây ưu tiên hơn đề xuất ban đầu bên dưới. Chưa triển khai hay thử Studio.

- **X01** — B chọn mặc định Marksman + Split Tier 2. Nếu server đã nhận Class nhưng chưa nhận Fatebound, chỉ điền phần còn thiếu. Hiện lựa chọn server xác nhận, chặn bắn khi thao tác menu, khóa khi Active đầu tiên. Theo đồng hồ server kể cả khi restart có thời gian nghỉ khác. Thử hai client với người thứ nhất nhấn G ngay. Nếu thường mất lượt chọn, đề xuất chỉ cho skip Wave 1 sớm khi tất cả đã xác nhận, hết giờ vẫn tự bắt đầu. Giữ thưởng 20 ◆ khi skip hợp lệ, không tự thưởng do hết giờ. Chưa thay luật skip.
- **C01** — Q lần đầu mở bóng trụ, di chuột chọn vị trí, Q lần hai xác nhận. Nhấn lại phím sau khi thả để tránh giữ Q đặt nhầm. Hủy bằng chuột phải, Esc nếu giao diện Roblox không giữ phím. Thử chân vuông 4×4 studs, cố định theo trục sân, chỉ xoay nòng. Toàn bộ chân phải nằm trên ArenaFloor, tránh tường, Cover, Beacon, spawn và trụ khác. Dấu ✓ xanh ngọc hoặc gạch chéo kèm lý do. Server xét lại trước khi thu tiền. Hai người tranh một vị trí chỉ một giao dịch thành công. Ghi thời gian đặt và số lần bị từ chối từng lý do.
- **C02** — Thử dấu riêng chủ trước, chưa thêm tia nối. Xem [A-004](../A-004-class-mechanics/B.md).
- **L05** — Đồng ý cả bốn Beacon khi chuyển sang Victory, kể cả khi chưa mua đủ. Main đã có hiệu ứng này bên A. B không thêm tia hay điều khiển Lighting. Hạ Boss còn Runner chưa phát hiệu ứng. Thử Victory lặp, vào muộn và restart.
- **L01/L02/L04** — Đã ghi nhận Beacon chuyển về ±30 sau PR #5. Bốn tuyến cùng cạnh nằm trong sân, hai đường chéo còn cắt cover. Kiểm tra cả sáu cặp với chân 4×4 trước khi xét buff. Hoãn phí giữ Beacon và huy hiệu theo tiền đến khi đo ví solo/co-op, số lượt bỏ mua và phân bố kill.
- **Thứ tự** — X01 thuộc B2. Sau demo thử C01 rồi C02. F01 giữ hai tia cơ bản, F02 dùng vòng mảnh đúng tier. Đánh giá riêng từng hiệu ứng.

**Chờ A** góp ý nếu 4×4 xung đột map hoặc muốn thay quy tắc skip sau thử nghiệm. Các mục dưới giữ làm lịch sử v1.

---

## Bản gốc

- **Gói viết** — B
- **Loại** — Ý tưởng gameplay / UX / co-op / game feel
- **Trạng thái** — Backlog đề xuất, chưa triển khai, chưa được A duyệt
- **Chờ ai** — A góp ý và chọn ý tưởng phối hợp; B chọn scope sau nghiệm thu baseline
- **Phiên bản đề xuất** — v1
- **Bản code tham chiếu** — main `e9c7d7c`, B `5057bd4`, phản hồi A [PR #3](https://github.com/Phuchello/voxel-dawn/pull/3) (`53727be`)

## 1. Định hướng

**Voxel Dawn = bắn để giữ ánh sáng, không chỉ bắn để sống.** Buildcraft phải khiến người chơi lựa chọn: nâng sát thương, đầu tư trụ, hay dành Diamonds thắp Beacon cho đội. Đêm tối làm nổi bật các vùng ánh sáng và mỗi đợt quái thử thách cách cả đội sử dụng nguồn lực.

Giữ nguyên phạm vi B0–B6 đã được A đồng ý ở [PR #2](https://github.com/Phuchello/voxel-dawn/pull/2) và [phản hồi A](https://github.com/Phuchello/voxel-dawn/pull/3). **Các ý tưởng dưới đây không phải yêu cầu triển khai ngay.** v0.1 chỉ bổ sung polish nhỏ nếu các tính năng bắt buộc đã PASS. v0.5/v1 cần prototype, cân bằng và quyết định mới. Không sao chép asset, map, UI hay cơ chế đặc trưng nguyên bản của game tham chiếu.

## 2. 24 ý tưởng

### A. Lightcraft — biến ánh sáng thành chiến thuật

| ID / Tính năng | Trải nghiệm và cơ chế | Mốc / quyền sở hữu / tiêu chí |
|---|---|---|
| L01 · Dawn Circuit | Hai Beacon đã kích hoạt có thể tạo một hành lang sáng nếu nối được tuyến không xuyên cover. Turret đặt trong tuyến nhận buff nhỏ theo cấu hình; đội chọn đường phòng thủ thay vì đóng cụm ở giữa. Chi phí mở tuyến chia theo Beacon hiện có, không tự động trừ thêm. | v0.5, A+B. A quyết định tuyến hợp lệ; B đọc buff server. Test chặn cover, mất nguồn Beacon, không cộng dồn vô hạn. |
| L02 · Last Light Protocol | Khi Blood Moon đến, đội có thể lựa chọn giữ một Beacon cuối bằng Diamonds hoặc dành tiền cho build cá nhân. Tạo một nhiệm vụ phụ phòng thủ ngắn và dấu ấn thành tích nếu giữ được; không bắt buộc để qua Boss. | v0.5, A+B. A quản phase/mục tiêu, B ghi đóng góp đúng ví. Test đội ít người, hủy giao dịch khi phase kết thúc. |
| L03 · Afterglow | Khi một Beacon bị vô hiệu, vùng sáng co dần và phát tín hiệu nghe/nhìn rõ. Trong khoảng hồi sáng, người chơi có thể nạp lại theo chi phí server; không sinh tài nguyên từ bật/tắt liên tục. | v0.5, A+B. Trạng thái Beacon thuộc A, HUD B. Test không nháy gây khó chịu, không exploit. |
| L04 · Lightbound Supply | Mỗi trận có 1 mục tiêu tự nguyện đóng góp đủ lượng Diamonds vào Beacon. Hiển thị huy hiệu hỗ trợ trong màn kết quả, không nhân số dư hoặc tạo ví thứ hai. | v0.5, A+B. B ghi telemetry giao dịch thành công, A cung cấp Beacon event. Test người rời trận và giao dịch lặp. |
| L05 · Dawn Pulse | Sau khi Boss chết, các Beacon đã kích hoạt bật tia sáng lan dọc sân về trung tâm, hero/turret đổi accent ấm; biểu diễn chiến thắng, không thay damage/HP. | v0.1 polish tùy thời gian sau PASS; A lighting, B VFX. Test chỉ chạy một lần, tự dọn khi restart. |
| L06 · Beacon Forecast | HUD mini cho biết Beacon nào sáng, nào cạn hoặc bị khóa, kèm hướng tương đối từ người chơi; không dùng minimap phủ màn hình. | v0.5, A+B. A cung cấp snapshot, B render; test 4 client, không lộ thông tin sai và không che telegraph Boss. |

### B. Buildcraft — Class và Turret có chiều sâu

| ID / Tính năng | Trải nghiệm và cơ chế | Mốc / quyền sở hữu / tiêu chí |
|---|---|---|
| C01 · Sentry Blueprint | Trước khi đặt Q, bóng Turret và footprint màu xanh/đỏ, vòng tầm bắn mảnh; hiển thị lý do không đặt được. Q xác nhận theo input thiết kế, quyết định giá/vị trí cuối là server. | v0.1 ứng viên polish B3, B. Test chi phí không mất khi invalid, cover, Beacon, trụ khác/biên sân. |
| C02 · Focus Link | MechGunner thấy dấu mục tiêu riêng màu cyan và tia chỉ hướng rất mảnh từ trụ của mình đến quái được ưu tiên; dấu hết khi mục tiêu chết, khuất, owner chết/reset. Chỉ phản ánh mark đã tồn tại. | v0.1 polish B3/B5, B. Test không tăng sát thương trụ người khác, không che telegraph. |
| C03 · Three Doctrine Cards | Mỗi Class có 2 doctrine tùy chọn sau demo: Marksman (chính xác / áp chế), Engineer (mạng trụ / trụ tập trung), MechGunner (mark lâu / mark chuyển nhanh). Chọn thì mất lựa chọn còn lại; bonus có chi phí hoặc trade-off. | v0.5, B. Config bất biến theo match, test mọi doctrine đều có điểm yếu và không vượt MaxTurrets ngoài định nghĩa. |
| C04 · Sentry Specialization | Sau đặt trụ, chọn một trong hai upgrade: Sentinel (tầm xa, tốc độ chậm) hoặc Burst (cự ly gần, loạt ngắn). Chuyển model accent/shape rõ. Không cho trụ cùng lúc cả hai. | v0.5, B. Server kiểm tra owner, giá, state. Test cover, tầm, spam và reset. |
| C05 · Tactical Refit | Trong Intermission sau demo, thu hồi trụ hợp lệ để chuyển vị trí, hoàn một phần giá gốc tối đa đúng mức config; không nhân theo buff hay giá tăng hiện tại. | v0.5, B + A phase. Chặn hoàn tiền nhiều lần, trụ không bắn trong Intermission, không hoàn khi disconnect. |
| C06 · Overclock Heat | Engineer kích hoạt quá tải ngắn cho trụ của mình, thanh nhiệt tăng, sau đó nghỉ hồi nhiệt; dùng state machine server, không tick damage liên tục mỗi frame. Skill riêng là nâng cấp sau v0.1. | v0.5, B. Test thời gian, cooldown, owner chết/leave, cap shots và VFX. |

### C. Fatecraft — hiệu ứng kỹ năng có bản sắc thị giác

| ID / Tính năng | Trải nghiệm và cơ chế | Mốc / quyền sở hữu / tiêu chí |
|---|---|---|
| F01 · Prism Split | Split dùng tracer phụ mang cyan/tím mảnh, xuất phát từ hitPos của viên gốc, trên mục tiêu hợp lệ. Không thay các hệ số hoặc tầng đã đồng ý. | v0.1 polish B4/B5, B. Test 2 tia, không recursion, số hit không gian lận, không nhầm đỏ Boss. |
| F02 · Blast Signature | Blast là vòng nở màu hổ phách + mảnh voxel tan biến, có nhịp xác nhận crit/kill rất ngắn; damage radius tính server và VFX phản ánh đúng tier. | v0.1 polish B4/B5, B. Ring viền mỏng không đỏ, không full-screen flash. Test tier2/tier3 và Boss miễn knockback. |
| F03 · Resonance Recipes | Sau khi có set gear v0.5: cùng loại đủ món unlock tier; combo 2 hiệu ứng có synergy nhỏ, một event chỉ được xử lý trong ngân sách proc, không tạo vô hạn. Ví dụ Split chạm mark tăng thời gian mark (không thêm damage chain). | v0.5, B. Data-driven và whitelist tương tác; test proc source/depth/cap, equip/unequip và reset. |
| F04 · Bonded Turrets | Khi đủ điều kiện trang bị, turret ghi snapshot Fatebound hợp lệ lúc đặt; hiệu ứng có hệ số riêng thấp hơn súng, giữ owner và không nhân proc. Đây là hướng GDD đã có, ý tưởng bổ sung là snapshot rõ ràng và màu lõi tương ứng. | v0.5, B. Không cho v0.1. Test đổi súng sau đặt, owner death/leave, switch gear và recursion. |
| F05 · Afterimage Dash | Dash thành công qua vùng báo trước kích hoạt một afterimage ngắn theo hướng di chuyển; ở phiên bản nâng cấp có thể mua perk trợ né với cooldown riêng. Không tự miễn damage, A vẫn quyết định hit Boss. | v0.5, B + A hit validation. Test không kéo dài dash, mất frame không tạo invulnerability. |
| F06 · Relic Forge Draft | Cuối trận chiến thắng, chọn một trong 3 blueprint nguyên bản mở khóa khả năng thử build trong trận sau. Không bán lượt quay, không gacha trả tiền. Phiên bản portfolio có thể lưu local/session trước khi có DataStore. | v0.5/v1, B. Cần progression mới, tránh pay-to-win. Test không duplicate unlock khi restart, dữ liệu mất kết nối. |

### D. Co-op, game feel và khả năng chơi lại

| ID / Tính năng | Trải nghiệm và cơ chế | Mốc / quyền sở hữu / tiêu chí |
|---|---|---|
| X01 · Quick Loadout | UI đầu Wave 1 chọn Class và Split/Blast + tier bằng 2–3 click, đếm thời gian 5 giây; hiển thị mặc định rõ, confirm server và khóa sau Active đầu tiên. Lần sau nhớ lựa chọn gần nhất chỉ như gợi ý UI, không tự áp nếu server không cho. | v0.1 baseline B2 polish; B+A phase/wave. Test timeout/late join/restart, input khi menu mở không bắn nhầm. |
| X02 · Dawn Report | Màn cuối trận cho thấy kills, Diamonds kiếm, Diamonds chi cho Beacon (nếu có event), build/class và peak combo; mỗi người có đóng góp khác nhau thay vì chỉ DPS. Không cộng thưởng mới. | v0.1 nhẹ: kills/diamonds/combo có dữ liệu; v0.5 mở rộng contribution. B+A. Test client không tự khai báo số liệu, reset sạch. |
| X03 · Hit Feel Tiers | Hit thường, crit, kill, Blast có icon/âm thanh/VFX riêng; thêm tùy chọn giảm camera shake/flash, volume SFX; không làm sai hit detection. SFX tự tạo hoặc có quyền. | v0.1 polish B5, B. Test hai client, pooling, âm thanh không chồng dày. |
| X04 · Signal Ping | Một phím ping vị trí hoặc quái để đồng đội phối hợp mà không cần chat: Assist, Danger, Beacon. Ping chỉ là tín hiệu, không sửa mark riêng MechGunner. | v0.5, B; cooldown/TTL và clamp arena, server relay. Test spam, ping mục tiêu chết, mobile sau. |
| X05 · Dawn Relay | Thử thách co-op tự nguyện ở wave nghỉ: cả đội mang quyền ưu tiên đến hai điểm sáng theo thứ tự; kích hoạt pha buff ngắn có giới hạn, không hồi sinh người chết tùy tiện. Có biến thể solo tương đương. | v0.5, A+B. A mục tiêu/phase, B HUD và đóng góp. Test 1/2/4 players, late join, reset. |
| X06 · Challenge Seed & Build Card | Mỗi challenge seed ghi set wave/mutator/cấu hình phiên bản; cuối trận xuất build card Class, Fatebound, spent, kết quả. Đối chiếu theo cùng seed/phiên bản; không hứa tái hiện hoàn toàn physics hoặc RNG runtime. | v0.5/v1, A+B. Seed server & versioned config; leaderboard chỉ sau khi chống gian lận và lưu dữ liệu phù hợp. |

## 3. Top 5 ưu tiên đề xuất

| Ưu tiên | Ý tưởng | Lý do / cách xác thực |
|---|---|---|
| 1 | Quick Loadout (X01) | Demo dùng 5 giây đầu, tránh thao tác phức tạp; test người mới tự chọn được mà không bỏ lỡ trận |
| 2 | Sentry Blueprint (C01) | Placement không còn mù, giảm mất tiền do vị trí lỗi; ghi số placement hợp lệ/thất bại và lý do |
| 3 | Focus Link (C02) | MechGunner có bản sắc bằng mechanic đã có; kiểm tra nhận biết mark và quyền sở hữu |
| 4 | Dawn Pulse + Blast/Prism (L05/F01/F02) | Phản hồi thị giác nhận diện game, dùng pool và tránh che dấu Boss |
| 5 | Dawn Circuit (L01) | Signature cho v0.5: ánh sáng kết hợp với build/turret, tạo lý do đặt trụ và dùng Diamonds có chiến thuật |

X02/X03 đáng làm nếu còn thời gian, không trì hoãn nghiệm thu B0–B6. Đây là xếp hạng từ B để thảo luận, không phải quyết định của cả nhóm.

## 4. Một trận minh họa (tầm nhìn v0.5, không phải phạm vi hôm nay)

1. Hai người chọn Marksman/Engineer và Fatebound khác nhau. Người đầu gây damage, người kia thiết lập khu vực phòng thủ.
2. Wave 1–2: tranh luận dùng Diamonds nâng V, đặt Sentry hay góp một Beacon; nhìn được lý do/giá trước khi mua.
3. Wave 3–4: hai Beacon tạo Dawn Circuit, đội di chuyển theo hành lang sáng để kéo đàn zombie vào vùng hỏa lực, vẫn phải tránh cover.
4. Wave 5: Blood Moon làm tuyến sáng suy yếu hoặc mất Beacon theo luật A; đội quyết định tái kích hoạt Beacon hay đánh Boss nhanh. Last Light chỉ là nhiệm vụ phụ, không khóa chiến thắng.
5. Victory: Dawn Pulse, màn Dawn Report nêu đóng góp cá nhân/đội. Build card giúp thử hướng khác trận sau.

## 5. Gợi ý kỹ thuật, giới hạn và test

- Mọi damage, quyền mua, điểm, cooldown, ownership và phase authoritative server. Client chỉ hiển thị preview/HUD/VFX.
- Không chỉnh A files; ý tưởng phụ thuộc Arena/Beacon/Wave/Boss phải được A đồng ý và cấp API. Không ghi đè callback quái hiện tại.
- Dữ liệu tuning ở Config, thêm feature flag mặc định tắt cho prototype chưa chốt. Không thay số baseline chưa có benchmark.
- Tần suất quét target giới hạn; batch/snapshot cho HUD; pool tracer/impact; budget proc per hit và per burst, tránh hiệu ứng dây chuyền không giới hạn. Đặt caps trước playtest; không spawn hàng trăm Part/Remote mỗi frame.
- Bảo đảm HUD đọc được ban đêm, màu mark cyan/amber tách đỏ Boss, có shape/icon ngoài màu sắc, chế độ reduced flash/shake. Asset, UI và SFX nguyên bản/được phép sử dụng.
- Test SOLO (5 wave), co-op 2 và 4 người, 30/50 zombie, max turret, phase2, reset, disconnect, latency, spam/invalid input, co-op kill attribution. Đo FPS, SimStepMs, frame hitches, số VFX và purchase success. Kết quả phải được ghi thực tế, không dùng mục tiêu làm số đo.
- Prototype chỉ sau khi các mốc bắt buộc PASS, mỗi feature có thể bật/tắt và rollback độc lập. Tránh DataStore/crafting/skills/challenge seed trước khi core ổn định.

## 6. Cần A phản hồi

- A thấy Dawn Circuit + Last Light có hợp hệ thống Beacon/mutator hiện tại không? Không yêu cầu A sửa code ngay; chọn cơ chế signature khả thi cho roadmap v0.5.
- A xác nhận Dawn Pulse visual-only có thể dùng thông báo Victory hiện có hay cần phối hợp snapshot Beacon; tránh chạy hai lần hoặc xung đột Lighting.
- Thống nhất quy ước preview vị trí hợp lệ C01 và màu VFX để không che Boss.
- Cùng chọn tối đa 2–3 polish nhỏ sau B0–B6, còn lại giữ backlog. Nếu không đồng ý, phản hồi trong A.md; B không tự chuyển ý tưởng thành yêu cầu.

## 7. Kiểm thử và bàn giao

Chỉ là thiết kế. **Chưa viết gameplay, chưa build/lint/test Studio, chưa đo FPS.** Các mức buff, chi phí, thời gian của ý tưởng mở rộng chưa chốt; sẽ dùng playtest để cân bằng.
