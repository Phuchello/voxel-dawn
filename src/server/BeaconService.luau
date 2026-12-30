--!strict

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Workspace = game:GetService("Workspace")

type BeaconEntry = {
	Id: number,
	Position: Vector3,
	Active: boolean,
	Locked: boolean,
	Model: Model,
	Lamp: Part,
	Light: PointLight,
	ZoneDisc: Part,
	InteractRing: Part,
	BillboardText: TextLabel,
	Prompt: ProximityPrompt,
	FinaleBeam: Part?,
}

local BeaconService = {}

local BEACONS_FOLDER_NAME = "VoxelDawnBeacons"
local BEACON_COST = 100
local BEACON_RADIUS = 18
local BEACON_CRIT_BONUS = 0.10
local MAX_ACTIVATE_DISTANCE = 11

local BEACON_POSITIONS: { Vector3 } = {
	Vector3.new(-30, 1, -30),
	Vector3.new(30, 1, -30),
	Vector3.new(-30, 1, 30),
	Vector3.new(30, 1, 30),
}

local beacons: { BeaconEntry } = {}
local beaconsFolder: Folder? = nil
local getPhaseFn: (() -> string)? = nil
local spendDiamondsFn: ((Player, number) -> boolean)? = nil

local function makeCylinder(
	name: string,
	pos: Vector3,
	radius: number,
	thickness: number,
	color: Color3,
	transparency: number,
	parent: Instance,
	material: Enum.Material?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Cylinder
	-- Rotate cylinder 90 deg around Z so circular face lies flat on floor plane
	part.Size = Vector3.new(thickness, radius * 2, radius * 2)
	part.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Transparency = transparency
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

local function allowFreeTest(): boolean
	return RunService:IsStudio()
		and script:GetAttribute("AllowFreeBeacons") == true
		and not spendDiamondsFn
end

local function updateBeaconVisuals(entry: BeaconEntry)
	entry.Model:SetAttribute("BeaconActive", entry.Active)
	if entry.Active or entry.FinaleBeam then
		entry.Lamp.Color = Color3.fromRGB(255, 206, 86)
		entry.Lamp.Material = Enum.Material.Neon
		entry.Light.Enabled = true
		entry.ZoneDisc.Color = Color3.fromRGB(224, 172, 66)
		entry.ZoneDisc.Transparency = 0.85
		entry.InteractRing.Color = Color3.fromRGB(235, 186, 72)
		entry.InteractRing.Transparency = 0.58
		entry.BillboardText.Text = if entry.FinaleBeam then "DAWN" else "DAWN ACTIVE"
		entry.BillboardText.TextColor3 = Color3.fromRGB(255, 232, 130)
		entry.Prompt.Enabled = false
	else
		entry.Lamp.Color = Color3.fromRGB(72, 82, 104)
		entry.Lamp.Material = Enum.Material.SmoothPlastic
		entry.Light.Enabled = false
		entry.ZoneDisc.Transparency = 1
		entry.InteractRing.Color = Color3.fromRGB(76, 94, 134)
		entry.InteractRing.Transparency = 0.72
		entry.BillboardText.Text = string.format("[E] DAWN BEACON\n%d Diamonds", BEACON_COST)
		entry.BillboardText.TextColor3 = Color3.fromRGB(240, 246, 255)
		entry.Prompt.Enabled = spendDiamondsFn ~= nil or allowFreeTest()
		if not entry.Prompt.Enabled then
			entry.BillboardText.Text = "BEACON OFFLINE"
		elseif allowFreeTest() then
			entry.BillboardText.Text = "[E] DAWN BEACON\nSTUDIO TEST"
			entry.Prompt.ObjectText = "Studio test (free)"
		end
	end
end

local function tryActivateBeacon(player: Player, entry: BeaconEntry)
	if entry.Active or entry.Locked or entry.FinaleBeam then
		return
	end

	local phase = if getPhaseFn then getPhaseFn() else ""
	if phase ~= "Active" and phase ~= "Intermission" then
		return
	end

	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not hrp or not hrp:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return
	end

	local dx = hrp.Position.X - entry.Position.X
	local dz = hrp.Position.Z - entry.Position.Z
	if dx * dx + dz * dz > MAX_ACTIVATE_DISTANCE * MAX_ACTIVATE_DISTANCE then
		return
	end

	-- Atomic lock so two players pressing E simultaneously only charge once
	entry.Locked = true
	local spend = spendDiamondsFn
	local paid = allowFreeTest()
	local failed = false
	if spend then
		local ok, result = pcall(spend, player, BEACON_COST)
		paid = ok and result == true
		failed = not ok
		if failed then
			warn("[BeaconService] wallet error", result)
		end
	end
	entry.Locked = false
	if paid then
		entry.Active = true
		updateBeaconVisuals(entry)
	else
		local message = if failed or not spend
			then "Beacon payment unavailable"
			else string.format("Activation failed - Requires %d Diamonds", BEACON_COST)
		Remotes.GetEvent("BeaconNotice"):FireClient(player, message)
	end
end

local function buildBeacon(id: number, groundPos: Vector3, parent: Folder): BeaconEntry
	local model = Instance.new("Model")
	model.Name = `BeaconPad_{id}`
	model.Parent = parent

	local base = Instance.new("Part")
	base.Name = "Pedestal"
	base.Size = Vector3.new(3.6, 2.2, 3.6)
	base.CFrame = CFrame.new(groundPos.X, groundPos.Y + 1.1, groundPos.Z)
	base.Color = Color3.fromRGB(40, 46, 60)
	base.Material = Enum.Material.Metal
	base.Anchored = true
	base.CanCollide = true
	base.Parent = model
	model.PrimaryPart = base

	local lamp = Instance.new("Part")
	lamp.Name = "BeaconLamp"
	lamp.Size = Vector3.new(1.8, 2.6, 1.8)
	lamp.CFrame = CFrame.new(groundPos.X, groundPos.Y + 3.5, groundPos.Z)
	lamp.Color = Color3.fromRGB(72, 82, 104)
	lamp.Material = Enum.Material.SmoothPlastic
	lamp.Anchored = true
	lamp.CanCollide = false
	lamp.Parent = model

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 198, 96)
	light.Brightness = 3.0
	light.Range = 28
	light.Enabled = false
	light.Parent = lamp

	local zoneDisc = makeCylinder(
		"LightZone",
		Vector3.new(groundPos.X, groundPos.Y + 0.025, groundPos.Z),
		BEACON_RADIUS,
		0.03,
		Color3.fromRGB(224, 172, 66),
		1,
		model,
		Enum.Material.SmoothPlastic
	)
	local interactRing = makeCylinder(
		"InteractRing",
		Vector3.new(groundPos.X, groundPos.Y + 0.035, groundPos.Z),
		5.5,
		0.03,
		Color3.fromRGB(76, 94, 134),
		0.72,
		model,
		Enum.Material.SmoothPlastic
	)

	local bb = Instance.new("BillboardGui")
	bb.Name = "CostBubble"
	bb.Size = UDim2.fromOffset(140, 44)
	bb.StudsOffset = Vector3.new(0, 3.2, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 85
	bb.Adornee = lamp
	bb.Parent = lamp

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(18, 22, 34)
	bg.BackgroundTransparency = 0.14
	bg.BorderSizePixel = 0
	bg.Parent = bb

	local border = Instance.new("UIStroke")
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.Color = Color3.fromRGB(108, 128, 172)
	border.Thickness = 2
	border.Parent = bg

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = string.format("[E] DAWN BEACON\n%d Diamonds", BEACON_COST)
	label.TextColor3 = Color3.fromRGB(240, 246, 255)
	label.TextStrokeTransparency = 0.25
	label.Font = Enum.Font.RobotoMono
	label.TextSize = 11
	label.Parent = bg

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Activate Beacon"
	prompt.ObjectText = string.format("Dawn Beacon (%d Diamonds)", BEACON_COST)
	prompt.HoldDuration = 0.45
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = base

	local entry: BeaconEntry = {
		Id = id,
		Position = groundPos,
		Active = false,
		Locked = false,
		Model = model,
		Lamp = lamp,
		Light = light,
		ZoneDisc = zoneDisc,
		InteractRing = interactRing,
		BillboardText = label,
		Prompt = prompt,
		FinaleBeam = nil,
	}

	prompt.Triggered:Connect(function(player: Player)
		tryActivateBeacon(player, entry)
	end)

	updateBeaconVisuals(entry)
	return entry
end

function BeaconService.Init(
	phaseGetter: () -> string,
	walletSpender: ((Player, number) -> boolean)?
)
	getPhaseFn = phaseGetter
	spendDiamondsFn = walletSpender

	if not spendDiamondsFn then
		warn(
			if allowFreeTest()
				then "[BeaconService] Studio free test enabled"
				else "[BeaconService] Wallet unavailable, purchases disabled"
		)
	end

	local existing = Workspace:FindFirstChild(BEACONS_FOLDER_NAME)
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = BEACONS_FOLDER_NAME
	folder.Parent = Workspace
	beaconsFolder = folder

	table.clear(beacons)
	for i, pos in ipairs(BEACON_POSITIONS) do
		table.insert(beacons, buildBeacon(i, pos, folder))
	end
end

function BeaconService.IsPointInActiveBeacon(pos: Vector3): boolean
	local radiusSq = BEACON_RADIUS * BEACON_RADIUS
	for _, entry in ipairs(beacons) do
		if entry.Active then
			local dx = pos.X - entry.Position.X
			local dz = pos.Z - entry.Position.Z
			if dx * dx + dz * dz <= radiusSq then
				return true
			end
		end
	end
	return false
end

-- Exact read-only API proposed in A-003 (non-stacking: returns 0 or 0.10)
function BeaconService.GetCritBonus(player: Player): number
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return 0
	end
	if BeaconService.IsPointInActiveBeacon(hrp.Position) then
		return BEACON_CRIT_BONUS
	end
	return 0
end

function BeaconService.TriggerDawnFinale()
	if not beaconsFolder then
		return
	end
	for _, entry in ipairs(beacons) do
		if not entry.FinaleBeam then
			local beam = Instance.new("Part")
			beam.Name = `DawnBeam_{entry.Id}`
			beam.Shape = Enum.PartType.Cylinder
			beam.Size = Vector3.new(90, 6.5, 6.5)
			beam.CFrame = CFrame.new(entry.Position.X, entry.Position.Y + 46, entry.Position.Z)
				* CFrame.Angles(0, 0, math.rad(90))
			beam.Color = Color3.fromRGB(255, 224, 120)
			beam.Material = Enum.Material.Neon
			beam.Transparency = if entry.Active then 0.32 else 0.62
			beam.Anchored = true
			beam.CanCollide = false
			beam.CanQuery = false
			beam.CanTouch = false
			beam.CastShadow = false
			beam.Parent = entry.Model
			entry.FinaleBeam = beam
			updateBeaconVisuals(entry)
		end
	end
end

function BeaconService.ResetAll()
	for _, entry in ipairs(beacons) do
		entry.Active = false
		entry.Locked = false
		if entry.FinaleBeam then
			entry.FinaleBeam:Destroy()
			entry.FinaleBeam = nil
		end
		updateBeaconVisuals(entry)
	end
end

return table.freeze(BeaconService)
