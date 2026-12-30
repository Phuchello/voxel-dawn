# 05 — Công nghệ Roblox Hiện Đại (2025–2026) & Tự Động Hóa Sản Xuất Pixel Asset

> **Mục tiêu thực tế:** Cắt bỏ hoàn toàn khâu **copy-paste prompt tay lên trình duyệt**, tự động hóa kiểm lỗi nhỏ nhặt để agent không bỏ sót, và nâng cấp chất lượng âm thanh/bản đồ/mạng cho team 2 người.
>
> Mọi công cụ dưới đây đều được phân tách rõ **thông tin đã xác minh từ tài liệu chính thức** và **đề xuất lộ trình áp dụng cho Voxel Dawn**.

---

## Phần 1 — Công nghệ Roblox & Indie 2025–2026 đáng áp dụng (xếp theo ROI)

| Ưu tiên | Công nghệ & Liên kết | Giải quyết vấn đề gì trong Voxel Dawn? | Lợi ích thực tế |
| --- | --- | --- | --- |
| **1 · Làm ngay** | **GitHub Actions CI** (tự động hóa Gates A–E) | Agent đôi khi bỏ sót lỗi vặt (quá màu, trắng chói, rách áo choàng, mảnh rác nổi, link gãy) | Chặn đỏ tự động trên GitHub ngay khi push PR: chạy `stylua --check`, `selene`, `rojo build`, `hardcoded-paths`, và script Python soi atlas |
| **1 · Làm ngay** | [ChipTone](https://sfbgames.itch.io/chiptone) / [jsfxr](https://sfxr.me/) + **Roblox Audio API** (`AudioPlayer`, `AudioPitchShifter`, `AudioReverb`) | Khoảng trống SFX chiến đấu đang là điểm yếu lớn nhất | Xuất `.wav` pixel sạch 100% không dính bản quyền; biến thiên cao độ ngẫu nhiên `±8%` mỗi phát bắn/hit + reverb đền đá cho cảm giác đã tay |
| **2 · v0.2** | [LDtk](https://ldtk.io/) (**MIT**, của tác giả *Dead Cells*) | Tọa độ sàn, cột, rào, Beacon đang gõ tay trong Luau → sân đều, khó sửa | Vẽ sân **Bát giác `64×64`** & Sảnh Ember Camp bằng *Auto-Layer* → script Python/Lune xuất JSON thành `ArenaLayoutData.luau` cho cả server collider & client render |
| **2 · v0.2** | **Wally** + **Lune** | Chưa có quản lý thư viện MIT gọn & chưa có CI unit test logic nhanh | `Wally` gắn `RbxUtil`, `RBXCameraShaker`, `ProfileStore`; `Lune` chạy unit test hitbox/đạn/3-Slot Seal ngoài Studio dưới 1 giây |
| **3 · Co-op 4P** | **Luau `buffer` + `UnreliableRemoteEvent`** (hoặc **ByteNet / Blink**) + **`--!native`** | `EnemyBatchUpdate` đang gửi bảng table tốn băng thông khi 4 người + 40–60 quái | Nén nhị phân `~8–10 byte/quái` giúp giảm **70–85% băng thông mạng**; `--!native` tăng tốc vòng lặp separation AI server miễn phí |

---

## Phần 2 — Deep Research: 4 cách thay thế cảnh prompt tay Nano Banana web

Hiện tại do agent chưa gọi trực tiếp được giao diện web của Nano Banana, team bị nghẽn ở bước tạo ảnh thô. Có **4 quy trình tự động hóa nhanh hơn rất nhiều**, tùy ngân sách và mức độ nhất quán mong muốn:

### Pipeline 1 — **Gemini Image API (`gemini-2.5-flash-image` / `google-genai`) + `image-generator` subagent sẵn có**
- **Cách hoạt động:** dùng chính model "Nano Banana" qua API Python chính thức (`pip install google-genai pillow`) với `GEMINI_API_KEY`, truyền `[master_ref.png, prompt]` theo danh sách batch → lưu thẳng PNG vào `build/raw/` → gọi nối tiếp `tools/build_pr30_sprites.py` để tự động tách nền, khóa 16–20 màu, viền `1 px #0A0812`, đóng atlas và kiểm định Gate A/B.
- **Ví dụ khung batch tối giản:**
  ```python
  from google import genai
  from PIL import Image

  client = genai.Client()  # đọc GEMINI_API_KEY từ biến môi trường
  ref = Image.open("warden_master_ref.png")
  for name, prompt in BATCH:
      res = client.models.generate_content(
          model="gemini-2.5-flash-image",
          contents=[ref, f"Keep exact pixel design and silhouette. {prompt}"],
      )
      for part in res.parts:
          if part.inline_data is not None:
              part.as_image().save(f"build/raw/{name}.png")
  ```
- **Ưu điểm:** *Tận dụng ngay script Python hiện có của Voxel Dawn*, không cần mở trình duyệt; giữ phong cách tốt nhờ đính kèm ảnh tham chiếu. *(Cần thêm `time.sleep` để tránh lỗi quota `429` khi chạy lô lớn.)*
- **Nhược điểm:** vẫn cần bước hậu xử lý lượng tử hóa bảng màu & lọc rác `remove_small_detached_blobs()` như `build_pr30_sprites.py` đang làm.

### Pipeline 2 — **[PixelLab](https://pixellab.ai/) (API Python + Plugin Aseprite + Official MCP `https://api.pixellab.ai/mcp`)**
- **Cách hoạt động:** nền tảng chuyên biệt cho pixel art làm game (hỗ trợ `/create-image-pixen`, `/create-character-v3`, `/animate-with-text-v3`, `/create-tileset` Wang tiles) — **có sẵn MCP server chính thức** để cắm thẳng vào agent coding (tương tự Roblox Studio MCP) hoặc dùng trực tiếp bằng `pip install pixellab`.
- **Ưu điểm:** ảnh ra **đúng lưới pixel sẵn**, hỗ trợ tạo animation trực tiếp từ 1 frame gốc và sinh tileset nối mép tự động (*Wang tiles*). Cực nhanh cho mob, icon, đồ vật và sàn môi trường.
- **Nhược điểm:** dịch vụ trả phí theo gói/credit (cần cân nhắc ngân sách đồ án).

### Pipeline 3 — **[Retro Diffusion](https://retrodiffusion.ai/) (MCP 55+ tools + REST API + Local GPU + Plugin Aseprite)**
- **Cách hoạt động:** mô hình thuần pixel art nổi tiếng về độ nét chuẩn lưới, hỗ trợ **custom palette**, **normal/depth map**, tự tách lớp parallax và **MCP server 55+ công cụ** hoặc chạy **local ngay trên GPU máy cá nhân**.
- **Ưu điểm:** khóa bảng màu gốc ngay từ lúc sinh (giảm mạnh lỗi ám màu/mùi AI); nếu dùng bản local sẽ không bị giới hạn tốc độ gọi API web.
- **Nhược điểm:** cần GPU đủ khỏe (bản local) hoặc trả phí gói Studio/API.

### Pipeline 4 — ***Dead Cells* 3D-to-2D Pipeline (Blender + Orthographic Render + PixelOver / Python Quantizer)**
- **Cách hoạt động:** dựng model 3D **cực ít chi tiết (silhouette phóng đại)** trong **Blender** (miễn phí, mã nguồn mở), gắn xương rig, đặt **Orthographic Camera** góc `2.5D`, vật liệu phẳng *Toon BSDF*, tắt anti-aliasing, render ra chuỗi PNG → chạy qua **PixelOver** hoặc chính bộ lọc Python `build_pr30_sprites.py` để khóa 16–20 màu & viền `1 px #0A0812`. *(Có thể xuất thêm pass normal map nếu muốn ánh sáng động.)*
- **Ưu điểm:** **0% mùi AI**, **100% nhất quán giữa mọi frame**, sửa timing chiêu thức chỉ mất vài giây dời keyframe & render lại; **đặc biệt tối ưu cho 288 tổ hợp phối đồ Hero (`PR #32`)** (đổi mũ/áo/tóc/súng trên cùng 1 rig 3D là xong, khỏi vẽ lại tay).
- **Nhược điểm:** tốn công dựng & rig model mẫu ban đầu hơn so với gõ prompt AI.

### Pipeline 5 — **AI Video → Pixel Sprite Sheet ([`ai-sprite-animator`](https://github.com/isabellagreco1997/ai-sprite-animator) + [`pixel-art-fixer`](https://github.com/Retro-Diffusion/pixel-art-fixer), MIT)**
- **Nguồn tham khảo:** [Turn Messy AI Videos Into Pixel Art Game Sprites](https://www.youtube.com/watch?v=aUe62LSHn0c) (Isa Greco).
- **Cách hoạt động:** thay vì bắt AI vẽ cả sheet tĩnh `8` ô dễ lệch mặt/đổi giáp, chỉ cần **1 ảnh `master_ref.png` → sinh 1 clip nền xanh ngắn** (Veo / Kling / Runway / Hailuo) → chạy 3 bước tự động:
  1. `intake.py`: đo chu kỳ lặp (*walk period*), độ trôi (*drift*) và lưới pixel.
  2. `key_green.py`: tách nền xanh + khử ám xanh mép viền.
  3. `reconstruct.py` + **`Retro-Diffusion/pixel-art-fixer`** (MIT, Python/Rust): tự phát hiện chu kỳ lưới pixel thật từ ảnh/video bị mờ/vỡ nén rồi gom về **1 pixel thật = 1 ô lưới**.
  4. **Nối đuôi Voxel Dawn:** khóa lại bảng `16–20` màu + `despeckle` + viền `1 px #0A0812` + kiểm định **Gates A–C** để triệt tiêu nhấp nháy màu giữa các frame.
- **Đặc biệt:** riêng `Retro-Diffusion/pixel-art-fixer` dùng được **ngay cả với ảnh tĩnh Nano Banana** (thay bước thu nhỏ `LANCZOS` hiện tại trong `tools/build_pr30_sprites.py`).
- **Chỗ NÊN / KHÔNG NÊN:** rất hợp cho **Boss Hồi II/III, mob mới, áo choàng bay, sói chạy 4 chân, VFX lặp**; **KHÔNG nên** dùng cho 288 tổ hợp phối đồ rời của Hero (`PR #32`).

---

## Phần 3 — Bảng so sánh nhanh & Khuyến nghị cho Voxel Dawn

| Pipeline | Tốc độ ra batch | Độ đồng nhất frame | Mùi AI | Chi phí | Hợp nhất với phần nào? |
| --- | --- | --- | --- | --- | --- |
| **1. Gemini Image API (`google-genai`)** | Rất nhanh (tự động script) | Trung bình–Khá *(cần ref)* | Thấp nếu qua `build_pr30_sprites.py` | Rẻ / free tier hạn mức | Props môi trường, concept, decal, UI frame, Boss keyframes |
| **2. PixelLab MCP / API** | **Nhanh nhất trong chat** | Cao (đúng lưới pixel) | Rất thấp | Trả phí gói | Tileset Wang, mob nhỏ, animation nhanh từ 1 ảnh gốc |
| **3. Retro Diffusion MCP / Local** | Nhanh | Cao (khóa palette gốc) | Rất thấp | Trả phí / Local GPU | Atlas khóa palette gắt, normal map & parallax |
| **4. Blender Ortho → Quantizer (*Dead Cells*)** | Trung bình lúc đầu, **siêu nhanh khi sửa** | **Tuyệt đối (100%)** | **0%** | **Miễn phí** | **Hero 288 tổ hợp (`PR #32`)** & Boss Hồi II/III |
| **5. AI Video → `ai-sprite-animator` + `pixel-art-fixer` (MIT)** | Rất nhanh cho 1 clip animation mượt | **Cao (giữ 1 nhân vật suốt clip)** | Thấp *(sau khóa palette)* | **Miễn phí (tool MIT)** + phí gen video | Boss Hồi II/III, mob 4 chân, áo choàng bay, VFX |

### Lộ trình khuyên dùng cho team 2 người
> **Nguyên tắc thử nghiệm công cụ tự động:** chỉ **thử trước trên 1 asset**, lưu đầy đủ **nguồn, giấy phép và ảnh so sánh trước/sau** rồi mới nhân rộng sang hàng loạt.
1. **Ngay tuần này (0đ phát sinh):** Dựng **GitHub Actions CI (checklist A–E theo phạm vi)** + thử nghiệm **1 asset** qua `pixel-art-fixer` / **Gemini Image API (`google-genai`)** nối vào `tools/build_pr30_sprites.py` để giảm dần copy-paste prompt tay.
2. **Song song cho Hero (`PR #32` / V6.1):** Chấm thử **1 mẫu Blender Orthographic → Python 16-color Quantizer** cho thân Hero + súng để chốt hẳn 288 tổ hợp không bao giờ lệch pixel hay sai tọa độ nòng súng (`Shotgun x=39 vs x=44`).
3. **Nếu team muốn tăng tốc tối đa phần môi trường/tileset:** Cân nhắc cắm thêm **PixelLab MCP** hoặc **Retro Diffusion MCP** trực tiếp vào agent.
