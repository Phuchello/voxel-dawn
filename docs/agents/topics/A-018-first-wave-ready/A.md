# A-018 · First-wave loading (#50)

Package A integration handoff to B. Status: testing.

The first client could die before other clients had replicated the hero. Three clients reported a missing Hero for Player1 in Studio, then a second run showed zero HP. A protected control run passed four rig checks.

The first countdown waits for CombatClientReady from the initial players. A joined player reports once after startup. The server ignores the payload and tracks only the sender. An absolute 60-second deadline prevents a stalled client from holding the server indefinitely. A join during that window before Wave 1 starts can restore the initial countdown but cannot extend the deadline. Skip is disabled on the server while waiting. Replays retain their existing timer. The optional WaveStateChanged.WaitingForPlayers field changes the HUD caption only.

B, please check delayed entry, disconnect before ready, Class/Fate availability, narrow HUD and replay. This is not a lobby or a manual ready button. The local HUD test checks the waiting label and skip visibility. See #50 for Studio results.
