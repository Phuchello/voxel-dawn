# Enemy pose experiment from #47

Run from the repository root with `lune run prototypes/boss-motion-47/check.luau`.

This retains the bounded enemy pose experiment from 250bffa separately from the Hero rig merged in #58. The test samples the actual renderer timing curves against the current Boss atlas. It checks frame ranges only. It does not play a clip or verify telegraph alignment in Studio.

The old BossFrame function assumed a 39-frame attack and CleaveImpactFrame. The current renderer has dedicated slam, charge_windup and rain_windup clips. Keep the production renderer, ReduceFlashes behavior and asset IDs unchanged. Before enabling pose offsets, check contact shadows, flashes, hit timing and weapon alignment on both clients.
