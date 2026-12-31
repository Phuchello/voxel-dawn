# Arena auto aim and fire

- Package A / integration handoff to B, trial v1, issue #43
- Branch `feat/auto-aim-43`, awaiting B input

Phuc requested a hands-free Arena trial. X or the HUD button cycles AUTO AIM + FIRE, AIM + AUTO FIRE and MANUAL. Hold left mouse to override the default. Placement suspends firing. No automated Dash, class skill or camera look-ahead toward auto targets.

The client selects living, configured enemies in VoxelDawnEnemies, checks screen bounds and casts horizontally from the muzzle against the same folders as WeaponService. A challenger must be about 20% closer unless within six studs. No server, weapon stats or remote changes. A should keep EnemyKind, EnemyId, HP, Invulnerable and queryable hitboxes consistent.

Studio solo on the trial branch, stationary with no mouse input, cleared Wave 1 with six kills, 100 HP and 15/30 rifle rounds. X cycled all three labels. Switched to shotgun in Wave 2. Simulated cover, targeting, placement and intro in Lune. Combined HUD tests and Rojo build with #37 at 2d6042e passed.

B, please check two independent clients, joystick plus skill input, temporary mouse aim at the Boss, placement cancellation and replay in Studio. Confirm the future directional skill aiming signal before adding that integration. No two-client or device result yet.

P0 review #50. Keep the 1.8s intro pause in all modes for now. WaveService holds new spawns during the intro. Verify existing enemies separately if wave composition changes. A weapon switch clears the target but preserves held fire. Cyan compact ticks indicate automatic aim, white ticks manual.
