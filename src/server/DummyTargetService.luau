--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local EnemiesConfig = require(ReplicatedStorage.Shared.Config.Enemies)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

local DummyTargetService = {}

type EnemyEntry = {
	Id: number,
	Kind: string,
	Def: EnemiesConfig.EnemyDef,
	Model: Model,
	Root: Part,
	HpFill: Frame,
	HP: number,
	MaxHP: number,
	Position: Vector3,
	Yaw: number,
	PatrolAngle: number,
}

local ENEMIES_FOLDER_NAME = "VoxelDawnEnemies"
local TARGET_ACTIVE_COUNT = 10
local RESPAWN_DELAY = 1.6
local SAFE_BUFFER_DIST = 7.5
local FLOOR_TOP_Y = 1.0

local enemiesFolder: Folder? = nil
local activeById: { [number]: EnemyEntry } = {}
local activeByModel: { [Model]: EnemyEntry } = {}
local nextEnemyId = 1
local rng = Random.new()

local function makeVoxelPart(
	name: string,
	size: Vector3,
	localOffset: CFrame,
	color: Color3,
	material: Enum.Material,
	root: Part,
	model: Model,
	isEye: boolean
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CastShadow = not isEye
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CFrame = root.CFrame * localOffset
	part:SetAttribute("IsEye", isEye)
	part:SetAttribute("BaseOffset", localOffset)
	part.Parent = model
	return part
end

local function createHpBillboard(root: Part, scale: number, displayName: string): Frame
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

local function buildZombieModel(
	kind: string,
	def: EnemiesConfig.EnemyDef,
	spawnPos: Vector3
): (Model, Part, Frame)
	local s = def.Scale
	local model = Instance.new("Model")
	model.Name = `Zombie_{kind}_{nextEnemyId}`

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(2.2 * s, 2.4 * s, 1.3 * s)
	root.Color = def.AccentColor
	root.Material = Enum.Material.SmoothPlastic
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = true
	root.CFrame = CFrame.new(spawnPos)
	root:SetAttribute("IsEye", false)
	root.Parent = model
	model.PrimaryPart = root

	-- Head
	makeVoxelPart(
		"Head",
		Vector3.new(1.9 * s, 1.9 * s, 1.9 * s),
		CFrame.new(0, 2.1 * s, 0),
		def.BodyColor,
		Enum.Material.SmoothPlastic,
		root,
		model,
		false
	)
	-- Glowing Neon Eyes (front face = -Z)
	makeVoxelPart(
		"EyeL",
		Vector3.new(0.42 * s, 0.28 * s, 0.14 * s),
		CFrame.new(-0.42 * s, 2.2 * s, -0.95 * s),
		def.EyeColor,
		Enum.Material.Neon,
		root,
		model,
		true
	)
	makeVoxelPart(
		"EyeR",
		Vector3.new(0.42 * s, 0.28 * s, 0.14 * s),
		CFrame.new(0.42 * s, 2.2 * s, -0.95 * s),
		def.EyeColor,
		Enum.Material.Neon,
		root,
		model,
		true
	)
	-- Outstretched zombie arms
	makeVoxelPart(
		"ArmL",
		Vector3.new(0.75 * s, 0.75 * s, 2.0 * s),
		CFrame.new(-1.45 * s, 0.65 * s, -0.95 * s),
		def.BodyColor,
		Enum.Material.SmoothPlastic,
		root,
		model,
		false
	)
	makeVoxelPart(
		"ArmR",
		Vector3.new(0.75 * s, 0.75 * s, 2.0 * s),
		CFrame.new(1.45 * s, 0.65 * s, -0.95 * s),
		def.BodyColor,
		Enum.Material.SmoothPlastic,
		root,
		model,
		false
	)
	-- Legs
	makeVoxelPart(
		"LegL",
		Vector3.new(0.82 * s, 1.45 * s, 0.9 * s),
		CFrame.new(-0.55 * s, -1.9 * s, 0),
		def.AccentColor,
		Enum.Material.SmoothPlastic,
		root,
		model,
		false
	)
	makeVoxelPart(
		"LegR",
		Vector3.new(0.82 * s, 1.45 * s, 0.9 * s),
		CFrame.new(0.55 * s, -1.9 * s, 0),
		def.AccentColor,
		Enum.Material.SmoothPlastic,
		root,
		model,
		false
	)

	local hpFill = createHpBillboard(root, s, def.DisplayName)
	return model, root, hpFill
end

local function updateModelCFrame(entry: EnemyEntry)
	local baseCF = CFrame.new(entry.Position) * CFrame.Angles(0, entry.Yaw, 0)
	entry.Root.CFrame = baseCF
	for _, child in ipairs(entry.Model:GetChildren()) do
		if child:IsA("BasePart") and child ~= entry.Root then
			local offset = child:GetAttribute("BaseOffset")
			if typeof(offset) == "CFrame" then
				child.CFrame = baseCF * offset
			end
		end
	end
end

local function pickSpawnPosition(): Vector3
	local half = GameConfig.ARENA_SIZE * 0.5 - 6
	for _ = 1, 12 do
		local x = rng:NextNumber(-half, half)
		local z = rng:NextNumber(-half, half)
		-- Prefer outer ring so zombies don't pop directly onto center spawn
		if math.abs(x) > 16 or math.abs(z) > 16 then
			local tooClose = false
			for _, player in ipairs(Players:GetPlayers()) do
				local character = player.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				if hrp and hrp:IsA("BasePart") then
					local d = (Vector3.new(x, hrp.Position.Y, z) - hrp.Position).Magnitude
					if d < 18 then
						tooClose = true
						break
					end
				end
			end
			if not tooClose then
				return Vector3.new(x, FLOOR_TOP_Y, z)
			end
		end
	end
	return Vector3.new(half - 4, FLOOR_TOP_Y, 0)
end

local function spawnEnemy(kind: string)
	local folder = enemiesFolder
	if not folder then
		return
	end
	local def = EnemiesConfig[kind]
	if not def then
		return
	end

	local id = nextEnemyId
	nextEnemyId += 1

	local groundPos = pickSpawnPosition()
	local centerY = FLOOR_TOP_Y + 2.62 * def.Scale
	local spawnPos = Vector3.new(groundPos.X, centerY, groundPos.Z)

	local model, root, hpFill = buildZombieModel(kind, def, spawnPos)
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
		HpFill = hpFill,
		HP = def.MaxHealth,
		MaxHP = def.MaxHealth,
		Position = spawnPos,
		Yaw = rng:NextNumber(0, math.pi * 2),
		PatrolAngle = rng:NextNumber(0, math.pi * 2),
	}

	activeById[id] = entry
	activeByModel[model] = entry
	updateModelCFrame(entry)
end

local function getNearestPlayerPos(pos: Vector3): Vector3?
	local bestPos: Vector3? = nil
	local bestDist = math.huge
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			local d = (hrp.Position - pos).Magnitude
			if d < bestDist then
				bestDist = d
				bestPos = hrp.Position
			end
		end
	end
	return bestPos
end

local function stepSimulation(dt: number)
	local halfBound = GameConfig.ARENA_SIZE * 0.5 - 4
	for _, entry in pairs(activeById) do
		local targetPos = getNearestPlayerPos(entry.Position)
		if targetPos then
			local toTarget =
				Vector3.new(targetPos.X - entry.Position.X, 0, targetPos.Z - entry.Position.Z)
			local dist = toTarget.Magnitude
			if dist > 0.05 then
				local dir = toTarget / dist
				-- Face player smoothly (-Z forward in model space)
				entry.Yaw = math.atan2(-dir.X, -dir.Z)
				if dist > SAFE_BUFFER_DIST then
					-- Gentle drift toward player while keeping safe sandbox buffer
					local moveSpeed = entry.Def.WalkSpeed * 0.55
					local nextPos = entry.Position + dir * (moveSpeed * dt)
					entry.Position = Vector3.new(
						math.clamp(nextPos.X, -halfBound, halfBound),
						entry.Position.Y,
						math.clamp(nextPos.Z, -halfBound, halfBound)
					)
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
	local existing = Workspace:FindFirstChild(ENEMIES_FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = ENEMIES_FOLDER_NAME
	folder.Parent = Workspace
	enemiesFolder = folder

	for i = 1, TARGET_ACTIVE_COUNT do
		local kind = if i % 3 == 0 then "Runner" else "Walker"
		spawnEnemy(kind)
	end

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

function DummyTargetService.GetAliveCount(): number
	local count = 0
	for _ in pairs(activeById) do
		count += 1
	end
	return count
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
		activeById[entry.Id] = nil
		activeByModel[entry.Model] = nil
		entry.Model:Destroy()

		task.delay(RESPAWN_DELAY, function()
			spawnEnemy(kind)
		end)
		return true, true, hitPos, bodyColor, reward
	end

	return true, false, hitPos, bodyColor, 0
end

return table.freeze(DummyTargetService)
