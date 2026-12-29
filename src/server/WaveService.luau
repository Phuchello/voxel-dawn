--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

export type WavePhase = "Intermission" | "Active" | "Victory" | "GameOver"

type WaveDef = {
	Walkers: number,
	Runners: number,
	SpawnInterval: number,
	IsBloodMoon: boolean,
	HasBoss: boolean,
}

type EnemyServiceApi = {
	SpawnEnemy: (string) -> number?,
	ClearAll: () -> (),
	GetAliveCount: () -> number,
	SetOnEnemyKilled: ((string, number) -> ()) -> (),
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
}

local WaveService = {}

local WAVES: { WaveDef } = {
	{ Walkers = 6, Runners = 0, SpawnInterval = 0.9, IsBloodMoon = false, HasBoss = false },
	{ Walkers = 8, Runners = 3, SpawnInterval = 0.8, IsBloodMoon = false, HasBoss = false },
	{ Walkers = 10, Runners = 5, SpawnInterval = 0.7, IsBloodMoon = false, HasBoss = false },
	{ Walkers = 12, Runners = 8, SpawnInterval = 0.6, IsBloodMoon = false, HasBoss = false },
	{ Walkers = 6, Runners = 4, SpawnInterval = 1.1, IsBloodMoon = true, HasBoss = true },
}

local INITIAL_INTERMISSION = 5
local BETWEEN_WAVE_INTERMISSION = 8

local enemyApi: EnemyServiceApi? = nil
local weaponApi: WeaponServiceApi? = nil
local arenaApi: ArenaApi? = nil
local bossApi: BossServiceApi? = nil
local waveStateEvent: RemoteEvent

local phase: WavePhase = "Intermission"
local currentWave = 1
local intermissionLeft = INITIAL_INTERMISSION
local spawnQueue: { string } = {}
local skipRequested = false
local matchStarted = false
local lastRestartTime = 0
local rng = Random.new()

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
		CanSkip = phase == "Intermission" and intermissionLeft > 0,
		IsBloodMoon = waveDef.IsBloodMoon,
	})
end

local function buildSpawnQueue(waveIndex: number): { string }
	local def = WAVES[waveIndex]
	local list: { string } = {}
	for _ = 1, def.Walkers do
		table.insert(list, "Walker")
	end
	for _ = 1, def.Runners do
		table.insert(list, "Runner")
	end
	for i = #list, 2, -1 do
		local j = rng:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
	return list
end

local function isPlayerAlive(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local function countAlivePlayers(): number
	local alive = 0
	for _, player in ipairs(Players:GetPlayers()) do
		if isPlayerAlive(player) then
			alive += 1
		end
	end
	return alive
end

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

local function triggerGameOver()
	if phase == "GameOver" or phase == "Victory" then
		return
	end
	phase = "GameOver"
	table.clear(spawnQueue)
	if bossApi then
		bossApi.ClearBoss()
	end
	if enemyApi then
		enemyApi.ClearAll()
	end
	broadcastWaveState()
end

local function checkAllPlayersDown()
	if phase ~= "Active" and phase ~= "Intermission" then
		return
	end
	if #Players:GetPlayers() == 0 then
		return
	end
	if countAlivePlayers() == 0 then
		triggerGameOver()
	end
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
	phase = "Active"
	currentWave = waveIndex
	skipRequested = false
	intermissionLeft = 0
	spawnQueue = buildSpawnQueue(waveIndex)

	local def = WAVES[waveIndex]
	if arenaApi then
		arenaApi.SetLightingPhase(if def.IsBloodMoon then "BloodMoon" else "Night")
	end
	if def.HasBoss and bossApi then
		bossApi.SpawnBoss()
	end

	broadcastWaveState()
end

local function beginIntermission(seconds: number)
	phase = "Intermission"
	intermissionLeft = seconds
	skipRequested = false
	broadcastWaveState()
end

local function handleWaveCleared()
	if phase ~= "Active" then
		return
	end
	if currentWave >= #WAVES then
		phase = "Victory"
		if bossApi then
			bossApi.ClearBoss()
		end
		if arenaApi then
			arenaApi.SetLightingPhase("Dawn")
		end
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
		if #Players:GetPlayers() == 0 then
			continue
		end

		if phase == "Intermission" then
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
			if #spawnQueue > 0 and enemyApi then
				spawnTimer -= dt
				if spawnTimer <= 0 then
					if enemyApi.GetAliveCount() < GameConfig.DEMO_MAX_ACTIVE_ENEMIES then
						local nextKind = spawnQueue[#spawnQueue]
						if enemyApi.SpawnEnemy(nextKind) then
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
	if phase == "Intermission" and intermissionLeft > 0 then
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

	table.clear(spawnQueue)
	if bossApi then
		bossApi.ClearBoss()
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
	beginIntermission(4)
end

local function onPlayerAdded(player: Player)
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
	bossServiceApi: BossServiceApi
)
	enemyApi = targetApi
	weaponApi = combatWeaponApi
	arenaApi = arenaBootstrapApi
	bossApi = bossServiceApi

	Players.CharacterAutoLoads = false

	waveStateEvent = Remotes.GetEvent("WaveStateChanged")
	local skipEvent = Remotes.GetEvent("SkipWave")
	local restartEvent = Remotes.GetEvent("RestartMatch")

	skipEvent.OnServerEvent:Connect(handleSkipWave)
	restartEvent.OnServerEvent:Connect(handleRestartMatch)

	targetApi.SetOnEnemyKilled(function(_kind: string, _id: number)
		if phase == "Active" then
			broadcastWaveState()
		end
	end)

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(_player: Player)
		task.delay(0.1, checkAllPlayersDown)
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end

	task.spawn(runMatchLoop)
end

return table.freeze(WaveService)
