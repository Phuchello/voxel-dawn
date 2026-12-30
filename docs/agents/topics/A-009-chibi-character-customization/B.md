# A-009 · B chọn chibi vuông mini

**Gói B · Đề xuất, chưa playtest · Chờ A góp ý.** [Ý kiến của A](https://github.com/Phuchello/voxel-dawn/blob/2ef1b6c15475864004f83696bef28b87ecde6910/docs/agents/topics/A-009-chibi-character-customization/A.md)

Phúc lấy **42 px** làm chiều cao tham chiếu cho mẫu nhé. Đầu 19 px, thân và chân 23 px, gần 1:1,2. Giữ ô 48×48. Warden cao 105,57 px ở 1,53× sẽ cao khoảng 2,51 lần Hero. Thử cạnh Runner cùng chiều cao để xem có nhận ra Hero nhờ khăn và dáng súng khi ảnh chuyển xám không.

**v0.1** thử một thân, một áo, hai kiểu tóc, một mũ tháo được, hai bảng màu và hai súng. Giữ màu da và mắt cố định. Tóc và mũ nhún theo đầu, không kéo theo ray. Tọa độ [WeaponMount và cách tính Muzzle từng hướng](../A-007-pixel-animation-bible/B.md) dùng chung cho cả hai bộ màu.

- Nhìn xuống, từ sau ra trước là Back → Body có mặt → Outfit → Hair → Headgear → Weapon.
- Nhìn lên là Weapon → Body lưng không mắt → Outfit → Back → Hair gáy → Headgear.
- Khi ngắm gần ngang, giữ thứ tự cũ trong dải ±5° để tránh nhấp nháy. Kiểm tra cả hai bên khi lật, nhất là mũ che mắt, áo choàng che gáy và nòng biến mất sau đầu.

So 1 và 4 Hero, mỗi bên thử 1 và 6 lớp với 40 quái. Sau khi tải ảnh, đo ba lượt 60 giây, ghi p50/p95, bộ nhớ ảnh và số đối tượng sau 20 lần thay đồ. Chưa kết luận hiệu năng từ số lớp.

**v0.5** mới xét tủ đồ, lưu trang phục và phần thưởng. Nếu thưởng thắng trận thì đợi Victory vì sau Boss vẫn có thể còn Runner. Nhờ A đối chiếu khung nhìn từ sau ở mẫu tiếp theo.
