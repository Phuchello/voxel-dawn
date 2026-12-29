# Assets

Thư mục lưu **file nguồn nhẹ** để quản lý phiên bản bằng Git (`.bbmodel`, `.vox`, `.png`, `.ogg`/`.wav` ngắn).

## Cấu trúc thư mục

- `models/` — File nguồn Blockbench (`.bbmodel`), MagicaVoxel (`.vox`).
- `textures/` — Bảng màu palette, texture pixel (`.png`).
- `ui/` — Icon súng, icon class, icon Fatebound, frame giao diện pixel (`.png`).
- `audio/` — SFX ngắn (bắn súng, nạp đạn, trúng đạn, nổ, zombie).

## Quy ước đặt tên (lowercase `snake_case` kèm prefix)

- `wpn_` — Vũ khí (VD: `wpn_voxel_rifle.bbmodel`, `wpn_pixel_shotgun.bbmodel`)
- `mob_` — Quái thường & Boss (VD: `mob_zombie_walker.bbmodel`, `mob_boss_crimson_warden.bbmodel`)
- `turret_` — Trụ súng / vật thể triệu hồi (VD: `turret_sentry.bbmodel`)
- `env_` — Môi trường, gạch sàn, đạo cụ (VD: `env_arena_floor.vox`, `env_prop_crate.vox`)
- `ui_` — Icon & giao diện (VD: `ui_fate_split.png`, `ui_class_mech_gunner.png`)

> Xem chi tiết ngân sách đa giác và quy trình export trong [docs/ASSET_PIPELINE.md](../docs/ASSET_PIPELINE.md).
