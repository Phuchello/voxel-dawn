--!strict

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

export type LightingPhase = "Night" | "BloodMoon" | "Dawn"

local ArenaBootstrap = {}

local ARENA_NAME = "VoxelDawnArena"
local FLOOR_TOP_Y = 1.0
local usingFallbackArena = false

local sundialGlowParts: { BasePart } = {}
local brazierFlames: { BasePart } = {}
local brazierLights: { PointLight } = {}
local brazierParticles: { ParticleEmitter } = {}

local activeTweens: { Tween } = {}

local function makePart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	parent: Instance,
	canCollide: boolean,
	castShadow: boolean?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = canCollide
	part.CanQuery = canCollide
	part.CanTouch = canCollide
	part.CastShadow = if castShadow ~= nil then castShadow else canCollide
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function makeDecor(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	parent: Instance,
	transparency: number?
): Part
	local p = makePart(name, size, cframe, color, material, parent, false, false)
	if transparency then
		p.Transparency = transparency
	end
	return p
end

local function ensureEffects(): (BloomEffect, Atmosphere, ColorCorrectionEffect, SunRaysEffect)
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.22
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 0.28

	local bloom = Lighting:FindFirstChild("VoxelDawnBloom")
	if not bloom or not bloom:IsA("BloomEffect") then
		if bloom then
			bloom:Destroy()
		end
		local b = Instance.new("BloomEffect")
		b.Name = "VoxelDawnBloom"
		b.Intensity = 0.45
		b.Size = 22
		b.Threshold = 0.95
		b.Parent = Lighting
		bloom = b
	end

	local atmo = Lighting:FindFirstChild("VoxelDawnAtmosphere")
	if not atmo or not atmo:IsA("Atmosphere") then
		if atmo then
			atmo:Destroy()
		end
		local a = Instance.new("Atmosphere")
		a.Name = "VoxelDawnAtmosphere"
		a.Density = 0.26
		a.Offset = 0.14
		a.Color = Color3.fromRGB(36, 46, 78)
		a.Decay = Color3.fromRGB(22, 26, 44)
		a.Glare = 0
		a.Haze = 0.5
		a.Parent = Lighting
		atmo = a
	end

	local cc = Lighting:FindFirstChild("VoxelDawnColorCorrection")
	if not cc or not cc:IsA("ColorCorrectionEffect") then
		if cc then
			cc:Destroy()
		end
		local c = Instance.new("ColorCorrectionEffect")
		c.Name = "VoxelDawnColorCorrection"
		c.Brightness = 0
		c.Contrast = 0.08
		c.Saturation = 0.04
		c.TintColor = Color3.fromRGB(224, 232, 255)
		c.Parent = Lighting
		cc = c
	end

	local sunRays = Lighting:FindFirstChild("VoxelDawnSunRays")
	if not sunRays or not sunRays:IsA("SunRaysEffect") then
		if sunRays then
			sunRays:Destroy()
		end
		local s = Instance.new("SunRaysEffect")
		s.Name = "VoxelDawnSunRays"
		s.Intensity = 0
		s.Spread = 0.55
		s.Parent = Lighting
		sunRays = s
	end

	return bloom :: BloomEffect,
		atmo :: Atmosphere,
		cc :: ColorCorrectionEffect,
		sunRays :: SunRaysEffect
end

local function cancelTweens()
	for _, tw in ipairs(activeTweens) do
		tw:Cancel()
	end
	table.clear(activeTweens)
end

local function tweenProp(inst: Instance, info: TweenInfo, props: { [string]: any })
	local tw = TweenService:Create(inst, info, props)
	table.insert(activeTweens, tw)
	tw:Play()
end

local function applyLightingPhase(phase: LightingPhase, instant: boolean?)
	local bloom, atmo, cc, sunRays = ensureEffects()
	cancelTweens()

	local duration = if instant
		then 0
		elseif phase == "Dawn" then 1.8
		elseif phase == "BloodMoon" then 1.2
		else 0.9
	local info = TweenInfo.new(
		math.max(0.01, duration),
		if phase == "Dawn" then Enum.EasingStyle.Sine else Enum.EasingStyle.Quad,
		Enum.EasingDirection.Out
	)

	local targetLighting: { [string]: any }
	local targetAtmo: { [string]: any }
	local targetCC: { [string]: any }
	local targetBloom: { [string]: any }
	local targetRays: { [string]: any }
	local runeColor: Color3
	local runeMat: Enum.Material
	local flameColor: Color3
	local lightBrightness: number

	if phase == "BloodMoon" then
		-- Deep crimson eclipse: clear 4x4 floor readability without Bloom whiteout
		targetLighting = {
			ClockTime = 0.0,
			Brightness = 1.95,
			Ambient = Color3.fromRGB(118, 48, 66),
			OutdoorAmbient = Color3.fromRGB(146, 58, 78),
			ColorShift_Top = Color3.fromRGB(214, 62, 78),
		}
		targetAtmo = {
			Density = 0.30,
			Color = Color3.fromRGB(122, 30, 48),
			Decay = Color3.fromRGB(62, 16, 28),
			Haze = 0.60,
		}
		targetCC = {
			Brightness = 0.02,
			Contrast = 0.12,
			Saturation = 0.10,
			TintColor = Color3.fromRGB(255, 214, 222),
		}
		targetBloom = { Intensity = 0.44, Threshold = 1.08 }
		targetRays = { Intensity = 0 }
		runeColor = Color3.fromRGB(168, 44, 62)
		runeMat = Enum.Material.SmoothPlastic
		flameColor = Color3.fromRGB(246, 68, 76)
		lightBrightness = 2.4
	elseif phase == "Dawn" then
		-- Radiant golden sunrise breaking through the False Sky
		targetLighting = {
			ClockTime = 6.2,
			Brightness = 2.8,
			Ambient = Color3.fromRGB(144, 118, 96),
			OutdoorAmbient = Color3.fromRGB(204, 164, 122),
			ColorShift_Top = Color3.fromRGB(255, 208, 146),
		}
		targetAtmo = {
			Density = 0.12,
			Color = Color3.fromRGB(248, 196, 138),
			Decay = Color3.fromRGB(186, 132, 98),
			Haze = 0.25,
		}
		targetCC = {
			Brightness = 0.06,
			Contrast = 0.06,
			Saturation = 0.08,
			TintColor = Color3.fromRGB(255, 242, 214),
		}
		targetBloom = { Intensity = 0.56, Threshold = 0.92 }
		targetRays = { Intensity = 0.24 }
		runeColor = Color3.fromRGB(218, 178, 86)
		runeMat = Enum.Material.SmoothPlastic
		flameColor = Color3.fromRGB(255, 218, 108)
		lightBrightness = 2.8
	else
		-- Cool indigo-slate night: clear readability for Walker green / Runner coral / Gold Beacon
		targetLighting = {
			ClockTime = 0.7,
			Brightness = 1.9,
			Ambient = Color3.fromRGB(44, 54, 86),
			OutdoorAmbient = Color3.fromRGB(58, 70, 108),
			ColorShift_Top = Color3.fromRGB(106, 130, 196),
		}
		targetAtmo = {
			Density = 0.26,
			Color = Color3.fromRGB(36, 46, 78),
			Decay = Color3.fromRGB(22, 26, 44),
			Haze = 0.45,
		}
		targetCC = {
			Brightness = 0,
			Contrast = 0.08,
			Saturation = 0.04,
			TintColor = Color3.fromRGB(226, 234, 255),
		}
		targetBloom = { Intensity = 0.45, Threshold = 0.96 }
		targetRays = { Intensity = 0 }
		runeColor = Color3.fromRGB(96, 94, 122)
		runeMat = Enum.Material.SmoothPlastic
		flameColor = Color3.fromRGB(255, 168, 72)
		lightBrightness = 2.1
	end

	if instant then
		for k, v in pairs(targetLighting) do
			(Lighting :: any)[k] = v
		end
		for k, v in pairs(targetAtmo) do
			(atmo :: any)[k] = v
		end
		for k, v in pairs(targetCC) do
			(cc :: any)[k] = v
		end
		for k, v in pairs(targetBloom) do
			(bloom :: any)[k] = v
		end
		for k, v in pairs(targetRays) do
			(sunRays :: any)[k] = v
		end
	else
		tweenProp(Lighting, info, targetLighting)
		tweenProp(atmo, info, targetAtmo)
		tweenProp(cc, info, targetCC)
		tweenProp(bloom, info, targetBloom)
		tweenProp(sunRays, info, targetRays)
	end

	for _, part in ipairs(sundialGlowParts) do
		if part.Parent then
			part.Material = runeMat
			if instant then
				part.Color = runeColor
			else
				tweenProp(part, info, { Color = runeColor })
			end
		end
	end
	for _, flame in ipairs(brazierFlames) do
		if flame.Parent then
			if instant then
				flame.Color = flameColor
			else
				tweenProp(flame, info, { Color = flameColor })
			end
		end
	end
	for _, light in ipairs(brazierLights) do
		if light.Parent then
			if instant then
				light.Color = flameColor
				light.Brightness = lightBrightness
			else
				tweenProp(light, info, { Color = flameColor, Brightness = lightBrightness })
			end
		end
	end
	for _, em in ipairs(brazierParticles) do
		if em.Parent then
			em.Color = ColorSequence.new(flameColor, Color3.fromRGB(255, 240, 180))
		end
	end
end

local function buildRing(
	parent: Instance,
	name: string,
	radius: number,
	segments: number,
	thickness: number,
	color: Color3,
	mat: Enum.Material,
	y: number,
	trackGlow: boolean
)
	local segLen = (2 * math.pi * radius) / segments * 1.04
	for i = 0, segments - 1 do
		local a = (i / segments) * math.pi * 2
		local px = math.cos(a) * radius
		local pz = math.sin(a) * radius
		local cf = CFrame.new(px, y, pz) * CFrame.Angles(0, -a, 0)
		local seg = makeDecor(name, Vector3.new(thickness, 0.03, segLen), cf, color, mat, parent)
		if trackGlow then
			table.insert(sundialGlowParts, seg)
		end
	end
end

local function buildOuterSundialFloor(arena: Folder, size: number, half: number)
	-- True #1C2130 slate base aligned with PR #15 sprite contrast tests
	local deck = makePart(
		"ArenaFloor",
		Vector3.new(size, 1, size),
		CFrame.new(0, 0.5, 0),
		Color3.fromRGB(28, 33, 48),
		Enum.Material.Slate,
		arena,
		true,
		false
	)

	-- 4-stud flagstone grid (= 48 px per tile at 12 px/stud, matches pixel density of sprites)
	local tileStep = 4
	local lineCol = Color3.fromRGB(20, 24, 36)
	for x = -half + tileStep, half - tileStep, tileStep do
		local w = if x % 16 == 0 then 0.22 else 0.10
		makeDecor(
			"GridLineX",
			Vector3.new(w, 0.02, size),
			CFrame.new(x, FLOOR_TOP_Y + 0.008, 0),
			lineCol,
			Enum.Material.SmoothPlastic,
			arena
		)
	end
	for z = -half + tileStep, half - tileStep, tileStep do
		local w = if z % 16 == 0 then 0.22 else 0.10
		makeDecor(
			"GridLineZ",
			Vector3.new(size, 0.02, w),
			CFrame.new(0, FLOOR_TOP_Y + 0.008, z),
			lineCol,
			Enum.Material.SmoothPlastic,
			arena
		)
	end

	-- Subtle checkerboard flagstone tone shifts for tactile temple floor depth
	for gx = -half + 2, half - 2, 8 do
		for gz = -half + 2, half - 2, 8 do
			if ((math.floor((gx + half) / 8) + math.floor((gz + half) / 8)) % 2) == 0 then
				makeDecor(
					"StoneTile",
					Vector3.new(7.7, 0.015, 7.7),
					CFrame.new(gx + 2, FLOOR_TOP_Y + 0.004, gz + 2),
					Color3.fromRGB(33, 39, 56),
					Enum.Material.Slate,
					arena,
					0.35
				)
			end
		end
	end

	-- Outer Sundial ritual rings & 8 compass spokes (shared eclipse motif w/ Crimson Warden)
	local mutedStone = Color3.fromRGB(64, 72, 98)
	local mutedRune = Color3.fromRGB(96, 94, 122)
	buildRing(
		arena,
		"SundialOuterStone",
		26.2,
		24,
		1.0,
		mutedStone,
		Enum.Material.Concrete,
		FLOOR_TOP_Y + 0.012,
		false
	)
	buildRing(
		arena,
		"SundialOuterRune",
		24.8,
		24,
		0.34,
		mutedRune,
		Enum.Material.SmoothPlastic,
		FLOOR_TOP_Y + 0.016,
		true
	)
	buildRing(
		arena,
		"SundialInnerStone",
		13.4,
		16,
		0.8,
		mutedStone,
		Enum.Material.Concrete,
		FLOOR_TOP_Y + 0.012,
		false
	)
	buildRing(
		arena,
		"SundialInnerRune",
		12.2,
		16,
		0.28,
		mutedRune,
		Enum.Material.SmoothPlastic,
		FLOOR_TOP_Y + 0.016,
		true
	)

	for i = 0, 7 do
		local a = (i / 8) * math.pi * 2
		local isMajor = (i % 2) == 0
		local len = if isMajor then 24 else 16
		local midR = 13.0 + len * 0.5
		local spoke = makeDecor(
			"SundialSpoke",
			Vector3.new(if isMajor then 0.36 else 0.22, 0.02, len),
			CFrame.new(math.cos(a) * midR, FLOOR_TOP_Y + 0.016, math.sin(a) * midR)
				* CFrame.Angles(0, -a + math.pi * 0.5, 0),
			mutedRune,
			Enum.Material.SmoothPlastic,
			arena
		)
		table.insert(sundialGlowParts, spoke)
	end

	-- Central cracked eclipse medallion (subtle narrative hint from STORY_BIBLE.md)
	local core = makeDecor(
		"EclipseMedallion",
		Vector3.new(0.02, 7.6, 7.6),
		CFrame.new(0, FLOOR_TOP_Y + 0.014, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(22, 26, 38),
		Enum.Material.SmoothPlastic,
		arena
	)
	core.Shape = Enum.PartType.Cylinder
	local crack = makeDecor(
		"EclipseCrack",
		Vector3.new(0.24, 0.022, 8.2),
		CFrame.new(0, FLOOR_TOP_Y + 0.02, 0) * CFrame.Angles(0, math.rad(32), 0),
		mutedRune,
		Enum.Material.SmoothPlastic,
		arena
	)
	table.insert(sundialGlowParts, crack)

	-- Boss arrival scorched altar pad at (0, 1, -34)
	local bossPad = makeDecor(
		"BossAltarPad",
		Vector3.new(0.02, 9.2, 9.2),
		CFrame.new(0, FLOOR_TOP_Y + 0.015, -34) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(44, 24, 34),
		Enum.Material.Slate,
		arena
	)
	bossPad.Shape = Enum.PartType.Cylinder
	buildRing(
		arena,
		"BossAltarRune",
		4.7,
		12,
		0.24,
		mutedRune,
		Enum.Material.SmoothPlastic,
		FLOOR_TOP_Y + 0.018,
		true
	)

	return deck
end

local function buildBrazierPillar(parent: Instance, name: string, pos: Vector3, tall: boolean)
	local h = if tall then 10.5 else 6.8
	local baseW = if tall then 3.8 else 3.2
	local shaftW = if tall then 2.6 else 2.2

	-- Stone plinth & shaft (outside arena combat floor, casts dramatic shadows)
	makePart(
		name .. "_Base",
		Vector3.new(baseW, 1.4, baseW),
		CFrame.new(pos.X, FLOOR_TOP_Y + 0.7, pos.Z),
		Color3.fromRGB(44, 50, 68),
		Enum.Material.Concrete,
		parent,
		true,
		true
	)
	makePart(
		name .. "_Shaft",
		Vector3.new(shaftW, h, shaftW),
		CFrame.new(pos.X, FLOOR_TOP_Y + 1.4 + h * 0.5, pos.Z),
		Color3.fromRGB(54, 62, 82),
		Enum.Material.Slate,
		parent,
		true,
		true
	)
	local capY = FLOOR_TOP_Y + 1.4 + h
	makeDecor(
		name .. "_Bowl",
		Vector3.new(baseW * 0.92, 0.9, baseW * 0.92),
		CFrame.new(pos.X, capY + 0.45, pos.Z),
		Color3.fromRGB(36, 40, 54),
		Enum.Material.Basalt,
		parent
	)

	-- Glowing ember core + PointLight + square pixel ember emitter
	local flame = makeDecor(
		name .. "_Flame",
		Vector3.new(1.4, 1.1, 1.4),
		CFrame.new(pos.X, capY + 1.25, pos.Z) * CFrame.Angles(0, math.rad(45), 0),
		Color3.fromRGB(255, 168, 72),
		Enum.Material.Neon,
		parent
	)
	table.insert(brazierFlames, flame)

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 168, 72)
	light.Brightness = 2.1
	light.Range = if tall then 34 else 28
	light.Shadows = true
	light.Parent = flame
	table.insert(brazierLights, light)

	local em = Instance.new("ParticleEmitter")
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	em.Color = ColorSequence.new(Color3.fromRGB(255, 168, 72), Color3.fromRGB(255, 236, 172))
	em.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 0),
	})
	em.Lifetime = NumberRange.new(0.6, 1.3)
	em.Rate = 6
	em.Speed = NumberRange.new(1.5, 3.2)
	em.SpreadAngle = Vector2.new(18, 18)
	em.LightEmission = 0.85
	em.Parent = flame
	table.insert(brazierParticles, em)
end

local function buildCrate(arena: Folder, index: number, pos: Vector3)
	-- Exact 5.5 x 4.0 x 5.5 single collider (matches CoverCrate asset spec & raycast checks)
	makePart(
		`CoverCrate_{index}`,
		Vector3.new(5.5, 4.0, 5.5),
		CFrame.new(pos),
		Color3.fromRGB(118, 86, 56),
		Enum.Material.WoodPlanks,
		arena,
		true,
		true
	)
	-- Flush dark-iron bands strictly inside collider footprint (5.46 < 5.5, non-collidable, CanQuery=false)
	local ironColor = Color3.fromRGB(48, 50, 62)
	makeDecor(
		`CoverCrateBandTop_{index}`,
		Vector3.new(5.46, 0.32, 5.46),
		CFrame.new(pos.X, pos.Y + 1.55, pos.Z),
		ironColor,
		Enum.Material.Metal,
		arena
	)
	makeDecor(
		`CoverCrateBandBot_{index}`,
		Vector3.new(5.46, 0.32, 5.46),
		CFrame.new(pos.X, pos.Y - 1.55, pos.Z),
		ironColor,
		Enum.Material.Metal,
		arena
	)
	-- Soft grounded contact shadow apron beneath crate
	makeDecor(
		`CoverCrateShadow_{index}`,
		Vector3.new(6.2, 0.02, 6.2),
		CFrame.new(pos.X, FLOOR_TOP_Y + 0.012, pos.Z),
		Color3.fromRGB(8, 10, 16),
		Enum.Material.SmoothPlastic,
		arena,
		0.52
	)
end

function ArenaBootstrap.IsUsingFallbackArena(): boolean
	return usingFallbackArena
end

function ArenaBootstrap.SetLightingPhase(phase: LightingPhase)
	-- Preserve custom Studio lighting if the artist built their own Workspace/VoxelDawnArena.
	if not usingFallbackArena then
		return
	end
	applyLightingPhase(phase, false)
end

function ArenaBootstrap.Init(): Folder
	local existing = Workspace:FindFirstChild(ARENA_NAME)
	if existing and existing:IsA("Folder") then
		usingFallbackArena = false
		return existing
	end

	table.clear(sundialGlowParts)
	table.clear(brazierFlames)
	table.clear(brazierLights)
	table.clear(brazierParticles)

	usingFallbackArena = true

	local arena = Instance.new("Folder")
	arena.Name = ARENA_NAME
	arena.Parent = Workspace

	local size = GameConfig.ARENA_SIZE
	local half = size * 0.5
	local deck = buildOuterSundialFloor(arena, size, half)

	-- Perimeter curbs (exact colliders) + stepped stone lip trim
	local curbHeight = 2.6
	local curbThick = 2.5
	local curbColor = Color3.fromRGB(36, 42, 58)
	local lipColor = Color3.fromRGB(58, 66, 88)
	makePart(
		"CurbNorth",
		Vector3.new(size + curbThick * 2, curbHeight, curbThick),
		CFrame.new(0, 1 + curbHeight * 0.5, -half - curbThick * 0.5),
		curbColor,
		Enum.Material.Concrete,
		arena,
		true,
		true
	)
	makePart(
		"CurbSouth",
		Vector3.new(size + curbThick * 2, curbHeight, curbThick),
		CFrame.new(0, 1 + curbHeight * 0.5, half + curbThick * 0.5),
		curbColor,
		Enum.Material.Concrete,
		arena,
		true,
		true
	)
	makePart(
		"CurbWest",
		Vector3.new(curbThick, curbHeight, size),
		CFrame.new(-half - curbThick * 0.5, 1 + curbHeight * 0.5, 0),
		curbColor,
		Enum.Material.Concrete,
		arena,
		true,
		true
	)
	makePart(
		"CurbEast",
		Vector3.new(curbThick, curbHeight, size),
		CFrame.new(half + curbThick * 0.5, 1 + curbHeight * 0.5, 0),
		curbColor,
		Enum.Material.Concrete,
		arena,
		true,
		true
	)

	makeDecor(
		"LipNorth",
		Vector3.new(size + curbThick * 2 + 0.6, 0.35, curbThick + 0.5),
		CFrame.new(0, 1 + curbHeight + 0.175, -half - curbThick * 0.5),
		lipColor,
		Enum.Material.Slate,
		arena
	)
	makeDecor(
		"LipSouth",
		Vector3.new(size + curbThick * 2 + 0.6, 0.35, curbThick + 0.5),
		CFrame.new(0, 1 + curbHeight + 0.175, half + curbThick * 0.5),
		lipColor,
		Enum.Material.Slate,
		arena
	)
	makeDecor(
		"LipWest",
		Vector3.new(curbThick + 0.5, 0.35, size + 0.6),
		CFrame.new(-half - curbThick * 0.5, 1 + curbHeight + 0.175, 0),
		lipColor,
		Enum.Material.Slate,
		arena
	)
	makeDecor(
		"LipEast",
		Vector3.new(curbThick + 0.5, 0.35, size + 0.6),
		CFrame.new(half + curbThick * 0.5, 1 + curbHeight + 0.175, 0),
		lipColor,
		Enum.Material.Slate,
		arena
	)

	-- 8 Temple Ruin Pillars + Flickering Braziers around the outer curb perimeter
	local cornerOffset = half + curbThick * 0.9
	buildBrazierPillar(arena, "PillarNW", Vector3.new(-cornerOffset, 0, -cornerOffset), true)
	buildBrazierPillar(arena, "PillarNE", Vector3.new(cornerOffset, 0, -cornerOffset), true)
	buildBrazierPillar(arena, "PillarSW", Vector3.new(-cornerOffset, 0, cornerOffset), true)
	buildBrazierPillar(arena, "PillarSE", Vector3.new(cornerOffset, 0, cornerOffset), true)

	buildBrazierPillar(arena, "BrazierN_L", Vector3.new(-14, 0, -cornerOffset), false)
	buildBrazierPillar(arena, "BrazierN_R", Vector3.new(14, 0, -cornerOffset), false)
	buildBrazierPillar(arena, "BrazierW", Vector3.new(-cornerOffset, 0, 0), false)
	buildBrazierPillar(arena, "BrazierE", Vector3.new(cornerOffset, 0, 0), false)

	local cratePositions = {
		Vector3.new(-18, 3.0, -14),
		Vector3.new(18, 3.0, -14),
		Vector3.new(-18, 3.0, 14),
		Vector3.new(18, 3.0, 14),
	}
	for index, pos in ipairs(cratePositions) do
		buildCrate(arena, index, pos)
	end

	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "ArenaSpawn"
	spawnLoc.Size = Vector3.new(6, 0.5, 6)
	spawnLoc.CFrame = CFrame.new(0, deck.Position.Y + 0.75, 0)
	spawnLoc.Anchored = true
	spawnLoc.CanCollide = false
	spawnLoc.Transparency = 0.85
	spawnLoc.Color = Color3.fromRGB(80, 180, 255)
	spawnLoc.Material = Enum.Material.Neon
	spawnLoc.Duration = 0
	spawnLoc.Parent = arena

	applyLightingPhase("Night", true)
	return arena
end

return table.freeze(ArenaBootstrap)
