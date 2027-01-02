# Marksman • West bridge motion study

![Idle, strafe, stop, alternate coat palette and hat](bridge.gif)

View at 384 × 224. Top row faces south, bottom row north. Each pair shows the same character with and without a hat. Left uses the original 80 px cell and right uses a 48 px cell with a 42 px standing target. Both pairs swap palettes after stopping, then swap hats. The loop resets to its start point.

![Standing comparison](stand.png)

## Foot alignment

The original south sole ends at y=76, north at y=75 (zero based, alpha >127). Shift north down one pixel before sampling. In the 48 px cell use (24,44) for the ground line. The character moves horizontally with the shadow. This test checks vertical registration only. Horizontal foot slip, railing occlusion, the Studio camera and real client input still need a playtest.

![Pose atlas](poses.png)

Each row has one idle and eight movement tiles at 10 fps. Rows are front, front with hat, back, back with hat, then repeat in blue. The second look is a palette study. This uses the existing four female images from #33 with procedural sleeve, boot and scarf masks. Hair, a second garment cut and weapon sockets remain separate work. No gun in the resting pose.

## Reproduce

Use Node 24, pngjs 7 and ImageMagick 7 with convert. From this directory run the following with the project atlas from [#36 at cc1274d](https://github.com/Phuchello/voxel-dawn/blob/cc1274d5e5ae1d2d24dba3bd15b90a0f1a9aa65d/prototypes/reach/atlas.png).

```sh
node render.cjs /path/to/prototypes/reach/atlas.png
```

The renderer tiles the source water and bridge rectangles at native resolution for visual comparison. The PNG atlas preserves transparent pixels. The GIF uses the standing preview palette. The script checks the lowest opaque row for all 72 poses at both resolutions. No changes to World, Layout or live gameplay.
