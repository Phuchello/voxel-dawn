# Ember Reach V7.2

Bản thử riêng cho Roblox Studio. Giải nén EmberReach-V7-Playtest.zip, mở file rbxl và bấm F5. Không publish. Bản này tái sử dụng hai atlas Ember Reach từ ee86a0e và Marksman chuan_80px của Gói B. Camera nghiêng cố định, nền và va chạm dùng Part, công trình và nhân vật dùng sprite.

## Đi thử một vòng

- WASD để đi. E hoặc chạm nút gần trạm. R đổi súng ở sân tập.
- Bắc qua 8 bậc lên Sun Gate. Mỗi người bấm Ready, bấm lại hoặc đi khỏi cổng để hủy. Cần đủ số người đang kết nối, tối đa 4. Một người đứng yên có thể khiến đội phải chờ.
- Sau 4 giây, chia nhau chạy qua 4 trụ trong 45 giây. Mỗi trụ chỉ tính một lần cho cả đội. E rời lượt sớm. Về phía đông xem ba thành tích cá nhân tốt nhất của server theo thời gian cả đội. Không lưu qua phiên.
- Đông có tủ đổi mũ thử. Tây có bia tập và lò thắp đèn cầu. Phía nam là bếp lửa và bến chuông. Chuông mới có chuyển động.
- Sân tập tính toàn bộ đạn trúng bia từ Weapons, tổng sát thương 5 giây gần nhất chia 5. Đổi súng đặt lại băng đạn. Chưa mô phỏng đường đạn, ngắm hay độ tản. Không có phần thưởng.

## Build tại prototypes/reach7

```powershell
npm ci
npm run build
rojo build generated.project.json -o out/EmberReach-V7.2.rbxl
```

Dùng Rojo 7.4.4. Script build lấy decoder từ tools/build_sprite_preview.py và tạo texture dùng trong Studio. Chỉ mở generated.project.json sau khi chạy build.

## QA

Dán qa.luau vào Command Bar ở Edit trong bản thử riêng. Đợi kết quả V7Report trên Workspace. Script thêm tạm driver cho hai client và server, tự gỡ khi xong. Không lưu place đang chạy QA. Test di chuyển bằng PivotTo, gửi qua CampAction thật, không đo thao tác bấm, đường đi hay mức mượt trên điện thoại. Thử thêm bằng tay với Server & Clients, kiểm tra khuất sau công trình, đi khỏi cổng khi đếm, ngã xuống nước và người vào trễ.

Đây là bài thử luồng sảnh và bản đồ. Chưa nối WaveService, giao diện Class, Fatebound, lưu dữ liệu hay hàng đợi giữa trận của A-012. Hero dùng hai hướng và đổi mũ, chưa có chu kỳ chạy.
