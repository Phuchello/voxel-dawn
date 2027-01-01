# Live animation QA — 2026-12-31

Base: main `622fb93`. PR #47 was closed; Hero motion and enemy/Boss work were integrated independently in #58/#60. This follow-up preserves those changes and only fixes Hero foot contact.

Found in live Studio: all three voxel Heroes stood **0.700 stud above the arena floor**. The fixed `+0.2` rig offset did not account for Humanoid HipHeight. `HeroMotionRig.GroundOffset` now aligns known Boot soles with the avatar's ground plane, including R6 leg height. Models without recognized boots retain the existing offset. A small per-leg lift reduces floor intersection during diagonal strides.

Observed on the isolated QA before/after fix:

- All three Classes: standing/rest foot gap **0.700 → approximately 0.000 stud**.
- Actual rendered Motor6D part-position error rounded to **0.0000 stud**.
- With the newer PlayerKit: both weapon muzzle errors rounded to **0.0000 stud**, including after switches and respawns.
- Real `tryDash` executed for all three Classes; observed peak velocity **40.25 studs/s** in this test setup. This is an observation, not a performance benchmark or a proposed speed change.
- Small residual sole intersection: approximately **0.045 stud** during diagonal movement and **0.051 stud** during one Dash sample, below one source pixel at 12 px/stud.

An earlier Boss QA using the old atlas completed **14 attacks, 16 rendered-frame checks**, Phase 1/2, both Reduce Flashes modes, defeat and Victory. That result applies to the old atlas only. Current main already carries separate Boss integration and frame-bound validation from #60; this patch does not replace or retime it.

The ignored local `build/` folder contains a Studio-only scripted inspection module and builder. They are not mapped into the normal Rojo project. The disposable place includes input/respawn hooks and exercises forward/backward/strafe/diagonal movement, real Dash, stop, front view, both weapons and three real Class rigs.

Checks: Rojo build, StyLua and the animation/gameplay Lune suites. Lune physics/input remain mocked; the numeric observations above came from actual Studio play. Two-client, touch and 50/100-AI performance tests remain outside this solo pass. Do not use protected or scripted QA places as release builds.

## Follow-up `a7abef4` (Lune only, not yet run in Studio)

The Studio observations above, including the 0.045 / 0.051 stud intersection, describe `cd8fcb5`. `a7abef4` changed the walking pose and the rig spawn timing afterwards.

Lune measurement of the lowest Boot corner, 120 samples per stride at 14 studs/s, straight and diagonal, all three Classes: **-0.000021 to +0.09999 stud**, with **0/120** samples where both soles were off the floor. All leg parts, seven directions, walk and Dash speed (240 samples each): deepest intersection is **0.0023 stud** walking and **0.040 stud** dashing (both Toe), below one source pixel (0.083 stud); no sample had both sides above 0.01 stud.

Still to check in Studio: standing, straight and diagonal walk, Dash, respawn (rig appears once, at floor height), Class choice and both weapons.
