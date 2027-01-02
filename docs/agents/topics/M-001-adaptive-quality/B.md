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

## Pending Studio and device checks

1. On the combined build, compare the same wave, camera and device before and after. Record SHA, resolution, device, tier, FPS and p95. Use the existing #62 benchmark for Walker load. Its idle baseline alone cannot establish a combat speedup.
2. Hold joystick with auto aim active. Dash across the target direction. Pin A for Sentry and swipe out and back at B with another finger. Verify no fire during preview and exactly one placement at A. Reopen preview before releasing an old touch. Verify no stale pin.
3. Check ReduceFlashes, ReduceShake, damage labels, Blast and Boss warnings while quality changes. Report at #62. No Studio or physical mobile readings yet.
