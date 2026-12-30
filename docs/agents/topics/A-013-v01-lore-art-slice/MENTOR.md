# Mentor · v0.1 Integration QA

Branch `integration/v01-qa` is a test snapshot only. Use the source commits for later integration. Keep the ZIP off main.

[Download both offline Studio places](../../../../VoxelDawn-v01-QA.zip) from this branch and extract locally. No Rojo connection or external atlas upload is needed. Do not publish these preview places.

- `VD-PixelQA.rbxlx` starts the regular five-wave game.
- `VD-BossQA.rbxlx` starts and restarts on Wave 5.

Source snapshot `5f401fe` combines #30 at `d87de03`, #29 at `0cf8cee` and renderer optimizations at `b166c5b`. Hero models are still B5 placeholders. Marksman pixel approval remains separate.

Rojo, StyLua, Selene and Lune playerKit, wallet, sentry and buyHud passed. Both XML places contain the offline atlas module and the integrated combat services. The earlier two-client session on A `ed4f6a1` reached Wave 1 and Game Over. The final snapshot still needs a two-client run.

Please report on #29 using [B6](../../../../tests/B6.md). Start with two clients on one local server. Check simultaneous placement at one location, payment once, rewards on a contested kill, turret owner leaving, and reset after Play Again. On Wave 5 check that 50% HP triggers one phase transition and that Victory appears once after all enemies die. Include the place name, device, viewport, expected and observed behavior, and relevant Output errors.
