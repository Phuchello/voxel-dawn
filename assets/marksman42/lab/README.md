# Marksman Studio lab

Private Studio Play test only. This directory does not run under Rojo. It builds two offline copies from the unpacked v0.1 integration QA ZIP (56cf318). Keep generated places outside the repo. Do not publish them.

Run from this directory with Python 3, ImageMagick convert and Lune.

```
python build.py /path/to/unpacked-qa ../motion/poses.png /tmp/marksman-qa
lune run test.luau
```

The distributed preview uses the same QA snapshot with the B6 end-card fix from 3149f49. The builder preserves the input HUD. It adds a Studio module and a protected image decode to the client preview, with no server changes.

Play as Marksman with Voxel Rifle. Press J to compare pixel and voxel, K to compare muted cyan and red. Try standing, running behind the crate, firing while strafing, switching weapons, dying and replaying. Inspect the character and gun for double images. Shotgun, other classes and remote players keep their original visuals. The server still uses the actual 3D muzzle. Four directional poses approximate the aim, so the painted muzzle and tracer may diverge. The 42 px source scales with camera distance. This lab does not implement new cover fading or a new arena.

The Lune test uses mocked signals and objects. Verify actual rendering, occlusion, contact shadow, input, respawn and recoil in Roblox Studio. If the sprite is missing check Output for image allocation errors. If the renderer fails the preview should restore the model.

Revision 2 requires the updated 624×480 motion atlas. Each scarf group has five rows (south-right, north, northwest, northeast, south-left). Left/right changes use a small horizontal dead band. Only the southern weapon, hands and flash are mirrored. The outer columns remain transparent. This is discrete posing, not continuous aim. Test whether the server tracer origin appears detached while strafing.
