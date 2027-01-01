# A-017 · Marksman and rifle registration

[12 s side-by-side clip](Marksman-A017.mp4) · [Native 1× sheet](Marksman-1x.png) · [Phúc's decision](https://github.com/Phuchello/voxel-dawn/pull/64#issuecomment-8250526304)

This isolated Luau study compares the same weapon, camera scale and motion phase. Both use the full 80 × 80 cell at a design size of 5 × 5 studs. Left (top on sheet) uses the original rear baseline. Right (bottom) applies +1 source pixel vertically to the rear pose, equipment and muzzle. The sheet shows front, rear, rear with cap and a running shot. The amber marker is the grip, cyan is the barrel exit. The original Emberfall prototype did not equip this rifle. Both columns use the new aim rig so the only A/B variable is registration.

## Coordinates and animation

Zero-based pixels in the original source canvas. The outer glove at (55,56) holds the grip at (28,46) of rifle.png. The muzzle is one pixel beyond the rightmost barrel column at (76,36). These are trial sockets selected from the art. Rotate the vector (48,-10) around the grip, then add the hand position. The muzzle can extend outside the 80 px cell. The 176 × 104 preview has room for the barrel and flash. Preserve natural proportions and the full frame, including transparency.

Four flattened female Marksman sprites and the rifle come from assets/sprites/hero_marksman_female/chuan_80px. The clothing and hair are baked into each pose. The preview moves the boots and scarf independently, draws the rifle behind the rear pose and in front of the front pose, then restores the glove over the grip. Aim sweeps to the right with recoil. This is a stationary animation test, not a horizontal sliding test. No hitboxes, weapon remotes, production camera or Camp files change.

## Reproduce from this directory

Install Node 22+, pngjs 7, Lune 0.10.4 and Rojo 7.4.4. The video renderer also uses @napi-rs/canvas 0.1.100, DejaVu Sans and FFmpeg.

```sh
npm install --no-save --package-lock=false pngjs@7 @napi-rs/canvas@0.1.100
node pack.cjs
lune run qa.luau
node sheet.cjs
rojo build default.project.json -o Marksman-A017.rbxl
node render.cjs | ffmpeg -f rawvideo -pix_fmt rgba -s 1440x840 -r 24 -i - -c:v libx264 -crf 14 -pix_fmt yuv420p -movflags faststart Marksman-A017.mp4
```

Open the isolated place in Studio and select Play. Use Pause and Next to inspect individual frames. The test uses EditableImage and does not need a public image upload. Luau checks all 288 frame pairs for vertical sole alignment, hand and muzzle deltas and identical raster content after translation. Rojo build and Lune checks passed. Studio playback, full world projection at Spawn and Sun Gate, other aim angles and physical mobile input remain unverified. Keep the production change pending A/B review.
