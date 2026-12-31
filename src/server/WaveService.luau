--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

export type WavePhase = "Intermission" | "Active" | "Victory" | "GameOver"
export type SpawnSide = "North" | "South" | "East" | "West"

type SpawnQueueItem = {
	Kind: string,
	Side: SpawnSide,
}

type DirectionSummary = {
	Side: SpawnSide,
	Count: number,
}

type SpawnOptions = {
	CustomControlled: boolean?,
	HealthMultiplier: number?,
	SpawnPos: Vector3?,
}

type WaveDef = {
	Walkers: number,
	Runners: number,
	SpawnInterval: number,
	IsBloodMoon: boolean,
	HasBoss: boolean,
	SideCount: number,
	MutatorName: string?,
}

type EnemyServiceApi = {
	SpawnEnemy: (string, SpawnOptions?) -> number?,
	ClearAll: () -> (),
	ClearProjectiles: (() -> ())?,
	GetAliveCount: () -> number,
	SetOnEnemyKilled: ((string, number) -> ()) -> (),
	SetMutatorModifiers: (number, number) -> (),
}

type WeaponServiceApi = {
	AwardDiamondsToAll: (number) -> (),
	ResetAllPlayers: () -> (),
}

type ArenaApi = {
	SetLightingPhase: ("Night" | "BloodMoon" | "Dawn") -> (),
}

type BossServiceApi = {
	SpawnBoss: () -> boolean,
	ClearBoss: () -> (),
	IsIntroActive: (() -> boolean)?,
}

type BeaconServiceApi = {
	TriggerDawnFinale: () -> (),
	ResetAll: () -> (),
}

local WaveService = {}

local ALL_SIDES: { SpawnSide } = { "North", "South", "East", "West" }

local WAVES: { WaveDef } = {
	{
		Walkers = 6,
		Runners = 0,
		SpawnInterval = 0.9,
		IsBloodMoon = false,
		HasBoss = false,
		SideCount = 1,
		MutatorName = nil,
	},
	{
		Walkers = 8,
		Runners = 3,
		SpawnInterval = 0.8,
		IsBloodMoon = false,
		HasBoss = false,
		SideCount = 2,
		MutatorName = nil,
	},
	{
		Walkers = 10,
		Runners = 5,
		SpawnInterval = 0.7,
		IsBloodMoon = false,
		HasBoss = false,
		SideCount = 2,
		MutatorName = nil,
	},
	{
		Walkers = 12,
		Runners = 8,
		SpawnInterval = 0.6,
		IsBloodMoon = false,
		HasBoss = false,
		SideCount = 3,
		MutatorName = nil,
	},
	{
		Walkers = 6,
		Runners = 4,
		SpawnInterval = 1.1,
		IsBloodMoon = true,
		HasBoss = true,
		SideCount = 4,
		MutatorName = "Crimson Fog",
	},
}

local INITIAL_INTERMISSION = 5
local BETWEEN_WAVE_INTERMISSION = 8
local FLOOR_TOP_Y = 1.0

local enemyApi: EnemyServiceApi? = nil
local weaponApi: WeaponServiceApi? = nil
local arenaApi: ArenaApi? = nil
local bossApi: BossServiceApi? = nil
local beaconApi: BeaconServiceApi? = nil
local waveStateEvent: RemoteEvent

local phase: WavePhase = "Intermission"
local currentWave = 1
local intermissionLeft = INITIAL_INTERMISSION
local spawnQueue: { SpawnQueueItem } = {}
local plannedDirections: { DirectionSummary } = {}
local skipRequested = false
local matchStarted = false
-- First join only. A client can acknowledge itself, never grant a skip or extend the deadline.
local firstLoadDeadline: number? = nil
local loaded: { [Player]: boolean } = {}
local waitingForPlayers = false

local function needsLoadWait(): boolean
	local deadline = firstLoadDeadline
	if not deadline or os.clock() >= deadline then
		return false
	end
	for _, p in Players:GetPlayers() do
		local character = p.Character
		if not loaded[p] or not character or not character:FindFirstChildOfClass("Humanoid") then
			return true
		end
	end
	return false
end
local lastRestartTime = 0
local rng = Random.new()

function WaveService.GetPhase(): WavePhase
	return phase
end

function WaveService.GetCurrentWave(): number
	return currentWave
end

local function getRemainingEnemies(): number
	local alive = if enemyApi then enemyApi.GetAliveCount() else 0
	return #spawnQueue + alive
end

local function broadcastWaveState()
	local waveDef = WAVES[math.clamp(currentWave, 1, #WAVES)]
	waveStateEvent:FireAllClients({
		Phase = phase,
		Wave = currentWave,
		MaxWaves = #WAVES,
		EnemiesRemaining = getRemainingEnemies(),
		IntermissionLeft = math.max(0, math.ceil(intermissionLeft)),
		CanSkip = phase == "Intermission" and intermissionLeft > 0 and not waitingForPlayers,
		WaitingForPlayers = waitingForPlayers,
		IsBloodMoon = waveDef.IsBloodMoon,
		MutatorName = if phase == "Active" then waveDef.MutatorName else nil,
		SpawnDirections = if phase == "Intermission" then plannedDirections else {},
	})
end

local function pickSpawnSides(count: number): { SpawnSide }
	local pool: { SpawnSide } = table.clone(ALL_SIDES)
	for i = #pool, 2, -1 do
		local j = rng:NextInteger(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end
	local selected: { SpawnSide } = {}
	for i = 1, math.min(count, #pool) do
		table.insert(selected, pool[i])
	end
	return selected
end

local function positionForSide(side: SpawnSide): Vector3
	local half = GameConfig.ARENA_SIZE * 0.5 - 5
	local spread = rng:NextNumber(-half * 0.72, half * 0.72)
	if side == "North" then
		return Vector3.new(spread, FLOOR_TOP_Y, -half)
	elseif side == "South" then
		return Vector3.new(spread, FLOOR_TOP_Y, half)
	elseif side == "West" then
		return Vector3.new(-half, FLOOR_TOP_Y, spread)
	end
	return Vector3.new(half, FLOOR_TOP_Y, spread)
end

local function buildSpawnPlan(waveIndex: number): ({ SpawnQueueItem }, { DirectionSummary })
	local def = WAVES[waveIndex]
	local kinds: { string } = {}
	for _ = 1, def.Walkers do
		table.insert(kinds, "Walker")
	end
	for _ = 1, def.Runners do
		table.insert(kinds, "Runner")
	end
	for i = #kinds, 2, -1 do
		local j = rng:NextInteger(1, i)
		kinds[i], kinds[j] = kinds[j], kinds[i]
	end

	local chosenSides = pickSpawnSides(def.SideCount)
	local counts: { [SpawnSide]: number } = {}
	local queue: { SpawnQueueItem } = {}

	for i, kind in ipairs(kinds) do
		local side = chosenSides[((i - 1) % #chosenSides) + 1]
		counts[side] = (counts[side] or 0) + 1
		table.insert(queue, { Kind = kind, Side = side })
	end

	local summary: { DirectionSummary } = {}
	for _, side in ipairs(chosenSides) do
		local cnt = counts[side] or 0
		if cnt > 0 then
			table.insert(summary, { Side = side, Count = cnt })
		end
	end
	return queue, summary
end

local function isPlayerAlive(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

-- A failed spawn may never emit Died. Recheck while nobody can fight.
local SPAWN_GRACE_SECONDS = 10
local pendingDefeatDeadline: number? = nil

local function respawnDownedPlayers()
	for _, player in ipairs(Players:GetPlayers()) do
		if not isPlayerAlive(player) then
			player:LoadCharacter()
		end
	end
end

local function respawnAllPlayers()
	for _, player in ipairs(Players:GetPlayers()) do
		player:LoadCharacter()
	end
end

local function resetMutator()
	if enemyApi then
		enemyApi.SetMutatorModifiers(1.0, 1.0)
	end
end

local function triggerGameOver()
	pendingDefeatDeadline = nil
	if phase == "GameOver" or phase == "Victory" then
		return
	end
	phase = "GameOver"
	firstLoadDeadline = nil
	waitingForPlayers = false
	table.clear(loaded)
	table.clear(spawnQueue)
	table.clear(plannedDirections)
	resetMutator()
	if bossApi then
		bossApi.ClearBoss()
	end
	if enemyApi then
		if enemyApi.ClearProjectiles then
			enemyApi.ClearProjectiles()
		end
		enemyApi.ClearAll()
	end
	broadcastWaveState()
end

local function checkAllPlayersDown()
	if phase ~= "Active" and phase ~= "Intermission" then
		pendingDefeatDeadline = nil
		return
	end
	local members = Players:GetPlayers()
	if #members == 0 then
		pendingDefeatDeadline = nil
		return
	end
	local pending = false
	for _, player in members do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			pending = true
		elseif humanoid.Health > 0 then
			pendingDefeatDeadline = nil
			return
		end
	end
	if pending then
		local now = os.clock()
		local deadline = pendingDefeatDeadline or firstLoadDeadline or (now + SPAWN_GRACE_SECONDS)
		if now < deadline then
			pendingDefeatDeadline = deadline
			return
		end
	end
	triggerGameOver()
end

local function connectCharacterDeath(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(function()
			task.delay(0.1, function()
				if player.Parent then
					checkAllPlayersDown()
				end
			end)
		end)
	end
end

local function startWave(waveIndex: number)
	firstLoadDeadline = nil
	waitingForPlayers = false
	table.clear(loaded)
	phase = "Active"
	currentWave = waveIndex
	skipRequested = false
	intermissionLeft = 0
	if #spawnQueue == 0 then
		spawnQueue, plannedDirections = buildSpawnPlan(waveIndex)
	end

	local def = WAVES[waveIndex]
	if enemyApi then
		if def.MutatorName == "Crimson Fog" then
			enemyApi.SetMutatorModifiers(1.15, 1.30)
		else
			enemyApi.SetMutatorModifiers(1.0, 1.0)
		end
	end
	if arenaApi then
		arenaApi.SetLightingPhase(if def.IsBloodMoon then "BloodMoon" else "Night")
	end
	if def.HasBoss and (not bossApi or not bossApi.SpawnBoss()) then
		warn("[WaveService] Boss spawn failed, canceling wave instead of granting Victory")
		triggerGameOver()
		return
	end

	broadcastWaveState()
end

local function beginIntermission(seconds: number)
	phase = "Intermission"
	intermissionLeft = seconds
	skipRequested = false
	if enemyApi and enemyApi.ClearProjectiles then
		enemyApi.ClearProjectiles()
	end
	spawnQueue, plannedDirections = buildSpawnPlan(currentWave)
	broadcastWaveState()
end

local defeatEndsAt = 0
local finaleToken = 0

local function handleWaveCleared()
	if phase ~= "Active" then
		return
	end
	if enemyApi and enemyApi.ClearProjectiles then
		enemyApi.ClearProjectiles()
	end
	resetMutator()
	if currentWave >= #WAVES then
		phase = "Victory"
		if bossApi then
			bossApi.ClearBoss()
		end
		-- Keep victory/rewards immediate. Only delay the world visuals for the death clip.
		local token = finaleToken
		task.delay(math.max(0, defeatEndsAt - os.clock()), function()
			if token ~= finaleToken or phase ~= "Victory" then
				return
			end
			if beaconApi then
				beaconApi.TriggerDawnFinale()
			end
			if arenaApi then
				arenaApi.SetLightingPhase("Dawn")
			end
		end)
		if weaponApi then
			weaponApi.AwardDiamondsToAll(100)
		end
		broadcastWaveState()
		return
	end

	if weaponApi then
		weaponApi.AwardDiamondsToAll(20 + currentWave * 10)
	end
	respawnDownedPlayers()
	currentWave += 1
	beginIntermission(BETWEEN_WAVE_INTERMISSION)
end

local function runMatchLoop()
	local spawnTimer = 0
	local lastSentIntermission = -1

	while true do
		local dt = task.wait(0.1)
		local deadline = firstLoadDeadline
		if pendingDefeatDeadline or (deadline and waitingForPlayers and os.clock() >= deadline) then
			checkAllPlayersDown()
		end
		if not matchStarted or #Players:GetPlayers() == 0 then
			continue
		end

		if phase == "Intermission" then
			local waiting = needsLoadWait()
			if waiting ~= waitingForPlayers then
				waitingForPlayers = waiting
				broadcastWaveState()
			end
			if waiting then
				skipRequested = false
				continue
			end
			if skipRequested then
				skipRequested = false
				if weaponApi then
					weaponApi.AwardDiamondsToAll(15 + currentWave * 5)
				end
				startWave(currentWave)
				spawnTimer = 0
			else
				intermissionLeft -= dt
				local ceilSec = math.max(0, math.ceil(intermissionLeft))
				if ceilSec ~= lastSentIntermission then
					lastSentIntermission = ceilSec
					broadcastWaveState()
				end
				if intermissionLeft <= 0 then
					lastSentIntermission = -1
					startWave(currentWave)
					spawnTimer = 0
				end
			end
		elseif phase == "Active" then
			local def = WAVES[currentWave]
			local bossIntroActive = if bossApi and bossApi.IsIntroActive
				then bossApi.IsIntroActive()
				else false
			if not bossIntroActive and #spawnQueue > 0 and enemyApi then
				spawnTimer -= dt
				if spawnTimer <= 0 then
					if enemyApi.GetAliveCount() < GameConfig.DEMO_MAX_ACTIVE_ENEMIES then
						local nextItem = spawnQueue[#spawnQueue]
						local spawnPos = positionForSide(nextItem.Side)
						if enemyApi.SpawnEnemy(nextItem.Kind, { SpawnPos = spawnPos }) then
							table.remove(spawnQueue)
							spawnTimer = def.SpawnInterval
							broadcastWaveState()
						else
							spawnTimer = 0.25
						end
					else
						spawnTimer = 0.25
					end
				end
			end

			if #spawnQueue == 0 and enemyApi and enemyApi.GetAliveCount() == 0 then
				handleWaveCleared()
				lastSentIntermission = -1
			end
		end
	end
end

local function handleSkipWave(_player: Player)
	if
		phase == "Intermission"
		and intermissionLeft > 0
		and not waitingForPlayers
		and not needsLoadWait()
	then
		skipRequested = true
	end
end

local function handleRestartMatch(_player: Player)
	if phase ~= "GameOver" and phase ~= "Victory" then
		return
	end
	local now = os.clock()
	if now - lastRestartTime < 1.0 then
		return
	end
	lastRestartTime = now
	pendingDefeatDeadline = nil
	finaleToken += 1
	defeatEndsAt = 0

	table.clear(spawnQueue)
	table.clear(plannedDirections)
	resetMutator()
	if bossApi then
		bossApi.ClearBoss()
	end
	if beaconApi then
		beaconApi.ResetAll()
	end
	if enemyApi then
		enemyApi.ClearAll()
	end
	if arenaApi then
		arenaApi.SetLightingPhase("Night")
	end
	if weaponApi then
		weaponApi.ResetAllPlayers()
	end
	currentWave = 1
	respawnAllPlayers()
	firstLoadDeadline = nil
	waitingForPlayers = false
	table.clear(loaded)
	beginIntermission(4)
end

local function onPlayerAdded(player: Player)
	if matchStarted and needsLoadWait() then
		waitingForPlayers = true
		skipRequested = false
		intermissionLeft = INITIAL_INTERMISSION
		broadcastWaveState()
	end
	player.CharacterAdded:Connect(function(character: Model)
		connectCharacterDeath(player, character)
	end)

	if not player.Character then
		player:LoadCharacter()
	else
		connectCharacterDeath(player, player.Character)
	end

	if not matchStarted then
		matchStarted = true
		firstLoadDeadline = os.clock() + 60
		waitingForPlayers = true
		currentWave = 1
		beginIntermission(INITIAL_INTERMISSION)
	else
		broadcastWaveState()
	end
end

function WaveService.Init(
	targetApi: EnemyServiceApi,
	combatWeaponApi: WeaponServiceApi,
	arenaBootstrapApi: ArenaApi,
	bossServiceApi: BossServiceApi,
	dawnBeaconApi: BeaconServiceApi?
)
	enemyApi = targetApi
	weaponApi = combatWeaponApi
	arenaApi = arenaBootstrapApi
	bossApi = bossServiceApi
	beaconApi = dawnBeaconApi

	Players.CharacterAutoLoads = false

	waveStateEvent = Remotes.GetEvent("WaveStateChanged")
	local skipEvent = Remotes.GetEvent("SkipWave")
	local restartEvent = Remotes.GetEvent("RestartMatch")

	Remotes.GetEvent("CombatClientReady").OnServerEvent:Connect(function(player: Player)
		if not matchStarted or firstLoadDeadline then
			loaded[player] = true
		end
	end)
	skipEvent.OnServerEvent:Connect(handleSkipWave)
	restartEvent.OnServerEvent:Connect(handleRestartMatch)

	targetApi.SetOnEnemyKilled(function(kind: string, _id: number)
		if kind == "CrimsonWarden" then
			defeatEndsAt = os.clock() + 1.3
		end
		if phase == "Active" then
			broadcastWaveState()
		end
	end)

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		loaded[player] = nil
		task.delay(0.1, checkAllPlayersDown)
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end

	task.spawn(runMatchLoop)
end

return table.freeze(WaveService)
