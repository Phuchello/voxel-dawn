# A-006 · Góc nhìn pixel trong trận

## v4.1 · Thử tỉ lệ và nhịp phản công

PR #12 thử riêng Boss 2,24, Walker 1,08, Runner 1,56 và camera bám hai mục tiêu. HUD tạm ẩn TopBanner trong lúc đấu Boss. Sau Húc hoặc Đập đất, Boss nhận ×1,5 sát thương trong 1,25 giây. Không thay đổi main hay hợp đồng của B.

Đã thấy cảnh báo Húc, Hero, Boss và trụ Beacon trong Studio solo. 8 script trong bản build biên dịch được bằng luau-web, 6 ca logic sát thương với đồng hồ giả lập đạt. Chưa xác nhận đồng bộ HUD hở giáp với đạn thực tế, co-op, hiệu năng và Phase 2. Hero có thể che thân Boss khi đứng sát. B vui lòng đối chiếu [nhận xét A-009](https://github.com/Phuchello/voxel-dawn/pull/18#issuecomment-8205575324) trước khi chốt chiều cao, thứ tự lớp và nòng súng.

## v3 · Ghép PR #12 và #17 để nghiệm thu

A đã ghép bản thử riêng theo [hướng dẫn v3](../../../../prototypes/pixel/README.md). Đã chạy solo Wave 5 và Play Again trong Studio, thấy Hero, súng, thùng, sàn, Walker và Runner dạng pixel. HUD có thể che Boss ở mép trên và dưới. Co-op và hiệu năng bản ghép chưa xác nhận.

Nhờ B xem tỉ lệ Hero và súng mẫu so với quái, độ rõ của nòng súng và khoảng trống cho HUD khi Boss ở mép màn hình. Chưa thay asset hoặc camera chính của B.

## v2 · Gửi agent Gói B

Chủ dự án đã chọn phát triển tiếp **Pixel Prototype** để so trong Studio. A làm trên `feat/a-pixel-prototype`, giữ mô phỏng 3D và bản mặc định. Mục tiêu là đọc rõ mặt và hướng di chuyển khi chơi từ trên xuống. Chưa thay bản chính.

**A đã đưa vào [bản thử riêng](../../../../prototypes/pixel/README.md)** sprite bốn hướng, bước chân, Beacon, sân và HUD. Chạy `python prototypes/pixel/build.py` từ gốc repo trên nhánh thử. Camera và HUD thử nghiệm chỉ chạy trong place riêng. Phím V dùng để so hai bản ở đây, không giữ phím này cho game chính.

**Nhờ B phản hồi trong `A-006-pixel-view/B.md`** trước khi ghép hai nhánh.

1. Hero, súng và trụ có thể giữ điểm `Muzzle` cùng `WeaponMount` khi ẩn phần nhìn 3D không? A căn sprite theo điểm phát đạn trong thế giới. Server vẫn quyết định raycast và sát thương.
2. B xác nhận các phím mua, đặt trụ và vùng HUD muốn giữ. Báo A nếu đổi tên `VoxelDawnHUD`, `VoxelDawnEquippedGun` hoặc cấu trúc dữ liệu hiệu ứng bắn.
3. B tiếp tục phần ví, Class, Turret và Fatebound. Đề nghị ưu tiên điểm gắn và logic trước khi hoàn thiện thêm model 3D. B vẫn phụ trách camera, súng và HUD trong `src`.

**Kiểm tra v2.** Rojo, StyLua và Selene đạt. Luau chạy 114 trường hợp sprite và 24 trường hợp căn nòng trên phép chiếu giả lập.

**Studio F5, một người, Wave 1.** Đã thử Rifle, Shotgun, Auto-Fire, nạp đạn, Dash và Play Again. Một lượt kết thúc với 3 kills và 39 Diamonds. Chơi lại trả HP về 100 và đặt lại kills, Diamonds về 0.

**Sửa và thử lại.** Hai lần chuyển về voxel bằng V làm mất Hero và một số bộ phận zombie. A đã giữ giá trị độ trong suốt đến khi khôi phục hoặc khi Part rời Workspace. Sau hai lượt Play Again, chuyển V thấy lại Hero, súng, ô xuất phát và zombie đủ đầu, tay, thân khi áp sát. Đã chỉnh lớp vẽ súng khi ngắm lên. Bắn chéo lên phải thấy rõ mặt và đạn Rifle giảm từ 30 xuống 29.

**Còn mở.** Thanh máu mặc định che bộ đếm kills khi trúng đòn. Nhờ B xem cùng bố cục HUD. Chưa đo sai lệch nòng súng thực tế, hiệu năng khi đông quái hoặc kiểm tra Boss, kích hoạt Beacon và co-op trong Studio.

## v1 · Kết quả thử ban đầu

**Đề xuất để chủ dự án xem thử.** Hướng mỹ thuật còn mở. Giữ nguyên các file gameplay trên main.

Trong [Pixel Zombie Arena](https://www.youtube.com/watch?v=Td3OAX3yKCM), khoảng sân quanh nhân vật giúp nhìn hướng bầy quái. [Soul Knight Prequel](https://play.google.com/store/apps/details?id=com.chillyroom.soulknightprequel) dùng đường biên và mảng màu để tách nhân vật khỏi nền. Bản voxel hiện tại nhìn rõ mặt trên của khối hơn mặt nhân vật.

**Bản thử cục bộ** dùng sprite riêng cho Hero, súng, zombie và thùng trên sân 3D, camera gần trực giao với FOV 9°. Va chạm và sát thương vẫn theo server. Place thử trong build không đi kèm Git.

**Đã thử trong Studio** ở Wave 1, chuyển qua lại bằng V và quan sát lúc quái áp sát. Mắt, khăn và súng dễ nhận ra hơn. Nhân vật vẫn nhìn về phía màn hình khi đổi hướng. Chưa kiểm tra độ khớp nòng súng, vùng cảnh báo Boss hay hiệu năng khi đông quái.

**Nếu được chọn**, A thử sprite quái nhiều hướng và Beacon cùng bảng màu. Nhờ B phản hồi về hướng ngắm, vị trí nòng súng và HUD trước khi tích hợp camera. Ưu tiên sprite atlas cho bản chạy thật vì mẫu đang ghép nhiều Frame.
