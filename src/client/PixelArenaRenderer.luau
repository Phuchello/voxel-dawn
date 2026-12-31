--!strict
local Quality = require(script.Parent.AdaptiveQuality)
-- Renders Voxel Dawn's cohesive Solar Sanctuary pixel art arena directly over
-- ArenaBootstrap's exact server colliders using atlas_env_package_a.png (1024x1024).
-- Zero changes to physics, collision, or raycast geometry.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local PixelAtlasData = require(ReplicatedStorage.Shared.Config.PixelAtlasData)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local assets = require(script.Parent.PixelSpriteAssets)

local PixelArenaRenderer = {}

local ATLAS_NAME = "atlas_env_package_a.png"
local FLOOR_TOP_Y = 1.0
local SEAL_SIZE_STUDS = 22
local ARENA_HALF = 48

type Phase = "Night" | "BloodMoon" | "Dawn"

type AnimSprite = {
	Image: ImageLabel,
	ClipName: string,
	PhaseOffset: number,
}

local hiddenParts: { [BasePart]: number } = {}
local floorTileImages: { ImageLabel } = {}
local outerImages: { ImageLabel } = {}
local animSprites: { AnimSprite } = {}
local seenGlowPositions: { [string]: boolean } = {}
local sealImage: ImageLabel? = nil
local sealSurface: SurfaceGui? = nil
local glowImages: { ImageLabel } = {}
local currentPhase: Phase = "Night"
local visualFolder: Folder? = nil
local animConn: RBXScriptConnection? = nil

local function getClip(entityId: string, clipName: string)
	local entity = PixelAtlasData.Entities[entityId]
	return entity and entity.Clips[clipName] or nil
end

local function getClipRect(entityId: string, clipName: string): { number }?
	local clip = getClip(entityId, clipName)
	if not clip or #clip.Frames == 0 then
		return nil
	end
	return clip.Frames[1]
end

local function makeEnvImage(
	parent: Instance,
	entityId: string,
	clipName: string,
	zIndex: number
): ImageLabel?
	local rect = getClipRect(entityId, clipName)
	if not rect then
		return nil
	end
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	img.ImageRectOffset = Vector2.new(rect[1], rect[2])
	img.ImageRectSize = Vector2.new(rect[3], rect[4])
	img.ZIndex = zIndex
	assets.assign(img, ATLAS_NAME)
	img.Parent = parent
	return img
end

local function makeDecorPlate(
	name: string,
	sizeX: number,
	sizeZ: number,
	cf: CFrame,
	parent: Instance
): Part
	local plate = Instance.new("Part")
	plate.Name = name
	plate.Size = Vector3.new(sizeX, 0.03, sizeZ)
	plate.CFrame = cf
	plate.Transparency = 1
	plate.Anchored = true
	plate.CanCollide = false
	plate.CanQuery = false
	plate.CanTouch = false
	plate.CastShadow = false
	plate.Parent = parent
	return plate
end

local function addFloorDecal(
	outFolder: Folder,
	clipName: string,
	x: number,
	z: number,
	wStuds: number,
	dStuds: number,
	y: number,
	zOffset: number,
	tint: Color3,
	transparency: number,
	yawRad: number?
)
	local rect = getClipRect("env_arena_pack", clipName)
	if not rect then
		return
	end
	local plate = makeDecorPlate(
		`Decal_{clipName}`,
		wStuds,
		dStuds,
		CFrame.new(x, y, z) * CFrame.Angles(0, yawRad or 0, 0),
		outFolder
	)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(rect[3], rect[4])
	sg.LightInfluence = 0
	sg.Brightness = 1.0
	sg.ZOffset = zOffset
	sg.AlwaysOnTop = false
	sg.ResetOnSpawn = false
	sg.Adornee = plate
	sg.Parent = plate
	local img = makeEnvImage(sg, "env_arena_pack", clipName, 1)
	if img then
		img.Size = UDim2.fromScale(1, 1)
		img.ImageColor3 = tint
		img.ImageTransparency = transparency
		table.insert(floorTileImages, img)
	end
end

local function addWorldBillboard(
	outFolder: Folder,
	name: string,
	clipName: string,
	worldX: number,
	baseY: number,
	worldZ: number,
	scale: number,
	tint: Color3,
	transparency: number?,
	zIndex: number?,
	animPhaseOffset: number?
): ImageLabel?
	local clip = getClip("env_arena_pack", clipName)
	if not clip or #clip.Frames == 0 then
		return nil
	end
	local rect = clip.Frames[1]
	local w = (rect[3] / 12) * scale
	local h = (rect[4] / 12) * scale
	local anchor =
		makeDecorPlate(name, 0.4, 0.4, CFrame.new(worldX, baseY + h * 0.5, worldZ), outFolder)
	local bb = Instance.new("BillboardGui")
	bb.Name = name .. "_BB"
	bb.Adornee = anchor
	bb.Size = UDim2.fromScale(w, h)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = 0
	bb.ResetOnSpawn = false
	bb.Parent = anchor

	local img = makeEnvImage(bb, "env_arena_pack", clipName, zIndex or 1)
	if img then
		img.Size = UDim2.fromScale(1, 1)
		img.ImageColor3 = tint
		img.ImageTransparency = transparency or 0
		table.insert(outerImages, img)
		if animPhaseOffset ~= nil and #clip.Frames > 1 then
			table.insert(animSprites, {
				Image = img,
				ClipName = clipName,
				PhaseOffset = animPhaseOffset,
			})
		end
	end
	return img
end

local function hideLocally(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	if hiddenParts[part] == nil then
		hiddenParts[part] = part.LocalTransparencyModifier
	end
	part.LocalTransparencyModifier = 1
end

local function shouldHideWireframe(part: BasePart): boolean
	local n = part.Name
	return n:match("^Sundial") ~= nil
		or n:match("^GridLine") ~= nil
		or n:match("^CoverCrate") ~= nil
		or n:match("^BossAltar") ~= nil
		or n == "StoneTile"
		or n == "EclipseMedallion"
		or n == "EclipseCrack"
		or n == "ArenaSpawn"
		or n == "DawnEmblem"
end

local function applyPhaseTint(phase: Phase)
	currentPhase = phase
	local sealCol: Color3
	local sealAlpha: number
	local glowCol: Color3
	local glowAlpha: number
	local floorTint: Color3
	local outerTint: Color3

	if phase == "BloodMoon" then
		sealCol = Color3.fromRGB(215, 149, 152)
		sealAlpha = 0.50
		glowCol = Color3.fromRGB(238, 128, 92)
		glowAlpha = 0.48
		floorTint = Color3.fromRGB(218, 188, 202)
		outerTint = Color3.fromRGB(192, 160, 178)
	elseif phase == "Dawn" then
		sealCol = Color3.fromRGB(255, 218, 108)
		sealAlpha = 0.24
		glowCol = Color3.fromRGB(255, 218, 112)
		glowAlpha = 0.36
		floorTint = Color3.fromRGB(255, 238, 206)
		outerTint = Color3.fromRGB(255, 232, 198)
	else
		sealCol = Color3.fromRGB(204, 211, 243)
		sealAlpha = 0.50
		glowCol = Color3.fromRGB(255, 178, 92)
		glowAlpha = 0.52
		floorTint = Color3.fromRGB(216, 224, 248)
		outerTint = Color3.fromRGB(192, 202, 232)
	end

	local info = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, t in ipairs(floorTileImages) do
		if t.Parent then
			t.ImageColor3 = floorTint
		end
	end
	for _, o in ipairs(outerImages) do
		if o.Parent then
			o.ImageColor3 = outerTint
		end
	end
	if sealImage then
		TweenService:Create(sealImage, info, {
			ImageColor3 = sealCol,
			ImageTransparency = sealAlpha,
		}):Play()
	end
	for _, g in ipairs(glowImages) do
		if g.Parent then
			TweenService:Create(g, info, {
				ImageColor3 = glowCol,
				ImageTransparency = glowAlpha,
			}):Play()
		end
	end
end

local function buildTiledFloor(deck: BasePart, outFolder: Folder)
	local plate = makeDecorPlate(
		"PixelFloorSurface",
		deck.Size.X,
		deck.Size.Z,
		CFrame.new(deck.Position.X, FLOOR_TOP_Y - 0.006, deck.Position.Z),
		outFolder
	)

	-- 12x12 composite paving grid (four 48px tiles per 96px cell across 96x96 studs = 12 px/stud)
	local gridCount = 12
	local tilePx = 96
	local canvasPx = gridCount * tilePx

	local sg = Instance.new("SurfaceGui")
	sg.Name = "TempleFloorTiles"
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(canvasPx, canvasPx)
	sg.LightInfluence = 0
	sg.Brightness = 1.02
	sg.ZOffset = -200
	sg.AlwaysOnTop = false
	sg.ResetOnSpawn = false
	sg.Adornee = plate
	sg.Parent = outFolder

	local rng = Random.new(202604)
	for gy = 0, gridCount - 1 do
		for gx = 0, gridCount - 1 do
			local isBorder = gx == 0 or gx == gridCount - 1 or gy == 0 or gy == gridCount - 1
			local clipName = if isBorder then "border" else `stone_{rng:NextInteger(0, 3)}`
			local img = makeEnvImage(sg, "env_arena_pack", clipName, 1)
			if img then
				img.Size = UDim2.fromOffset(tilePx + 1, tilePx + 1)
				img.Position = UDim2.fromOffset(gx * tilePx, gy * tilePx)
				table.insert(floorTileImages, img)
			end
		end
	end

	-- Processional stone path leading North from center toward Boss Altar (0, 1, -34)
	for z = -12, -38, -4 do
		addFloorDecal(
			outFolder,
			"processional_path",
			0,
			z,
			8.0,
			4.0,
			FLOOR_TOP_Y + 0.002,
			-185,
			Color3.fromRGB(224, 224, 238),
			0.12
		)
	end

	-- Spawn thresholds on all 4 cardinal borders
	addFloorDecal(
		outFolder,
		"spawn_threshold",
		0,
		-ARENA_HALF + 2.5,
		10,
		2.5,
		FLOOR_TOP_Y + 0.004,
		-180,
		Color3.fromRGB(228, 220, 236),
		0.15,
		0
	)
	addFloorDecal(
		outFolder,
		"spawn_threshold",
		0,
		ARENA_HALF - 2.5,
		10,
		2.5,
		FLOOR_TOP_Y + 0.004,
		-180,
		Color3.fromRGB(228, 220, 236),
		0.15,
		math.pi
	)
	addFloorDecal(
		outFolder,
		"spawn_threshold",
		-ARENA_HALF + 2.5,
		0,
		10,
		2.5,
		FLOOR_TOP_Y + 0.004,
		-180,
		Color3.fromRGB(228, 220, 236),
		0.15,
		math.pi * 0.5
	)
	addFloorDecal(
		outFolder,
		"spawn_threshold",
		ARENA_HALF - 2.5,
		0,
		10,
		2.5,
		FLOOR_TOP_Y + 0.004,
		-180,
		Color3.fromRGB(228, 220, 236),
		0.15,
		-math.pi * 0.5
	)

	-- Deterministic weathered temple floor decals kept outside center clarity zone
	local scatterDefs = {
		{ "crack_decal", -30, -28, 4.4, 2.6, 0.25, 0.4 },
		{ "crack_decal", 28, -22, 4.2, 2.5, 0.30, 1.9 },
		{ "crack_decal", -26, 28, 4.6, 2.7, 0.26, 2.6 },
		{ "crack_decal", 32, 24, 4.2, 2.5, 0.28, 0.9 },
		{ "dial_shard", -12, -26, 3.6, 2.6, 0.14, 0.3 },
		{ "dial_shard", 24, 30, 3.4, 2.4, 0.16, 2.1 },
		{ "rubble", -36, -12, 3.4, 2.0, 0.12, 0.2 },
		{ "rubble", 36, -18, 3.2, 1.9, 0.14, 1.4 },
		{ "rubble", -34, 32, 3.5, 2.0, 0.12, 2.5 },
		{ "rubble", 34, 36, 3.2, 1.9, 0.14, 0.8 },
		{ "ash", -16, -34, 3.8, 2.0, 0.20, 0.5 },
		{ "ash", 18, -32, 3.6, 1.9, 0.22, 1.8 },
		{ "ash", 6, -40, 3.8, 2.0, 0.24, 2.9 },
		{ "moss", -40, -34, 3.0, 1.5, 0.16, 0.1 },
		{ "moss", 38, -36, 2.8, 1.4, 0.18, 1.2 },
		{ "moss", -41, 14, 3.0, 1.5, 0.18, 2.4 },
		{ "moss", 41, 10, 2.8, 1.4, 0.18, 0.6 },
		{ "grass", -38, 38, 2.2, 1.7, 0.18, 0.0 },
		{ "grass", 40, 38, 2.2, 1.7, 0.18, 0.5 },
	}
	for _, d in ipairs(scatterDefs) do
		addFloorDecal(
			outFolder,
			d[1] :: string,
			d[2] :: number,
			d[3] :: number,
			d[4] :: number,
			d[5] :: number,
			FLOOR_TOP_Y + 0.003,
			-175,
			Color3.fromRGB(220, 224, 240),
			d[6] :: number,
			d[7] :: number
		)
	end

	-- Hide underlying Slate deck visually while leaving CanCollide/CanQuery untouched
	hideLocally(deck)
	local legacy = Workspace:FindFirstChild("PixelFloor")
	if legacy then
		for _, d in ipairs(legacy:GetDescendants()) do
			hideLocally(d)
		end
	end
end

local function buildSundialSeal(outFolder: Folder)
	local plate = makeDecorPlate(
		"PixelSundialSeal",
		SEAL_SIZE_STUDS,
		SEAL_SIZE_STUDS,
		CFrame.new(0, FLOOR_TOP_Y + 0.008, 0),
		outFolder
	)

	local sg = Instance.new("SurfaceGui")
	sg.Name = "SundialSealGui"
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(192, 192)
	sg.LightInfluence = 0
	sg.Brightness = 1.08
	sg.ZOffset = -150
	sg.AlwaysOnTop = false
	sg.ResetOnSpawn = false
	sg.Adornee = plate
	sg.Parent = outFolder
	sealSurface = sg

	local img = makeEnvImage(sg, "env_arena_pack", "sundial_seal", 2)
	if img then
		img.Size = UDim2.fromScale(1, 1)
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.ImageColor3 = Color3.fromRGB(204, 211, 243)
		img.ImageTransparency = 0.50
		sealImage = img
	end
end

local function addGlowPoolAt(outFolder: Folder, pos: Vector3, diameter: number)
	local key = string.format("%d,%d", math.round(pos.X), math.round(pos.Z))
	if seenGlowPositions[key] then
		return
	end
	seenGlowPositions[key] = true

	local plate = makeDecorPlate(
		"PixelGlowPool",
		diameter,
		diameter,
		CFrame.new(pos.X, FLOOR_TOP_Y + 0.005, pos.Z),
		outFolder
	)

	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(64, 64)
	sg.LightInfluence = 0
	sg.Brightness = 1.05
	sg.ZOffset = -160
	sg.AlwaysOnTop = false
	sg.ResetOnSpawn = false
	sg.Adornee = plate
	sg.Parent = outFolder

	local img = makeEnvImage(sg, "env_arena_pack", "glow_pool", 1)
	if img then
		img.Size = UDim2.fromScale(1, 1)
		img.ImageColor3 = Color3.fromRGB(255, 178, 92)
		img.ImageTransparency = 0.52
		table.insert(glowImages, img)
	end
end

local function attachCrateSprite(cratePart: BasePart, crateIdx: number, outFolder: Folder)
	local clipName = if crateIdx % 2 == 0 then "damaged" else "idle"
	local rect = getClipRect("env_prop_crate", clipName)
	if not rect then
		return
	end
	hideLocally(cratePart)

	-- Directional 2.5D SurfaceGui drop shadow
	local shadow = makeDecorPlate(
		`CrateShadow_{cratePart.Name}`,
		6.8,
		5.2,
		CFrame.new(cratePart.Position.X + 0.65, FLOOR_TOP_Y + 0.016, cratePart.Position.Z + 0.55),
		outFolder
	)
	local shGui = Instance.new("SurfaceGui")
	shGui.Face = Enum.NormalId.Top
	shGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	shGui.CanvasSize = Vector2.new(64, 64)
	shGui.LightInfluence = 0
	shGui.ZOffset = -108
	shGui.AlwaysOnTop = false
	shGui.ResetOnSpawn = false
	shGui.Adornee = shadow
	shGui.Parent = shadow
	local shImg = makeEnvImage(shGui, "env_arena_pack", "glow_pool", 1)
	if shImg then
		shImg.Size = UDim2.fromScale(1, 1)
		shImg.ImageColor3 = Color3.fromRGB(4, 5, 10)
		shImg.ImageTransparency = 0.36
	end

	-- Asymmetric ground wear around each crate so the 4 covers feel natural
	local decalName = if crateIdx == 1
		then "moss"
		elseif crateIdx == 2 then "rubble"
		elseif crateIdx == 3 then "ash"
		else "dial_shard"
	local ox = if crateIdx % 2 == 0 then 3.2 else -3.3
	local oz = if crateIdx <= 2 then -2.4 else 2.5
	addFloorDecal(
		outFolder,
		decalName,
		cratePart.Position.X + ox,
		cratePart.Position.Z + oz,
		3.2,
		2.0,
		FLOOR_TOP_Y + 0.004,
		-170,
		Color3.fromRGB(220, 224, 240),
		0.14,
		crateIdx * 0.7
	)

	-- Native 12 px/stud billboard sprite (66x60 px -> 5.5 x 5.0 studs grounded cleanly on floor)
	local existingBb = cratePart:FindFirstChild("Sprite_Crate")
	if existingBb then
		existingBb:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "Sprite_Crate"
	bb.Adornee = cratePart
	bb.Size = UDim2.fromScale(rect[3] / 12, rect[4] / 12)
	bb.StudsOffsetWorldSpace = Vector3.new(0, FLOOR_TOP_Y + rect[4] / 24 - cratePart.Position.Y, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = 0
	bb.ResetOnSpawn = false
	bb.Parent = cratePart

	local img = makeEnvImage(bb, "env_prop_crate", clipName, 2)
	if img then
		img.Size = UDim2.fromScale(1, 1)
	end
end

-- Replace raw 3D perimeter pillars/braziers with crisp Solar Sanctuary art while keeping lights/colliders
local function attachBrazier(base: BasePart, idx: number, folder: Folder)
	local prefix = base.Name:gsub("_Base$", "")
	local tall = prefix:match("^Pillar") ~= nil
	local shaftHeight = if tall then 72 else 38
	local flameH = 99
	local totalH = shaftHeight + flameH
	local bb = Instance.new("BillboardGui")
	bb.Name = prefix .. "_Pixel"
	bb.Adornee = base
	bb.Size = UDim2.fromScale(4.0, totalH / 12)
	bb.StudsOffsetWorldSpace = Vector3.new(0, FLOOR_TOP_Y + totalH / 24 - base.Position.Y, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = 0
	bb.ResetOnSpawn = false
	bb.Parent = folder

	local shaft = makeEnvImage(bb, "env_arena_pack", "sun_pillar", 1)
	local flame = makeEnvImage(bb, "env_arena_pack", "burning_bowl", 2)
	if not shaft or not flame then
		bb:Destroy()
		return
	end
	shaft.AnchorPoint = Vector2.new(0.5, 1)
	shaft.Position = UDim2.fromScale(0.5, 1)
	shaft.Size = UDim2.fromScale(0.75, (shaftHeight + 4) / totalH)
	flame.Size = UDim2.fromScale(1, flameH / totalH)
	table.insert(animSprites, {
		Image = flame,
		ClipName = "burning_bowl",
		PhaseOffset = idx * 3,
	})
	table.insert(outerImages, shaft)

	if tall then
		local accent = if idx % 2 == 0 then "ivy" else "banner_torn"
		local accImg = makeEnvImage(bb, "env_arena_pack", accent, 3)
		if accImg then
			accImg.AnchorPoint = Vector2.new(0.5, 1)
			accImg.Position = UDim2.fromScale(0.5, 0.96)
			accImg.Size = UDim2.fromScale(0.50, 0.34)
			table.insert(outerImages, accImg)
		end
	end

	local parent = base.Parent
	if parent then
		for _, suffix in ipairs({ "_Base", "_Shaft", "_Bowl", "_Flame" }) do
			local part = parent:FindFirstChild(prefix .. suffix)
			if part then
				hideLocally(part)
			end
		end
	end
end

-- Dress outer ledges & abyss beyond the 96x96 combat floor (Ember Camp mood; zero collision changes!)
local function buildOuterSanctuary(outFolder: Folder)
	local wallTint = Color3.fromRGB(184, 192, 224)
	local ruinTint = Color3.fromRGB(168, 178, 212)
	local mistTint = Color3.fromRGB(128, 138, 178)

	-- Parapet / cliff rim skirts so the arena never drops starkly into pure black
	local edgeTiles = { -42, -30, -18, -6, 6, 18, 30, 42 }
	for _, x in ipairs(edgeTiles) do
		-- North wall parapet (leave gap in center for Dawn Gate & steps)
		if math.abs(x) > 10 then
			addWorldBillboard(
				outFolder,
				"NorthParapet",
				"camp_parapet",
				x,
				1.2,
				-51.2,
				1.9,
				wallTint,
				0,
				0
			)
		end
		-- South cliff edge skirt below floor lip
		addWorldBillboard(outFolder, "SouthCliff", "cliff", x, -4.8, 52.8, 1.55, ruinTint, 0.08, -2)
	end
	for _, z in ipairs({ -42, -26, -10, 10, 26, 42 }) do
		addWorldBillboard(outFolder, "WestCliff", "cliff", -53.2, -4.6, z, 1.5, ruinTint, 0.14, -2)
		addWorldBillboard(outFolder, "EastCliff", "cliff", 53.2, -4.6, z, 1.5, ruinTint, 0.14, -2)
	end

	-- Monumental North Sanctuary Backdrop (Ember Camp Dawn Gate axis)
	addWorldBillboard(outFolder, "NorthDawnGate", "dawn_gate", 0, 1.4, -56.2, 1.75, wallTint, 0, 1)
	addWorldBillboard(
		outFolder,
		"NorthGateLight",
		"gate_light",
		0,
		1.4,
		-55.6,
		1.75,
		Color3.fromRGB(255, 224, 152),
		0.10,
		2,
		0
	)
	addFloorDecal(
		outFolder,
		"camp_step",
		0,
		-50.2,
		10,
		4.0,
		FLOOR_TOP_Y + 0.004,
		-165,
		wallTint,
		0.05
	)
	addWorldBillboard(
		outFolder,
		"NorthLampL",
		"lamp_light",
		-9.5,
		1.2,
		-51.6,
		1.25,
		Color3.fromRGB(255, 218, 148),
		0,
		3,
		1
	)
	addWorldBillboard(
		outFolder,
		"NorthLampR",
		"lamp_light",
		9.5,
		1.2,
		-51.6,
		1.25,
		Color3.fromRGB(255, 218, 148),
		0,
		3,
		4
	)
	addWorldBillboard(
		outFolder,
		"NorthFallenArchL",
		"fallen_arch",
		-28,
		1.0,
		-55.5,
		1.55,
		ruinTint,
		0.05,
		0
	)
	addWorldBillboard(
		outFolder,
		"NorthFallenArchR",
		"fallen_arch",
		28,
		1.0,
		-55.5,
		1.55,
		ruinTint,
		0.05,
		0
	)
	addWorldBillboard(
		outFolder,
		"NorthColL",
		"broken_column",
		-40,
		1.0,
		-53.5,
		1.45,
		ruinTint,
		0,
		1
	)
	addWorldBillboard(outFolder, "NorthColR", "broken_column", 40, 1.0, -53.5, 1.45, ruinTint, 0, 1)

	-- Layered Outer Sanctuary Ruins, Pines & Eclipse Abyss Cloud Banks
	local outerProps = {
		{ "distant_ruin", -46, -0.5, -67, 1.85, 0.22 },
		{ "distant_ruin", 44, -0.5, -68, 1.95, 0.24 },
		{ "distant_ruin", -68, -2.0, -28, 1.75, 0.28 },
		{ "distant_ruin", 68, -2.0, -24, 1.80, 0.28 },
		{ "pine", -56, 0.5, -38, 1.45, 0.08 },
		{ "pine", 56, 0.5, -36, 1.40, 0.08 },
		{ "pine", -57, 0.2, 20, 1.35, 0.12 },
		{ "pine", 57, 0.2, 24, 1.42, 0.12 },
		{ "broken_column", -55, 0.8, 38, 1.35, 0.06 },
		{ "broken_column", 55, 0.8, 36, 1.35, 0.06 },
		{ "fallen_arch", -58, 0.5, -8, 1.4, 0.12 },
		{ "fallen_arch", 58, 0.5, 6, 1.4, 0.12 },
	}
	for i, op in ipairs(outerProps) do
		addWorldBillboard(
			outFolder,
			`Outer_{op[1]}_{i}`,
			op[1] :: string,
			op[2] :: number,
			op[3] :: number,
			op[4] :: number,
			op[5] :: number,
			ruinTint,
			op[6] :: number,
			-1
		)
	end

	local lamps = {
		{ -52.5, -18, 2 },
		{ 52.5, -18, 5 },
		{ -52.5, 18, 6 },
		{ 52.5, 18, 3 },
	}
	for i, lm in ipairs(lamps) do
		addWorldBillboard(
			outFolder,
			`OuterLamp_{i}`,
			"lamp_light",
			lm[1],
			1.2,
			lm[2],
			1.2,
			Color3.fromRGB(255, 214, 142),
			0,
			2,
			lm[3]
		)
	end

	local clouds = {
		{ -34, -5.0, -76, 2.4 },
		{ 14, -5.0, -78, 2.6 },
		{ 54, -5.0, -74, 2.2 },
		{ -76, -5.5, 4, 2.3 },
		{ 76, -5.5, -4, 2.3 },
		{ -24, -5.5, 64, 2.2 },
		{ 28, -5.5, 66, 2.3 },
	}
	for i, cl in ipairs(clouds) do
		addWorldBillboard(
			outFolder,
			`AbyssCloud_{i}`,
			"cloud_bank",
			cl[1],
			cl[2],
			cl[3],
			cl[4],
			mistTint,
			0.45,
			-4
		)
	end
end

function PixelArenaRenderer.Init()
	if not assets.ready(ATLAS_NAME) then
		local deadline = os.clock() + 4
		while not assets.ready(ATLAS_NAME) and os.clock() < deadline do
			task.wait(0.05)
		end
	end
	if not assets.ready(ATLAS_NAME) then
		return
	end

	local arena = Workspace:WaitForChild("VoxelDawnArena", 10)
	if not arena or not arena:IsA("Folder") then
		return
	end
	local deck = arena:FindFirstChild("ArenaFloor")
	if not deck or not deck:IsA("BasePart") then
		return
	end

	if visualFolder then
		visualFolder:Destroy()
	end
	table.clear(floorTileImages)
	table.clear(outerImages)
	table.clear(animSprites)
	table.clear(seenGlowPositions)
	table.clear(glowImages)
	if animConn then
		animConn:Disconnect()
		animConn = nil
	end

	local folder = Instance.new("Folder")
	folder.Name = "VoxelDawnPixelArena"
	folder.Parent = Workspace
	visualFolder = folder

	-- 1. Hide raw 3D wireframe rings/crates locally & mount animated sanctuary braziers
	local brazierIdx = 0
	for _, child in ipairs(arena:GetChildren()) do
		if child:IsA("BasePart") then
			if shouldHideWireframe(child) then
				hideLocally(child)
			end
			local crateMatch = child.Name:match("^CoverCrate_(%d+)$")
			if crateMatch then
				attachCrateSprite(child, tonumber(crateMatch) or 1, folder)
			end
			if child.Name:match("^Pillar.*_Base$") or child.Name:match("^Brazier.*_Base$") then
				brazierIdx += 1
				attachBrazier(child, brazierIdx, folder)
				addGlowPoolAt(folder, child.Position, 11)
				local inDir = Vector3.new(-child.Position.X, 0, -child.Position.Z)
				if inDir.Magnitude > 0.1 then
					inDir = inDir.Unit
					local pSh = makeDecorPlate(
						`PillarShadow_{child.Name}`,
						5.8,
						5.8,
						CFrame.new(
							child.Position.X + inDir.X * 2.0,
							FLOOR_TOP_Y + 0.012,
							child.Position.Z + inDir.Z * 2.0
						),
						folder
					)
					local psg = Instance.new("SurfaceGui")
					psg.Face = Enum.NormalId.Top
					psg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
					psg.CanvasSize = Vector2.new(64, 64)
					psg.LightInfluence = 0
					psg.ZOffset = -140
					psg.AlwaysOnTop = false
					psg.ResetOnSpawn = false
					psg.Adornee = pSh
					psg.Parent = pSh
					local pImg = makeEnvImage(psg, "env_arena_pack", "glow_pool", 1)
					if pImg then
						pImg.Size = UDim2.fromScale(1, 1)
						pImg.ImageColor3 = Color3.fromRGB(4, 5, 10)
						pImg.ImageTransparency = 0.44
					end
				end
			end
		end
	end

	-- 2. Subtle atmospheric parallax motes
	local parallaxPart = makeDecorPlate("ArenaParallaxEmbers", 88, 88, CFrame.new(0, 12, 0), folder)
	parallaxPart.Size = Vector3.new(88, 10, 88)
	local pEm = Instance.new("ParticleEmitter")
	pEm.Name = "ParallaxMotes"
	pEm.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pEm.Color = ColorSequence.new(Color3.fromRGB(255, 198, 96), Color3.fromRGB(218, 128, 72))
	pEm.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.25, 0.28),
		NumberSequenceKeypoint.new(0.75, 0.22),
		NumberSequenceKeypoint.new(1, 0),
	})
	pEm.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.48),
		NumberSequenceKeypoint.new(0.8, 0.48),
		NumberSequenceKeypoint.new(1, 1),
	})
	pEm.Lifetime = NumberRange.new(3.0, 5.2)
	pEm.Rate = 10
	pEm.Speed = NumberRange.new(0.8, 2.2)
	pEm.Acceleration = Vector3.new(0.3, 0.6, -0.2)
	pEm.SpreadAngle = Vector2.new(180, 180)
	pEm.LightEmission = 0.60
	pEm.Enabled = Workspace:GetAttribute("HideSecondaryVFX") ~= true
	pEm.Parent = parallaxPart

	-- 3. Mount weathered sanctuary floor, low-contrast sundial & outer ruins
	buildTiledFloor(deck, folder)
	buildSundialSeal(folder)
	buildOuterSanctuary(folder)

	-- 4. Ground glow pools under Dawn Beacons
	task.spawn(function()
		local beacons = Workspace:WaitForChild("VoxelDawnBeacons", 10)
		if not beacons then
			return
		end
		for _, pad in ipairs(beacons:GetChildren()) do
			local ped = pad:FindFirstChild("Pedestal")
			if ped and ped:IsA("BasePart") then
				addGlowPoolAt(folder, ped.Position, 9)
			end
		end
	end)

	-- 5. Single shared 8-FPS clock driving all sanctuary flames, lamps, gate light & sundial drift
	local lastTick = -1
	local nextAmbient = 0
	local player = game:GetService("Players").LocalPlayer
	local t0 = os.clock()
	animConn = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - t0
		if elapsed < nextAmbient or player:GetAttribute("LocationZone") == "Camp" then
			return
		end
		local profile = Quality.current()
		nextAmbient = elapsed + 0.9 / profile.ambient
		local tickIndex = math.floor(elapsed * profile.environment)
		if lastTick ~= tickIndex then
			lastTick = tickIndex
			for _, item in ipairs(animSprites) do
				if item.Image.Parent then
					local clip = getClip("env_arena_pack", item.ClipName)
					if clip and #clip.Frames > 0 then
						local rect =
							clip.Frames[1 + (math.floor(elapsed * 8) + item.PhaseOffset) % #clip.Frames]
						item.Image.ImageRectOffset = Vector2.new(rect[1], rect[2])
					end
				end
			end
		end
		if sealImage and sealImage.Parent then
			local rotSpeed = if currentPhase == "BloodMoon"
				then 1.8
				elseif currentPhase == "Dawn" then 1.2
				else 0.5
			sealImage.Rotation = (elapsed * rotSpeed) % 360
		end
		if sealSurface then
			local baseBright = if currentPhase == "BloodMoon"
				then 1.08
				elseif currentPhase == "Dawn" then 1.28
				else 1.02
			sealSurface.Brightness = baseBright + math.sin(elapsed * 1.8) * 0.05
		end
	end)

	-- 6. Sync sanctuary palette cleanly with wave phase transitions
	Remotes.GetEvent("BossIntroState").OnClientEvent:Connect(function(state: any)
		if state.IntroActive == true then
			applyPhaseTint("BloodMoon")
		end
	end)
	Remotes.GetEvent("WaveStateChanged").OnClientEvent:Connect(function(waveState: any)
		if waveState.Phase == "Victory" then
			applyPhaseTint("Dawn")
		elseif waveState.Wave == 5 and waveState.Phase == "Active" then
			applyPhaseTint("BloodMoon")
		elseif waveState.Phase == "Intermission" then
			applyPhaseTint("Night")
		end
	end)

	applyPhaseTint(if Lighting.ClockTime < 0.25 then "BloodMoon" else "Night")
end

return table.freeze(PixelArenaRenderer)
