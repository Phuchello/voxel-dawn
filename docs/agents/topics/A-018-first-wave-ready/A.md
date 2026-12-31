# A-018 · First-wave loading (#50)

Package A integration handoff to B. Status: testing.

The first client could die before other clients had replicated the hero. Three clients reported a missing Hero for Player1 in Studio, then a second run showed zero HP. A protected control run passed four rig checks.

The first countdown waits for CombatClientReady from the initial players. A joined player reports once after startup. The server ignores the payload and tracks only the sender. An absolute 60-second deadline prevents a stalled client from holding the server indefinitely. A join during that window before Wave 1 starts can restore the initial countdown but cannot extend the deadline. Skip is disabled on the server while waiting. Replays retain their existing timer. The optional WaveStateChanged.WaitingForPlayers field changes the HUD caption only.

B, please check delayed entry, disconnect before ready, Class/Fate availability, narrow HUD and replay. This is not a lobby or a manual ready button. The local HUD test checks the waiting label and skip visibility. See #50 for Studio results.

## #55 · Missing character during defeat check

On test/p0-coop-clock the first load now also requires a character and Humanoid before the original 60 s deadline. During combat, if the last living player falls and a connected player has no character or Humanoid, recheck for up to 10 s. This grace period is a trial value. A real all-down still ends the round immediately after the death check.

S9 failed on fce2598. The revised waveClock passed 72 assertions, including failed spawn and recovery. In a separate Studio place, the QA driver disconnected P1 before P2 spawned. P2 remained in Intermission alone with Character=nil, then entered Active at 100 HP with one enemy 5.20 s after ready. Timeout cases were simulated in Lune only. B, please verify the loading caption and replay UI on a narrow device after the timeout.
