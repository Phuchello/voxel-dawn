# B-001 · Kế hoạch triển khai Gói B — Player & Build Systems (Demo v0.1)

- **Gói viết** — B
- **Loại** — Ý tưởng / kế hoạch thiết kế và triển khai
- **Trạng thái** — Đã thống nhất lộ trình B0–B6; chưa triển khai, chưa kiểm thử
- **Chờ ai** — B bắt đầu B0/B1; A cung cấp API tích hợp đã chốt
- **Phiên bản đề xuất** — v1
- **Bản code tham chiếu** — `e9c7d7c`
- **Nhánh** — `feat/turret-build`

## Tóm tắt quyết định đã chốt (PR #3, 53727be)

A đã đồng ý lộ trình B0–B6 trong [phản hồi B-001](https://github.com/Phuchello/voxel-dawn/blob/53727bebf33bd175b52b1deb84e64857f9a3f8f0/docs/agents/topics/B-001-player-build-plan/A.md). B xác nhận cùng phương án:
- C tăng HP tối đa và hiện tại +20; V cộng 15% base damage mỗi cấp; Z chỉ nhân kill reward cá nhân. Giữ nâng cấp khi hồi sinh, reset trận.
- Chọn Class và Fatebound/tier trực tiếp trong 5 giây nghỉ đầu Wave1; Marksman mặc định nếu bỏ qua/late join, khóa lựa chọn sau Active lần đầu cho đến trận mới; không lobby/cây skill/active skill riêng trong demo.
- A cung cấp GetPhase, GetCurrentWave, ApplyKnockback theo [A-001](../A-001-diamonds/B.md) và [A-002](../A-002-combat/B.md). Các API này chưa có trên main. B nối callback server sau khi ghép, dùng mock phase trong test B1; không đổi chữ ký đơn phương.
- B0/B1 có thể bắt đầu. PR gameplay sẽ tách khỏi PR tài liệu; không coi PR #3 đã merge khi còn open.

**Backlog ý tưởng mới**: [B-002 · Dawn Innovation Lab — 24 ý tưởng](../B-002-dawn-innovation-lab/B.md). Không mở rộng phạm vi B0–B6 đã chốt; chỉ chọn polish nhỏ sau baseline PASS và đưa feature lớn vào v0.5/v1 nếu A đồng ý.

Phần dưới giữ lịch sử kế hoạch v1; trường nào còn ghi "cần A phản hồi" đã được giải quyết trong tóm tắt này và hai chủ đề liên quan trừ giá/tuning và test thật.

## 1. Người chơi sẽ thấy gì?

Người chơi chọn Marksman, Engineer hoặc MechGunner, bắn zombie, thu Diamonds, nâng cấp HP/Damage/thu nhập và đặt Sentry Turret. Split/Blast tạo các build chiến đấu khác nhau. Điểm nhận diện Voxel Dawn vẫn là sinh tồn đêm, Blood Moon và giành lại bình minh; thiết kế asset/HUD nguyên bản.

## 2. Hiện trạng repo

Đọc [Collaboration](../../../COLLABORATION.md), [GDD](../../../GDD.md), [Architecture](../../../ARCHITECTURE.md), [Asset Pipeline](../../../ASSET_PIPELINE.md) và code server/client:

- Có Camera, Dash, Auto-Fire, Rifle/Shotgun, Diamonds/Combo, Wave 1–5, Game Over/Restart; A1 Separation/Boss A2 có code.
- Có config 3 Class, 4 Fatebound (2 bật cho demo), VoxelAssetRegistry và placeholder Hero/Gun/Turret; chưa có chức năng BUY/Turret/Class selection/Fatebound đang hoạt động.
- assets/models, textures, ui còn placeholder .gitkeep trên bản tham chiếu. Không suy ra tình trạng asset riêng trong Studio.
- Chưa chạy build/lint/Studio trong phiên đọc repo này; không đánh dấu các tính năng mới là hoàn thành.

## 3. Roadmap và tiêu chí nghiệm thu

| Mốc | Phạm vi | Tiêu chí |
|---|---|---|
| B0 | Toolchain, branch, baseline | Rojo build, StyLua/Selene và Studio Play ghi log thật |
| B1 | Diamonds + nâng cấp C/V/Z | HP +20, Damage +15%, Diamond Boost tăng tiền kill; giá tăng theo cấp; server xác thực; UI số dư và cấp nhất quán |
| B2 | 3 Class | Chọn class trước trận, rig và mount đúng; Damage/FireRate/Reload/Crit/Health/Turret modifiers từ config; MechGunner mark theo chủ |
| B3 | Sentry Q | Kiểm tra vị trí/giá/cooldown/MaxTurrets server; chọn mục tiêu không bị cover chặn; damage và thưởng đúng owner; dọn khi reset |
| B4 | Split và Blast | Dùng toàn bộ config tier; không đệ quy, không cộng thưởng trùng; hiệu ứng sync; Tier3 knockback cần API A |
| B5 | Asset + UI/VFX/SFX | Sáu model Blockbench gốc, texture và HUD icon; đúng Asset DoD; dùng placeholder trong lúc chờ |
| B6 | Tích hợp | Solo, co-op 2 players, Boss Wave 5, reset, spam remote, benchmark; PR code độc lập sau PR tài liệu |

## 4. Gameplay đề xuất

### Upgrades

C = MaxHP +20 (đề xuất tăng HP hiện tại tương ứng, không hồi đầy), V = +15% Damage (đề xuất cộng dồn theo cấp trên base damage), Z = Diamond Boost. Các mức giá, cap, hệ số Z là tuning chưa chốt; đặt trong config và playtest cùng chi phí Beacon. Giữ nâng cấp qua hồi sinh giữa wave, reset khi trận mới. Không gửi yêu cầu mua với giá do client quyết định.

### Class

Giữ các thông số trong Classes.luau:
- Marksman: damage ×1.22, fire rate ×1.08, reload speed ×1.25, crit +0.12, max 1 turret.
- Engineer: turret damage ×1.4, max 3, cooldown ×0.85, max HP +20.
- MechGunner: damage ×1.08, turret ×1.18, max 2, bonus turret 35% lên mục tiêu chủ trụ mark; các modifier khác lấy nguyên config.
- Đề xuất chọn trực tiếp một trong ba trước trận demo, không build cây kỹ năng/ghép class phức tạp ở v0.1. Cần phối hợp thời gian chọn vì WaveService hiện có intermission đầu 5 giây; A xác nhận có chỉnh flow lobby hay chỉ dùng menu nhanh/default Marksman. Không cho đổi Class giữa Active nhằm tránh reset/hồi máu/lách giới hạn turret. Skill active riêng chưa chốt phạm vi.

### Turret và Fatebound

Raycast server, VFX pooled client, giới hạn tần suất target. Sentry đặt ở vị trí hợp lệ trong Arena, không đè cover/Beacon; chủ trụ nhận kill reward và combo. Không đưa Bonded Turrets v0.5 vào demo.

- Split Tier2: 2 tia phụ 45%; Tier3: 2 tia phụ 75%, xuyên thêm 1 mục tiêu; không tự tách.
- Blast Tier2: bán kính 8, damage 60%; Tier3: bán kính 12, damage 95%, knockback theo config; trigger kill/crit, ngăn chain vô hạn.
- Chưa có hệ thống trang bị thật; đề xuất chọn Fatebound/tier phiên bản demo (không coi là hệ thống set gear hoàn chỉnh), giữ đường mở rộng tiers 2/3 piece.

## 5. Asset và HUD

Định hướng hình ảnh nguyên bản: voxel sci-fi apocalypse, khối rõ từ góc nhìn 2.5D, kim loại tối với accent màu nhận diện class; tránh trùng màu telegraph đỏ của Boss. Giữ tông phù hợp Night/Blood Moon/Dawn của A.

| Asset | Định hướng | Hợp đồng model |
|---|---|---|
| hero_marksman | Hood/kính cyan, silhouette nhẹ | Root + WeaponMount |
| hero_engineer | Mũ bảo hộ, balo năng lượng, accent cam | Root + WeaponMount |
| hero_mech_gunner | Giáp vai cơ khí, lõi ngực, silhouette nặng | Root + WeaponMount |
| wpn_voxel_rifle | Thân kim loại tối, accent cyan | Body + Muzzle |
| wpn_pixel_shotgun | Silhouette nòng lớn, accent đồng/cam | Body + Muzzle |
| turret_sentry | Chân đế chắc, nòng xoay, sensor rõ | Root + Muzzle |

Mọi model mặt trước -Z, theo stud/tris trong ASSET_PIPELINE (Hero cao 4.8–5.2; vũ khí dài 2.2–3.5; Turret cao 3.2–4.0). Lưu .bbmodel trong assets/models/, .png trong assets/textures/ và assets/ui/. Import vào ReplicatedStorage/Assets/{Heroes,Weapons,Turrets}; kiểm tra PrimaryPart/mount, weld, collision, đúng tỷ lệ và Play trong Studio. Rojo không map Workspace/Lighting/Assets; không đè place của A. HUD theo bố cục gọn, ưu tiên số dư, HP/weapon, class, status tier và cost/cooldown; không che vòng Boss.

## 6. Ranh giới file và kiến trúc đề xuất

- **B sở hữu hiện có:** WeaponService, CharacterAppearanceService, CombatHUD, CombatVFX, WeaponController, TopDownCamera, Weapons/Classes/Fatebounds config.
- **B tạo mới dự kiến:** server BuildService, TurretService, FateboundService; client BuildController, ClassSelectionHUD; shared Upgrades/Turrets config. Tên có thể tinh giản sau khi triển khai để tránh trùng logic.
- **Dùng chung:** chỉ append/minimal ở init.server, init.client, Remotes, GameConfig, VoxelAssetRegistry khi cần; đối chiếu main trước PR. Remotes.GetEvent tạo event động, không nhất thiết sửa helper.
- **Không sửa file A:** DummyTargetService, WaveService, BossService, ArenaBootstrap, BossHUD/Telegraph và Enemies config.

B tái sử dụng `ApplyDamage` và giữ ví server làm nguồn sự thật. Chi tiết trao đổi tại [A-001](../A-001-diamonds/B.md) và [A-002](../A-002-combat/B.md).

## 7. Các vấn đề baseline cần kiểm tra

- WeaponService chưa áp Class stats; WeaponController dùng fire rate gốc → đồng bộ effective stats từ server.
- SwitchWeapon đang cấp full magazine khi đổi → lưu ammo theo vũ khí để tránh bỏ qua reload; kiểm thử reload/switch/death.
- Đổi rig có thể hủy WeaponMount cũ → gắn lại súng sau đổi class.
- Diamonds hiện chỉ ghi thưởng bên trong vòng bắn → dùng chung hit/kill/reward và API thanh toán server.
- WaveState RemoteEvent là client broadcast, không nên dựa client để quyết định phase; A cần thống nhất read-only API.
- Asset trong Studio không được tự sync bằng Rojo; bàn giao file nguồn và danh sách import, một người sync place chung.

## 8. Cần A phản hồi

- Phase hợp lệ để BUY/Turret/Beacon, cách truy cập phase từ server, flow chọn Class.
- Quy tắc ví chung hệ sinh thái Beacon và giá/tuning giữa hai gói.
- Target/mark/reward, lifecycle Turret khi chết và API knockback Blast Tier3.
- Vùng đặt Turret so với floor, cover và Beacon, đồng bộ ảnh hưởng Blood Moon đến kinh tế nếu có.

## 9. Kiểm thử và bàn giao

Chưa triển khai hoặc test. Khi có code, ghi commit/PR và kết quả thực tế:
- `rojo build -o build/VoxelDawn.rbxl`, `stylua --check src`, `selene src`.
- Studio solo và 2 players, kiểm thử 5 wave, Boss qua phase 2, game over/victory/restart, late join, leave, spam/invalid input, thiếu Diamonds.
- A đo telemetry AliveCount/SimStepMs, B ghi trải nghiệm HUD/vũ khí/Turret, so sánh 30/50 zombie có/không Turret.
- Không merge gameplay chưa test; trao đổi về chủ đề này trong A.md cạnh B.md.
