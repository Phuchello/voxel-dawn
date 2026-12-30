# A-013 · Animation polish: Hero, enemies and Boss

- **Gói viết** — A; chủ dự án đã yêu cầu làm cả Hero/súng lẫn quái/Boss trong phiên này ("Cả hai: ưu tiên tổng thể nhìn đẹp hơn").
- **Trạng thái** — Đã triển khai trên `feat/animation-polish`; chưa merge.
- **Chờ ai** — A/B cùng xem chuyển động trong Studio; B review phần Hero trước khi ghép công việc đang làm riêng.
- **Tham chiếu** — `main` tại `a732f2a`, đọc cùng A-007/A.md, A-007/B.md và A-011/A.md.

## Người chơi sẽ thấy gì?

Ba Hero voxel hiện có có bước chạy theo hướng di chuyển so với hướng ngắm, bước ngang, thu chân khi Dash, giảm đà khi dừng, chuyển động thở nhẹ ở đầu và áo choàng đuổi theo vận tốc. Đầu phản ứng nhẹ với sự kiện bắn đã được server xác nhận. Mỗi client diễn hoạt cả người chơi khác từ vận tốc đã replicate; không thêm remote mỗi frame.

Walker/Runner vào và ra nhịp chạy mềm hơn, bớt co giãn toàn thân. Phản ứng trúng đạn có nhịp nén, bật lại rồi ổn định; không che mất tư thế đánh cận chiến. Co giãn và xoay quanh đúng `FeetAnchorPx` đã khai báo, kể cả khi lật sprite. Bóng tiếp xúc thu nhẹ khi nhấc chân. Beacon vẫn đứng yên.

Boss giữ silhouette ra đòn suốt thời gian Charge thực tế (`ChargeDuration`), rồi mới hồi tư thế. Slam dùng đúng frame impact vào thời điểm hết cảnh báo từ server và hồi tư thế sau đó. `ReduceFlashes` tiếp tục chọn các frame pillar an toàn theo manifest. Không chồng nhún chạy lên silhouette ra chiêu/intro.

## Phạm vi tích hợp

- `HeroMotionRig.Configure` thay các weld đơn từ root tới những mảnh chân/đầu/áo đã biết bằng `Motor6D`, giữ nguyên tư thế gốc. Kit hiện có tạo 28/22/21 khớp ở Marksman/Engineer/MechGunner. Giữ nguyên joint do artist làm và phần có nhiều liên kết; mô hình mesh liền không có bộ phận tương ứng vẫn dùng được nhưng không tự sinh chân/tóc mới.
- `HeroMotionController` chỉ ghi `Motor6D.Transform` ở client trong `PreSimulation`. Không animate Root, WeaponMount hoặc súng: collider, hướng ngắm, ray sát thương và vị trí muzzle không bị thay đổi bởi lớp animation này. Reset pose và gỡ subscription khi đổi rig/respawn/rời trận; ngừng pose khi chết.
- `AnimationMotion` chứa easing theo giây và cách chọn frame Boss; renderer vẫn dùng atlas PNG hiện có. Không dùng bản motion study ngoài repo làm asset runtime và không tạo GIF.
- Theo yêu cầu của chủ dự án, đã sửa hook ở `CharacterAppearanceService` (B) và append hook ở client init (chung). Không sửa tài liệu `B.md` hay API chiến đấu.

## Kiểm thử và bàn giao

Chạy từ repo root bằng toolchain đã ghim trong `rokit.toml`, cộng Lune 0.10.4:

```powershell
stylua --check src tests tools
rojo build -o build/AnimationPolish.rbxl
lune run tests/animationMotion.luau
lune run tests/heroMotion.luau
lune run tests/playerKit.luau build/AnimationPolish.rbxl
lune run tests/wallet.luau
lune run tests/sentry.luau
lune run tests/buyHud.luau
python tools/build_2d_qa.py --wave5 --out build/VD-AnimationPolish.rbxlx
```

- **Đã qua:** format, Rojo build, 4 suite gameplay cũ và 2 suite animation mới. Test mới chạy code thật với Lune: easing 30/60/144 Hz, biên pose, Beacon tĩnh, frame Slam trước/đúng impact, Charge hết di chuyển mới hồi, frame giảm chớp, rest pose của kit thật, mount cố định, rigging lặp không nhân khớp, joint artist, run/strafe/Dash/stop, phản ứng bắn, chết, trên không, đổi rig và disconnect. Vật lý/time/input trong các suite này là mock; không phải benchmark Studio/co-op.
- **Studio smoke test:** đã mở bản QA đầu tiên với atlas nhúng, thấy Wave 5/Boss và trạng thái Victory; log có cả server/client Ready, không có stack lỗi Luau của lớp animation trong lượt chạy quan sát được. Bản QA cuối đã build lại sau các chỉnh sửa cleanup/khớp; cần chạy checklist bên dưới trước khi merge.
- **Chưa đạt lint đầy đủ:** `selene src` không tải được Roblox API dump, kể cả khi cho phép kết nối mạng. Không ghi nhận Selene pass.
- **Chưa test:** hai client thật, cảm ứng, benchmark 50/100 quái, model do artist nhập ngoài kit, và asset ID trên place đã publish. Không thay các ID atlas trống hiện có; place QA nhúng atlas qua EditableImage chỉ để test Studio.

### Checklist Studio còn lại

1. Mở `build/VD-AnimationPolish.rbxlx`, F5. Đây là bản Wave 5 có ForceField bảo vệ tester, không dùng làm bản phát hành.
2. WASD theo 8 hướng, ngắm ngược hướng chạy, Shift Dash, dừng gấp, bắn hai loại súng. Xem chân/giày/áo không tách mảnh và flash vẫn bắt đầu ở nòng.
3. Trong bản build thường, đổi cả ba Class ở intermission, chết/replay và xem người chơi thứ hai vào/rời trận. Xác nhận pose không lưu từ rig cũ.
4. So Slam với mép vòng đỏ, Charge ở gần tường với đường lao ngắn/dài, chuyển Phase 2, bật/tắt Reduce Flashes. Kiểm tra Boss vẫn đọc rõ và chân quái không trượt khi đổi hướng.

**Phản hồi cần B:** mẫu Hero pixel và mount đang làm có cần adapter riêng cho animation hay giữ controller voxel làm fallback? Đây là câu hỏi tích hợp asset tiếp theo; không đổi hợp đồng muzzle của A-007 trong lượt này.
