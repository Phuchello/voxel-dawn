# M-001 · Adaptive graphics and repeatable load test

Read LocalPlayer:GetAttribute("VDGraphicsTier") or "Medium" and listen for changes locally. Do not send the tier to the server. Only AdaptiveQuality writes it. Profiles in src/client/QualityPolicy.luau. Keep damage, danger telegraphs, spawn times, aim, input, hitboxes, accessibility preferences and AI identical.

Start Medium. Ignore the first 3 seconds. Three consecutive one-second windows below 43 FPS (High) or 28 (Medium) drop one tier. Ten windows at or above 38 (Low) or 55 (Medium) restore one. Gaps over 500 ms reset the streaks. No device heuristics, frame cap or Roblox graphics overrides.

| Tier | Ambient / burst particles | Arena tile updates/s | Mob idle/run refresh/s |
|---|---|---|---|
| Low | 20% | 4 | 6 |
| Medium | 55% | 6 | 10 |
| High | 100% | 8 | native |

Low hides secondary sprite effects. Position interpolation, facing changes, Boss poses and combat clips bypass mob throttling. Arena decoration clock pauses in Camp. Budget affects presentation only. Atlas memory is unchanged.

## Open coordination
- Anti / A: integrate the tier into Emberfall. Stop decorative loops outside Camp. Cull distant lights, water and sparks. Keep Gate, interaction feedback and depth sorting readable. Report comparable spawn and Gate results.
- Minh Anh / B: pool optional tracers and hit sparks, scale emission with the tier, preserve joystick, Dash, Sentry placement, weapon timing and hit feedback. Test touch while changing tiers. Report device, build, p95 and FPS.
- Keep one controller. No parallel FPS monitors in feature code.

## Studio QA
Run python tools/quality/build.py with Rojo on PATH. Open build/VD-Quality-QA.rbxl in Studio, Play solo, leave camera and controls alone for about 65 seconds. Never publish this file. The builder copies source to a temporary directory, replaces WaveService startup, raises only the disposable cap to 100 and spawns invulnerable Walkers around a protected player. Normal game cap stays 40.

Each 15 s stage uses 4 s warmup, ~9 s measurement, then slack. Read [VDQA] in Output. Reject INVALID, missing stages and failed atlas loads. FPS is frames / elapsed. P95 is nearest rank in ms. Tier and total Studio memory are end samples. AI is the mean of sampled server SimStepMs (20-step averages). RX/TX are sampled Stats rates in Kbps. Repeat on the same device and viewport. This does not measure mobile hardware, Boss, volleys, Camp, four clients or a full wave run.


## First local Studio run on base 622fb93
Solo, fallback arena, Walker atlas ready, High at the end of each stage. No invalid samples reported. One unrelated audio asset type warning for 203785492. This is a baseline, not a before/after comparison.

| Walkers | FPS | Mean ms | P95 ms | Studio MB | AI ms | RX / TX Kbps |
|---|---|---|---|---|---|---|
| 10 | 60 | 16.7 | 18.2 | 2666 | 0.64 | 36.5 / 18.6 |
| 30 | 60 | 16.7 | 19.7 | 2647 | 2.15 | 126.4 / 61.5 |
| 50 | 60 | 16.7 | 20.5 | 2654 | 3.59 | 229.1 / 108.2 |
| 100 | 60 | 16.7 | 22.1 | 2566 | 5.53 | 528.5 / 234.6 |
