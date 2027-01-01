# Gemini · thử chuyển động Hero Custom cùng Base V2

Chị Minh Anh xem giúp hướng này trước khi chạy hàng loạt. Đây là đề xuất cho #67 và #68, chưa chốt mẫu, chưa yêu cầu mua dịch vụ. Chỉ thử một vòng chạy ngang trước. Mục tiêu là chân có lực, mặt ổn định và đồ thay được giữa bước.

## Chuẩn bị ảnh tham chiếu

- [Base nghiêng](art/base_side.png) khóa khuôn mặt, tỷ lệ và màu. [Bảng lớp](review/preview_hero_layers.png) để đọc dáng. Chỉ đính kèm PNG base và hai pose cần xử lý vào lần tạo từng hình, tránh Gemini vẽ lại cả bảng.
- [Stride của B](https://github.com/Phuchello/voxel-dawn/blob/e0446ad89de9cac1a94ccd9bfd8e430eec0a2165/prototypes/base-v2/review/Stride.png) cho nhịp chân. Tách riêng hàng trước hoặc sau, lấy 8 pose chạy (frame 3–10 của Gallery). Dùng khớp làm hướng dẫn. Chốt lại 8 pose cùng một body trước khi thêm frame. Không xen kẽ trực tiếp PNG #67 với #68.
- Dùng canvas thử 64×64, gốc trái trên, y tăng xuống dưới, đường đất y=62, chân chạm đất kết thúc ở hàng 61. Nếu cần khung 80×80, đặt cả chuỗi cùng offset chân, không resize từng hình. Đầu gối, cổ chân, khuỷu và tay theo cùng mốc của B. Hai vai, hông, chân trụ, điểm cầm và đầu nòng được lưu riêng theo pose.
- Chạy prompt 01 lần đầu. Từ lần sau dán khối LOCK và một prompt bên dưới. Thay trường trong ngoặc vuông trước khi gửi. PNG từng pose là đầu vào để chỉnh tiếp. Kiểm tra lưới, alpha, kích thước và màu thật sau khi xuất.

## LOCK · dán đầu mỗi lượt tạo PNG

~~~text
Create ONE original game sprite pose for Emberfall. Image A is the sole identity and palette reference. Preserve its rounded cheeks, eye spacing, ear placement, head volume, short sturdy limbs, neutral light gray undershirt and dark shorts. Keep the exact three-quarter view facing screen right, with a slightly elevated fixed game camera. One logical 64 by 64 pixel cell. Preserve the shared canvas origin and ground boundary y=62. Keep a clean one-pixel dark plum contour, solid opaque color clusters and the same light from upper left. Far limbs are one value darker. Keep the full silhouette inside the cell. No hair, gear, weapons, effects, cast shadow, scenery, text, grid, duplicate bodies, camera motion, rescaling, blur, semitransparent trails or extra fingers. Deliver one isolated PNG with transparent background. If alpha is unavailable, use one flat solid #00FF00 background with no green spill. Do not draw a contact sheet.
~~~

## 01 · khóa 8 dáng chính

~~~text
Image B is a pose guide only. Repose A into [PHASE] while keeping A's anatomy and expression. The near leg is [NEAR LEG ACTION]. The far leg is [FAR LEG ACTION]. Counter-swing the opposite arm. Preserve a visible heel and toe on the lifted foot and a readable gap between the legs. Keep the support foot on the ground in contact and compression. Let both feet clearly leave the ground only during flight. Keep the skull rigid. Put compression in the knees and hips. Only one pose.
~~~

| K | PHASE | NEAR LEG ACTION | FAR LEG ACTION |
|---|---|---|---|
| 0 | near contact | reaching forward, landing | trailing, heel up |
| 1 | weight down | bent under load | folding forward |
| 2 | passing and push | extended back on toe | knee driving forward |
| 3 | flight | folded behind | reaching forward |
| 4 | far contact | trailing, heel up | reaching forward, landing |
| 5 | weight down | folding forward | bent under load |
| 6 | passing and push | knee driving forward | extended back on toe |
| 7 | flight | reaching forward | folded behind |

Đối chiếu pha thực tế trước khi đánh số. Đổi chân gần/xa nếu B bắt đầu bằng chân kia. Sửa gót cụt và độ cao đầu ở hai pha bay trước khi nội suy. Không lấy nguyên frame 6 lỗi từ bản NB làm mốc.

## 02 · blend bằng tư thế trung gian

~~~text
A defines identity. B is the approved start key. C is the approved next key. Draw exactly one new anatomical pose at [FRACTION] of the motion from B toward C. Follow the same physical limb through the arc. The [SUPPORT FOOT] is [CONTACT RULE]. Follow the knee and elbow arcs, preserve bone lengths and move the pelvis smoothly. Keep the head volume and eye pattern stable. Preserve limb depth order across the crossing. Redraw a single crisp silhouette. Never average the two images, double an outline, dissolve limbs or invent a pause. Keep all other pixels as close to the approved design as possible.
~~~

- Bản 16 pose dùng 1/2. Bản 24 pose dùng 1/3 và 2/3, luôn từ hai key gốc. Tính cả K7 → K0. Không thêm bản sao K0 ở cuối. Render lại mỗi khoảng từ key gốc để tránh tích lũy sai số.
- CONTACT RULE khi trụ là “moving backward in local sprite space by the distance the hero advances, with no vertical lift”. Khi bay là “airborne, following a continuous arc”. Kiểm tra trên nền chạy thật sau khi ghép.
- Thử đoạn K2 → K3 → K4 trước. Nếu Gemini làm méo mặt, dùng khớp của #67 để dựng các pha còn lại rồi sửa các pixel giao nhau. Không bắt buộc gen lại đủ 24 ảnh.

## 03 · sửa một vùng hỏng

~~~text
Edit the supplied current pose only inside [MASKED REGION]. Use the adjacent poses for continuity. Restore [SPECIFIC DEFECT] while leaving the face, torso, other limbs, canvas origin and palette unchanged. Keep the lifted shoe readable with a heel and toe. Preserve the negative space between ankle and thigh. Do not repaint the whole sprite.
~~~

Vùng gợi ý là chân trước frame 6 của NB. So ảnh trước/sau ngoài mask. Chấp nhận phần sửa khi không làm lệch mắt hoặc thay kích thước đầu.

## 04 · lớp trang phục

~~~text
Use the aligned body pose as a registration guide and the item reference as the design source. Output ONLY [ITEM] on the same full canvas. Preserve its size and fastening points. Follow [ANCHORS]. Respect [OCCLUSION]. Leave all unoccupied pixels transparent. No face, body, dummy, extra outfit, shadow, outline around invisible anatomy or cropped canvas.
~~~

Tóc theo đầu, balô theo vai, thân áo theo ngực, tay áo theo vai/khuỷu, quần theo hông, giày theo từng bàn chân. Thử lớp cứng bằng điểm neo trước. Chỉ tạo biến thể cho phần thực sự biến dạng. Khi cầm súng, giữ tay trước/sau riêng, khóa báng, xoay vũ khí quanh điểm cầm, tính Muzzle sau FlipX. Đổi đồ giữ nguyên phase. Không sinh lại cả nhân vật cho từng bộ.

## 05 · Veo tùy chọn, chỉ để tham khảo nhịp

~~~text
Use the approved clothed base in a locked three-quarter game view. Show a constant-speed in-place run facing screen right. Start already running and sustain at least four uninterrupted cycles. Alternate near and far contacts clearly, with short compression, toe-off and readable flight. Keep one character, invariant head size and clothing, full feet visible, no idle at either end, no camera motion, no foot trails, no motion blur, no zoom, no cuts or effects. Flat background.
~~~

Chọn chu kỳ giữa hai lần cùng một chân chạm đất. Bỏ phần đứng chờ và frame cuối trùng đầu. Không dùng clip để thay atlas trực tiếp.

## 06 · prompt cho agent của B

~~~text
Work in a disposable prototype only. Inspect the available tools first. If PixelLab MCP is already connected and approved, use its available image animation or pixel editing tools for one alternative reference or a local correction. Check cost and upload permissions before sending assets. Otherwise use the existing Base V2 joint pipeline and Pixelorama onion skin. Never upload the whole repository. Do not touch production.

Build a side-by-side comparison of 8, 16 and 24 poses at the same travel speed, camera and cycle duration. Use distance traveled for phase. Log actual contact points, frame count, unique textures and RGBA cost. Compare at 1x and slow motion. Check the 7-to-0 seam, stance drift, missing feet, double outlines, blinking, aim, weapon flip and gear swap. Report measured issues and recommend the least expensive variant that looks equally smooth. Keep the original poses untouched.
~~~

Công cụ từng nhắc ở #46 là [PixelLab MCP](https://www.pixellab.ai/mcp). Có thể dùng để tạo mẫu so sánh. Không giả định có tính năng nội suy chính xác giữa hai PNG. Không cần bật dịch vụ để xem bộ này.

## Nghiệm thu gộp một lượt

- Ví dụ cùng vòng 0,6 giây ở tốc độ thử thì 8/16/24 pose tương ứng 13,33/26,67/40 pose mỗi giây. Khi chơi dùng phase = (quãng đường thật / độ dài một chu kỳ hai bước) modulo 1. Đứng yên thì chuyển idle. Đo độ dài bước ở tỷ lệ hiển thị thật. Không áp tốc độ GIF #67 vào game.
- Đề xuất chân trụ trôi tối đa 1 pixel logic trong pha chịu lực trên sàn phẳng. Không ghép mờ hai ảnh. Không tạo thêm ImageLabel cho từng frame. Dùng chung atlas. 24 ô 64×64 RGBA thô là 384 KiB cho một lớp một hướng, chưa tính padding và bản sao. Đo trên máy trước khi nhân số hướng và trang phục.
- Chỉ cần trả lời gộp ở #68 sau khi xem hoặc thử. B có thể tái dùng khớp #67 tới đâu? 16 hay 24 pose có lợi hơn ở 1×? Món nào cần lớp tách riêng? Nếu đã có clip, gửi một lượt chạy qua nền gạch, đổi áo và giày giữa bước, cầm súng, quay trái, dừng. Chưa cần dựng đủ hướng hoặc mua công cụ.
