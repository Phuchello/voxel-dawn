--!strict
local Players = game:GetService("Players")
local Quality = require(script.Parent.AdaptiveQuality)
local QualityPolicy = require(script.Parent.QualityPolicy)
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
local cloudDrifts: { { Anchor: Part, BaseX: number, BaseY: number, BaseZ: number, Phase: number } } =
	{}
local managedLights: { { Light: PointLight, Priority: number, BaseBrightness: number, BaseShadows: boolean } } =
	{}
local managedEmitters: { { Emitter: ParticleEmitter, BaseRate: number } } = {}
local localPlayer = Players.LocalPlayer

local function getTierBudget(): (string, number, number, boolean)
	local attr = localPlayer:GetAttribute("VDGraphicsTier")
	local name = if typeof(attr) == "string" then attr else Quality.current().name
	local level = QualityPolicy.levels[2]
	for _, entry in ipairs(QualityPolicy.levels) do
		if entry.name == name then
			level = entry
			break
		end
	end
	local maxLights = if level.name == "Low" then 3 elseif level.name == "Medium" then 6 else 10
	return level.name, level.particles, maxLights, level.name == "Low"
end

local function isInCamp(): boolean
	return localPlayer:GetAttribute("LocationZone") == "Camp"
end

local function registerLight(light: PointLight, defaultPriority: number)
	for _, entry in ipairs(managedLights) do
		if entry.Light == light then
			return
		end
	end
	local attrPrio = light:GetAttribute("VDArenaLightPriority")
	local prio = if typeof(attrPrio) == "number" then attrPrio else defaultPriority
	table.insert(managedLights, {
		Light = light,
		Priority = prio,
		BaseBrightness = light.Brightness,
		BaseShadows = light.Shadows,
	})
end

local function registerEmitter(emitter: ParticleEmitter, baseRate: number?)
	for _, entry in ipairs(managedEmitters) do
		if entry.Emitter == emitter then
			return
		end
	end
	table.insert(managedEmitters, {
		Emitter = emitter,
		BaseRate = baseRate or math.max(1, emitter.Rate),
	})
end

local function syncArenaBudgets(inCamp: boolean)
	local tierName, pScale, maxLights, isLow = getTierBudget()
	local hideSec = inCamp or Workspace:GetAttribute("HideSecondaryVFX") == true
	local reduceFlashes = localPlayer:GetAttribute("ReduceFlashes") ~= false

	-- Drop destroyed instances
	for i = #managedLights, 1, -1 do
		if not managedLights[i].Light.Parent then
			table.remove(managedLights, i)
		end
	end
	for i = #managedEmitters, 1, -1 do
		if not managedEmitters[i].Emitter.Parent then
			table.remove(managedEmitters, i)
		end
	end

	local activeLights = 0
	if inCamp then
		for _, entry in ipairs(managedLights) do
			entry.Light.Enabled = false
		end
	else
		local lpChar = localPlayer.Character
		local lpRoot = lpChar and lpChar:FindFirstChild("HumanoidRootPart")
		local heroPos = if lpRoot and lpRoot:IsA("BasePart") then lpRoot.Position else Vector3.zero
		local ranked: { { Entry: typeof(managedLights[1]), Prio: number, DistSq: number } } = {}
		for _, entry in ipairs(managedLights) do
			local parent = entry.Light.Parent
			local pPos = if parent and parent:IsA("BasePart") then parent.Position else Vector3.zero
			local d = pPos - heroPos
			local prio = entry.Priority
			if entry.Light.Name == "BossBodyLight" then
				prio = 1
			elseif parent and parent:FindFirstAncestor("VoxelDawnBeacons") then
				local model = parent:FindFirstAncestorOfClass("Model")
				prio = if model and model:GetAttribute("BeaconActive") == true then 2 else 4
			end
			table.insert(ranked, {
				Entry = entry,
				Prio = prio,
				DistSq = d.X * d.X + d.Z * d.Z,
			})
		end
		table.sort(ranked, function(a, b)
			if a.Prio ~= b.Prio then
				return a.Prio < b.Prio
			end
			return a.DistSq < b.DistSq
		end)
		for idx, item in ipairs(ranked) do
			local allow = idx <= maxLights and item.Prio <= 3
			item.Entry.Light.Enabled = allow
			if allow then
				activeLights += 1
				item.Entry.Light.Shadows = (tierName == "High") and item.Entry.BaseShadows
				local phaseScale = if currentPhase == "Dawn"
					then 1.15
					elseif currentPhase == "BloodMoon" then 0.95
					else 0.88
				if reduceFlashes then
					phaseScale *= 0.85
				end
				item.Entry.Light.Brightness = item.Entry.BaseBrightness * phaseScale
			end
		end
	end

	local activeEmitters = 0
	for _, entry in ipairs(managedEmitters) do
		local allow = not hideSec and (not isLow or entry.Emitter.Name ~= "ParallaxMotes")
		if allow then
			local rateScale = pScale * (if reduceFlashes then 0.8 else 1.0)
			entry.Emitter.Rate = math.max(1, math.round(entry.BaseRate * rateScale))
			entry.Emitter.Enabled = true
			activeEmitters += 1
		else
			entry.Emitter.Enabled = false
		end
	end

	Workspace:SetAttribute("VDArenaActiveLights", activeLights)
	Workspace:SetAttribute("VDArenaActiveEmitters", activeEmitters)
end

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
		or n:match("^Curb") ~= nil
		or n:match("^Lip") ~= nil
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

	-- Restful Fallen Solar Sanctuary palette (V 26-44% floor) aligned with Emberfall twilight
	if phase == "BloodMoon" then
		sealCol = Color3.fromRGB(196, 152, 168)
		sealAlpha = 0.52
		glowCol = Color3.fromRGB(224, 152, 86)
		glowAlpha = 0.56
		floorTint = Color3.fromRGB(190, 158, 178)
		outerTint = Color3.fromRGB(168, 140, 164)
	elseif phase == "Dawn" then
		sealCol = Color3.fromRGB(245, 208, 108)
		sealAlpha = 0.28
		glowCol = Color3.fromRGB(255, 218, 112)
		glowAlpha = 0.38
		floorTint = Color3.fromRGB(236, 214, 184)
		outerTint = Color3.fromRGB(224, 202, 176)
	else
		sealCol = Color3.fromRGB(184, 196, 228)
		sealAlpha = 0.56
		glowCol = Color3.fromRGB(245, 178, 92)
		glowAlpha = 0.58
		floorTint = Color3.fromRGB(174, 186, 214)
		outerTint = Color3.fromRGB(154, 168, 200)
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
			local distCenter = math.sqrt((gx - 5.5) ^ 2 + (gy - 5.5) ^ 2)
			local clipName: string
			if isBorder then
				clipName = "border"
			elseif distCenter >= 3.2 and rng:NextNumber() < 0.28 then
				-- Break 12x12 repetition on outer perimeter while keeping combat center calm
				clipName = if rng:NextNumber() < 0.65 then "arena_worn" else "arena_crack"
			elseif distCenter < 2.5 then
				clipName = `stone_{rng:NextInteger(0, 1)}`
			else
				clipName = `stone_{rng:NextInteger(0, 3)}`
			end
			local img = makeEnvImage(sg, "env_arena_pack", clipName, 1)
			if img then
				img.Size = UDim2.fromOffset(tilePx + 1, tilePx + 1)
				img.Position = UDim2.fromOffset(gx * tilePx, gy * tilePx)
				table.insert(floorTileImages, img)
			end
		end
	end

	-- Pixel-art stone lip trim along hidden 3D curbs so walls match sanctuary palette (zero raw brown boxes)
	local lipTint = Color3.fromRGB(172, 182, 212)
	for x = -42, 42, 12 do
		addFloorDecal(
			outFolder,
			"camp_parapet",
			x,
			-49.2,
			12.2,
			2.6,
			FLOOR_TOP_Y + 0.015,
			-162,
			lipTint,
			0.04,
			0
		)
		addFloorDecal(
			outFolder,
			"camp_parapet",
			x,
			49.2,
			12.2,
			2.6,
			FLOOR_TOP_Y + 0.015,
			-162,
			lipTint,
			0.06,
			math.pi
		)
	end
	for z = -42, 42, 12 do
		addFloorDecal(
			outFolder,
			"camp_parapet",
			-49.2,
			z,
			12.2,
			2.6,
			FLOOR_TOP_Y + 0.015,
			-162,
			lipTint,
			0.04,
			math.pi * 0.5
		)
		addFloorDecal(
			outFolder,
			"camp_parapet",
			49.2,
			z,
			12.2,
			2.6,
			FLOOR_TOP_Y + 0.015,
			-162,
			lipTint,
			0.04,
			-math.pi * 0.5
		)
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

	-- Deterministic Fallen Solar Sanctuary battle-scar clusters (kept clear of center clarity zone)
	local scatterDefs = {
		{ "crack_decal", -31, -29, 4.6, 2.8, 0.20, 0.4 },
		{ "crack_decal", 29, -23, 4.2, 2.5, 0.26, 1.9 },
		{ "crack_decal", -25, 29, 4.8, 2.8, 0.22, 2.6 },
		{ "crack_decal", 33, 25, 4.2, 2.5, 0.24, 0.9 },
		{ "dial_shard", -14, -27, 4.0, 2.8, 0.12, 0.3 },
		{ "dial_shard", 25, 31, 3.6, 2.5, 0.14, 2.1 },
		{ "dial_shard", 11, -33, 3.2, 2.2, 0.16, 1.1 },
		{ "rubble", -37, -13, 3.6, 2.2, 0.10, 0.2 },
		{ "rubble", 35, -19, 3.4, 2.0, 0.12, 1.4 },
		{ "rubble", -33, 33, 3.8, 2.2, 0.10, 2.5 },
		{ "rubble", 36, 37, 3.4, 2.0, 0.12, 0.8 },
		{ "rubble", -8, -42, 3.4, 2.0, 0.14, 2.0 },
		{ "ash", -16, -34, 4.2, 2.2, 0.16, 0.5 },
		{ "ash", 18, -32, 3.8, 2.0, 0.18, 1.8 },
		{ "ash", 4, -39, 4.4, 2.3, 0.18, 2.9 },
		{ "ash", -26, -6, 3.6, 1.9, 0.24, 1.2 },
		{ "moss", -41, -35, 3.4, 1.8, 0.14, 0.1 },
		{ "moss", 39, -37, 3.2, 1.6, 0.16, 1.2 },
		{ "moss", -42, 15, 3.2, 1.6, 0.16, 2.4 },
		{ "moss", 42, 9, 3.0, 1.5, 0.16, 0.6 },
		{ "moss", -24, 42, 3.4, 1.8, 0.18, 0.9 },
		{ "grass", -39, 39, 2.6, 1.9, 0.16, 0.0 },
		{ "grass", 41, 39, 2.4, 1.8, 0.16, 0.5 },
		{ "grass", 38, -42, 2.4, 1.8, 0.18, 1.5 },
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

	-- Asymmetric Fallen Solar Sanctuary storytelling wear around each crate (exact collider untouched)
	local crateWear = {
		{ { "moss", -3.4, -2.5, 3.4, 2.1, 0.3 }, { "rubble", 3.1, 2.4, 2.4, 1.5, 1.6 } },
		{ { "rubble", 3.5, -2.2, 3.6, 2.2, 0.9 }, { "ash", -2.8, 2.6, 3.0, 1.6, 2.4 } },
		{ { "ash", -3.1, 2.8, 3.8, 2.1, 2.1 }, { "grass", 3.2, -2.3, 2.2, 1.7, 0.2 } },
		{ { "dial_shard", 3.3, 2.5, 3.5, 2.3, 2.8 }, { "moss", -3.0, -2.4, 2.8, 1.6, 1.1 } },
	}
	local wearList = crateWear[crateIdx] or crateWear[1]
	for _, wd in ipairs(wearList) do
		addFloorDecal(
			outFolder,
			wd[1] :: string,
			cratePart.Position.X + (wd[2] :: number),
			cratePart.Position.Z + (wd[3] :: number),
			wd[4] :: number,
			wd[5] :: number,
			FLOOR_TOP_Y + 0.004,
			-170,
			Color3.fromRGB(192, 200, 224),
			0.14,
			wd[6] :: number
		)
	end

	-- Native 12 px/stud billboard sprite with subtle per-crate weathering tint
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

	local crateTints = {
		Color3.fromRGB(224, 228, 240),
		Color3.fromRGB(204, 202, 220),
		Color3.fromRGB(214, 210, 222),
		Color3.fromRGB(196, 208, 228),
	}
	local img = makeEnvImage(bb, "env_prop_crate", clipName, 2)
	if img then
		img.Size = UDim2.fromScale(1, 1)
		img.ImageColor3 = crateTints[crateIdx] or Color3.fromRGB(216, 220, 236)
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

	-- Layered Outer Sanctuary Ruins, Pines, Foregrounds & Eclipse Abyss Cloud Banks (L0/L1 + L4!)
	local outerProps = {
		-- L0/L1 Background silhouettes (staggered asymmetrically)
		{ "distant_ruin", -48, -0.5, -68, 1.90, 0.20 },
		{ "distant_ruin", 42, -0.5, -70, 2.00, 0.22 },
		{ "distant_ruin", -70, -2.0, -29, 1.80, 0.24 },
		{ "distant_ruin", 72, -2.0, -21, 1.85, 0.24 },
		{ "pine", -58, 0.5, -40, 1.50, 0.08 },
		{ "pine", -53, 0.4, -22, 1.25, 0.14 },
		{ "pine", 57, 0.5, -36, 1.45, 0.08 },
		{ "pine", 61, 0.4, -14, 1.30, 0.14 },
		{ "pine", -58, 0.2, 19, 1.38, 0.12 },
		{ "pine", 58, 0.2, 25, 1.46, 0.12 },
		{ "broken_column", -56, 0.8, 36, 1.38, 0.06 },
		{ "broken_column", 56, 0.8, 33, 1.30, 0.06 },
		{ "fallen_arch", -59, 0.5, -9, 1.45, 0.12 },
		{ "fallen_arch", 60, 0.5, 8, 1.40, 0.12 },
		{ "banner_torn", -22, 1.2, -51.5, 1.25, 0.04 },
		{ "camp_banner", 24, 1.2, -51.5, 1.22, 0.04 },
		-- L4 Subtle Foreground silhouette framing along South rim (outside playable 96x96!)
		{ "broken_column", -44, -2.5, 56, 1.35, 0.30 },
		{ "fallen_arch", 42, -2.8, 57, 1.35, 0.32 },
		{ "pine", -52, -3.5, 58, 1.35, 0.28 },
		{ "pine", 53, -3.5, 58, 1.32, 0.28 },
	}
	for i, op in ipairs(outerProps) do
		local isFg = (op[4] :: number) > 54
		addWorldBillboard(
			outFolder,
			`Outer_{op[1]}_{i}`,
			op[1] :: string,
			op[2] :: number,
			op[3] :: number,
			op[4] :: number,
			op[5] :: number,
			if isFg then Color3.fromRGB(118, 128, 158) else ruinTint,
			op[6] :: number,
			if isFg then 3 else -1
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

	local cloudTint = Color3.fromRGB(142, 156, 198)
	local clouds = {
		{ -38, -3.8, -74, 2.5 },
		{ 12, -3.5, -76, 2.7 },
		{ 56, -3.8, -72, 2.3 },
		{ -74, -4.2, 6, 2.4 },
		{ 74, -4.2, -6, 2.4 },
		{ -24, -4.5, 64, 2.2 },
		{ 28, -4.5, 66, 2.3 },
	}
	for i, cl in ipairs(clouds) do
		local cImg = addWorldBillboard(
			outFolder,
			`AbyssCloud_{i}`,
			"cloud_bank",
			cl[1],
			cl[2],
			cl[3],
			cl[4],
			cloudTint,
			0.28,
			-4
		)
		if cImg and cImg.Parent and cImg.Parent.Parent and cImg.Parent.Parent:IsA("Part") then
			table.insert(cloudDrifts, {
				Anchor = cImg.Parent.Parent :: Part,
				BaseX = cl[1],
				BaseY = cl[2] + ((52 / 12) * cl[4]) * 0.5,
				BaseZ = cl[3],
				Phase = i * 1.37,
			})
		end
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
	table.clear(cloudDrifts)
	table.clear(managedLights)
	table.clear(managedEmitters)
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
	pEm.LightEmission = 0.55
	pEm.Enabled = Workspace:GetAttribute("HideSecondaryVFX") ~= true
	pEm.Parent = parallaxPart
	registerEmitter(pEm, 10)

	-- Register all server-created Arena brazier PointLights & ParticleEmitters into M-001 client budget
	for _, d in ipairs(arena:GetDescendants()) do
		if d:IsA("PointLight") then
			registerLight(d, 3)
		elseif d:IsA("ParticleEmitter") then
			registerEmitter(d, math.max(1, d.Rate))
		end
	end
	arena.DescendantAdded:Connect(function(d)
		if d:IsA("PointLight") then
			registerLight(d, 3)
		elseif d:IsA("ParticleEmitter") then
			registerEmitter(d, math.max(1, d.Rate))
		end
	end)

	-- 3. Mount weathered sanctuary floor, low-contrast sundial & outer ruins
	buildTiledFloor(deck, folder)
	buildSundialSeal(folder)
	buildOuterSanctuary(folder)

	-- 4. Ground glow pools & lights under Dawn Beacons + BossBodyLight discovery
	task.spawn(function()
		local beacons = Workspace:WaitForChild("VoxelDawnBeacons", 10)
		if beacons then
			for _, d in ipairs(beacons:GetDescendants()) do
				if d:IsA("PointLight") then
					registerLight(d, 2)
				end
			end
			beacons.DescendantAdded:Connect(function(d)
				if d:IsA("PointLight") then
					registerLight(d, 2)
				end
			end)
			for _, pad in ipairs(beacons:GetChildren()) do
				local ped = pad:FindFirstChild("Pedestal")
				if ped and ped:IsA("BasePart") then
					addGlowPoolAt(folder, ped.Position, 9)
				end
			end
		end
	end)
	task.spawn(function()
		local ghosts = Workspace:WaitForChild("VoxelDawnPixelGhosts", 10)
		if ghosts then
			for _, d in ipairs(ghosts:GetDescendants()) do
				if d:IsA("PointLight") then
					registerLight(d, 1)
				end
			end
			ghosts.DescendantAdded:Connect(function(d)
				if d:IsA("PointLight") then
					registerLight(d, 1)
				end
			end)
		end
	end)

	-- 5. Single shared clock driving flames, lamps, clouds, sundial & M-001 light/emitter budgets
	local lastTick = -1
	local nextAmbient = 0
	local lastBudgetAt = -1
	local lastCamp = false
	local t0 = os.clock()
	animConn = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - t0
		local inCamp = isInCamp()
		if inCamp ~= lastCamp or (elapsed - lastBudgetAt) >= 0.25 then
			lastCamp = inCamp
			lastBudgetAt = elapsed
			syncArenaBudgets(inCamp)
		end
		if inCamp or elapsed < nextAmbient then
			return
		end
		local tierName, _, _, isLow = getTierBudget()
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
		if not isLow then
			for _, cd in ipairs(cloudDrifts) do
				if cd.Anchor.Parent then
					local dx = math.sin(elapsed * 0.08 + cd.Phase)
						* (if tierName == "High" then 3.2 else 1.8)
					cd.Anchor.Position = Vector3.new(cd.BaseX + dx, cd.BaseY, cd.BaseZ)
				end
			end
		end
		if sealImage and sealImage.Parent then
			local rotSpeed = if currentPhase == "BloodMoon"
				then 1.6
				elseif currentPhase == "Dawn" then 1.0
				else 0.45
			sealImage.Rotation = (elapsed * rotSpeed) % 360
		end
		if sealSurface then
			local baseBright = if currentPhase == "BloodMoon"
				then 1.04
				elseif currentPhase == "Dawn" then 1.22
				else 0.98
			sealSurface.Brightness = baseBright + math.sin(elapsed * 1.6) * 0.04
		end
	end)

	syncArenaBudgets(isInCamp())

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
