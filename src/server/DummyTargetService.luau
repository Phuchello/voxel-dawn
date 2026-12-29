--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local VoxelAssetRegistry = require(ReplicatedStorage.Shared.Assets.VoxelAssetRegistry)
local EnemiesConfig = require(ReplicatedStorage.Shared.Config.Enemies)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local DummyTargetService = {}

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
}

local ENEMIES_FOLDER_NAME = "VoxelDawnEnemies"
local FLOOR_TOP_Y = 1.0
local ATTACK_RANGE = 4.0
local ATTACK_COOLDOWN = 1.0
local STOP_DISTANCE = 2.9

local enemiesFolder: Folder? = nil
local activeById: { [number]: EnemyEntry } = {}
local activeByModel: { [Model]: EnemyEntry } = {}
local nextEnemyId = 1
local rng = Random.new()
local onEnemyKilledCallback: ((string) -> ())? = nil
local playerDamagedEvent: RemoteEvent? = nil

local function createHpBillboard(root: BasePart, scale: number, displayName: string): Frame
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "HpBar"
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

function DummyTargetService.GetAliveCount(): number
	local count = 0
	for _ in pairs(activeById) do
		count += 1
	end
	return count
end

function DummyTargetService.SpawnEnemy(kind: string): boolean
	local folder = enemiesFolder
	if not folder then
		return false
	end
	if DummyTargetService.GetAliveCount() >= GameConfig.DEMO_MAX_ACTIVE_ENEMIES then
		return false
	end
	local def = EnemiesConfig[kind]
	if not def then
		return false
	end

	local id = nextEnemyId
	nextEnemyId += 1

	local assetId = VoxelAssetRegistry.GetAssetIdForEnemy(kind)
	local model = VoxelAssetRegistry.CloneModel(assetId)
	local root = model.PrimaryPart or model:FindFirstChild("Root")
	if not root or not root:IsA("BasePart") then
		model:Destroy()
		return false
	end

	local groundPos = pickSpawnPosition()
	local centerY = FLOOR_TOP_Y + 2.62 * def.Scale
	local spawnPos = Vector3.new(groundPos.X, centerY, groundPos.Z)

	local cachedParts = prepareEnemyParts(model, root)
	local hpFill = createHpBillboard(root, def.Scale, def.DisplayName)

	model.Name = `Zombie_{kind}_{id}`
	model:SetAttribute("EnemyId", id)
	model:SetAttribute("EnemyKind", kind)
	model:SetAttribute("HP", def.MaxHealth)
	model:SetAttribute("MaxHP", def.MaxHealth)
	model.Parent = folder

	local entry: EnemyEntry = {
		Id = id,
		Kind = kind,
		Def = def,
		Model = model,
		Root = root,
		Parts = cachedParts,
		HpFill = hpFill,
		HP = def.MaxHealth,
		MaxHP = def.MaxHealth,
		Position = spawnPos,
		Yaw = rng:NextNumber(0, math.pi * 2),
		PatrolAngle = rng:NextNumber(0, math.pi * 2),
		LastAttackTime = 0,
	}

	activeById[id] = entry
	activeByModel[model] = entry
	updateModelCFrame(entry)
	return true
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

function DummyTargetService.SetOnEnemyKilled(callback: (string) -> ())
	onEnemyKilledCallback = callback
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
	local now = os.clock()
	local halfBound = GameConfig.ARENA_SIZE * 0.5 - 4

	for _, entry in pairs(activeById) do
		local targetPlayer, targetHrp, targetHumanoid = getNearestAlivePlayer(entry.Position)
		if targetPlayer and targetHrp and targetHumanoid then
			local targetPos = targetHrp.Position
			local toTarget =
				Vector3.new(targetPos.X - entry.Position.X, 0, targetPos.Z - entry.Position.Z)
			local dist = toTarget.Magnitude

			if dist > 0.05 then
				local dir = toTarget / dist
				entry.Yaw = math.atan2(-dir.X, -dir.Z)
				if dist > STOP_DISTANCE then
					local nextPos = entry.Position + dir * (entry.Def.WalkSpeed * dt)
					entry.Position = Vector3.new(
						math.clamp(nextPos.X, -halfBound, halfBound),
						entry.Position.Y,
						math.clamp(nextPos.Z, -halfBound, halfBound)
					)
				end
			end

			if dist <= ATTACK_RANGE and now - entry.LastAttackTime >= ATTACK_COOLDOWN then
				entry.LastAttackTime = now
				targetHumanoid:TakeDamage(entry.Def.Damage)
				if playerDamagedEvent then
					playerDamagedEvent:FireClient(targetPlayer, entry.Def.Damage)
				end
			end
		else
			entry.PatrolAngle += dt * 0.4
			entry.Yaw = entry.PatrolAngle
		end

		updateModelCFrame(entry)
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
	folder.Parent = Workspace
	enemiesFolder = folder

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

function DummyTargetService.ApplyDamage(
	hitModel: Model,
	amount: number
): (boolean, boolean, Vector3, Color3, number)
	local entry = activeByModel[hitModel]
	if not entry then
		return false, false, Vector3.zero, Color3.new(1, 1, 1), 0
	end

	entry.HP = math.max(0, entry.HP - amount)
	entry.Model:SetAttribute("HP", entry.HP)

	local ratio = if entry.MaxHP > 0 then entry.HP / entry.MaxHP else 0
	entry.HpFill.Size = UDim2.fromScale(ratio, 1)
	if ratio < 0.35 then
		entry.HpFill.BackgroundColor3 = Color3.fromRGB(240, 74, 74)
	elseif ratio < 0.65 then
		entry.HpFill.BackgroundColor3 = Color3.fromRGB(245, 194, 68)
	end

	local hitPos = entry.Position + Vector3.new(0, 1.0 * entry.Def.Scale, 0)
	local bodyColor = entry.Def.BodyColor
	local reward = entry.Def.RewardCurrency

	if entry.HP <= 0 then
		local kind = entry.Kind
		-- Remove synchronously before notifying listeners so co-op hits never double-reward.
		activeById[entry.Id] = nil
		activeByModel[entry.Model] = nil
		entry.Model:Destroy()
		if onEnemyKilledCallback then
			onEnemyKilledCallback(kind)
		end
		return true, true, hitPos, bodyColor, reward
	end

	return true, false, hitPos, bodyColor, 0
end

return table.freeze(DummyTargetService)
