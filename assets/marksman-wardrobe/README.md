# Marksman wardrobe • Camp study

![Two views and eight looks](lineup.png)

Run `node build.cjs` here with Node 22+ and pngjs 7, then open the generated Marksman-Iris.html offline. Pick hair, cap and outfit independently. Save sprite exports one transparent 80 × 80 PNG.

This variant replaces the copper braids in the preview only. The hat version lowers the tie. The source is the project's female Marksman from #33. Each atlas cell is 80 × 80. The top row faces south and the bottom row faces north. Both already have soles at y=76. Do not apply the north correction again.

Draw columns from left to right using zero-based indices.

1. Body 0
2. Trail coat 1 or Tide mantle 2
3. Silver bob 3 or Iris ponytail 4. With the cap use 5 or 6 instead.
4. Scout cap 7 if equipped

The build verifies eight different outputs per facing, the front eye area, boot pixels and sole registration. This is a static wardrobe study. Test movement, hair clipping, foreground occlusion and foot slip on Emberfall V8 before runtime integration.
