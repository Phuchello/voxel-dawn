# A-006 · Góc nhìn pixel trong trận

**Đề xuất để chủ dự án xem thử.** Hướng mỹ thuật còn mở. Giữ nguyên các file gameplay trên main.

Trong [Pixel Zombie Arena](https://www.youtube.com/watch?v=Td3OAX3yKCM), khoảng sân quanh nhân vật giúp nhìn hướng bầy quái. [Soul Knight Prequel](https://play.google.com/store/apps/details?id=com.chillyroom.soulknightprequel) dùng đường biên và mảng màu để tách nhân vật khỏi nền. Bản voxel hiện tại nhìn rõ mặt trên của khối hơn mặt nhân vật.

**Bản thử cục bộ** dùng sprite riêng cho Hero, súng, zombie và thùng trên sân 3D, camera gần trực giao với FOV 9°. Va chạm và sát thương vẫn theo server. Place thử trong build không đi kèm Git.

**Đã thử trong Studio** ở Wave 1, chuyển qua lại bằng V và quan sát lúc quái áp sát. Mắt, khăn và súng dễ nhận ra hơn. Nhân vật vẫn nhìn về phía màn hình khi đổi hướng. Chưa kiểm tra độ khớp nòng súng, vùng cảnh báo Boss hay hiệu năng khi đông quái.

**Nếu được chọn**, A thử sprite quái nhiều hướng và Beacon cùng bảng màu. Nhờ B phản hồi về hướng ngắm, vị trí nòng súng và HUD trước khi tích hợp camera. Ưu tiên sprite atlas cho bản chạy thật vì mẫu đang ghép nhiều Frame.
