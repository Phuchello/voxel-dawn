--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local VoxelAssetRegistry = require(ReplicatedStorage.Shared.Assets.VoxelAssetRegistry)
local EnemiesConfig = require(ReplicatedStorage.Shared.Config.Enemies)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

export type SpawnOptions = {
	CustomControlled: boolean?,
	HealthMultiplier: number?,
	SpawnPos: Vector3?,
}

export type EnemySnapshot = {
	Id: number,
	Kind: string,
	Model: Model,
	Root: BasePart,
	HP: number,
	MaxHP: number,
	Position: Vector3,
	Yaw: number,
}

type EnemyEntry = {
	Id: number,
	Kind: string,
	Def: EnemiesConfig.EnemyDef,
	Model: Model,
	Root: BasePart,
	Parts: { { Part: BasePart, Offset: CFrame } },
	HpFill: Frame,
	HP: number,
	MaxHP: number,
	Position: Vector3,
	Yaw: number,
	PatrolAngle: number,
	LastAttackTime: number,
	CustomControlled: boolean,
	Invulnerable: boolean,
}

type ObstacleAABB = {
	MinX: number,
	MaxX: number,
	MinZ: number,
	MaxZ: number,
}

local DummyTargetService = {}

local ENEMIES_FOLDER_NAME = "VoxelDawnEnemies"
local FLOOR_TOP_Y = 1.0
local ATTACK_RANGE = 4.2
local ATTACK_COOLDOWN = 1.0
local STOP_DISTANCE = 3.5

local CELL_SIZE = 5.5
local SEPARATION_RADIUS = 4.6
local SEPARATION_STRENGTH = 11.5
local OBSTACLE_MARGIN = 1.4
local MAX_KNOCKBACK_STUDS = 24.0

local BEACON_SLOW_MULT = 0.80
local BEACON_VULN_MULT = 1.15

local enemiesFolder: Folder? = nil
local activeById: { [number]: EnemyEntry } = {}
local activeByModel: { [Model]: EnemyEntry } = {}
local cachedObstacles: { ObstacleAABB } = {}
local nextEnemyId = 1
local rng = Random.new()

local onEnemyKilledCallback: ((string, number) -> ())? = nil
local onEnemyDamagedCallback: ((number, string, number, number) -> ())? = nil
local beaconQueryFn: ((Vector3) -> boolean)? = nil
local playerDamagedEvent: RemoteEvent? = nil

local mutatorSpeedMult = 1.0
local mutatorRewardMult = 1.0

local telemetrySumMs = 0
local telemetryTicks = 0

local function isFiniteNumber(n: number): boolean
	return n == n and n ~= math.huge and n ~= -math.huge
end

local function isPlayerDashInvulnerable(character: Model): boolean
	local untilTime = character:GetAttribute("DashInvulnerableUntil")
	if typeof(untilTime) == "number" then
		return Workspace:GetServerTimeNow() < untilTime
	end
	return false
end

local function cacheObstacle(part: BasePart)
	-- Project rotated parts onto the arena axes before adding enemy clearance.
	local cf = part.CFrame
	local extent = (
		cf.RightVector:Abs() * part.Size.X
		+ cf.UpVector:Abs() * part.Size.Y
		+ cf.LookVector:Abs() * part.Size.Z
	) * 0.5
	local halfX = extent.X + OBSTACLE_MARGIN
	local halfZ = extent.Z + OBSTACLE_MARGIN
	table.insert(cachedObstacles, {
		MinX = part.Position.X - halfX,
		MaxX = part.Position.X + halfX,
		MinZ = part.Position.Z - halfZ,
		MaxZ = part.Position.Z + halfZ,
	})
end

local function refreshObstacles()
	table.clear(cachedObstacles)
	local arena = Workspace:FindFirstChild("VoxelDawnArena")
	if not arena then
		return
	end
	for _, desc in ipairs(arena:GetDescendants()) do
		if desc:IsA("BasePart") and desc.Anchored and desc.CanCollide then
			local nameLower = string.lower(desc.Name)
			local isFloor = string.find(nameLower, "floor") ~= nil
				or string.find(nameLower, "spawn") ~= nil
			local isCurb = string.find(nameLower, "curb") ~= nil
			local isCover = string.find(nameLower, "cover") ~= nil
			if isCover or (not isFloor and not isCurb and desc.Position.Y > 1.2) then
				cacheObstacle(desc)
			end
		end
	end
	local pads = Workspace:FindFirstChild("VoxelDawnBeacons")
	if pads then
		for _, part in ipairs(pads:GetDescendants()) do
			if part:IsA("BasePart") and part.Anchored and part.CanCollide then
				cacheObstacle(part)
			end
		end
	end
end

-- Clip the entire displacement against expanded obstacle boxes, including thin cover.
local function axisInterval(
	origin: number,
	delta: number,
	low: number,
	high: number
): (number, number)
	if delta == 0 then
		if origin <= low or origin >= high then
			return math.huge, -math.huge
		end
		return -math.huge, math.huge
	end
	local a, b = (low - origin) / delta, (high - origin) / delta
	return math.min(a, b), math.max(a, b)
end

local function travelFraction(x: number, z: number, dx: number, dz: number, limit: number): number
	local stop = 1
	if dx ~= 0 then
		stop = math.min(stop, ((if dx > 0 then limit else -limit) - x) / dx)
	end
	if dz ~= 0 then
		stop = math.min(stop, ((if dz > 0 then limit else -limit) - z) / dz)
	end
	for _, box in ipairs(cachedObstacles) do
		local x0, x1 = axisInterval(x, dx, box.MinX, box.MaxX)
		local z0, z1 = axisInterval(z, dz, box.MinZ, box.MaxZ)
		local enter, leave = math.max(x0, z0, 0), math.min(x1, z1, stop)
		if enter < leave then
			stop = enter
		end
	end
	return math.max(0, stop)
end

local function pushOutOfObstacles(pos: Vector3): Vector3
	local x = pos.X
	local z = pos.Z
	for _, box in ipairs(cachedObstacles) do
		if x > box.MinX and x < box.MaxX and z > box.MinZ and z < box.MaxZ then
			local penLeft = x - box.MinX
			local penRight = box.MaxX - x
			local penTop = z - box.MinZ
			local penBottom = box.MaxZ - z
			local minPen = math.min(penLeft, penRight, penTop, penBottom)
			if minPen == penLeft then
				x = box.MinX
			elseif minPen == penRight then
				x = box.MaxX
			elseif minPen == penTop then
				z = box.MinZ
			else
				z = box.MaxZ
			end
		end
	end
	return Vector3.new(x, pos.Y, z)
end

local function createHpBillboard(root: BasePart, scale: number, displayName: string): Frame
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "HpBar"
	billboard.Enabled = false
	billboard.Size = UDim2.new(3.2 * scale, 0, 0.45, 0)
	billboard.StudsOffset = Vector3.new(0, 3.6 * scale, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 120
	billboard.Adornee = root
	billboard.Parent = root

	local bg = Instance.new("Frame")
	bg.Name = "Bg"
	bg.Size = UDim2.fromScale(1, 0.55)
	bg.Position = UDim2.fromScale(0, 0.45)
	bg.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	bg.BorderSizePixel = 0
	bg.Parent = billboard

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(10, 12, 16)
	stroke.Thickness = 1.5
	stroke.Parent = bg

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(82, 224, 112)
	fill.BorderSizePixel = 0
	fill.Parent = bg

	local label = Instance.new("TextLabel")
	label.Name = "KindLabel"
	label.Size = UDim2.fromScale(1, 0.42)
	label.Position = UDim2.fromScale(0, 0)
	label.BackgroundTransparency = 1
	label.Text = displayName
	label.TextColor3 = Color3.fromRGB(220, 228, 240)
	label.TextStrokeTransparency = 0.2
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = billboard

	return fill
end

local function updateModelCFrame(entry: EnemyEntry)
	local baseCF = CFrame.new(entry.Position) * CFrame.Angles(0, entry.Yaw, 0)
	entry.Root.CFrame = baseCF
	for _, item in ipairs(entry.Parts) do
		item.Part.CFrame = baseCF * item.Offset
	end
end

local function pickSpawnPosition(): Vector3
	local half = GameConfig.ARENA_SIZE * 0.5 - 5
	for _ = 1, 14 do
		local side = rng:NextInteger(1, 4)
		local x: number
		local z: number
		if side == 1 then
			x = rng:NextNumber(-half, half)
			z = -half
		elseif side == 2 then
			x = rng:NextNumber(-half, half)
			z = half
		elseif side == 3 then
			x = -half
			z = rng:NextNumber(-half, half)
		else
			x = half
			z = rng:NextNumber(-half, half)
		end

		local tooClose = false
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if hrp and hrp:IsA("BasePart") and humanoid and humanoid.Health > 0 then
				local d = (Vector3.new(x, hrp.Position.Y, z) - hrp.Position).Magnitude
				if d < 16 then
					tooClose = true
					break
				end
			end
		end
		if not tooClose then
			return Vector3.new(x, FLOOR_TOP_Y, z)
		end
	end
	return Vector3.new(half - 2, FLOOR_TOP_Y, 0)
end

local function prepareEnemyParts(
	model: Model,
	root: BasePart
): { { Part: BasePart, Offset: CFrame } }
	local parts: { { Part: BasePart, Offset: CFrame } } = {}
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = true
			desc.CanCollide = false
			desc.CanQuery = true
			desc.CanTouch = false
			if desc ~= root then
				local attrOffset = desc:GetAttribute("BaseOffset")
				local offset = if typeof(attrOffset) == "CFrame"
					then attrOffset
					else root.CFrame:ToObjectSpace(desc.CFrame)
				desc:SetAttribute("BaseOffset", offset)
				table.insert(parts, { Part = desc, Offset = offset })
			end
		end
	end
	return parts
end

local function cellKey(cx: number, cz: number): number
	return (cx + 5000) * 10000 + (cz + 5000)
end

function DummyTargetService.GetAliveCount(): number
	local count = 0
	for _ in pairs(activeById) do
		count += 1
	end
	return count
end

function DummyTargetService.SetBeaconQuery(fn: (Vector3) -> boolean)
	beaconQueryFn = fn
end

function DummyTargetService.SetMutatorModifiers(speedMult: number, rewardMult: number)
	mutatorSpeedMult = if isFiniteNumber(speedMult) and speedMult > 0 then speedMult else 1.0
	mutatorRewardMult = if isFiniteNumber(rewardMult) and rewardMult > 0 then rewardMult else 1.0
end

-- Exact contract agreed in A-002 for Blast Tier 3 knockback.
function DummyTargetService.ApplyKnockback(
	enemyId: number,
	direction: Vector3,
	distanceStuds: number
): boolean
	if
		typeof(enemyId) ~= "number"
		or typeof(direction) ~= "Vector3"
		or typeof(distanceStuds) ~= "number"
	then
		return false
	end
	if not isFiniteNumber(distanceStuds) or distanceStuds <= 0 then
		return false
	end
	local entry = activeById[enemyId]
	if not entry or entry.Def.IsBoss then
		return false
	end

	local flatDir = Vector3.new(direction.X, 0, direction.Z)
	if
		not isFiniteNumber(flatDir.X)
		or not isFiniteNumber(flatDir.Z)
		or not isFiniteNumber(flatDir.Magnitude)
		or flatDir.Magnitude < 0.001
	then
		return false
	end

	local unitDir = flatDir.Unit
	local clampedDist = math.min(distanceStuds, MAX_KNOCKBACK_STUDS)
	local halfBound = GameConfig.ARENA_SIZE * 0.5 - 4
	local delta = unitDir * clampedDist
	local fraction = travelFraction(entry.Position.X, entry.Position.Z, delta.X, delta.Z, halfBound)
	local finalPos = entry.Position + delta * fraction

	local movedXZ =
		Vector3.new(finalPos.X - entry.Position.X, 0, finalPos.Z - entry.Position.Z).Magnitude
	if movedXZ <= 0.05 then
		return false
	end

	entry.Position = finalPos
	updateModelCFrame(entry)
	return true
end

function DummyTargetService.SpawnEnemy(kind: string, options: SpawnOptions?): number?
	local folder = enemiesFolder
	if not folder then
		return nil
	end
	if DummyTargetService.GetAliveCount() >= GameConfig.DEMO_MAX_ACTIVE_ENEMIES then
		return nil
	end
	local def = EnemiesConfig[kind]
	if not def then
		return nil
	end

	local id = nextEnemyId
	nextEnemyId += 1

	local assetId = VoxelAssetRegistry.GetAssetIdForEnemy(kind)
	local model = VoxelAssetRegistry.CloneModel(assetId)
	local root = model.PrimaryPart or model:FindFirstChild("Root")
	if not root or not root:IsA("BasePart") then
		model:Destroy()
		return nil
	end

	local customPos = if options then options.SpawnPos else nil
	local groundPos = if customPos then customPos else pickSpawnPosition()
	local centerY = FLOOR_TOP_Y + 2.62 * def.Scale
	local spawnPos = Vector3.new(groundPos.X, centerY, groundPos.Z)

	local hpMult = if options and options.HealthMultiplier then options.HealthMultiplier else 1
	local maxHp = math.floor(def.MaxHealth * hpMult + 0.5)
	local customControlled = if options and options.CustomControlled then true else false

	local cachedParts = prepareEnemyParts(model, root)
	local hpFill = createHpBillboard(root, def.Scale, def.DisplayName)
	model.Name = `Zombie_{kind}_{id}`
	model:SetAttribute("EnemyId", id)
	model:SetAttribute("EnemyKind", kind)
	model:SetAttribute("HP", maxHp)
	model:SetAttribute("MaxHP", maxHp)
	model.Parent = folder

	local entry: EnemyEntry = {
		Id = id,
		Kind = kind,
		Def = def,
		Model = model,
		Root = root,
		Parts = cachedParts,
		HpFill = hpFill,
		HP = maxHp,
		MaxHP = maxHp,
		Position = spawnPos,
		Yaw = rng:NextNumber(0, math.pi * 2),
		PatrolAngle = rng:NextNumber(0, math.pi * 2),
		LastAttackTime = 0,
		CustomControlled = customControlled,
		Invulnerable = false,
	}

	activeById[id] = entry
	activeByModel[model] = entry
	updateModelCFrame(entry)
	return id
end

function DummyTargetService.GetEnemyState(id: number): EnemySnapshot?
	local entry = activeById[id]
	if not entry then
		return nil
	end
	return {
		Id = entry.Id,
		Kind = entry.Kind,
		Model = entry.Model,
		Root = entry.Root,
		HP = entry.HP,
		MaxHP = entry.MaxHP,
		Position = entry.Position,
		Yaw = entry.Yaw,
	}
end

function DummyTargetService.SetEnemyTransform(id: number, pos: Vector3, yaw: number)
	local entry = activeById[id]
	if not entry then
		return
	end
	entry.Position = pos
	entry.Yaw = yaw
	updateModelCFrame(entry)
end

function DummyTargetService.ClearAll()
	for id, entry in pairs(activeById) do
		activeById[id] = nil
		activeByModel[entry.Model] = nil
		if entry.Model.Parent then
			entry.Model:Destroy()
		end
	end
end

function DummyTargetService.SetOnEnemyKilled(callback: (string, number) -> ())
	onEnemyKilledCallback = callback
end

function DummyTargetService.SetOnEnemyDamaged(callback: (number, string, number, number) -> ())
	onEnemyDamagedCallback = callback
end

local function getNearestAlivePlayer(pos: Vector3): (Player?, BasePart?, Humanoid?)
	local bestPlayer: Player? = nil
	local bestHrp: BasePart? = nil
	local bestHumanoid: Humanoid? = nil
	local bestDist = math.huge

	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if character then
			local hrp = character:FindFirstChild("HumanoidRootPart")
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if hrp and hrp:IsA("BasePart") and humanoid and humanoid.Health > 0 then
				local d = (hrp.Position - pos).Magnitude
				if d < bestDist then
					bestDist = d
					bestPlayer = player
					bestHrp = hrp
					bestHumanoid = humanoid
				end
			end
		end
	end

	return bestPlayer, bestHrp, bestHumanoid
end

local function stepSimulation(dt: number)
	local startClock = os.clock()
	local halfBound = GameConfig.ARENA_SIZE * 0.5 - 4

	local grid: { [number]: { EnemyEntry } } = {}
	local aliveCount = 0
	for _, entry in pairs(activeById) do
		aliveCount += 1
		if not entry.CustomControlled then
			local cx = math.floor(entry.Position.X / CELL_SIZE)
			local cz = math.floor(entry.Position.Z / CELL_SIZE)
			local key = cellKey(cx, cz)
			local bucket = grid[key]
			if not bucket then
				bucket = {}
				grid[key] = bucket
			end
			table.insert(bucket, entry)
		end
	end

	for _, entry in pairs(activeById) do
		if entry.CustomControlled then
			continue
		end

		local targetPlayer, targetHrp, targetHumanoid = getNearestAlivePlayer(entry.Position)
		if targetPlayer and targetHrp and targetHumanoid then
			local targetPos = targetHrp.Position
			local toTarget =
				Vector3.new(targetPos.X - entry.Position.X, 0, targetPos.Z - entry.Position.Z)
			local dist = toTarget.Magnitude

			local sepX = 0
			local sepZ = 0
			local cx = math.floor(entry.Position.X / CELL_SIZE)
			local cz = math.floor(entry.Position.Z / CELL_SIZE)
			for ox = -1, 1 do
				for oz = -1, 1 do
					local bucket = grid[cellKey(cx + ox, cz + oz)]
					if bucket then
						for _, other in ipairs(bucket) do
							if other.Id ~= entry.Id then
								local dx = entry.Position.X - other.Position.X
								local dz = entry.Position.Z - other.Position.Z
								local dSq = dx * dx + dz * dz
								if dSq < SEPARATION_RADIUS * SEPARATION_RADIUS then
									if dSq > 0.0001 then
										local d = math.sqrt(dSq)
										local push = (SEPARATION_RADIUS - d) / SEPARATION_RADIUS
										sepX += (dx / d) * push
										sepZ += (dz / d) * push
									else
										local angle = (entry.Id * 2.39996) % (math.pi * 2)
										sepX += math.cos(angle)
										sepZ += math.sin(angle)
									end
								end
							end
						end
					end
				end
			end

			local moveX = sepX * SEPARATION_STRENGTH
			local moveZ = sepZ * SEPARATION_STRENGTH

			local effectiveSpeed = entry.Def.WalkSpeed * mutatorSpeedMult
			if beaconQueryFn and beaconQueryFn(entry.Position) then
				effectiveSpeed *= BEACON_SLOW_MULT
			end

			if dist > 0.05 then
				local dir = toTarget / dist
				entry.Yaw = math.atan2(-dir.X, -dir.Z)
				if dist > STOP_DISTANCE then
					moveX += dir.X * effectiveSpeed
					moveZ += dir.Z * effectiveSpeed
				elseif dist < 3.1 then
					-- Gentle personal-space pushback so mobs encircle cleanly instead of stacking inside Hero
					moveX -= dir.X * 6.5
					moveZ -= dir.Z * 6.5
				end
			end

			local nextPos = entry.Position + Vector3.new(moveX * dt, 0, moveZ * dt)
			nextPos = pushOutOfObstacles(nextPos)
			entry.Position = Vector3.new(
				math.clamp(nextPos.X, -halfBound, halfBound),
				entry.Position.Y,
				math.clamp(nextPos.Z, -halfBound, halfBound)
			)

			if dist <= ATTACK_RANGE and startClock - entry.LastAttackTime >= ATTACK_COOLDOWN then
				local targetChar = targetPlayer.Character
				if not targetChar or not isPlayerDashInvulnerable(targetChar) then
					entry.LastAttackTime = startClock
					entry.Model:SetAttribute("MeleeAt", Workspace:GetServerTimeNow())
					local before = targetHumanoid.Health
					targetHumanoid:TakeDamage(entry.Def.Damage)
					if playerDamagedEvent and targetHumanoid.Health < before then
						playerDamagedEvent:FireClient(targetPlayer, entry.Def.Damage)
					end
				end
			end
		else
			entry.PatrolAngle += dt * 0.4
			entry.Yaw = entry.PatrolAngle
		end

		updateModelCFrame(entry)
	end

	local elapsedMs = (os.clock() - startClock) * 1000
	telemetrySumMs += elapsedMs
	telemetryTicks += 1
	if telemetryTicks >= 20 and enemiesFolder then
		local avgMs = math.floor((telemetrySumMs / telemetryTicks) * 1000 + 0.5) / 1000
		enemiesFolder:SetAttribute("AliveCount", aliveCount)
		enemiesFolder:SetAttribute("SimStepMs", avgMs)
		telemetrySumMs = 0
		telemetryTicks = 0
	end
end

function DummyTargetService.Init()
	playerDamagedEvent = Remotes.GetEvent("PlayerDamaged")

	local existing = Workspace:FindFirstChild(ENEMIES_FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = ENEMIES_FOLDER_NAME
	folder:SetAttribute("AliveCount", 0)
	folder:SetAttribute("SimStepMs", 0)
	folder.Parent = Workspace
	enemiesFolder = folder

	refreshObstacles()

	local accumulator = 0
	local stepInterval = 1 / GameConfig.SERVER_SIM_HZ
	RunService.Heartbeat:Connect(function(dt: number)
		accumulator += dt
		if accumulator >= stepInterval then
			local simDt = accumulator
			accumulator = 0
			stepSimulation(simDt)
		end
	end)
end

function DummyTargetService.GetEnemiesFolder(): Folder
	assert(enemiesFolder ~= nil, "DummyTargetService.Init() must be called first")
	return enemiesFolder
end

function DummyTargetService.SetEnemyInvulnerable(id: number, invulnerable: boolean)
	local entry = activeById[id]
	if not entry then
		return
	end
	entry.Invulnerable = invulnerable
	entry.Model:SetAttribute("Invulnerable", invulnerable)
end

function DummyTargetService.IsEnemyInvulnerable(id: number): boolean
	local entry = activeById[id]
	if not entry then
		return false
	end
	return entry.Invulnerable
end

function DummyTargetService.ApplyDamage(
	hitModel: Model,
	amount: number
): (boolean, boolean, Vector3, Color3, number)
	local entry = activeByModel[hitModel]
	if not entry or entry.Invulnerable then
		return false, false, Vector3.zero, Color3.new(1, 1, 1), 0
	end

	local finalAmount = amount
	if beaconQueryFn and beaconQueryFn(entry.Position) then
		finalAmount = math.floor(finalAmount * BEACON_VULN_MULT + 0.5)
	end

	entry.HP = math.max(0, entry.HP - finalAmount)
	entry.Model:SetAttribute("HP", entry.HP)

	if not entry.Def.IsBoss and entry.HP > 0 then
		local bar = entry.HpFill:FindFirstAncestorOfClass("BillboardGui")
		if bar then
			bar.Enabled = entry.HP < entry.MaxHP
		end
	end
	local ratio = if entry.MaxHP > 0 then entry.HP / entry.MaxHP else 0
	entry.HpFill.Size = UDim2.fromScale(ratio, 1)
	if ratio < 0.35 then
		entry.HpFill.BackgroundColor3 = Color3.fromRGB(240, 74, 74)
	elseif ratio < 0.65 then
		entry.HpFill.BackgroundColor3 = Color3.fromRGB(245, 194, 68)
	end

	local hitPos = entry.Position + Vector3.new(0, 1.0 * entry.Def.Scale, 0)
	local bodyColor = entry.Def.BodyColor
	local baseReward = entry.Def.RewardCurrency
	local reward = if entry.Def.IsBoss
		then baseReward
		else math.floor(baseReward * mutatorRewardMult + 0.5)

	if onEnemyDamagedCallback then
		onEnemyDamagedCallback(entry.Id, entry.Kind, entry.HP, entry.MaxHP)
	end

	if entry.HP <= 0 then
		local kind = entry.Kind
		if not entry.Def.IsBoss then
			Remotes.GetEvent("EnemyBatchUpdate"):FireAllClients(kind, entry.Position, entry.Id)
		end
		local id = entry.Id
		activeById[id] = nil
		activeByModel[entry.Model] = nil
		entry.Model:Destroy()
		if onEnemyKilledCallback then
			onEnemyKilledCallback(kind, id)
		end
		return true, true, hitPos, bodyColor, reward
	end

	return true, false, hitPos, bodyColor, 0
end

return table.freeze(DummyTargetService)
