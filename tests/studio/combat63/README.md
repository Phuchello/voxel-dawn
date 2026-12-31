# Combat #63 Studio check

Run from the #49 + #59 + #63 integration tree (f0b5b7d) with Git, Node 20+, Rojo and pngjs 7 available to Node. Each command prints a separate disposable place under build. Open one at a time, Play solo, leave the input idle and wait for [QA63] DONE in client Output. Read workspace:GetAttribute("Report63") on the client. Never publish these instrumented places.

    node tests/studio/combat63/build.cjs
    node tests/studio/combat63/build.cjs --local
    node tests/studio/combat63/build.cjs --local --control

The first uses configured asset IDs. The second and third use the existing Studio preview decoder and packaged PNGs. Control restores CombatVFX and PixelSpriteRenderer from 55065e1. Both keep the same auto aim and weapon code. The builder patches exact source strings and should fail if a hook moves.

The server substitutes one stationary Walker at 150x health for the spawn queue. The client selects Blast and observes real WeaponEffect events. After the first hit and three seconds of warmup it samples four six-second windows, enabling ReduceFlashes and ReduceShake on Low and Medium. Client-only QA globals connect counters to injected code in copied scripts. No QA remote or instrumentation goes in src.

* shots counts local weapon events. hits counts positive damage on Walker. Frame counters count frames with a lit muzzle or visible tracer. Spark counts measure Emit calls. A burst can cross a sampling boundary.
* Totals include warmup and tier transitions. unique and emitters count distinct instances used. bad checks label enabled state, text transparency and CRIT prefix at activation. reducedMax measures the highest LightEmission while ReduceFlashes is enabled.
* The final three rows use simulated BossTelegraph events sent through the real client renderer. They count visible floor markers before and after switching High to Low with reductions, then after expiry. Check for 1, 1 and 2 markers respectively and zero residuals. These counters do not measure perceived brightness, screen shake, occlusion or readability.
* DONE marks completion only. Compare results manually and check Output for asset warnings. The first cloud run used strong references for instance counting. Both local runs used weak keys.
