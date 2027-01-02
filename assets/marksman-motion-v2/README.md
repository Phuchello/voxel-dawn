# M02 and F02 · Marksman motion study

![Native scale](out/preview.gif)

![Front and rear pairs with and without the cap](out/lineup.png)

The preview uses the V7 slate texture as a stand-in. Test on Emberfall V8 in Studio before runtime use. This study covers Camp movement without a gun. Direction and cap changes switch pose sets on idle frames.

## Sprite layout

Each transparent sheet is 480 × 240. Read six columns from left to right, then the next row. Cells are 80 × 80 with foot anchor (40,76). The rear correction is already baked in. The 42 px combat study uses a separate scale.

| Frames, zero-based | Clip | Playback |
|---|---|---|
| 0–5 | Idle and front blink | Loop |
| 6–13 | Run | Loop |
| 14–17 | Brake and settle | Once, return to 0 |

Use 90 ms per frame. Select M or F, front or back and optional _hat. Use the complete sheet or composite _body then _hair at identical offsets. Hair includes the cap and overlapping head pixels, so keep matched layers together. These are motion masks for these specific sprites.

## Rebuild

Use Node 22+, pngjs 7 and ImageMagick 7. Run from this directory. Input files are pinned to project assets #33, #34 and #36. The hairstyle references in #41 guide the new pixel shapes.

```sh
sh sources.sh
mkdir -p out
node render.cjs
```

The script checks the bottom opaque row in all 144 cells and the farthest toe pixel on each four-frame contact. The preview advances one pixel per tick on the front pass and reverses on the rear pass. frames.json includes the contact coordinates relative to each pass. This check does not measure Roblox camera motion or collision.

Run `node check.cjs` after rendering to check both legs in every exported frame. It traces opaque pixels from the hip to each foot within its own half of the sprite.

The _body and _hair PNGs are generated locally by render.cjs. Git tracks the eight complete sheets in out/. Run the rebuild before loading separate layers.
