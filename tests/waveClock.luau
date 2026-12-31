-- tests/waveClock.luau
-- Run from repo root: lune run tests/waveClock.luau
-- Drives the REAL src/server/WaveService.luau under a simulated clock (no Roblox server):
--  - 4 players joining/ready at different speeds
--  - disconnect during countdown and mid-wave
--  - late joiner forcing wait, and a never-ready player (deadline fallback)
--  - Skip diamonds bookkeeping
--  - GameOver / respawn / Replay
--  - wave spawn timing (cadence, single side, Blood Moon mutator, boss, Victory finale)
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rbx = require("@lune/roblox")
local function makeRng(seed)
	local s = seed % 4294967296
	-- WaveService calls these with colon syntax, so `self` is the rng table.
	return {
		NextInteger = function(_, a, b)
			s = (s * 1664525 + 1013904223) % 4294967296
			return a + s % (b - a + 1)
		end,
		NextNumber = function(_, a, b)
			s = (s * 1664525 + 1013904223) % 4294967296
			return a + (s / 4294967296) * (b - a)
		end,
	}
end
local new = rbx.Instance.new

-- Lune's rbx Humanoid has no settable .Died property, so each hero carries a
-- plain-table humanoid proxy that the two lookups below hand back to WaveService.
local function makeHumanoid()
	local hum = {
		Health = 100,
		MaxHealth = 100,
		_died = nil,
		IsA = function(_, cls)
			return cls == "Humanoid"
		end,
	}
	hum.Died = {
		Connect = function(_, cb)
			hum._died = cb
		end,
	}
	return hum
end

-- WaveService only needs Character:FindFirstChildOfClass/WaitForChild("Humanoid")
-- and Humanoid.Died/.Health/.IsA. A plain table avoids Lune's rbx dispatch quirks.
local function newHero()
	local hum = makeHumanoid()
	return {
		Humanoid = hum,
		FindFirstChildOfClass = function(self, cls)
			if cls == "Humanoid" then
				return hum
			end
			return nil
		end,
		WaitForChild = function(self, name, _timeout)
			if name == "Humanoid" then
				return hum
			end
			return nil
		end,
	}
end

local GameConfig = require("../src/shared/Config/GameConfig")
local STEP = 0.1

local function signal()
	return {
		Connect = function(self, cb)
			self.fire = cb
		end,
	}
end

local function newWorld()
	local w = {
		now = 0.0,
		broadcasts = {}, -- { t, state }
		awards = {}, -- { t, amount }
		spawns = {}, -- { t, kind, pos }
		lighting = {}, -- { t, phase }
		mutator = { speed = 1.0, reward = 1.0 },
		bossCanSpawn = true,
		bossAlive = false,
		beaconFinale = 0,
		weaponResets = 0,
		alive = {}, -- { id, kind }
		nextId = 0,
	}
	local killCb = nil
	local events = {}
	local function getEvent(name)
		if not events[name] then
			events[name] = {
				OnServerEvent = signal(),
				FireAllClients = function(_, state)
					table.insert(w.broadcasts, { t = w.now, state = state })
				end,
				FireClient = function() end,
			}
		end
		return events[name]
	end
	local roster = {}
	local players = {
		CharacterAutoLoads = true,
		PlayerAdded = signal(),
		PlayerRemoving = signal(),
		GetPlayers = function()
			return table.clone(roster)
		end,
	}
	local services = {
		Players = players,
		ReplicatedStorage = {
			Shared = {
				Config = { GameConfig = GameConfig },
				Remotes = { GetEvent = getEvent },
			},
		},
	}
	local cos = {}
	local delays = {}
	local task = {
		spawn = function(f)
			table.insert(cos, coroutine.create(f))
		end,
		wait = function()
			coroutine.yield()
			return STEP
		end,
		delay = function(sec, cb)
			table.insert(delays, { at = w.now + sec, cb = cb })
		end,
		defer = function(cb)
			cb()
		end,
	}
	local env = {
		game = {
			GetService = function(_, name)
				return services[name]
			end,
		},
		require = function(mod)
			return mod
		end,
		os = {
			clock = function()
				return w.now
			end,
		},
		task = task,
		Vector3 = rbx.Vector3,
		Random = {
			new = function()
				return makeRng(0xC0DE) -- deterministic spawn sides
			end,
		},
	}
	local svc = luau.load(fs.readFile("src/server/WaveService.luau"), { environment = env })()

	local enemy = {
		SpawnEnemy = function(kind, opts)
			w.nextId += 1
			table.insert(w.alive, { id = w.nextId, kind = kind })
			table.insert(w.spawns, { t = w.now, kind = kind, pos = opts and opts.SpawnPos })
			return w.nextId
		end,
		ClearAll = function()
			table.clear(w.alive)
		end,
		ClearProjectiles = function() end,
		GetAliveCount = function()
			return #w.alive + (if w.bossAlive then 1 else 0)
		end,
		SetOnEnemyKilled = function(cb)
			killCb = cb
		end,
		SetMutatorModifiers = function(speed, reward)
			w.mutator = { speed = speed, reward = reward }
		end,
	}
	local weapon = {
		AwardDiamondsToAll = function(n)
			table.insert(w.awards, { t = w.now, amount = n })
		end,
		ResetAllPlayers = function()
			w.weaponResets += 1
		end,
	}
	local arena = {
		SetLightingPhase = function(ph)
			table.insert(w.lighting, { t = w.now, phase = ph })
		end,
	}
	local boss = {
		SpawnBoss = function()
			if not w.bossCanSpawn then
				return false
			end
			w.bossAlive = true
			return true
		end,
		ClearBoss = function()
			w.bossAlive = false
		end,
		IsIntroActive = function()
			return false
		end,
	}
	local beacon = {
		TriggerDawnFinale = function()
			w.beaconFinale += 1
		end,
		ResetAll = function() end,
	}

	svc.Init(enemy, weapon, arena, boss, beacon)

	function w.pump(ticks)
		for _ = 1, ticks do
			w.now += STEP
			for _, c in cos do
				if coroutine.status(c) ~= "dead" then
					local ok, err = coroutine.resume(c)
					if not ok then
						error("match loop crashed: " .. tostring(err))
					end
				end
			end
			local due, pending = {}, {}
			for _, d in delays do
				if d.at <= w.now then
					table.insert(due, d.cb)
				else
					table.insert(pending, d)
				end
			end
			delays = pending
			for _, cb in due do
				cb()
			end
		end
	end

	function w.join(name)
		local p = {
			Name = name,
			Parent = players,
			CharacterAdded = signal(),
		}
		p.LoadCharacter = function(self)
			self.Character = newHero()
			self.CharacterAdded.fire(self.Character)
		end
		table.insert(roster, p)
		players.PlayerAdded.fire(p)
		return p
	end

	function w.leave(p)
		local i = table.find(roster, p)
		if i then
			table.remove(roster, i)
		end
		players.PlayerRemoving.fire(p)
		p.Parent = nil
	end

	function w.ready(p)
		events.CombatClientReady.OnServerEvent.fire(p)
	end

	function w.skip(p)
		events.SkipWave.OnServerEvent.fire(p)
	end

	function w.restart(p)
		events.RestartMatch.OnServerEvent.fire(p)
	end

	function w.killEnemy()
		local e = table.remove(w.alive)
		assert(e, "no enemy to kill")
		killCb(e.kind, e.id)
	end

	function w.killBoss()
		w.bossKilledAt = w.now
		w.bossAlive = false
		killCb("CrimsonWarden", -1)
	end

	function w.killHero(p)
		local hum = p.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = 0
		hum._died()
	end

	function w.phase()
		return svc.GetPhase()
	end

	function w.wave()
		return svc.GetCurrentWave()
	end

	function w.stateAt(t)
		for i = #w.broadcasts, 1, -1 do
			if w.broadcasts[i].t <= t then
				return w.broadcasts[i].state
			end
		end
		return nil
	end

	function w.firstTime(pred, limit)
		for _ = 1, limit or 400 do
			w.pump(1)
			local s = w.stateAt(w.now)
			if s and pred(s) then
				return w.now
			end
		end
		error("firstTime: condition not met within limit")
	end

	function w.clearWave()
		local deadline = w.now + 60
		while w.phase() == "Active" do
			assert(
				w.now < deadline,
				"wave " .. w.wave() .. " did not clear in 60 simulated seconds"
			)
			if #w.alive > 0 then
				w.killEnemy()
			elseif w.bossAlive and w.stateAt(w.now).EnemiesRemaining == 1 then
				-- Kill the boss last so Victory must wait for the death clip before Dawn.
				w.killBoss()
			end
			w.pump(1)
		end
	end

	function w.lastAward()
		local a = w.awards[#w.awards]
		return a and a.amount
	end

	return w
end

local fails = {}
local total = 0
local function check(label, cond, extra)
	total += 1
	if cond then
		print("[OK]   " .. label)
	else
		print("[FAIL] " .. label .. (extra and ("  :: " .. extra) or ""))
		table.insert(fails, label)
	end
end
local function allIn(list, lo, hi)
	for _, v in list do
		if v < lo or v > hi then
			return false
		end
	end
	return true
end
local function sideOf(v)
	local h = GameConfig.ARENA_SIZE * 0.5 - 5
	if v.Z < -h * 0.9 then
		return "North"
	elseif v.Z > h * 0.9 then
		return "South"
	elseif v.X < -h * 0.9 then
		return "West"
	end
	return "East"
end

-- S1: 4 players ready at different speeds; countdown frozen while waiting,
-- wave 1 starts 5s after the last load, 6 Walkers on one side at 0.9s cadence.
do
	local w = newWorld()
	local a = w.join("A")
	w.pump(5) -- t=0.5
	local b = w.join("B")
	local c = w.join("C")
	local d = w.join("D")
	w.ready(d)
	w.ready(d) -- duplicate acknowledgement cannot count as another player
	w.pump(10) -- t=1.5
	w.ready(a)
	w.pump(10) -- t=2.5
	w.ready(c)
	w.pump(10) -- t=3.5  (d,a,c ready = 3/4; b still pending)
	local s = w.stateAt(3.5)
	check(
		"S1 still WaitingForPlayers with 3/4 ready",
		s and s.WaitingForPlayers == true,
		"W=" .. tostring(s and s.WaitingForPlayers)
	)
	check("S1 CanSkip blocked while waiting", s and s.CanSkip == false)
	local tReady = w.now
	w.ready(b) -- last load
	local tActive = w.firstTime(function(st)
		return st.Phase == "Active"
	end, 200)
	check(
		"S1 wave1 starts ~5s after last load",
		tActive >= tReady + 4.8 and tActive <= tReady + 5.3,
		"dt=" .. tostring(tActive - tReady)
	)
	w.pump(55) -- enough ticks for 6 spawns @0.9s cadence
	check("S1 six Walker spawns in wave1", #w.spawns == 6, "n=" .. tostring(#w.spawns))
	local diffs = {}
	for i = 2, #w.spawns do
		table.insert(diffs, w.spawns[i].t - w.spawns[i - 1].t)
	end
	check(
		"S1 spawn cadence ≈0.9s (tick-quantized)",
		#diffs == 5 and allIn(diffs, 0.75, 1.05),
		table.concat(diffs, ",")
	)
	local sides = {}
	local nSides = 0
	local kindsOk = true
	for _, sp in w.spawns do
		local sd = sideOf(sp.pos)
		if not sides[sd] then
			nSides += 1
		end
		sides[sd] = true
		kindsOk = kindsOk and sp.kind == "Walker"
	end
	check("S1 all wave1 spawns on one side", nSides == 1 and kindsOk, "sides=" .. tostring(nSides))
	check("S1 no diamonds awarded yet", #w.awards == 0)
	check("S1 lighting Night", w.lighting[1] and w.lighting[1].phase == "Night")
end

-- S2: a player that never reports ready; game must not stall past the 60s deadline.
do
	local w = newWorld()
	local a = w.join("A")
	w.join("B") -- B never ready
	w.ready(a)
	w.pump(550) -- t≈55
	check("S2 still waiting with B silent", w.stateAt(55.1).WaitingForPlayers == true)
	w.skip(a) -- skip must be ignored while waiting
	w.join("C") -- cannot extend the original deadline
	w.pump(10)
	check("S2 rejected skip earns no Diamonds", #w.awards == 0)
	check("S2 skip ignored while waiting", w.stateAt(56.5).Phase == "Intermission")
	local tActive = w.firstTime(function(st)
		return st.Phase == "Active"
	end, 200)
	check(
		"S2 deadline fallback: wave1 at ≈60+5s",
		tActive >= 64.8 and tActive <= 65.3,
		"t=" .. tostring(tActive)
	)
end

-- S3: disconnect mid-countdown and mid-wave; server keeps going, idles at 0 players.
do
	local w = newWorld()
	local a = w.join("A")
	local b = w.join("B")
	local c = w.join("C")
	w.pump(5) -- t=0.5
	w.ready(a)
	w.ready(b) -- a,b are loaded; c joins late and will disconnect before readying
	w.pump(15) -- t=2.0
	w.leave(c) -- disconnect during countdown
	w.pump(10) -- t=3.0
	check(
		"S3 countdown resumes after disconnect (A,B loaded)",
		w.stateAt(3.0).Phase == "Intermission" and w.stateAt(3.0).WaitingForPlayers == false,
		"W=" .. tostring(w.stateAt(3.0).WaitingForPlayers)
	)
	local tActive = w.firstTime(function(st)
		return st.Phase == "Active"
	end, 100)
	check(
		"S3 wave1 starts shortly after C leaves (≈3–9s)",
		tActive >= 3.0 and tActive <= 9.0,
		"t=" .. tostring(tActive)
	)
	w.pump(40) -- into wave1
	check(
		"S3 at least one enemy spawned while 3 -> 2 players",
		#w.spawns > 0,
		"n=" .. tostring(#w.spawns)
	)
	w.leave(b) -- mid-wave disconnect
	w.pump(5)
	check("S3 wave continues after mid-wave disconnect", w.phase() == "Active")
	w.leave(a) -- last player leaves
	w.pump(5)
	check("S3 empty server idles in Active (by design)", w.phase() == "Active")
end

-- S4: skip diamonds must be granted exactly once, wave-based, and never in Active.
do
	local w = newWorld()
	local a = w.join("A")
	w.pump(10)
	w.ready(a)
	w.pump(10) -- t=2.0
	w.skip(a)
	w.pump(5)
	check("S4 skip starts wave1 immediately", w.stateAt(2.5).Phase == "Active")
	check(
		"S4 skip award = 15+wave*5 = 20, exactly once",
		#w.awards == 1 and w.lastAward() == 20,
		"n=" .. tostring(#w.awards) .. " amt=" .. tostring(w.lastAward())
	)
	w.skip(a) -- Active -> ignored
	w.pump(5)
	check("S4 re-skip during Active ignored", #w.awards == 1)
	w.clearWave()
	check(
		"S4 wave1 clear reward = 20+wave*10 = 30",
		w.lastAward() == 30,
		"amt=" .. tostring(w.lastAward())
	)
	check("S4 now in wave2 intermission", w.phase() == "Intermission" and w.wave() == 2)
	w.skip(a)
	w.pump(15)
	check(
		"S4 wave2 skip award = 25 (wave-based, not 20)",
		w.lastAward() == 25 and w.wave() == 2 and w.phase() == "Active",
		"amt=" .. tostring(w.lastAward())
	)
end

-- S5: a late joiner *during the active first-load window* forces a wait and
-- resets the countdown to INITIAL_INTERMISSION (5s). NOTE: the load-wait only
-- exists for the first load — startWave clears firstLoadDeadline, so mid-match
-- (wave-2) intermissions have no load-wait at all in v0.1.
do
	local w = newWorld()
	local a = w.join("A")
	local b = w.join("B")
	local c = w.join("C") -- joins during the active first-load window
	local d = w.join("D")
	w.pump(5)
	w.ready(a)
	w.ready(b)
	-- c, d still pending -> waiting, countdown frozen
	local s = w.stateAt(w.now)
	check(
		"S5 late joiners force WaitingForPlayers in the load window",
		s and s.WaitingForPlayers == true,
		"W=" .. tostring(s and s.WaitingForPlayers)
	)
	w.ready(c)
	w.pump(1)
	-- c loaded, d still pending -> still waiting; countdown reset to 5
	local s2 = w.stateAt(w.now)
	check(
		"S5 countdown reset to INITIAL 5s while waiting",
		s2 and s2.IntermissionLeft >= 4,
		"IL=" .. tostring(s2 and s2.IntermissionLeft)
	)
	w.ready(d) -- all loaded
	local tReady = w.now
	local tActive = w.firstTime(function(st)
		return st.Phase == "Active"
	end, 200)
	check(
		"S5 wave1 starts ~5s after the last load",
		tActive >= tReady + 4.6 and tActive <= tReady + 5.4,
		"dt=" .. tostring(tActive - tReady)
	)
	-- Confirm the v0.1 gap: once in the wave-2 intermission, a NEW joiner does
	-- NOT trigger a wait (firstLoadDeadline already cleared by startWave).
	w.clearWave() -- wave1 -> wave2 intermission (8s)
	w.join("E") -- late joiner mid-match (result unused)
	w.pump(1)
	local s3 = w.stateAt(w.now)
	check(
		"S5 mid-match joiner does NOT force a wait (v0.1 first-load-only)",
		s3 and s3.WaitingForPlayers == false,
		"W=" .. tostring(s3 and s3.WaitingForPlayers)
	)
	check(
		"S5 wave2 intermission stays ~8s despite the mid-match joiner",
		s3 and s3.IntermissionLeft >= 7,
		"IL=" .. tostring(s3 and s3.IntermissionLeft)
	)
end

-- S6: downed respawn on wave clear, all-down GameOver, Replay, then full Victory run.
do
	local w = newWorld()
	local a = w.join("A")
	local b = w.join("B")
	w.pump(5)
	w.ready(a)
	w.ready(b)
	w.pump(1) -- let the loop clear waitingForPlayers so skip is accepted
	w.skip(a) -- jump straight into wave1
	w.pump(5)
	check(
		"S6 wave1 active before downing b",
		w.phase() == "Active" and w.wave() == 1,
		"ph=" .. tostring(w.phase()) .. " w=" .. tostring(w.wave())
	)
	w.killHero(b) -- downed mid wave1 (still alive overall -> no GameOver)
	check(
		"S6 downed hero has Health 0 while downed",
		b.Character:FindFirstChildOfClass("Humanoid").Health == 0
	)
	w.clearWave()
	check(
		"S6 downed player respawned on wave clear",
		b.Character:FindFirstChildOfClass("Humanoid").Health == 100
	)
	check(
		"S6 back to wave2 intermission",
		w.phase() == "Intermission" and w.wave() == 2,
		"ph=" .. tostring(w.phase()) .. " w=" .. tostring(w.wave())
	)
	w.skip(a) -- into wave2 Active
	w.pump(10)
	w.killHero(a)
	w.killHero(b)
	w.pump(10)
	check("S6 all players down -> GameOver", w.phase() == "GameOver")
	check("S6 GameOver cleared enemies", #w.alive == 0)
	w.restart(a)
	w.pump(1)
	check(
		"S6 restart -> wave1 intermission 4s",
		w.phase() == "Intermission" and w.wave() == 1 and w.stateAt(w.now).IntermissionLeft == 4,
		"IL=" .. tostring(w.stateAt(w.now).IntermissionLeft)
	)
	check(
		"S6 restart respawned everyone",
		a.Character:FindFirstChildOfClass("Humanoid").Health == 100
	)
	w.restart(a) -- Intermission rejects restart regardless of cooldown
	w.pump(5)
	check(
		"S6 repeated restart during intermission ignored",
		w.weaponResets == 1 and w.stateAt(w.now).IntermissionLeft > 0
	)
	-- full run to Victory
	for wi = 1, 5 do
		if w.phase() ~= "Active" then
			w.skip(a)
			w.pump(5)
		end
		check("S6 wave" .. wi .. " active before clear", w.phase() == "Active" and w.wave() == wi)
		if wi == 5 then
			check(
				"S6 Blood Moon mutator 1.15/1.30 active",
				w.mutator.speed == 1.15 and w.mutator.reward == 1.30,
				"speed=" .. tostring(w.mutator.speed)
			)
			check("S6 lighting BloodMoon", w.lighting[#w.lighting].phase == "BloodMoon")
		end
		w.clearWave()
		if wi < 5 then
			check(
				"S6 wave" .. wi .. " clear reward = 20+" .. wi .. "*10",
				w.lastAward() == 20 + wi * 10,
				"amt=" .. tostring(w.lastAward())
			)
		end
	end
	check("S6 Victory after wave5", w.phase() == "Victory")
	check("S6 victory reward = 100", w.lastAward() == 100, "amt=" .. tostring(w.lastAward()))
	assert(w.bossKilledAt, "Boss must have spawned and died")
	w.pump(11)
	check("S6 no early Dawn at 1.2s", w.beaconFinale == 0)
	w.pump(2)
	local elapsed = w.lighting[#w.lighting].t - w.bossKilledAt
	check(
		"S6 Dawn fires once at 1.3s within one tick",
		w.beaconFinale == 1
			and w.lighting[#w.lighting].phase == "Dawn"
			and elapsed >= 1.2999
			and elapsed <= 1.4001
	)
end

-- S7: a new GameOver inside the cooldown distinguishes the timer from the phase guard.
do
	local w = newWorld()
	local p = w.join("Solo")
	w.ready(p)
	w.pump(60)
	w.killHero(p)
	w.pump(2)
	w.restart(p)
	w.killHero(p)
	w.pump(2)
	check("S7 back in GameOver before cooldown expires", w.phase() == "GameOver")
	w.restart(p)
	check("S7 restart rejected at 0.2s", w.weaponResets == 1 and w.phase() == "GameOver")
	w.pump(9)
	w.restart(p)
	check("S7 restart allowed after 1s", w.weaponResets == 2 and w.phase() == "Intermission")
	w.pump(37)
	check("S7 replay waits for 4s without ready", w.phase() == "Intermission")
	w.pump(5)
	check("S7 replay enters Active without another ready", w.phase() == "Active")
end

-- S8: joining during countdown resets the clock. Leaving releases the wait.
do
	local w = newWorld()
	local p = w.join("Solo")
	w.ready(p)
	w.pump(24)
	local late = w.join("Late")
	w.pump(50)
	local hud = w.stateAt(w.now)
	check(
		"S8 late join freezes the full countdown",
		hud.WaitingForPlayers and not hud.CanSkip and hud.IntermissionLeft == 5
	)
	w.leave(late)
	w.pump(47)
	check("S8 no early spawn after disconnect", w.phase() == "Intermission" and #w.spawns == 0)
	w.pump(6)
	check("S8 first enemy after released wait", w.phase() == "Active" and #w.spawns == 1)
	w.join("DuringCombat")
	w.pump(12)
	check("S8 active join cannot pause spawns", w.phase() == "Active" and #w.spawns >= 2)
end

-- S9: a connected player whose character has not spawned is not a defeated player.
-- The remaining player may leave during that transient state; after the delayed
-- client spawns and reports ready, the first wave must still start normally.
do
	local w = newWorld()
	local first = w.join("First")
	w.ready(first)
	w.pump(5)
	local delayed = w.join("Delayed")
	delayed.Character = nil
	w.leave(first)
	w.pump(2) -- includes the 0.1s PlayerRemoving defeat check
	check(
		"S9 missing character does not trigger false GameOver",
		w.phase() == "Intermission",
		"phase=" .. tostring(w.phase())
	)
	delayed:LoadCharacter()
	w.ready(delayed)
	local tReady = w.now
	local started = w.firstTime(function(st)
		return st.Phase == "Active"
	end, 65)
	check(
		"S9 delayed client can still start wave1",
		started - tReady >= 4.9 and started - tReady <= 5.2 and #w.spawns == 0
	)
	w.pump(2)
	check("S9 first enemy spawns after countdown", #w.spawns == 1)
end

do
	local w = newWorld()
	local first = w.join("First")
	local delayed = w.join("Delayed")
	delayed.Character = {
		FindFirstChildOfClass = function()
			return nil
		end,
	}
	w.ready(delayed)
	w.leave(first)
	w.pump(590)
	check(
		"S10 early ack cannot start without Humanoid",
		w.phase() == "Intermission" and #w.spawns == 0
	)
	w.pump(15)
	check("S10 failed spawn ends at original load deadline", w.phase() == "GameOver")
	check("S10 defeat clears the loading flag", not w.stateAt(w.now).WaitingForPlayers)
end

for _, recover in { true, false } do
	local w = newWorld()
	local first = w.join("First")
	w.ready(first)
	w.pump(60)
	local late = w.join("Late")
	late.Character = nil
	w.killHero(first)
	w.pump(90)
	check("S11 last member spawning during combat gets grace", w.phase() == "Active")
	if recover then
		late:LoadCharacter()
		w.pump(20)
		check("S11 spawn cancels pending defeat", w.phase() == "Active")
		w.killHero(late)
		w.pump(2)
		check("S11 genuine all-down still ends combat", w.phase() == "GameOver")
	else
		local other = w.join("Other")
		other.Character = nil
		w.leave(late)
		w.pump(20)
		check("S11 roster changes cannot extend grace", w.phase() == "GameOver")
	end
end

print(string.format("waveClock: %d checks, %d failed", total, #fails))
assert(#fails == 0, #fails .. " check(s) failed")
