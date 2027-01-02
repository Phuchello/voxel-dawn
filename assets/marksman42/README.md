# Marksman · first art review

![Night](night.png)
![Blood Moon](bloodmoon.png)

Both 640×420 handoff boards are from A-013 at c82d234. Same south-facing pose, 12 px/stud. Top left (108,264) + local feet (24,46) = (132,310). The dashed box and baseline belong to the reference. The 42 px silhouette includes the hat. Compare against Wolf 34, Pilgrim 48 and Warden 114 at 1.65×.

![Four directions at 1x](poses.png)

Left to right S, N, NW, NE. Night above Blood Moon. Separate transparent [source pose](marksman.png) and [layer atlas](atlas.png). All cells are 48×48. Atlas rows from top to bottom are scarf, body including face, outfit, hair, detachable cap, rifle with hands and flash. Draw body → outfit → hair → scarf → cap → rifle for S. Move rifle behind body for rear views. Flash draws last. Hide cap and flash to reproduce the second row below.

![Four poses with and without the cap, then grayscale comparisons](details.png)

Rear muzzle pixel coordinates from top left are N (38,10), NW (6,16), NE (41,16). These are static painted poses, not server ray origins. Check transitions, cover, removal of duplicate 3D visuals and touch in Studio before runtime approval. No changes to the game, other classes or QA archive.
