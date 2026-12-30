# Marksman motion study

An offline, layered motion preview based on the approved wardrobe source from
[#39](https://github.com/Phuchello/voxel-dawn/pull/39), commit
`dfe84aab4ce18b3730208302e9d4ac1d37797144`, plus the separately approved Iris
source from [#40](https://github.com/Phuchello/voxel-dawn/pull/40), commit
`14040743e06a83b247cdd4fb2ff6dfb3e1e69988`. This is a new study for review,
with no Roblox runtime integration.

![Four wardrobe combinations in motion](preview.gif)

[All twenty-four front/back combinations](contact-sheet.png)

The [42 px shooting preview in #31](https://github.com/Phuchello/voxel-dawn/pull/31)
could replace the entire run frame for longer
than the Rifle's 0.125 second firing interval. Here, distance-driven leg motion
continues while independent timers control firing, recoil, reload and switching.
Feet keep their floor coordinates during each support interval; the preview
reports displacement of the rasterized sole, including changes of facing.

## Run and reproduce

Requires Node 22 or newer. From this directory:

```sh
npm install --ignore-scripts
npm run check
npm test
npm run test:raster
```

`npm run build` writes `build/marksman-motion/MarksmanMotion.html` at the repository
root. Open that file in a browser. It contains its scripts and source images and
does not load fonts, libraries or other resources from the network. The builder
also supports `node build.cjs --out /absolute/path/MarksmanMotion.html`.

The native Canvas check writes its measurements, a contact sheet and a silent
frame sequence under `build/marksman-motion/`. Native Canvas checks exercise the
renderer; they do not test browser layout, pointer/keyboard events or Roblox.

To reproduce the committed GIF after generating the frames, run from the
repository root with FFmpeg installed:

```sh
ffmpeg -framerate 12 -i build/marksman-motion/frames/frame-%03d.png -filter_complex '[0:v]split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=none' -loop 0 build/marksman-motion/preview.gif
```

## Controls and coverage

- Change Silver Bob / Copper Braids / Iris ponytail, Scout Cap and Trail Coat /
  Tide Mantle independently. The preview initially shows Iris + Tide Mantle,
  no cap, following the next-motion priority in the latest #40 review. This is
  not a change to the game's default appearance.
- Review a one-pixel idle breath, walk, run, start, stop, front/back turns and
  upper-body weapon actions.
- Select the two-second strafe sequence for sustained fire with a turn during
  the burst. Select the reload sequence to keep running through reload and a
  Rifle-to-Shotgun switch.
- In Manual mode, use WASD or arrows, Shift to run, pointer to aim/fire, R to
  reload, 1/2 to change weapons and Space to dash. The toolbar provides the same
  action commands. Camp rest blocks shots and animates the gun downward.
- Selecting a weapon or front/back view directly enters Manual mode, preserving
  the current weapon and aim until the selected command changes them.
- Pause freezes simulation time. Appearance, theme and facing can still change.
  Weapon/Camp selections take effect as commands; their timed transitions
  continue when playback resumes. Reload and Dash are queued until playback.
  Restart clears queued controls.
- Inspect at 1x, then use 2x to inspect pixels. The transparent-frame download is
  a review image, not a runtime sprite sheet.

## Source and coordinate contract

| Input | Handling |
| --- | --- |
| `assets/marksman-wardrobe/layers.png` | Unchanged 640 x 160 atlas, eight columns and two views |
| `sources/iris-layers.png` | Byte-for-byte copy of the #40 atlas at the pinned commit; only its hair columns 4/6 are used |
| Source cell | 80 x 80; the rendered display scale remains adjustable |
| Global sole in both source rows | y = 76, already baked into #39; no second north +1 adjustment |
| Individual left/right shoes | Their lowest opaque source pixels register to separate floor contacts |
| `assets/models/wpn_voxel_rifle.bbmodel` | Its own boxes, embedded palette, Grip and Muzzle |
| `assets/models/wpn_pixel_shotgun.bbmodel` | Separate geometry and Muzzle, not a scaled Rifle |

The weapon Muzzle origins are `[0, 0, -8.1]` for Rifle and `[0, 0.3, -6.5]`
for Shotgun. The preview projects each model relative to its Grip, then applies
the same transform to its geometry and muzzle flash. This checks the preview
transform chain; it does not validate a Roblox `WeaponMount` or live raycast.

`motion.mjs` uses native floor pixels, not studs. Its magazine sizes, firing
intervals and reload durations match the repository's weapon config; the tests
read that config to detect disagreement. Walking, dash speed and action poses
are study values, not changes to gameplay tuning.

`renderer.mjs` segments the existing source pixels into head, torso, arms,
scarf/tails and shoes. Short procedural connectors bridge the hip to the moving
shoes. Iris receives a separate distal-ponytail mask, so its damped turn response
does not move the scalp or cap. These masks and connectors need art review.
No source PNG or Blockbench model is rewritten. Copper Braids remains available;
the #40 source never replaces the braid columns in the #39 atlas.

The new [#41 hair boards](https://github.com/Phuchello/voxel-dawn/pull/41) are
approved references. The requested M02/F02 (or F06) static prototypes remain a
separate follow-up; this study does not import the boards or claim twenty-four
implemented hairstyles.

## What the measurements mean

The pose tests check shot cadence, continuous leg motion while firing/reloading,
fixed support coordinates, stop settling, facing hysteresis, Camp suppression
and time-step consistency. The raster checks additionally inspect rendered
foot pixels against a fixed measurement floor and verify weapon-specific
muzzle flashes. Contact history must be accumulated across sequential frames;
independent calls to `motionStudy.sample()` reset that history.

The floor is a neutral diagnostic grid with fixed reference stones. Night and
Blood Moon are preview palettes. The optional foreground block is a depth-sorted
diagnostic shape. None of these are Emberfall V8 art or Studio lighting.

### Recorded offline result

All eleven pose tests and five native raster groups passed with Node 24.24.0,
pngjs 7.0.0 and native Canvas 0.1.100. The exact tested source hashes,
pass/fail results and measurement samples are in
[raster-results.json](raster-results.json).

All twenty-four static combinations retain the sampled source face/head pixels
and visible boots. The four Iris tail masks retain their 104 source pixels each;
changing the cap preserves their side and applies the approved eight-pixel
vertical offset. Twenty stress poses, including the lag bounds, produced zero
overlap with the cap pixels. The stationary turn test records a visible delayed
tail response, a fixed attachment row and zero remaining raster displacement
after settling.

The two-second run contained 16 Rifle shots and 191 frames with visible leg
movement. Independently sampled sole centroids covered eight support intervals
across 225 samples; 15 overlapping-shoe samples could not be separated and were
excluded. Maximum measured contact drift was 0.5 native pixels, with zero
disagreement between sampled output and the renderer report in those samples.
This result covers that tested sequence on the neutral floor, not all possible
movement paths or a Studio scene.

## Remaining review gates

- Review Copper Braids with both outfits during movement, stopping, rear turns
  and cap changes. Check the collar, hair intersections, hand contact and the
  procedural leg connectors at 1x.
- Prioritize Iris turn lag, clearance from the cap brim and the ponytail staying
  on the same character side when only the cap changes. Static approval in #40
  is not motion or Studio approval.
- Repeat the foot and foreground checks on the actual Emberfall V8 stone path,
  with its occluders and agreed camera scale, after A provides a source path.
- Test the standalone HTML in a real browser. The current environment could
  run native Canvas checks but could not reach the workspace server from its
  cloud browser.
- Validate in Roblox Studio before any runtime integration. This study has two
  source views, not eight directional animations; it does not implement Hurt or
  Death, network replication, physics, hit detection or authoritative ammo.
- PR #37 remains a separate Draft until its required real two-client checks,
  rig drift, Muzzle direction and selection-window timing evidence are recorded.

The sources approved in #39/#40 and their approvals are unchanged. Approval of
this motion study and runtime integration remain separate decisions.
