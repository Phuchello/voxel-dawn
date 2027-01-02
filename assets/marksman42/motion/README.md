# Marksman · motion study 01

| Night | Blood Moon |
| --- | --- |
| ![Night](night.gif) | ![Blood Moon](bloodmoon.gif) |

Two 100-frame previews at 12 fps. Original scale, 12 pixels per stud. Both use the muted cyan scarf. Watch the feet and contact shadow while the character crosses the crate, then the turn to the lit beacon. Animation timing is for review.

| Frames (zero based) | Action |
| --- | --- |
| 0–11 | Breathe in front of cover |
| 12–37 | Strafe left aiming NE, turn north and fire |
| 38–63 | Run right behind cover, aim and shoot NW |
| 64–73 | Pause and turn toward the beacon |
| 74–99 | Move south, then return left facing south and shoot |

![Left red, right muted cyan. Top Night, bottom Blood Moon](scarves.png)

The full scarf comparison is 672×432. Open the image at 100%. Red blends into the warning ring, particularly in the lower left. Cyan is my pick for the next pass.

[Motion atlas](poses.png) · 624×480, 48×48 cells. Foot anchor (24,46), standing silhouette 42 pixels including cap. Rows 1–5 red SE/N/NW/NE/SW, rows 6–10 cyan in the same order. Columns 1–2 idle, 3–10 lateral stride, 11 flash, 12 recoil, 13 recovery. The preview adapts foot direction and combines aimed shots with running. The atlas shows each action separately. Editable source layers remain in the parent folder.

Offline composition with package A environment sprites from the 4195dd0 QA snapshot. Lighting, hazard ring and crate fade are illustrative. No changes to cover, collision, server aim, gameplay or the Roblox renderer. Only one 2D rifle is drawn. Check actual depth ordering, foot sliding, 3D model hiding and muzzle alignment in Studio separately.

[Second pass on southern aim](strafe.png). The original GIFs above show the first pass.
