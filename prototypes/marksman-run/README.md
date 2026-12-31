# Marksman · A-017 modular RUN trial

[Front reference](RUN-front.png) • [Rear reference](RUN-back.png) • [RUN prompt](RUN.txt)

![One cycle, front and rear for each look](Run-1x.png)
![Eight aim directions](Aim-1x.png)

Send one reference at a time. The two magenta PNGs are 10× nearest-neighbor copies of the native transparent front.png and back.png. They have a common 80×80 cell, design size 5 studs and contact row 76. The rear base is already aligned. Do not apply the old +1 correction again. These are new trial bases generated with the original Marksman as visual reference. Facial details and proportions require art review.

The 10-second 24 fps RUN reference was inspected around 4.2 s. The coat occludes the rear leg. The reference informed the rhythm and scarf delay only. No video frames were pasted into this asset or published. This is a procedural eight-pose study at 8 poses/s, not a tracking result. The rear view is authored from a separate base.

The contact sheet has three pairs of rows. Each shows front then rear for plain, short jacket without scarf, long coat with scarf and cap. Left/right in anchors.json refer to screen space. Coordinates start at the top left. Hands, head, shoulders, hip, both feet and support side are stored per pose. Grip and muzzle in JSON are for east. Motion.socket computes other directions. The rifle is separate with source grip (28,46) and muzzle (76,36). A 160×160 effects canvas gives a 40 px margin around each side of the unscaled Hero. Hair, hair under cap, cap, boots, jacket, long coat, scarf and hands are independent strips. The artwork uses the project's wardrobe study at d2c30ed and rifle at 55065e1.

## Studio QA

Open Marksman-Run.rbxl locally and select Play. The GUI compares front and rear. Pause, switch between Short jacket and Long coat, then toggle accessories or rotate the rifle. The pose number should stay fixed. Resume and switch while moving. Use Zoom for native scale on a viewport at least 960×480. Check the support boot against the cyan line. This is a local EditableImage test without combat remotes or hitbox changes.

## Rebuild in this folder

Use Node 22+ with pngjs 7, Lune 0.10.4 and Rojo 7.4.4.

```sh
npm install --no-save --package-lock=false pngjs@7
node build.cjs
lune run qa.luau
node qa-sheet.cjs
rojo build -o Marksman-Run.rbxl
lune run verify.luau
```

The tests cover 16 poses × 3 looks × 8 directions. They check the support coordinate, hand point, muzzle, flash bounds, opaque central face region and reset to plain. The place check reconstructs 64 aim samples. Studio visuals, horizontal world-space foot sliding, hand anatomy and actual tracer alignment at Spawn and Sun Gate still require playtesting. Do not roll this prototype into other actions or classes yet.
