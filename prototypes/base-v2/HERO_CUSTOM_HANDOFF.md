# B · Hero Custom motion study (#67 / #68)

## B review checklist for this prototype

- [ ] Check AGENTS.md, collaboration, A/B/Mentor responses, A-010, M-001 and the [A-017 draft](https://github.com/Phuchello/voxel-dawn/blob/4bf1e96f35d39e8bb9065635d3db62fc5c0285e0/docs/DESIGN_CONSTITUTION_25D.md). Flag unresolved proposals and shared-file conflicts before changing the prototype.
- [ ] Keep Base V2 and the six-frame reference intact. Check 64-to-80 registration below, one fixed scale, Emberfall perspective and English player-facing text.
- [ ] Inspect the 16-frame side run at 1×, including wrap, each supporting foot against the ground, one mid-step shoe and coat change, hair, mirrored grip and muzzle.
- [ ] Bundle SHA, sample PNG, matched camera and speed A/B footage, measurements and remaining limitations in one review. Separate simulation, Studio and physical device observations.

### Contact experiment

Run `node contact-study.cjs`. On the #67 guide, sampling the closest of 16 poses by distance reduces the maximum absolute horizontal stance error from 1.999 px (previous held-frame simulation) to 1 px. An optional integer render offset reduces this to 0.5 px per foot. The test samples two 32 px cycles every 0.001 px in both directions and checks the seam. The offset may introduce visible body jitter and is not enabled in gameplay.

These are synthetic pivot coordinates. A real test needs measured ground travel at the actual camera scale, individually marked sole positions on the approved frames, and footage checking the head and torso during correction. Do not infer sole position from a coat hem.

Reference: #68 at a9761f9, #67 at e0446ad. Preserve both original samples. This is a data-only follow-up inside #67. No generated artwork, video, game runtime or published asset changes.

## Local verification

Read the seven original PNGs (base_side and run_side_1–6) from #68. All are 64×64 with binary alpha. The exclusive alpha bounds (left, top, right, bottom) are:

| PNG | Bounds |
| --- | --- |
| base_side | 19, 6, 46, 63 |
| run_side_1 | 12, 4, 51, 62 |
| run_side_2 | 19, 8, 45, 62 |
| run_side_3 | 19, 2, 45, 62 |
| run_side_4 | 16, 4, 47, 62 |
| run_side_5 | 19, 8, 46, 62 |
| run_side_6 | 15, 9, 47, 62 |

The base is one pixel lower than the stated ground boundary. Confirmed top-alpha difference of 7 px between poses 3/6. These are silhouette measurements, not skull or actual foot contact tracking. All run PNGs touch row 61, including the proposed flight poses. Do not use them as the final eight keys without correction.

Run `node motion-study.cjs` with Node (no dependencies). It exports the existing knee, foot pivot, arm and torso registration guides and samples the eight poses cyclically, including the final-to-first interval. The old art renderer is unchanged. The 80px guides preserve the original 48px pose plus (16,32); adapting to Hero Custom at 64px still requires fitting the new body. No automatic stretching, raster blending or assumed 64px rig.

Illustrative fixed 32 logical-pixel stride and 0.6-second cycle, not a Studio speed calibration:

| Poses | Hz | Max held pivot drift | Max integer-rounded held pivot drift | One 64px RGBA layer | One 80px RGBA layer |
| --- | ---: | ---: | ---: | ---: | ---: |
| 8 | 13.33 | 3.999 px | 3.999 px | 128 KiB | 200 KiB |
| 16 | 26.67 | 1.999 px | 1.999 px | 256 KiB | 400 KiB |
| 24 | 40 | 1.333 px | 1.666 px | 384 KiB | 600 KiB |

Continuous joint guides show zero horizontal support-pivot drift in the original stance intervals (K0–K2, K4–K6). Held samples are measured every 0.001px of travel; integer rounding increases error in some 24-pose intervals. These are theoretical guide errors, not observed rendered shoe drift. None meets the proposed <=1px threshold on this model yet. Recommend 16 first, then compare the critical push/flight/landing intervals at 24 before committing to the extra art. Compare at identical speed, camera and duration. Use distance-based phase independent of gear selection; idle and stop transitions remain separate.

## Layer agreement proposed to A

- Rigid registered head, face/eyes, ears, front/back hair and torso item; hair ends and loose cloth may need per-pose variants.
- Split far/near legs and shoes, far/near arms and sleeves, waistband and torso. Shoes follow the corresponding foot, never hide an entire shoe layer as a workaround; an anatomically occluded limb is allowed. For rear 3/7 use a dark far heel or one-pixel gap if the silhouette permits.
- Backpack has its own rear layer. Long hair can need a rear section behind the torso and a front section above it.
- Keep gun as a separate rigid object. Run hand guides are empty-hand swings, NOT gun attachment points. Fit weapon grip, muzzle and support-hand contact in the combat pose; transform all of them together during aim and flip. Do not mirror a face or asymmetrical accessory unintentionally.
- Outfit swaps do not reset distance/phase. A change of item selects matching layer variants for the current pose.
- Registration: 64px source ground boundary y=62, sole ends on row 61 during contact. If padding native 64px to 80px, use consistent (+8,+14) for boundary y=76 and two rows of extra lower transparent margin; no resizing. This puts the new last opaque sole row at 75, whereas #67 uses row 76 for its old support pivot/outline. Resolve that one-pixel convention explicitly during fit, not by nudging individual poses. This is only a proposed registration, not an approval of the resulting in-game apparent height.

## Gemini image-only prompt (side RUN)

Attach #68 art/base_side.png for identity and #67 Stride.png for pose rhythm only. Avoid copying the reference's broken flight or abbreviated foot. Start with eight keys; request PNGs, not videos.

```text
Create a production-ready ORIGINAL 2D pixel-art game sprite sheet for Voxel Dawn.
Image A defines the face, body silhouette, proportions and palette. Image B is
only an eight-phase movement guide; use the leg rhythm, not its character design.
Use a fixed slightly elevated three-quarter view, facing screen right. One
adult chibi base wearing a plain light-gray undershirt and dark shorts, no hair,
gear, weapon or accessories. Preserve the same face and skull volume in every pose.

EXACTLY 8 frames, left-to-right in ONE row, each a native 64x64 logical pixel cell,
total 512x64, transparent RGBA. All cells share the same origin. Ground boundary
y=62; grounded sole ends at row 61. Full body fits in every cell. No cropping,
automatic recentering, per-frame scaling, borders, numbers or text.

K0 far contact, K1 compression, K2 passing/toe-off, K3 flight,
K4 near contact, K5 compression, K6 passing/toe-off, K7 flight.
Opposite arms counter-swing, alternate the lead leg naturally. Keep each foot
anatomically complete, with distinguishable heel and toe. A darker far leg
creates depth and negative space separates the feet. In flight both soles lift.
Head volume and eye pattern stay identical; only modest whole-head bob.
No duplicate K0 at the end. K7 must lead naturally back into K0.

TRUE low-resolution pixel art: opaque flat color clusters, hard square pixels
on one logical grid, compact consistent palette, one-pixel dark contour, no
antialiasing, no gradients, no soft shading, no subpixel edges, no blur, no
motion trails, no mixed pixel sizes, no 3D render or painted illustration.
If exact native resolution is not supported, return a uniform integer-scale
nearest-neighbor enlargement of the entire 512x64 sheet. Never upscale by
smoothing. Static PNG image only, no GIF or video.
```

If Gemini cannot preserve the same identity in a sheet, generate one corrected 64px pose at a time using the same base and approved neighboring key. First approve the eight poses, then generate only one distinct in-between per adjacent pair for 16, or two for 24. Use key originals independently, not previous AI intermediates. Never blend alphas. Pixel dimensions and alpha must be validated on the actual PNG output; the prompt alone cannot guarantee compliance.

## Remaining gate

Need the approved native pixel PNGs from the user or A before fitting this rig to the new head and outfit. No new art or video authored here. Need a Studio 1x inspection of ground contact, flight, stop and direction change, outfit/footwear swap during a run, grip/muzzle and second-client behavior. The reference's asset rights are internal only pending confirmation. #67 stays draft, #68 stays a reference, no merge or production switch.

## PNG intake (B, before art fitting)

A newly supplied side RUN sheet can now be checked without opening Studio or generating art. Use Python 3 and Pillow (`python -m pip install Pillow` if not already installed). From `prototypes/base-v2`:

```sh
python sprite_import.py /path/to/run.png --frames 8
python sprite_import.py /path/to/run.png --frames 8 --out imported-run
python -m unittest -v test_sprite_import.py
```

- The first command is report-only. The second is optional and writes only the original native logical pixels, full 64×64 registered cells and a JSON manifest to a new directory. An existing output directory is refused; no source files are overwritten.
- For 8/16/24 frames, expected native dimensions are 512×64 / 1024×64 / 1536×64. Exact integer enlarged sheets are accepted only if every logical block is uniform. No blur, stretch, automatic centering, background removal or interpolation. Invisible RGB values are normalized to zero.
- Phase order follows the prompt (far contact first). Contact keys end on row 61, flight keys must clear the ground, and no frame may extend below that line. Empty cells, opaque backgrounds and partial alpha fail. Duplicate pixels and possible clipping are warnings. Do not use a different phase convention without editing the contract.
- A structural PASS is not art approval: the script cannot infer whether both legs remain anatomically complete, identify feet versus another opaque region, check sensitive silhouettes or verify the original design's face. Those are still manual checks. Nor does it prove foot drift, outfit fit, or in-game playback.
- Local result: 12/12 unittest cases passed with structural fixtures; existing motion-study also passed. No new art asset yet; no Studio run. No generated PNGs are committed.
