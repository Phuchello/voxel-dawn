--!strict

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

local ArenaBootstrap = {}

local ARENA_NAME = "VoxelDawnArena"

local function makePart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	parent: Instance,
	canCollide: boolean
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = canCollide
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function configureLighting()
	Lighting.ClockTime = 0.5
	Lighting.Brightness = 2.1
	Lighting.Ambient = Color3.fromRGB(58, 68, 96)
	Lighting.OutdoorAmbient = Color3.fromRGB(70, 82, 114)
	Lighting.ColorShift_Top = Color3.fromRGB(115, 138, 195)
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.3

	local existingBloom = Lighting:FindFirstChild("VoxelDawnBloom")
	if not existingBloom then
		local bloom = Instance.new("BloomEffect")
		bloom.Name = "VoxelDawnBloom"
		bloom.Intensity = 0.45
		bloom.Size = 20
		bloom.Threshold = 1.0
		bloom.Parent = Lighting
	end

	local existingAtmosphere = Lighting:FindFirstChild("VoxelDawnAtmosphere")
	if not existingAtmosphere then
		local atmo = Instance.new("Atmosphere")
		atmo.Name = "VoxelDawnAtmosphere"
		atmo.Density = 0.25
		atmo.Offset = 0.15
		atmo.Color = Color3.fromRGB(32, 42, 68)
		atmo.Decay = Color3.fromRGB(22, 26, 44)
		atmo.Glare = 0
		atmo.Haze = 0.4
		atmo.Parent = Lighting
	end
end

function ArenaBootstrap.Init(): Folder
	configureLighting()

	local existing = Workspace:FindFirstChild(ARENA_NAME)
	if existing and existing:IsA("Folder") then
		return existing
	end

	local arena = Instance.new("Folder")
	arena.Name = ARENA_NAME
	arena.Parent = Workspace

	local size = GameConfig.ARENA_SIZE
	local half = size * 0.5

	-- Main voxel combat deck slightly above baseplate (Y = 0)
	local deck = makePart(
		"ArenaFloor",
		Vector3.new(size, 1, size),
		CFrame.new(0, 0.5, 0),
		Color3.fromRGB(52, 58, 72),
		Enum.Material.Slate,
		arena,
		true
	)

	-- Crisp subtle tile texture using a built-in checkerboard look via grid strips
	local tileStep = 8
	for x = -half + tileStep, half - tileStep, tileStep do
		makePart(
			"GridLineX",
			Vector3.new(0.2, 0.04, size),
			CFrame.new(x, 1.02, 0),
			Color3.fromRGB(40, 45, 58),
			Enum.Material.SmoothPlastic,
			arena,
			false
		)
	end
	for z = -half + tileStep, half - tileStep, tileStep do
		makePart(
			"GridLineZ",
			Vector3.new(size, 0.04, 0.2),
			CFrame.new(0, 1.02, z),
			Color3.fromRGB(40, 45, 58),
			Enum.Material.SmoothPlastic,
			arena,
			false
		)
	end

	-- Outer perimeter curbs
	local curbHeight = 2.6
	local curbThick = 2.5
	local curbColor = Color3.fromRGB(36, 42, 54)
	makePart(
		"CurbNorth",
		Vector3.new(size + curbThick * 2, curbHeight, curbThick),
		CFrame.new(0, 1 + curbHeight * 0.5, -half - curbThick * 0.5),
		curbColor,
		Enum.Material.Concrete,
		arena,
		true
	)
	makePart(
		"CurbSouth",
		Vector3.new(size + curbThick * 2, curbHeight, curbThick),
		CFrame.new(0, 1 + curbHeight * 0.5, half + curbThick * 0.5),
		curbColor,
		Enum.Material.Concrete,
		arena,
		true
	)
	makePart(
		"CurbWest",
		Vector3.new(curbThick, curbHeight, size),
		CFrame.new(-half - curbThick * 0.5, 1 + curbHeight * 0.5, 0),
		curbColor,
		Enum.Material.Concrete,
		arena,
		true
	)
	makePart(
		"CurbEast",
		Vector3.new(curbThick, curbHeight, size),
		CFrame.new(half + curbThick * 0.5, 1 + curbHeight * 0.5, 0),
		curbColor,
		Enum.Material.Concrete,
		arena,
		true
	)

	-- 4 glowing corner beacon pillars (reads beautifully from top-down angle)
	local beaconOffset = half + 1.2
	local beaconCoords = {
		Vector3.new(-beaconOffset, 0, -beaconOffset),
		Vector3.new(beaconOffset, 0, -beaconOffset),
		Vector3.new(-beaconOffset, 0, beaconOffset),
		Vector3.new(beaconOffset, 0, beaconOffset),
	}
	for index, corner in ipairs(beaconCoords) do
		makePart(
			`BeaconBase_{index}`,
			Vector3.new(4, 5, 4),
			CFrame.new(corner.X, 3.5, corner.Z),
			Color3.fromRGB(30, 35, 48),
			Enum.Material.Metal,
			arena,
			true
		)
		local lamp = makePart(
			`BeaconLamp_{index}`,
			Vector3.new(2.6, 1.4, 2.6),
			CFrame.new(corner.X, 6.7, corner.Z),
			Color3.fromRGB(255, 128, 72),
			Enum.Material.Neon,
			arena,
			false
		)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 150, 90)
		light.Brightness = 1.6
		light.Range = 28
		light.Parent = lamp
	end

	-- 4 low voxel cover crates (collision-enabled)
	local cratePositions = {
		Vector3.new(-18, 3.0, -14),
		Vector3.new(18, 3.0, -14),
		Vector3.new(-18, 3.0, 14),
		Vector3.new(18, 3.0, 14),
	}
	for index, pos in ipairs(cratePositions) do
		makePart(
			`CoverCrate_{index}`,
			Vector3.new(5.5, 4.0, 5.5),
			CFrame.new(pos),
			Color3.fromRGB(118, 86, 56),
			Enum.Material.WoodPlanks,
			arena,
			true
		)
		makePart(
			`CoverCrateTrim_{index}`,
			Vector3.new(5.8, 0.45, 5.8),
			CFrame.new(pos.X, pos.Y + 1.5, pos.Z),
			Color3.fromRGB(78, 56, 38),
			Enum.Material.Wood,
			arena,
			false
		)
	end

	-- SpawnLocation centered safely on top of the deck
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "ArenaSpawn"
	spawnLoc.Size = Vector3.new(6, 0.5, 6)
	spawnLoc.CFrame = CFrame.new(0, deck.Position.Y + 0.75, 0)
	spawnLoc.Anchored = true
	spawnLoc.CanCollide = false
	spawnLoc.Transparency = 0.75
	spawnLoc.Color = Color3.fromRGB(80, 180, 255)
	spawnLoc.Material = Enum.Material.Neon
	spawnLoc.Duration = 0
	spawnLoc.Parent = arena

	return arena
end

return table.freeze(ArenaBootstrap)
