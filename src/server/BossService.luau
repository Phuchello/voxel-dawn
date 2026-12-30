--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

export type BossIntroState = {
	MatchId: number,
	BossId: number,
	IntroActive: boolean,
	IntroStartedAt: number,
	IntroEndsAt: number,
}

type EnemySnapshot = {
	Id: number,
	Kind: string,
	Model: Model,
	Root: BasePart,
	HP: number,
	MaxHP: number,
	Position: Vector3,
	Yaw: number,
}

type SpawnOptions = {
	CustomControlled: boolean?,
	HealthMultiplier: number?,
	SpawnPos: Vector3?,
}

type EnemyServiceApi = {
	SpawnEnemy: (string, SpawnOptions?) -> number?,
	GetEnemyState: (number) -> EnemySnapshot?,
	SetEnemyTransform: (number, Vector3, number) -> (),
	SetEnemyInvulnerable: ((number, boolean) -> ())?,
	SetOnEnemyDamaged: ((number, string, number, number) -> ()) -> (),
}

local BossService = {}

local BOSS_KIND = "CrimsonWarden"
local FLOOR_EFFECT_Y = 1.06
local RECOVERY_WINDOW_SECONDS = 0.8
local INTRO_DURATION_SECONDS = 1.80
local CHARGE_MAX_LENGTH = 32.0
local CHARGE_HIT_RADIUS = 3.6
local CHARGE_WIDTH = CHARGE_HIT_RADIUS * 2 -- Exact parity with hit radius (7.2 studs)
local CHARGE_BASE_DURATION = 0.42
local BOSS_SPAWN_POS = Vector3.new(0, 1, -34)

local enemyApi: EnemyServiceApi? = nil
local bossStateEvent: RemoteEvent
local bossTelegraphEvent: RemoteEvent
local bossIntroEvent: RemoteEvent
local playerDamagedEvent: RemoteEvent

local activeBossId: number? = nil
local lastKnownBossPos = Vector3.new(0, FLOOR_EFFECT_Y, 0)
local currentPhase = 1
local sessionToken = 0
local matchId = 0
local introActive = false
local currentIntroState: BossIntroState? = nil
local lastAttackIndex = 0
local rng = Random.new()

local function isPlayerDashInvulnerable(character: Model): boolean
	local untilTime = character:GetAttribute("DashInvulnerableUntil")
	if typeof(untilTime) == "number" then
		return Workspace:GetServerTimeNow() < untilTime
	end
	return false
end

local function clampRayLength(
	origin: Vector3,
	dir: Vector3,
	maxLen: number,
	halfBound: number
): number
	local tMax = maxLen
	if math.abs(dir.X) > 1e-4 then
		local limitX = if dir.X > 0 then halfBound else -halfBound
		tMax = math.min(tMax, (limitX - origin.X) / dir.X)
	end
	if math.abs(dir.Z) > 1e-4 then
		local limitZ = if dir.Z > 0 then halfBound else -halfBound
		tMax = math.min(tMax, (limitZ - origin.Z) / dir.Z)
	end
	return math.max(0, tMax)
end

local function getNearestAlivePlayer(): (Player?, BasePart?, Humanoid?)
	local bossId = activeBossId
	if not bossId or not enemyApi then
		return nil, nil, nil
	end
	local snap = enemyApi.GetEnemyState(bossId)
	if not snap then
		return nil, nil, nil
	end

	local bestPlayer: Player? = nil
	local bestHrp: BasePart? = nil
	local bestHumanoid: Humanoid? = nil
	local bestDist = math.huge

	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and hrp:IsA("BasePart") and hum and hum.Health > 0 then
			local d = (hrp.Position - snap.Position).Magnitude
			if d < bestDist then
				bestDist = d
				bestPlayer = player
				bestHrp = hrp
				bestHumanoid = hum
			end
		end
	end

	return bestPlayer, bestHrp, bestHumanoid
end

local function damagePlayer(player: Player, hum: Humanoid, amount: number)
	local before = hum.Health
	hum:TakeDamage(amount)
	if hum.Health < before then
		playerDamagedEvent:FireClient(player, amount)
	end
end

local function damagePlayersInRadius(center: Vector3, radius: number, amount: number)
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and hrp:IsA("BasePart") and hum and hum.Health > 0 then
			if isPlayerDashInvulnerable(char) then
				continue
			end
			local dx = hrp.Position.X - center.X
			local dz = hrp.Position.Z - center.Z
			if dx * dx + dz * dz <= radius * radius then
				damagePlayer(player, hum, amount)
			end
		end
	end
end

local function fireBossState(target: Player?, hp: number, maxHp: number)
	local payload = {
		Active = activeBossId ~= nil and hp > 0,
		Name = "CRIMSON WARDEN",
		HP = math.max(0, math.floor(hp + 0.5)),
		MaxHP = math.max(1, math.floor(maxHp + 0.5)),
		Phase = currentPhase,
		BossId = activeBossId or 0,
		IntroActive = introActive,
	}
	if target then
		bossStateEvent:FireClient(target, payload)
	else
		bossStateEvent:FireAllClients(payload)
	end
end

local function broadcastIntroState(state: BossIntroState)
	if bossIntroEvent then
		bossIntroEvent:FireAllClients(state)
	end
end

local function triggerPhase2(bossId: number)
	if currentPhase >= 2 or not enemyApi then
		return
	end
	-- Flip synchronously before any spawns/events so multi-source damage triggers Phase 2 strictly once.
	currentPhase = 2

	local snap = enemyApi.GetEnemyState(bossId)
	if not snap then
		return
	end

	for _, desc in ipairs(snap.Model:GetDescendants()) do
		if desc:IsA("BasePart") and desc:GetAttribute("IsEye") == true then
			desc.Color = Color3.fromRGB(255, 224, 64)
		end
	end

	bossTelegraphEvent:FireAllClients({
		AttackType = "PhaseShift",
		BossId = bossId,
		Phase = currentPhase,
		Center = Vector3.new(snap.Position.X, FLOOR_EFFECT_Y, snap.Position.Z),
		Radius = 14,
		Duration = 0.7,
		ServerTime = Workspace:GetServerTimeNow(),
	})

	for _ = 1, 4 do
		enemyApi.SpawnEnemy("Runner")
	end

	fireBossState(nil, snap.HP, snap.MaxHP)
end

local function performCrimsonSlam(token: number, bossId: number)
	if not enemyApi then
		return
	end
	local snap = enemyApi.GetEnemyState(bossId)
	if not snap then
		return
	end

	local center = Vector3.new(snap.Position.X, FLOOR_EFFECT_Y, snap.Position.Z)
	local radius = 12
	local duration = if currentPhase == 2 then 0.9 else 1.1

	bossTelegraphEvent:FireAllClients({
		AttackType = "Slam",
		BossId = bossId,
		Phase = currentPhase,
		Center = center,
		Radius = radius,
		Duration = duration,
		ServerTime = Workspace:GetServerTimeNow(),
	})

	task.wait(duration)
	if token ~= sessionToken or activeBossId ~= bossId then
		return
	end
	damagePlayersInRadius(center, radius, 34)

	task.wait(RECOVERY_WINDOW_SECONDS)
end

-- Sweep the complete XZ segment, even when a slow server skips several steps.
local function chargeContains(a: Vector3, b: Vector3, p: Vector3): boolean
	local dx, dz = b.X - a.X, b.Z - a.Z
	local px, pz = p.X - a.X, p.Z - a.Z
	local len2 = dx * dx + dz * dz
	local t = if len2 > 0 then math.clamp((px * dx + pz * dz) / len2, 0, 1) else 0
	local ex, ez = px - t * dx, pz - t * dz
	return ex * ex + ez * ez <= CHARGE_HIT_RADIUS * CHARGE_HIT_RADIUS
end

local function performBloodCharge(token: number, bossId: number)
	if not enemyApi then
		return
	end
	local snap = enemyApi.GetEnemyState(bossId)
	local _, targetHrp = getNearestAlivePlayer()
	if not snap or not targetHrp then
		return
	end

	local toTarget = Vector3.new(
		targetHrp.Position.X - snap.Position.X,
		0,
		targetHrp.Position.Z - snap.Position.Z
	)
	local dir = if toTarget.Magnitude > 0.1 then toTarget.Unit else Vector3.new(0, 0, 1)
	local yaw = math.atan2(-dir.X, -dir.Z)
	enemyApi.SetEnemyTransform(bossId, snap.Position, yaw)

	local halfBound = GameConfig.ARENA_SIZE * 0.5 - 6
	local originFloor = Vector3.new(snap.Position.X, FLOOR_EFFECT_Y, snap.Position.Z)
	local actualLength = clampRayLength(originFloor, dir, CHARGE_MAX_LENGTH, halfBound)
	local chargeDuration = math.max(0.12, CHARGE_BASE_DURATION * (actualLength / CHARGE_MAX_LENGTH))
	local telegraphDuration = if currentPhase == 2 then 0.75 else 0.9

	bossTelegraphEvent:FireAllClients({
		AttackType = "Charge",
		BossId = bossId,
		Phase = currentPhase,
		Origin = originFloor,
		Direction = dir,
		Length = actualLength,
		Width = CHARGE_WIDTH,
		CapRadius = CHARGE_HIT_RADIUS,
		ChargeDuration = chargeDuration,
		Duration = telegraphDuration,
		ServerTime = Workspace:GetServerTimeNow(),
	})

	task.wait(telegraphDuration)
	if token ~= sessionToken or activeBossId ~= bossId then
		return
	end

	local hitPlayers: { [Player]: boolean } = {}
	local previousPos = originFloor
	local function checkChargeHits(pos: Vector3)
		for _, player in ipairs(Players:GetPlayers()) do
			if not hitPlayers[player] then
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hrp and hrp:IsA("BasePart") and hum and hum.Health > 0 then
					if isPlayerDashInvulnerable(char) then
						continue
					end
					if chargeContains(previousPos, pos, hrp.Position) then
						hitPlayers[player] = true
						damagePlayer(player, hum, 38)
					end
				end
			end
		end
	end

	-- Include start cap explicitly to match rendered rounded origin cap.
	checkChargeHits(originFloor)

	if actualLength > 0 then
		local chargeSpeed = actualLength / chargeDuration
		local elapsed = 0
		local startPos = snap.Position

		while elapsed < chargeDuration do
			local dt = task.wait(0.03)
			if token ~= sessionToken or activeBossId ~= bossId then
				return
			end
			elapsed = math.min(chargeDuration, elapsed + dt)
			local travel = math.min(actualLength, chargeSpeed * elapsed)
			local nextPos = startPos + dir * travel
			nextPos = Vector3.new(
				math.clamp(nextPos.X, -halfBound, halfBound),
				startPos.Y,
				math.clamp(nextPos.Z, -halfBound, halfBound)
			)
			lastKnownBossPos = Vector3.new(nextPos.X, FLOOR_EFFECT_Y, nextPos.Z)
			enemyApi.SetEnemyTransform(bossId, nextPos, yaw)
			checkChargeHits(nextPos)
			previousPos = nextPos
		end
	end

	task.wait(RECOVERY_WINDOW_SECONDS)
end

local function performBloodRain(token: number, bossId: number)
	if not enemyApi then
		return
	end
	local alivePlayers: { BasePart } = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and hrp:IsA("BasePart") and hum and hum.Health > 0 then
			table.insert(alivePlayers, hrp)
		end
	end
	if #alivePlayers == 0 then
		return
	end

	local count = if currentPhase == 2 then 5 else 4
	local halfBound = GameConfig.ARENA_SIZE * 0.5 - 6
	local positions: { Vector3 } = {}

	for i = 1, count do
		local anchor = alivePlayers[((i - 1) % #alivePlayers) + 1]
		local offsetX = rng:NextNumber(-7, 7)
		local offsetZ = rng:NextNumber(-7, 7)
		local spot = Vector3.new(
			math.clamp(anchor.Position.X + offsetX, -halfBound, halfBound),
			FLOOR_EFFECT_Y,
			math.clamp(anchor.Position.Z + offsetZ, -halfBound, halfBound)
		)
		table.insert(positions, spot)
	end

	local radius = 5.4
	local duration = if currentPhase == 2 then 0.9 else 1.05
	local stagger = 0.18
	local rainStart = Workspace:GetServerTimeNow()

	bossTelegraphEvent:FireAllClients({
		AttackType = "Rain",
		BossId = bossId,
		Phase = currentPhase,
		Positions = positions,
		Radius = radius,
		Duration = duration,
		Stagger = stagger,
		ServerTime = rainStart,
	})

	for i, spot in ipairs(positions) do
		local remaining = rainStart + duration + (i - 1) * stagger - Workspace:GetServerTimeNow()
		if remaining > 0 then
			task.wait(remaining)
		end
		if token ~= sessionToken or activeBossId ~= bossId then
			return
		end
		damagePlayersInRadius(spot, radius, 26)
	end
end

local function chooseNextAttack(): number
	local pool = {}
	for i = 1, 3 do
		if i ~= lastAttackIndex then
			table.insert(pool, i)
		end
	end
	local choice = pool[rng:NextInteger(1, #pool)]
	lastAttackIndex = choice
	return choice
end

local function runBossAI(token: number, bossId: number, introStartedAt: number, introEndsAt: number)
	-- Server-synced 1.80s co-op-safe intro window: Boss is invulnerable & AI/attacks stay paused.
	while Workspace:GetServerTimeNow() < introEndsAt do
		task.wait(0.05)
		if token ~= sessionToken or activeBossId ~= bossId then
			return
		end
	end

	if token ~= sessionToken or activeBossId ~= bossId then
		return
	end

	introActive = false
	currentIntroState = nil
	if enemyApi and enemyApi.SetEnemyInvulnerable then
		enemyApi.SetEnemyInvulnerable(bossId, false)
	end
	broadcastIntroState({
		MatchId = matchId,
		BossId = bossId,
		IntroActive = false,
		IntroStartedAt = introStartedAt,
		IntroEndsAt = introEndsAt,
	})
	if enemyApi then
		local postIntroSnap = enemyApi.GetEnemyState(bossId)
		if postIntroSnap then
			fireBossState(nil, postIntroSnap.HP, postIntroSnap.MaxHP)
		end
	end

	local lastAttackTime = os.clock()
	local lastMeleeTime = 0
	local halfBound = GameConfig.ARENA_SIZE * 0.5 - 6

	while token == sessionToken and activeBossId == bossId do
		local dt = task.wait(0.05)
		if token ~= sessionToken or activeBossId ~= bossId or not enemyApi then
			break
		end
		local snap = enemyApi.GetEnemyState(bossId)
		if not snap then
			activeBossId = nil
			fireBossState(nil, 0, 1)
			break
		end

		lastKnownBossPos = Vector3.new(snap.Position.X, FLOOR_EFFECT_Y, snap.Position.Z)

		local targetPlayer, targetHrp, targetHum = getNearestAlivePlayer()
		if targetPlayer and targetHrp and targetHum then
			local toTarget = Vector3.new(
				targetHrp.Position.X - snap.Position.X,
				0,
				targetHrp.Position.Z - snap.Position.Z
			)
			local dist = toTarget.Magnitude
			local speed = if currentPhase == 2 then 10.5 else 8.0
			local nextYaw = snap.Yaw
			local nextPos = snap.Position

			if dist > 0.1 then
				local dir = toTarget / dist
				nextYaw = math.atan2(-dir.X, -dir.Z)
				if dist > 4.6 then
					nextPos = snap.Position + dir * (speed * dt)
					nextPos = Vector3.new(
						math.clamp(nextPos.X, -halfBound, halfBound),
						snap.Position.Y,
						math.clamp(nextPos.Z, -halfBound, halfBound)
					)
				end
			end

			enemyApi.SetEnemyTransform(bossId, nextPos, nextYaw)

			local now = os.clock()
			if dist <= 5.8 and now - lastMeleeTime >= 1.2 then
				local targetChar = targetPlayer.Character
				if not targetChar or not isPlayerDashInvulnerable(targetChar) then
					lastMeleeTime = now
					damagePlayer(targetPlayer, targetHum, 22)
				end
			end

			local attackCd = if currentPhase == 2 then 2.2 else 3.3
			if now - lastAttackTime >= attackCd then
				local pick = chooseNextAttack()
				if pick == 1 then
					performCrimsonSlam(token, bossId)
				elseif pick == 2 then
					performBloodCharge(token, bossId)
				else
					performBloodRain(token, bossId)
				end
				lastAttackTime = os.clock()
			end
		end
	end
end

local function syncLateJoiner(player: Player)
	if not activeBossId or not enemyApi then
		return
	end
	local snap = enemyApi.GetEnemyState(activeBossId)
	if snap then
		fireBossState(player, snap.HP, snap.MaxHP)
	end
	if
		introActive
		and currentIntroState
		and Workspace:GetServerTimeNow() < currentIntroState.IntroEndsAt
	then
		bossIntroEvent:FireClient(player, currentIntroState)
	end
end

function BossService.Init(targetApi: EnemyServiceApi)
	enemyApi = targetApi
	bossStateEvent = Remotes.GetEvent("BossStateChanged")
	bossTelegraphEvent = Remotes.GetEvent("BossTelegraph")
	bossIntroEvent = Remotes.GetEvent("BossIntroState")
	playerDamagedEvent = Remotes.GetEvent("PlayerDamaged")

	-- Re-send only after all three client listeners are connected.
	local lastSync: { [Player]: number } = {}
	bossIntroEvent.OnServerEvent:Connect(function(player: Player)
		local now = os.clock()
		if now - (lastSync[player] or -math.huge) < 1 then
			return
		end
		lastSync[player] = now
		syncLateJoiner(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastSync[player] = nil
	end)

	targetApi.SetOnEnemyDamaged(function(id: number, _kind: string, hp: number, maxHp: number)
		if id ~= activeBossId or introActive then
			return
		end
		if hp <= 0 then
			local defeatPos = lastKnownBossPos
			activeBossId = nil
			introActive = false
			currentIntroState = nil
			sessionToken += 1
			bossTelegraphEvent:FireAllClients({
				AttackType = "BossDefeat",
				BossId = id,
				Phase = currentPhase,
				Center = defeatPos,
				Radius = 18,
				Duration = 1.30,
				ServerTime = Workspace:GetServerTimeNow(),
			})
			fireBossState(nil, 0, maxHp)
			return
		end
		if currentPhase == 1 and hp <= maxHp * 0.5 then
			triggerPhase2(id)
		end
		fireBossState(nil, hp, maxHp)
	end)
end

function BossService.SpawnBoss(): boolean
	if not enemyApi then
		return false
	end
	BossService.ClearBoss()

	matchId += 1
	local playerCount = math.max(1, #Players:GetPlayers())
	local hpMult = 1 + 0.5 * (playerCount - 1)

	local id = enemyApi.SpawnEnemy(BOSS_KIND, {
		CustomControlled = true,
		HealthMultiplier = hpMult,
		SpawnPos = BOSS_SPAWN_POS,
	})
	if not id then
		introActive = false
		currentIntroState = nil
		broadcastIntroState({
			MatchId = matchId,
			BossId = 0,
			IntroActive = false,
			IntroStartedAt = 0,
			IntroEndsAt = 0,
		})
		return false
	end

	activeBossId = id
	lastKnownBossPos = Vector3.new(BOSS_SPAWN_POS.X, FLOOR_EFFECT_Y, BOSS_SPAWN_POS.Z)
	currentPhase = 1
	lastAttackIndex = 0
	sessionToken += 1
	local myToken = sessionToken

	-- Arm invulnerability BEFORE broadcasting intro state so no stray shot can hit Boss during spawn frame.
	if enemyApi.SetEnemyInvulnerable then
		enemyApi.SetEnemyInvulnerable(id, true)
	end

	local startedAt = Workspace:GetServerTimeNow()
	local endsAt = startedAt + INTRO_DURATION_SECONDS
	introActive = true
	local introState: BossIntroState = {
		MatchId = matchId,
		BossId = id,
		IntroActive = true,
		IntroStartedAt = startedAt,
		IntroEndsAt = endsAt,
	}
	currentIntroState = introState
	broadcastIntroState(introState)

	local snap = enemyApi.GetEnemyState(id)
	if snap then
		fireBossState(nil, snap.HP, snap.MaxHP)
	end

	task.spawn(function()
		runBossAI(myToken, id, startedAt, endsAt)
	end)
	return true
end

function BossService.ClearBoss()
	sessionToken += 1
	activeBossId = nil
	currentPhase = 1
	introActive = false
	currentIntroState = nil
	if bossIntroEvent then
		broadcastIntroState({
			MatchId = matchId,
			BossId = 0,
			IntroActive = false,
			IntroStartedAt = 0,
			IntroEndsAt = 0,
		})
	end
	if bossStateEvent then
		fireBossState(nil, 0, 1)
	end
end

function BossService.IsBossAlive(): boolean
	return activeBossId ~= nil
end

function BossService.IsIntroActive(): boolean
	return introActive
end

return table.freeze(BossService)
