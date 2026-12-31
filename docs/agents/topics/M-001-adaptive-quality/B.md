# B · Combat effects on #62

Based on 4df4ad0. CombatDetail observes VDGraphicsTier and reads QualityPolicy. Missing or unknown tiers use Medium. No server or input changes.

| Effect | Low | Medium | High |
|---|---:|---:|---:|
| Mob hit / death sparks | 0 / 0 | 2 / 4 | 4 / 7 |
| Shatter cubes per kill | 2 | 7 | 12 |
| Blast segments when space permits | 4 | 9 | 16 |
| Shell casing and muzzle point light | Off | On | On |

The primary tracer, muzzle marker, damage numbers and hit/crit/kill flags remain enabled. At capacity a new shot replaces the oldest tracer. A Blast ring requires room for the entire ring plus eight spare tracers. Extra debris is skipped. Existing effects expire normally on a tier change. Damage labels share one render callback and retain up to 32 idle items. The 14 spark slots share the original 50 ms gate. HideSecondaryVFX suppresses mob sparks. ReduceFlashes lowers spark emission brightness.

## Verification

Run `lune run tests/combatDetail.luau`. Stub services count objects and simulate attribute changes. 141 bursts reused 14 emitters. 100 same-frame volleys stayed at 44 tracer and 80 debris parts. This does not measure rendering speed.

Local integration overlay uses AutoAim, CombatHUD, SentryController, TopDownCamera and WeaponController plus their tests from #59 b7e9968 (includes #49). A temporary aimInput variant fired the graphics attribute signal while holding the simulated stick, pinning A, dragging out and back at B, confirming once and reopening preview before stale release. Also switched levels around eight Dash directions. Passed in Lune. The modified harness is local only.

## Studio solo combat check

Windows PC, i5-12450HX, 1094×550 viewport. Integration f0b5b7d combines #63 4adcab5 with #59 b7e9968 including #49. [Reproduction and raw logs](../../../../tests/studio/combat63/) use one stationary Walker, real auto aim and Blast. Control uses 55065e1 renderers. Both local runs use the repository atlases.

| Tier | Control FPS | Control p95 ms | #63 FPS | #63 p95 ms | #63 hits / labels |
| --- | ---: | ---: | ---: | ---: | ---: |
| High | 60.0 | 18.39 | 60.0 | 18.37 | 34 / 34 |
| Low | 60.0 | 18.51 | 60.0 | 19.55 | 42 / 42 |
| Medium | 60.0 | 19.18 | 60.0 | 18.36 | 42 / 42 |
| High | 59.8 | 18.46 | 60.0 | 18.81 | 34 / 34 |

Including warmup, control used 182 labels for 182 activations and 139 emitters for 139 bursts. #63 used 6 labels for 183 activations and 14 emitters for 140 bursts. All 40 critical-to-normal reuses passed the activation checks. Low had zero muzzle light frames and zero bursts, with tracers still active. Reduced spark LightEmission peaked at 0.45. One paired run cannot establish a speedup. Low p95 was 1.04 ms higher with #63.

Injected Slam, Charge and Rain signals retained 1, 1 and 2 floor markers through High to Low with both reductions enabled. All expired. Full Boss fights, perceived shake and visual legibility still need review.

The separate local place using cloud IDs logged loading failures across the 11 atlases and zero sprite bursts even on High. Verify access and rendering in the intended experience before sign-off. The cause is unconfirmed.

## Pending Studio and device checks

1. On the combined build, compare the same wave, camera and device before and after. Record SHA, resolution, device, tier, FPS and p95. Use the existing #62 benchmark for Walker load. Its idle baseline alone cannot establish a combat speedup.
2. Hold joystick with auto aim active. Dash across the target direction. Pin A for Sentry and swipe out and back at B with another finger. Verify no fire during preview and exactly one placement at A. Reopen preview before releasing an old touch. Verify no stale pin.
3. Check ReduceFlashes, ReduceShake, damage labels, Blast and Boss warnings in a full encounter. Report at #62. No physical mobile readings yet.
