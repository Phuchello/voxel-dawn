--!strict
local Quality = require(script.Parent.AdaptiveQuality)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PixelAtlasData = require(ReplicatedStorage.Shared.Config.PixelAtlasData)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

type SpriteEntry = {
	Model: Model,
	Root: BasePart,
	VisualAnchor: Part,
	VisualPos: Vector3,
	EntityId: string,
	Billboard: BillboardGui,
	Image: ImageLabel,
	LastAtlas: string,
	LastClip: string,
	RenderedFlip: boolean,
	MovingUntil: number,
	LastHP: number,
	HitUntil: number,
	HitFlashUntil: number,
	LastMobAttackAt: number,
	Scale: number,
	Hidden: boolean,
	LastFrame: number,
	LastFlip: boolean,
	LastPos: Vector3,
	AnimTime: number,
	WalkDist: number,
	BobPhase: number,
	BaseShadowDiam: number,
	HiddenParts: { [BasePart]: number },
	PartConn: RBXScriptConnection?,
	ShadowPart: Part?,
	Phase2Emitter: ParticleEmitter?,
	BeaconFlameEmitter: ParticleEmitter?,
	AuraPart: Part?,
	AuraSealImg: ImageLabel?,
	AuraGlowImg: ImageLabel?,
	AuraPhase: number,
	BodyGlowImg: ImageLabel?,
	BodySigilImg: ImageLabel?,
	BodySigilInnerImg: ImageLabel?,
	PilgrimHaloImg: ImageLabel?,
	ScytheGlowImg: ImageLabel?,
	BodyFrontImg: ImageLabel?,
	BodyFrontLastAtlas: string,
	BodyFrontLastFrame: number,
	BossVfxVolume: Part?,
	DarkWispEmitter: ParticleEmitter?,
	WeaponSparkEmitter: ParticleEmitter?,
	BodyLight: PointLight?,
	OrbitShards: { Part },
	StompEmitter: ParticleEmitter?,
	ScytheFlamePart: Part?,
	ScytheFlameEmitter: ParticleEmitter?,
	LastBossStepFrame: number,
	IsBoss: boolean,
	IsBeacon: boolean,
	BeaconActivated: boolean,
	NudgeX: number,
}

type GhostVFX = {
	Anchor: Part,
	Billboard: BillboardGui,
	Image: ImageLabel,
	EntityId: string,
	ClipName: string,
	Elapsed: number,
	Duration: number,
	Fps: number,
	FlipX: boolean,
	LastAtlas: string,
	LastFrame: number,
	Velocity: Vector3?,
}

type ClientOrb = {
	Id: number,
	Part: Part,
	Img: ImageLabel?,
	Origin: Vector3,
	Direction: Vector3,
	Speed: number,
	MaxLife: number,
	Elapsed: number,
}

type PounceTelegraph = {
	Part: Part,
	Image: ImageLabel?,
	Stroke: UIStroke?,
	Elapsed: number,
	Duration: number,
}

local PixelSpriteRenderer = {}

local bobRng = Random.new()
local localPlayer = Players.LocalPlayer
local sprites: { [Model]: SpriteEntry } = {}
local ghosts: { GhostVFX } = {}
local activeOrbs: { [number]: ClientOrb } = {}
local activePounceLines: { PounceTelegraph } = {}
local vfxAnchorFolder: Folder? = nil
local lastMobSparkAt = 0

local KIND_TO_ENTITY: { [string]: string } = {
	Walker = "mob_walker",
	Runner = "mob_runner",
	CrimsonWarden = "mob_boss_crimson_warden",
}

local bossState = {
	Active = false,
	IntroActive = false,
	IntroStartedAt = 0,
	IntroEndsAt = 0,
	Phase = 1,
	ActionClip = nil :: string?,
	ActionStartedAt = 0,
	ActionDuration = 0,
	ChargeDuration = 0.42,
	RainChannelEndsAt = 0,
	HitstopUntil = 0,
	HitstopClip = "",
	HitstopFrame = 1,
	ForcedFlip = nil :: boolean?,
	LastPos = Vector3.new(0, 1.06, -34),
	LastFlip = false,
	DefeatEndsAt = 0,
}

local function evalTimedCurve(u: number, stops: { { number } }): number
	local frame = stops[1][2]
	for _, pair in ipairs(stops) do
		if u >= pair[1] then
			frame = pair[2]
		else
			break
		end
	end
	return frame
end

local SLAM_WINDUP_CURVE = {
	{ 0.00, 1 },
	{ 0.14, 2 },
	{ 0.30, 3 },
	{ 0.46, 4 },
	{ 0.64, 5 },
	{ 0.82, 6 },
}
local SLAM_RECOVERY_CURVE = {
	{ 0.00, 7 },
	{ 0.06, 8 },
	{ 0.14, 9 },
	{ 0.28, 10 },
	{ 0.48, 11 },
	{ 0.66, 12 },
	{ 0.82, 13 },
	{ 0.92, 14 },
}
local CHARGE_WINDUP_CURVE = {
	{ 0.00, 1 },
	{ 0.22, 2 },
	{ 0.48, 3 },
	{ 0.74, 4 },
}
local CHARGE_RECOVER_CURVE = {
	{ 0.00, 9 },
	{ 0.28, 10 },
	{ 0.62, 11 },
	{ 0.84, 12 },
}
local RAIN_WINDUP_CURVE = {
	{ 0.00, 1 },
	{ 0.20, 2 },
	{ 0.42, 3 },
	{ 0.65, 4 },
	{ 0.84, 5 },
}

local function getBossIdleClip(bossClips: { [string]: any }, isP2: boolean): string
	if isP2 and bossClips["idle_phase2"] then
		return "idle_phase2"
	end
	return "idle"
end
local victoryToken = 0

local assets = require(script.Parent.PixelSpriteAssets)
local actionEpoch = 0
local function allClipsReady(entityId: string): boolean
	local def = PixelAtlasData.Entities[entityId]
	if not def then
		return false
	end
	for _, clip in pairs(def.Clips) do
		if not assets.ready(clip.Atlas) then
			return false
		end
	end
	return true
end

-- The pivot is a source pixel coordinate. Mirroring or changing scale must
-- leave it at the same projected world position.
local function place(bb: BillboardGui, def: any, cell: { number }, scale: number, flip: boolean)
	local anchor = def.FeetAnchorPx
	local unit = scale / PixelAtlasData.Metadata.TargetTexelDensity
	bb.Size = UDim2.fromScale(cell[1] * unit, cell[2] * unit)
	if anchor then
		bb.StudsOffset = Vector3.new(
			(cell[1] / 2 - anchor[1]) * unit * (if flip then -1 else 1),
			(anchor[2] - cell[2] / 2) * unit,
			0
		)
	end
end

local function getDisplayScale(entityId: string): number
	if entityId == "mob_boss_crimson_warden" then
		local override = Workspace:GetAttribute("BossDisplayScale")
		if typeof(override) == "number" and override > 0.2 and override < 5 then
			return override
		end
	end
	local def = PixelAtlasData.Entities[entityId]
	return (def and def.RecommendedDisplayScale) or 1.0
end

local function applyFrame(
	image: ImageLabel,
	entityId: string,
	clipName: string,
	frameIdx1: number,
	flipX: boolean,
	prevAtlas: string?,
	prevClip: string?,
	prevFrame: number?,
	prevFlip: boolean?
): (string, string, number, boolean)
	local def = PixelAtlasData.Entities[entityId]
	if not def then
		return "", clipName, 0, flipX
	end
	local clip = def.Clips[clipName] or def.Clips["idle"]
	if not clip then
		return "", clipName, 0, flipX
	end
	if not assets.ready(clip.Atlas) then
		return "", clipName, 0, flipX
	end

	local count = #clip.Frames
	local clampedIdx = math.clamp(frameIdx1, 1, count)
	if
		prevAtlas == clip.Atlas
		and prevClip == clipName
		and prevFrame == clampedIdx
		and prevFlip == flipX
	then
		return clip.Atlas, clipName, clampedIdx, flipX
	end

	if prevAtlas ~= clip.Atlas then
		assets.assign(image, clip.Atlas)
	end

	local rect = clip.Frames[clampedIdx]
	local ox, oy, fw, fh = rect[1], rect[2], rect[3], rect[4]
	if flipX and clip.FlipXAllowed then
		image.ImageRectOffset = Vector2.new(ox + fw, oy)
		image.ImageRectSize = Vector2.new(-fw, fh)
	else
		image.ImageRectOffset = Vector2.new(ox, oy)
		image.ImageRectSize = Vector2.new(fw, fh)
	end
	return clip.Atlas, clipName, clampedIdx, flipX
end

local function hidePart(entry: SpriteEntry, inst: Instance)
	if entry.IsBeacon and inst.Name ~= "BeaconLamp" and inst ~= entry.Root then
		return
	end
	if inst:IsA("BasePart") and entry.HiddenParts[inst] == nil then
		entry.HiddenParts[inst] = inst.LocalTransparencyModifier
		inst.LocalTransparencyModifier = 1
	end
end

local function detachSprite(model: Model)
	local entry = sprites[model]
	if not entry then
		return
	end
	if entry.PartConn then
		entry.PartConn:Disconnect()
	end
	for part, saved in pairs(entry.HiddenParts) do
		if part.Parent then
			part.LocalTransparencyModifier = saved
		end
	end
	if entry.ShadowPart then
		entry.ShadowPart:Destroy()
		entry.ShadowPart = nil
	end
	if entry.Phase2Emitter then
		entry.Phase2Emitter:Destroy()
		entry.Phase2Emitter = nil
	end
	if entry.BeaconFlameEmitter then
		entry.BeaconFlameEmitter:Destroy()
		entry.BeaconFlameEmitter = nil
	end
	if entry.AuraPart then
		entry.AuraPart:Destroy()
		entry.AuraPart = nil
		entry.AuraSealImg = nil
		entry.AuraGlowImg = nil
	end
	if entry.BossVfxVolume then
		entry.BossVfxVolume:Destroy()
		entry.BossVfxVolume = nil
	end
	for _, shard in ipairs(entry.OrbitShards) do
		shard:Destroy()
	end
	table.clear(entry.OrbitShards)
	if entry.ScytheFlamePart then
		entry.ScytheFlamePart:Destroy()
		entry.ScytheFlamePart = nil
	end
	entry.ScytheFlameEmitter = nil
	entry.StompEmitter = nil
	entry.Phase2Emitter = nil
	entry.DarkWispEmitter = nil
	entry.WeaponSparkEmitter = nil
	entry.BodyLight = nil
	entry.BodyGlowImg = nil
	entry.BodySigilImg = nil
	entry.BodySigilInnerImg = nil
	entry.PilgrimHaloImg = nil
	entry.ScytheGlowImg = nil
	entry.BodyFrontImg = nil
	if entry.VisualAnchor then
		entry.VisualAnchor:Destroy()
	end
	entry.Billboard:Destroy()
	sprites[model] = nil
end

local function computeScreenAngleDeg(worldPos: Vector3, flatDir: Vector3): number
	local cam = Workspace.CurrentCamera
	if cam then
		local p0 = cam:WorldToViewportPoint(worldPos)
		local p1 = cam:WorldToViewportPoint(worldPos + flatDir * 6)
		local dx = p1.X - p0.X
		local dy = p1.Y - p0.Y
		if dx * dx + dy * dy > 0.01 then
			return math.deg(math.atan2(dy, dx))
		end
	end
	return math.deg(math.atan2(flatDir.Z, flatDir.X))
end

local function attachSprite(model: Model, root: BasePart, entityId: string)
	if sprites[model] or not allClipsReady(entityId) then
		return
	end
	local def = PixelAtlasData.Entities[entityId]
	if not def or not def.CellSize then
		return
	end

	-- Invisible anchored VisualAnchor allows smooth 60 FPS exponential damping (zero 20Hz PivotTo stutter)
	local visualAnchor = Instance.new("Part")
	visualAnchor.Name = `SpriteAnchor_{entityId}`
	visualAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
	visualAnchor.Position = root.Position
	visualAnchor.Transparency = 1
	visualAnchor.Anchored = true
	visualAnchor.CanCollide = false
	visualAnchor.CanQuery = false
	visualAnchor.CanTouch = false
	visualAnchor.CastShadow = false
	visualAnchor.Parent = vfxAnchorFolder or Workspace

	local bb = Instance.new("BillboardGui")
	bb.Name = "PixelSpriteBB"
	bb.Adornee = visualAnchor
	bb.StudsOffsetWorldSpace = Vector3.new(0, 1 - root.Position.Y, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.ClipsDescendants = false
	bb.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	bb.Parent = visualAnchor

	local img = Instance.new("ImageLabel")
	img.Name = "Sprite"
	img.AnchorPoint = Vector2.new(0.5, 1) -- Feet-anchored for crisp squash-and-stretch
	img.Position = UDim2.fromScale(0.5, 1)
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	img.ScaleType = Enum.ScaleType.Stretch
	img.ZIndex = 2
	img.Parent = bb

	local shDiam = if entityId == "mob_boss_crimson_warden"
		then 8.6
		elseif entityId == "dawn_beacon" then 4.2
		elseif entityId == "mob_runner" then 3.2
		else 3.0

	local entry: SpriteEntry = {
		Model = model,
		Root = root,
		VisualAnchor = visualAnchor,
		VisualPos = root.Position,
		EntityId = entityId,
		Billboard = bb,
		Image = img,
		LastAtlas = "",
		LastClip = "",
		RenderedFlip = false,
		MovingUntil = 0,
		LastHP = model:GetAttribute("HP") or 0,
		HitUntil = 0,
		HitFlashUntil = 0,
		LastMobAttackAt = -math.huge,
		Scale = 0,
		Hidden = false,
		LastFrame = 0,
		LastFlip = false,
		LastPos = root.Position,
		AnimTime = 0,
		WalkDist = 0,
		BobPhase = bobRng:NextNumber(0, math.pi * 2),
		BaseShadowDiam = shDiam,
		HiddenParts = {},
		PartConn = nil,
		ShadowPart = nil,
		Phase2Emitter = nil,
		BeaconFlameEmitter = nil,
		AuraPart = nil,
		AuraSealImg = nil,
		AuraGlowImg = nil,
		AuraPhase = 0,
		BodyGlowImg = nil,
		BodySigilImg = nil,
		BodySigilInnerImg = nil,
		PilgrimHaloImg = nil,
		ScytheGlowImg = nil,
		BodyFrontImg = nil,
		BodyFrontLastAtlas = "",
		BodyFrontLastFrame = 0,
		BossVfxVolume = nil,
		DarkWispEmitter = nil,
		WeaponSparkEmitter = nil,
		BodyLight = nil,
		OrbitShards = {},
		StompEmitter = nil,
		ScytheFlamePart = nil,
		ScytheFlameEmitter = nil,
		LastBossStepFrame = 0,
		IsBoss = entityId == "mob_boss_crimson_warden",
		IsBeacon = entityId == "dawn_beacon",
		BeaconActivated = false,
		NudgeX = 0,
	}

	-- Directional 2.5D SurfaceGui oval drop shadow (never Z-clips billboards or floor decals)
	local shadow = Instance.new("Part")
	shadow.Name = "SpriteContactShadow"
	shadow.Size = Vector3.new(shDiam * 1.18, 0.03, shDiam * 0.72)
	shadow.CFrame = CFrame.new(root.Position.X + 0.40, 1.018, root.Position.Z + 0.32)
	shadow.Transparency = 1
	shadow.Anchored = true
	shadow.CanCollide = false
	shadow.CanQuery = false
	shadow.CanTouch = false
	shadow.CastShadow = false
	shadow.Parent = vfxAnchorFolder or Workspace
	local shGui = Instance.new("SurfaceGui")
	shGui.Face = Enum.NormalId.Top
	shGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	shGui.CanvasSize = Vector2.new(64, 64)
	shGui.LightInfluence = 0
	shGui.ZOffset = -105
	shGui.AlwaysOnTop = false
	shGui.ResetOnSpawn = false
	shGui.Adornee = shadow
	shGui.Parent = shadow
	local envDefSh = PixelAtlasData.Entities["env_arena_pack"]
	local shClip = envDefSh and envDefSh.Clips["glow_pool"]
	if shClip and #shClip.Frames > 0 and assets.ready("atlas_env_package_a.png") then
		local sr = shClip.Frames[1]
		local shImg = Instance.new("ImageLabel")
		shImg.Size = UDim2.fromScale(1, 1)
		shImg.BackgroundTransparency = 1
		shImg.BorderSizePixel = 0
		shImg.ResampleMode = Enum.ResamplerMode.Pixelated
		shImg.ImageRectOffset = Vector2.new(sr[1], sr[2])
		shImg.ImageRectSize = Vector2.new(sr[3], sr[4])
		shImg.ImageColor3 = Color3.fromRGB(4, 5, 10)
		shImg.ImageTransparency = 0.34
		assets.assign(shImg, "atlas_env_package_a.png")
		shImg.Parent = shGui
	end
	entry.ShadowPart = shadow

	-- Persistent rotating Eclipse Aura Ring + multi-layer on-body VFX suite for Boss
	if entry.IsBoss then
		local aura = Instance.new("Part")
		aura.Name = "BossEclipseAura"
		aura.Size = Vector3.new(14.5, 0.03, 14.5)
		aura.CFrame = CFrame.new(root.Position.X, 1.038, root.Position.Z)
		aura.Transparency = 1
		aura.Anchored = true
		aura.CanCollide = false
		aura.CanQuery = false
		aura.CanTouch = false
		aura.CastShadow = false
		aura.Parent = vfxAnchorFolder or Workspace

		local floorEntity = PixelAtlasData.Entities["vfx_boss_floor"]
		local envEntity = PixelAtlasData.Entities["env_arena_pack"]

		if assets.ready("atlas_vfx_boss_floor.png") or assets.ready("atlas_env_package_a.png") then
			local auraClip = floorEntity and floorEntity.Clips["decal_boss_aura"]
			local useFloorAura = auraClip ~= nil
				and #auraClip.Frames > 0
				and assets.ready(auraClip.Atlas)

			local sg = Instance.new("SurfaceGui")
			sg.Name = "BossAuraGui"
			sg.Face = Enum.NormalId.Top
			sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			sg.CanvasSize = Vector2.new(192, 192)
			sg.LightInfluence = 0
			sg.Brightness = 1.45
			sg.ZOffset = -120 -- Strictly below sprites (0) and above floor (-200)
			sg.AlwaysOnTop = false
			sg.ResetOnSpawn = false
			sg.Adornee = aura
			sg.Parent = aura

			local glowClip = envEntity and envEntity.Clips["glow_pool"]
			if glowClip and #glowClip.Frames > 0 and assets.ready("atlas_env_package_a.png") then
				local gr = glowClip.Frames[1]
				local glowImg = Instance.new("ImageLabel")
				glowImg.Size = UDim2.fromScale(1, 1)
				glowImg.BackgroundTransparency = 1
				glowImg.ResampleMode = Enum.ResamplerMode.Pixelated
				glowImg.ImageRectOffset = Vector2.new(gr[1], gr[2])
				glowImg.ImageRectSize = Vector2.new(gr[3], gr[4])
				glowImg.ImageColor3 = Color3.fromRGB(224, 38, 62)
				glowImg.ImageTransparency = 0.36
				glowImg.ZIndex = 1
				assets.assign(glowImg, "atlas_env_package_a.png")
				glowImg.Parent = sg
				entry.AuraGlowImg = glowImg
			end

			local sealClip = if useFloorAura
				then auraClip
				else envEntity and envEntity.Clips["sundial_seal"]
			if sealClip and #sealClip.Frames > 0 and assets.ready(sealClip.Atlas) then
				local sr = sealClip.Frames[1]
				local sealImg = Instance.new("ImageLabel")
				sealImg.Size = UDim2.fromScale(1, 1)
				sealImg.AnchorPoint = Vector2.new(0.5, 0.5)
				sealImg.Position = UDim2.fromScale(0.5, 0.5)
				sealImg.BackgroundTransparency = 1
				sealImg.ResampleMode = Enum.ResamplerMode.Pixelated
				sealImg.ImageRectOffset = Vector2.new(sr[1], sr[2])
				sealImg.ImageRectSize = Vector2.new(sr[3], sr[4])
				sealImg.ImageColor3 = if useFloorAura
					then Color3.new(1, 1, 1)
					else Color3.fromRGB(255, 78, 92)
				sealImg.ImageTransparency = if useFloorAura then 0.14 else 0.18
				sealImg.ZIndex = 2
				assets.assign(sealImg, sealClip.Atlas)
				sealImg.Parent = sg
				entry.AuraSealImg = sealImg
			end
		end
		entry.AuraPart = aura

		-- Behind-body pulsing crimson/gold halo glow
		local bodyGlowClip = envEntity and envEntity.Clips["glow_pool"]
		if
			bodyGlowClip
			and #bodyGlowClip.Frames > 0
			and assets.ready("atlas_env_package_a.png")
		then
			local bgr = bodyGlowClip.Frames[1]
			local bodyGlow = Instance.new("ImageLabel")
			bodyGlow.Name = "BossBodyGlow"
			bodyGlow.AnchorPoint = Vector2.new(0.5, 0.5)
			bodyGlow.Position = UDim2.fromScale(0.5, 0.24)
			bodyGlow.Size = UDim2.fromScale(0.92, 0.92)
			bodyGlow.BackgroundTransparency = 1
			bodyGlow.BorderSizePixel = 0
			bodyGlow.ResampleMode = Enum.ResamplerMode.Pixelated
			bodyGlow.ImageRectOffset = Vector2.new(bgr[1], bgr[2])
			bodyGlow.ImageRectSize = Vector2.new(bgr[3], bgr[4])
			bodyGlow.ImageColor3 = Color3.fromRGB(255, 198, 76)
			bodyGlow.ImageTransparency = 0.56
			bodyGlow.ZIndex = 0
			assets.assign(bodyGlow, "atlas_env_package_a.png")
			bodyGlow.Parent = bb
			entry.BodyGlowImg = bodyGlow
		end

		-- Behind-body outer rotating hollow rune ring (visible on active skills & Phase 2)
		local bodySigilClip = floorEntity
			and (floorEntity.Clips["telegraph_ring_outer"] or floorEntity.Clips["decal_rain_sigil"])
		if bodySigilClip and #bodySigilClip.Frames > 0 and assets.ready(bodySigilClip.Atlas) then
			local bsr = bodySigilClip.Frames[1]
			local bodySigil = Instance.new("ImageLabel")
			bodySigil.Name = "BossBodySigil"
			bodySigil.AnchorPoint = Vector2.new(0.5, 0.5)
			bodySigil.Position = UDim2.fromScale(0.5, 0.26)
			bodySigil.Size = UDim2.fromScale(0.88, 0.88)
			bodySigil.BackgroundTransparency = 1
			bodySigil.BorderSizePixel = 0
			bodySigil.ResampleMode = Enum.ResamplerMode.Pixelated
			bodySigil.ImageRectOffset = Vector2.new(bsr[1], bsr[2])
			bodySigil.ImageRectSize = Vector2.new(bsr[3], bsr[4])
			bodySigil.ImageColor3 = Color3.fromRGB(255, 206, 86)
			bodySigil.ImageTransparency = 0.46
			bodySigil.ZIndex = 1
			assets.assign(bodySigil, bodySigilClip.Atlas)
			bodySigil.Parent = bb
			entry.BodySigilImg = bodySigil
		end

		-- Behind-neck counter-rotating hollow golden lunar halo (no opaque red center!)
		local innerSigilClip = floorEntity and floorEntity.Clips["decal_rain_sigil"]
		if innerSigilClip and #innerSigilClip.Frames > 0 and assets.ready(innerSigilClip.Atlas) then
			local isr = innerSigilClip.Frames[1]
			local innerSigil = Instance.new("ImageLabel")
			innerSigil.Name = "BossBodySigilInner"
			innerSigil.AnchorPoint = Vector2.new(0.5, 0.5)
			innerSigil.Position = UDim2.fromScale(0.5, 0.24)
			innerSigil.Size = UDim2.fromScale(0.68, 0.68)
			innerSigil.BackgroundTransparency = 1
			innerSigil.BorderSizePixel = 0
			innerSigil.ResampleMode = Enum.ResamplerMode.Pixelated
			innerSigil.ImageRectOffset = Vector2.new(isr[1], isr[2])
			innerSigil.ImageRectSize = Vector2.new(isr[3], isr[4])
			innerSigil.ImageColor3 = Color3.fromRGB(255, 222, 118)
			innerSigil.ImageTransparency = 0.22
			innerSigil.Visible = true
			innerSigil.ZIndex = 1
			assets.assign(innerSigil, innerSigilClip.Atlas)
			innerSigil.Parent = bb
			entry.BodySigilInnerImg = innerSigil
		end

		-- 4 orbiting Eclipse Rune Shards (3 active in Phase 1, 4 blazing gold in Phase 2)
		local shardGlowClip = envEntity and envEntity.Clips["glow_pool"]
		for si = 1, 4 do
			local shard = Instance.new("Part")
			shard.Name = `BossOrbitShard_{si}`
			shard.Size = Vector3.new(0.55, 0.55, 0.55)
			shard.Position = root.Position + Vector3.new(0, 4.4, 0)
			shard.Color = Color3.fromRGB(255, 58, 82)
			shard.Material = Enum.Material.Neon
			shard.Transparency = 0.15
			shard.Anchored = true
			shard.CanCollide = false
			shard.CanQuery = false
			shard.CanTouch = false
			shard.CastShadow = false
			shard.Parent = vfxAnchorFolder or Workspace

			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0, 0.28, 0)
			a0.Parent = shard
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0, -0.28, 0)
			a1.Parent = shard

			local trail = Instance.new("Trail")
			trail.Attachment0 = a0
			trail.Attachment1 = a1
			trail.Lifetime = 0.22
			trail.LightEmission = 0.85
			trail.Color =
				ColorSequence.new(Color3.fromRGB(255, 86, 104), Color3.fromRGB(255, 198, 92))
			trail.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.20),
				NumberSequenceKeypoint.new(1, 1),
			})
			trail.WidthScale = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(1, 0),
			})
			trail.Parent = shard

			local sbb = Instance.new("BillboardGui")
			sbb.Name = "ShardGlowBB"
			sbb.Adornee = shard
			sbb.Size = UDim2.fromScale(1.4, 1.4)
			sbb.AlwaysOnTop = false
			sbb.LightInfluence = 0
			sbb.ResetOnSpawn = false
			sbb.Parent = shard

			local simg = Instance.new("ImageLabel")
			simg.Name = "Glow"
			simg.Size = UDim2.fromScale(1, 1)
			simg.BackgroundTransparency = 1
			simg.BorderSizePixel = 0
			simg.ResampleMode = Enum.ResamplerMode.Pixelated
			simg.ImageColor3 = Color3.fromRGB(255, 76, 98)
			simg.ImageTransparency = 0.22
			if
				shardGlowClip
				and #shardGlowClip.Frames > 0
				and assets.ready("atlas_env_package_a.png")
			then
				local sgr = shardGlowClip.Frames[1]
				simg.ImageRectOffset = Vector2.new(sgr[1], sgr[2])
				simg.ImageRectSize = Vector2.new(sgr[3], sgr[4])
				assets.assign(simg, "atlas_env_package_a.png")
			end
			simg.Parent = sbb
			table.insert(entry.OrbitShards, shard)
		end

		-- Heavy armored footstep stomp spark emitter (triggered on run F1 & F5)
		local stomp = Instance.new("ParticleEmitter")
		stomp.Name = "BossStompEmitter"
		stomp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		stomp.Color = ColorSequence.new(Color3.fromRGB(255, 206, 96), Color3.fromRGB(255, 92, 54))
		stomp.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(1, 0),
		})
		stomp.Lifetime = NumberRange.new(0.20, 0.38)
		stomp.Rate = 0
		stomp.Speed = NumberRange.new(3.5, 6.5)
		stomp.SpreadAngle = Vector2.new(75, 75)
		stomp.Drag = 3.0
		stomp.LightEmission = 0.85
		stomp.Parent = shadow
		entry.StompEmitter = stomp

		-- Continuous 60-FPS living flame plume anchored dynamically over Boss flaming scythe blade
		local scythePart = Instance.new("Part")
		scythePart.Name = "BossScytheFlameAnchor"
		scythePart.Size = Vector3.new(1.8, 2.2, 0.8)
		scythePart.Position = root.Position + Vector3.new(4.2, 5.6, 0.35)
		scythePart.Transparency = 1
		scythePart.Anchored = true
		scythePart.CanCollide = false
		scythePart.CanQuery = false
		scythePart.CanTouch = false
		scythePart.CastShadow = false
		scythePart.Parent = vfxAnchorFolder or Workspace
		local scytheEm = Instance.new("ParticleEmitter")
		scytheEm.Name = "BossScytheFlame"
		scytheEm.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		scytheEm.EmissionDirection = Enum.NormalId.Top
		scytheEm.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 248, 186)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 178, 58)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(242, 86, 34)),
		})
		scytheEm.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.48),
			NumberSequenceKeypoint.new(0.55, 0.24),
			NumberSequenceKeypoint.new(1, 0),
		})
		scytheEm.Acceleration = Vector3.new(0, 8.5, 0)
		scytheEm.Drag = 1.6
		scytheEm.Lifetime = NumberRange.new(0.26, 0.52)
		scytheEm.Rate = 28
		scytheEm.Speed = NumberRange.new(2.0, 4.4)
		scytheEm.SpreadAngle = Vector2.new(38, 38)
		scytheEm.LightEmission = 0.85
		scytheEm.Parent = scythePart
		entry.ScytheFlamePart = scythePart
		entry.ScytheFlameEmitter = scytheEm

		-- Soft flickering pixel-art flame aura mounted directly over the curved scythe blade
		if
			bodyGlowClip
			and #bodyGlowClip.Frames > 0
			and assets.ready("atlas_env_package_a.png")
		then
			local sgr = bodyGlowClip.Frames[1]
			local scytheGlow = Instance.new("ImageLabel")
			scytheGlow.Name = "BossScytheGlow"
			scytheGlow.AnchorPoint = Vector2.new(0.5, 0.5)
			scytheGlow.Position = UDim2.fromScale(0.81, 0.36)
			scytheGlow.Size = UDim2.fromScale(0.34, 0.40)
			scytheGlow.BackgroundTransparency = 1
			scytheGlow.BorderSizePixel = 0
			scytheGlow.ResampleMode = Enum.ResamplerMode.Pixelated
			scytheGlow.ImageRectOffset = Vector2.new(sgr[1], sgr[2])
			scytheGlow.ImageRectSize = Vector2.new(sgr[3], sgr[4])
			scytheGlow.ImageColor3 = Color3.fromRGB(255, 174, 58)
			scytheGlow.ImageTransparency = 0.42
			scytheGlow.ZIndex = 3
			assets.assign(scytheGlow, "atlas_env_package_a.png")
			scytheGlow.Parent = bb
			entry.ScytheGlowImg = scytheGlow
		end

		-- Front-body charge/cast burst overlay (visible only during active skills)
		local bodyFront = Instance.new("ImageLabel")
		bodyFront.Name = "BossBodyFrontVFX"
		bodyFront.AnchorPoint = Vector2.new(0.5, 0.5)
		bodyFront.Position = UDim2.fromScale(0.5, 0.50)
		bodyFront.Size = UDim2.fromScale(0.75, 0.75)
		bodyFront.BackgroundTransparency = 1
		bodyFront.BorderSizePixel = 0
		bodyFront.ResampleMode = Enum.ResamplerMode.Pixelated
		bodyFront.Visible = false
		bodyFront.ZIndex = 3
		bodyFront.Parent = bb
		entry.BodyFrontImg = bodyFront

		-- Volumetric anchored box spanning Boss body so embers, wisps & sparks envelop silhouette
		local vfxVol = Instance.new("Part")
		vfxVol.Name = "BossVfxVolume"
		vfxVol.Size = Vector3.new(5.5, 7.2, 3.2)
		vfxVol.Position = root.Position + Vector3.new(0, 4.0, 0)
		vfxVol.Transparency = 1
		vfxVol.Anchored = true
		vfxVol.CanCollide = false
		vfxVol.CanQuery = false
		vfxVol.CanTouch = false
		vfxVol.CastShadow = false
		vfxVol.Parent = vfxAnchorFolder or Workspace
		entry.BossVfxVolume = vfxVol

		local em = Instance.new("ParticleEmitter")
		em.Name = "BossEmberAura"
		em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		em.EmissionDirection = Enum.NormalId.Top
		em.Color = ColorSequence.new(Color3.fromRGB(255, 86, 98), Color3.fromRGB(255, 196, 86))
		em.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.50),
			NumberSequenceKeypoint.new(0.55, 0.68),
			NumberSequenceKeypoint.new(1, 0),
		})
		em.Squash = NumberSequence.new(0.25)
		em.Acceleration = Vector3.new(0, 5.5, 0)
		em.Drag = 1.8
		em.Lifetime = NumberRange.new(0.45, 0.95)
		em.Rate = 24
		em.Speed = NumberRange.new(2.2, 4.8)
		em.SpreadAngle = Vector2.new(48, 48)
		em.LightEmission = 0.85
		em.Parent = vfxVol
		entry.Phase2Emitter = em

		local wisp = Instance.new("ParticleEmitter")
		wisp.Name = "BossDarkFlameWisp"
		wisp.Texture = "rbxasset://textures/particles/smoke_main.dds"
		wisp.EmissionDirection = Enum.NormalId.Top
		wisp.Color = ColorSequence.new(Color3.fromRGB(38, 10, 28), Color3.fromRGB(140, 24, 48))
		wisp.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.0),
			NumberSequenceKeypoint.new(0.5, 1.7),
			NumberSequenceKeypoint.new(1, 0),
		})
		wisp.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.48),
			NumberSequenceKeypoint.new(0.65, 0.86),
			NumberSequenceKeypoint.new(1, 1),
		})
		wisp.Acceleration = Vector3.new(0, 2.8, 0)
		wisp.Drag = 2.0
		wisp.Lifetime = NumberRange.new(0.65, 1.15)
		wisp.Rate = 12
		wisp.Speed = NumberRange.new(1.6, 3.4)
		wisp.SpreadAngle = Vector2.new(45, 45)
		wisp.LightEmission = 0.18
		wisp.Parent = vfxVol
		entry.DarkWispEmitter = wisp

		local sparks = Instance.new("ParticleEmitter")
		sparks.Name = "BossWeaponSparks"
		sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparks.Color =
			ColorSequence.new(Color3.fromRGB(255, 240, 160), Color3.fromRGB(255, 126, 56))
		sparks.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.62),
			NumberSequenceKeypoint.new(1, 0),
		})
		sparks.Drag = 3.2
		sparks.Lifetime = NumberRange.new(0.20, 0.42)
		sparks.Rate = 6
		sparks.Speed = NumberRange.new(4.5, 8.5)
		sparks.SpreadAngle = Vector2.new(180, 180)
		sparks.LightEmission = 0.90
		sparks.Parent = vfxVol
		entry.WeaponSparkEmitter = sparks

		local bodyLight = Instance.new("PointLight")
		bodyLight.Name = "BossBodyLight"
		bodyLight.Color = Color3.fromRGB(232, 44, 70)
		bodyLight.Range = 18
		bodyLight.Brightness = 1.35
		bodyLight.Shadows = false
		bodyLight.Parent = vfxVol
		entry.BodyLight = bodyLight
	elseif entry.IsBeacon then
		local lampPart = model:FindFirstChild("BeaconLamp")
		local emitterParent = if lampPart and lampPart:IsA("BasePart") then lampPart else root
		local bEm = Instance.new("ParticleEmitter")
		bEm.Name = "BeaconFlameEmitter"
		bEm.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		bEm.EmissionDirection = Enum.NormalId.Top
		bEm.Color = ColorSequence.new(Color3.fromRGB(160, 186, 224), Color3.fromRGB(108, 130, 172))
		bEm.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.22),
			NumberSequenceKeypoint.new(1, 0),
		})
		bEm.Lifetime = NumberRange.new(0.45, 0.90)
		bEm.Rate = 2
		bEm.Speed = NumberRange.new(1.0, 2.2)
		bEm.SpreadAngle = Vector2.new(22, 22)
		bEm.LightEmission = 0.35
		bEm.Parent = emitterParent
		entry.BeaconFlameEmitter = bEm
	elseif entityId == "mob_walker" then
		-- Behind-neck rotating hollow golden eclipse halo for Eclipse Pilgrim
		local floorEntity = PixelAtlasData.Entities["vfx_boss_floor"]
		local envEntity = PixelAtlasData.Entities["env_arena_pack"]
		local haloClip = (floorEntity and floorEntity.Clips["decal_rain_sigil"])
			or (envEntity and envEntity.Clips["glow_pool"])
		if haloClip and #haloClip.Frames > 0 and assets.ready(haloClip.Atlas) then
			local hr = haloClip.Frames[1]
			local haloImg = Instance.new("ImageLabel")
			haloImg.Name = "PilgrimHaloImg"
			haloImg.AnchorPoint = Vector2.new(0.5, 0.5)
			haloImg.Position = UDim2.fromScale(0.5, 0.24)
			haloImg.Size = UDim2.fromScale(0.52, 0.52)
			haloImg.BackgroundTransparency = 1
			haloImg.BorderSizePixel = 0
			haloImg.ResampleMode = Enum.ResamplerMode.Pixelated
			haloImg.ImageRectOffset = Vector2.new(hr[1], hr[2])
			haloImg.ImageRectSize = Vector2.new(hr[3], hr[4])
			haloImg.ImageColor3 = Color3.fromRGB(255, 208, 96)
			haloImg.ImageTransparency = 0.62
			haloImg.ZIndex = 1
			assets.assign(haloImg, haloClip.Atlas)
			haloImg.Parent = bb
			entry.PilgrimHaloImg = haloImg
		end
	end

	entry.PartConn = model.DescendantAdded:Connect(function(inst: Instance)
		if entry.Hidden then
			hidePart(entry, inst)
		end
	end)
	sprites[model] = entry
end

local function spawnGhostClip(
	pos: Vector3,
	entityId: string,
	clipName: string,
	flipX: boolean,
	scaleOverride: number?,
	fpsOverride: number?,
	rotationDeg: number?,
	velocity: Vector3?,
	tintColor: Color3?,
	imageTransparency: number?
)
	if not vfxAnchorFolder or not allClipsReady(entityId) then
		return
	end
	local def = PixelAtlasData.Entities[entityId]
	if not def then
		return
	end
	local clip = def.Clips[clipName]
	if not clip or not assets.ready(clip.Atlas) then
		return
	end

	local cell = clip.CellSize or def.CellSize
	if not cell then
		return
	end
	local dispScale = scaleOverride or getDisplayScale(entityId)
	local fps = fpsOverride or clip.Fps
	local duration = #clip.Frames / math.max(1, fps)

	local anchor = Instance.new("Part")
	anchor.Name = "SpriteGhostAnchor"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = pos
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Parent = vfxAnchorFolder

	local bb = Instance.new("BillboardGui")
	bb.Adornee = anchor
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.ClipsDescendants = false
	bb.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	bb.Parent = anchor

	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ResampleMode = Enum.ResamplerMode.Pixelated

	if rotationDeg ~= nil then
		local pad = 1.45
		local unit = dispScale / PixelAtlasData.Metadata.TargetTexelDensity
		bb.Size = UDim2.fromScale(cell[1] * unit * pad, cell[2] * unit * pad)
		bb.StudsOffset = Vector3.zero
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.Size = UDim2.fromScale(1 / pad, 1 / pad)
		img.Rotation = rotationDeg
	else
		place(bb, def, cell, dispScale, flipX and clip.FlipXAllowed)
		img.Size = UDim2.fromScale(1, 1)
	end
	if tintColor ~= nil then
		img.ImageColor3 = tintColor
	end
	if imageTransparency ~= nil then
		img.ImageTransparency = imageTransparency
	end
	img.Parent = bb

	table.insert(ghosts, {
		Anchor = anchor,
		Billboard = bb,
		Image = img,
		EntityId = entityId,
		ClipName = clipName,
		Elapsed = 0,
		Duration = duration,
		Fps = fps,
		FlipX = flipX,
		LastAtlas = "",
		LastFrame = 0,
		Velocity = velocity,
	})
end

local function watchFolder(folder: Instance)
	local beacons = folder.Name == "VoxelDawnBeacons"
	local function track(child: Instance)
		if not child:IsA("Model") then
			return
		end
		task.spawn(function()
			local root = child.PrimaryPart
				or child:WaitForChild(if beacons then "Pedestal" else "Root", 8)
			local kind = child:GetAttribute("EnemyKind")
			local entityId = if beacons
				then "dawn_beacon"
				elseif typeof(kind) == "string" then KIND_TO_ENTITY[kind]
				else nil
			if entityId and root and root:IsA("BasePart") and child.Parent == folder then
				attachSprite(child, root, entityId)
			end
		end)
	end
	folder.ChildAdded:Connect(track)
	folder.ChildRemoved:Connect(function(child)
		if child:IsA("Model") then
			detachSprite(child)
		end
	end)
	for _, child in ipairs(folder:GetChildren()) do
		track(child)
	end
end

local function clearMobAbilities()
	for id, orb in pairs(activeOrbs) do
		orb.Part:Destroy()
		activeOrbs[id] = nil
	end
	for _, pl in ipairs(activePounceLines) do
		pl.Part:Destroy()
	end
	table.clear(activePounceLines)
end

local function spawnOrbBurst(pos: Vector3, count: number)
	if not vfxAnchorFolder or Workspace:GetAttribute("HideSecondaryVFX") == true then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = pos
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Parent = vfxAnchorFolder
	local em = Instance.new("ParticleEmitter")
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	em.Color = ColorSequence.new(Color3.fromRGB(255, 224, 118), Color3.fromRGB(232, 46, 72))
	em.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.42),
		NumberSequenceKeypoint.new(1, 0),
	})
	em.Lifetime = NumberRange.new(0.18, 0.34)
	em.Speed = NumberRange.new(3.5, 7.5)
	em.SpreadAngle = Vector2.new(180, 180)
	em.LightEmission = 0.85
	em.Rate = 0
	em.Parent = anchor
	em:Emit(count)
	task.delay(0.4, function()
		if anchor.Parent then
			anchor:Destroy()
		end
	end)
end

local function spawnClientOrb(
	id: number,
	origin: Vector3,
	dir: Vector3,
	speed: number,
	maxLife: number
)
	if not vfxAnchorFolder then
		return
	end
	if activeOrbs[id] then
		activeOrbs[id].Part:Destroy()
		activeOrbs[id] = nil
	end
	local orbPart = Instance.new("Part")
	orbPart.Name = `EclipseOrb_{id}`
	orbPart.Shape = Enum.PartType.Ball
	orbPart.Size = Vector3.new(0.95, 0.95, 0.95)
	orbPart.Position = origin
	orbPart.Color = Color3.fromRGB(168, 22, 48)
	orbPart.Material = Enum.Material.Neon
	orbPart.Transparency = 0.15
	orbPart.Anchored = true
	orbPart.CanCollide = false
	orbPart.CanQuery = false
	orbPart.CanTouch = false
	orbPart.CastShadow = false
	orbPart.Parent = vfxAnchorFolder

	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.35, 0)
	a0.Parent = orbPart
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.35, 0)
	a1.Parent = orbPart
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Lifetime = 0.24
	tr.LightEmission = 0.85
	tr.Color = ColorSequence.new(Color3.fromRGB(255, 212, 92), Color3.fromRGB(224, 38, 62))
	tr.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	tr.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0),
	})
	tr.Parent = orbPart

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 96, 86)
	light.Range = 9
	light.Brightness = 0.9
	light.Shadows = false
	light.Parent = orbPart

	local bb = Instance.new("BillboardGui")
	bb.Adornee = orbPart
	bb.Size = UDim2.fromScale(2.6, 2.6)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.Parent = orbPart

	local img = Instance.new("ImageLabel")
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	img.ImageColor3 = Color3.fromRGB(255, 214, 102)
	local burstDef = PixelAtlasData.Entities["vfx_boss_skills"]
	local burstClip = burstDef and burstDef.Clips["vfx_eclipse_burst"]
	if burstClip and #burstClip.Frames >= 3 and assets.ready(burstClip.Atlas) then
		local r = burstClip.Frames[3]
		img.ImageRectOffset = Vector2.new(r[1], r[2])
		img.ImageRectSize = Vector2.new(r[3], r[4])
		assets.assign(img, burstClip.Atlas)
	else
		local envDef = PixelAtlasData.Entities["env_arena_pack"]
		local gClip = envDef and envDef.Clips["glow_pool"]
		if gClip and #gClip.Frames > 0 and assets.ready(gClip.Atlas) then
			local r = gClip.Frames[1]
			img.ImageRectOffset = Vector2.new(r[1], r[2])
			img.ImageRectSize = Vector2.new(r[3], r[4])
			assets.assign(img, gClip.Atlas)
		end
	end
	img.Parent = bb

	activeOrbs[id] = {
		Id = id,
		Part = orbPart,
		Img = img,
		Origin = origin,
		Direction = dir,
		Speed = speed,
		MaxLife = maxLife,
		Elapsed = 0,
	}
end

local function spawnWolfPounceLine(
	origin: Vector3,
	dir: Vector3,
	length: number,
	width: number,
	duration: number
)
	if not vfxAnchorFolder then
		return
	end
	local flatDir = Vector3.new(dir.X, 0, dir.Z)
	if flatDir.Magnitude < 0.01 then
		return
	end
	flatDir = flatDir.Unit
	local len = math.max(1.0, length)
	local laneW = math.max(1.0, width)
	local mid = origin + flatDir * (len * 0.5)
	local part = Instance.new("Part")
	part.Name = "WolfPounceTelegraph"
	part.Size = Vector3.new(laneW, 0.04, len)
	part.CFrame =
		CFrame.lookAt(Vector3.new(mid.X, 1.052, mid.Z), Vector3.new(mid.X, 1.052, mid.Z) + flatDir)
	part.Color = Color3.fromRGB(244, 42, 62)
	part.Material = Enum.Material.Neon
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = vfxAnchorFolder

	local floorDef = PixelAtlasData.Entities["vfx_boss_floor"]
	local laneClip = floorDef and floorDef.Clips["telegraph_charge_lane"]
	local sg = Instance.new("SurfaceGui")
	sg.Name = "WolfPounceGui"
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(96, 256)
	sg.LightInfluence = 0
	sg.Brightness = 1.45
	sg.ZOffset = -112
	sg.AlwaysOnTop = false
	sg.ResetOnSpawn = false
	sg.Adornee = part
	sg.Parent = part

	local border = Instance.new("Frame")
	border.Size = UDim2.fromScale(1, 1)
	border.BackgroundColor3 = Color3.fromRGB(244, 42, 62)
	border.BackgroundTransparency = 0.82
	border.BorderSizePixel = 0
	border.Parent = sg
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(244, 42, 62)
	stroke.Thickness = 2
	stroke.Transparency = 0.14
	stroke.Parent = border

	local laneImg: ImageLabel? = nil
	if laneClip and #laneClip.Frames > 0 and assets.ready(laneClip.Atlas) then
		local r = laneClip.Frames[1]
		local img = Instance.new("ImageLabel")
		img.Size = UDim2.fromScale(1, 1)
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		img.ImageRectOffset = Vector2.new(r[1], r[2])
		img.ImageRectSize = Vector2.new(r[3], r[4])
		img.ImageColor3 = Color3.fromRGB(244, 42, 62)
		img.ImageTransparency = 0.24
		assets.assign(img, laneClip.Atlas)
		img.Parent = sg
		laneImg = img
	else
		part.Transparency = 0.42
	end

	table.insert(activePounceLines, {
		Part = part,
		Image = laneImg,
		Stroke = stroke,
		Elapsed = 0,
		Duration = math.max(0.1, duration),
	})
end

local function spawnWolfAfterimages(origin: Vector3, dir: Vector3)
	if Workspace:GetAttribute("HideSecondaryVFX") == true then
		return
	end
	local flatDir = Vector3.new(dir.X, 0, dir.Z)
	if flatDir.Magnitude < 0.01 then
		return
	end
	flatDir = flatDir.Unit
	local flipX = flatDir.X < -0.05
	spawnOrbBurst(Vector3.new(origin.X, 1.4, origin.Z), 4)
	spawnGhostClip(
		Vector3.new(origin.X, 1.0, origin.Z) + flatDir * 1.8,
		"mob_runner",
		"attack",
		flipX,
		nil,
		28,
		nil,
		nil,
		Color3.fromRGB(168, 124, 148),
		0.62
	)
	task.delay(0.06, function()
		if Workspace:GetAttribute("HideSecondaryVFX") == true then
			return
		end
		spawnGhostClip(
			Vector3.new(origin.X, 1.5, origin.Z) + flatDir * 3.8,
			"vfx_boss_skills",
			"vfx_crimson_cleave",
			flipX,
			0.82,
			24,
			nil,
			nil,
			Color3.fromRGB(232, 92, 108),
			0.26
		)
	end)
end

local lastMobTick = -1
local function stepSprites(dt: number)
	local profile = Quality.current()
	local tickId = math.floor(os.clock() * profile.mob)
	local refresh = profile.name == "High" or lastMobTick ~= tickId
	lastMobTick = tickId
	local hideSecondaryVfx = profile.name == "Low"
		or Workspace:GetAttribute("HideSecondaryVFX") == true
	local now = Workspace:GetServerTimeNow()
	local reduceFlashes = localPlayer:GetAttribute("ReduceFlashes") ~= false

	for model, entry in pairs(sprites) do
		if not model.Parent or not entry.Root.Parent then
			detachSprite(model)
			continue
		end

		local targetPos = entry.Root.Position
		local jump = (targetPos - entry.VisualPos).Magnitude
		if jump > 12 or entry.IsBeacon then
			entry.VisualPos = targetPos
		else
			local dampRate = if entry.IsBoss and bossState.ActionClip == "Charge"
				then 40
				elseif entry.IsBoss then 22
				else 26
			local alpha = 1 - math.exp(-dampRate * math.min(dt, 0.1))
			entry.VisualPos = entry.VisualPos:Lerp(targetPos, alpha)
		end
		entry.VisualAnchor.Position = entry.VisualPos
		entry.Billboard.StudsOffsetWorldSpace = Vector3.new(0, 1.15 - entry.VisualPos.Y, 0.25)

		local pos = entry.VisualPos
		if entry.ShadowPart then
			entry.ShadowPart.CFrame = CFrame.new(pos.X + 0.40, 1.018, pos.Z + 0.32)
		end
		local delta = Vector3.new(targetPos.X - entry.LastPos.X, 0, targetPos.Z - entry.LastPos.Z)
		if delta.Magnitude > 0.03 then
			entry.MovingUntil = now + 0.14
		end
		local moving = now < entry.MovingUntil
		if entry.IsBoss and bossState.ForcedFlip ~= nil then
			entry.LastFlip = bossState.ForcedFlip
		elseif math.abs(delta.X) > 0.06 then
			entry.LastFlip = delta.X < 0
		end
		entry.LastPos = targetPos
		entry.AnimTime += dt
		if delta.Magnitude > 0.01 then
			entry.WalkDist += delta.Magnitude
		end

		local clipName = "idle"
		local frameIdx1 = 1
		local targetNudgeX = 0.0

		if entry.IsBoss then
			bossState.LastPos = pos
			bossState.LastFlip = entry.LastFlip
			local isP2 = bossState.Phase == 2
			local targetPhase = if isP2 then 2 else 1
			local bossClips = PixelAtlasData.Entities[entry.EntityId].Clips

			-- Boss Eclipse Aura ring tracks Boss feet & shifts crimson -> molten gold in Phase 2
			local inSkillAction = bossState.ActionClip == "Slam"
				or bossState.ActionClip == "Charge"
				or bossState.ActionClip == "Rain"
				or bossState.ActionClip == "PhaseShift"

			if entry.AuraPart then
				entry.AuraPart.CFrame = CFrame.new(pos.X, 1.038, pos.Z)
				local pulse = 1 + math.sin(now * (if isP2 then 4.2 else 2.2)) * 0.04
				local sz = (if isP2 then 14.5 else 12.0) * pulse
				entry.AuraPart.Size = Vector3.new(sz, 0.03, sz)
				local sg = entry.AuraPart:FindFirstChildOfClass("SurfaceGui")
				if sg then
					sg.Enabled = not hideSecondaryVfx
				end
			end
			if entry.AuraSealImg then
				entry.AuraSealImg.Rotation = (now * (if isP2 then 30 else 12)) % 360
			end
			if entry.AuraPhase ~= targetPhase then
				entry.AuraPhase = targetPhase
				if entry.AuraGlowImg then
					entry.AuraGlowImg.ImageColor3 = if isP2
						then Color3.fromRGB(255, 194, 72)
						else Color3.fromRGB(196, 146, 56)
					entry.AuraGlowImg.ImageTransparency = if isP2 then 0.42 else 0.62
				end
				if entry.AuraSealImg then
					entry.AuraSealImg.ImageColor3 = if isP2
						then Color3.fromRGB(255, 232, 138)
						else Color3.fromRGB(232, 186, 92)
					entry.AuraSealImg.ImageTransparency = if isP2 then 0.30 else 0.50
				end
			end

			-- Volumetric on-body VFX suite follows Boss torso (restraint: quiet P1 idle, explosive skills/P2)
			if entry.BossVfxVolume then
				entry.BossVfxVolume.Position = Vector3.new(pos.X, 4.2, pos.Z)
			end
			if entry.BodyGlowImg then
				local showGlow = not hideSecondaryVfx
				entry.BodyGlowImg.Visible = showGlow
				if showGlow then
					local gPulse = 1 + math.sin(now * (if isP2 then 4.2 else 2.8)) * 0.06
					local gBoost = if inSkillAction then 1.14 else 1.0
					entry.BodyGlowImg.Position = UDim2.fromScale(0.5, 0.24)
					entry.BodyGlowImg.Size =
						UDim2.fromScale(0.92 * gPulse * gBoost, 0.92 * gPulse * gBoost)
					entry.BodyGlowImg.ImageColor3 = if isP2
						then Color3.fromRGB(255, 224, 112)
						else Color3.fromRGB(255, 198, 76)
					local baseTrans = if inSkillAction or isP2 then 0.40 else 0.56
					if reduceFlashes then
						baseTrans += 0.08
					end
					entry.BodyGlowImg.ImageTransparency = math.clamp(baseTrans, 0.32, 0.80)
				end
			end
			if entry.BodySigilImg then
				local showOuter = (not hideSecondaryVfx) and (inSkillAction or isP2)
				entry.BodySigilImg.Visible = showOuter
				if showOuter then
					local rotSpeed = if inSkillAction then 92 elseif isP2 then 54 else 28
					entry.BodySigilImg.Rotation = (now * rotSpeed) % 360
					local sPulse = 1 + math.sin(now * (if inSkillAction then 5.5 else 2.8)) * 0.05
					entry.BodySigilImg.Position = UDim2.fromScale(0.5, 0.26)
					entry.BodySigilImg.Size = UDim2.fromScale(0.88 * sPulse, 0.88 * sPulse)
					entry.BodySigilImg.ImageColor3 = Color3.fromRGB(255, 206, 86)
					local sTrans = if inSkillAction then 0.36 else 0.46
					if reduceFlashes then
						sTrans += 0.12
					end
					entry.BodySigilImg.ImageTransparency = math.clamp(sTrans, 0.30, 0.85)
				end
			end
			if entry.BodySigilInnerImg then
				local showInner = not hideSecondaryVfx
				entry.BodySigilInnerImg.Visible = showInner
				if showInner then
					entry.BodySigilInnerImg.Rotation = (
						-now * (if inSkillAction then 125 elseif isP2 then 76 else 32)
					) % 360
					local iPulse = 1 + math.sin(now * 3.4 + 1.1) * 0.05
					local iScale = (if inSkillAction or isP2 then 0.78 else 0.68) * iPulse
					entry.BodySigilInnerImg.Position = UDim2.fromScale(0.5, 0.24)
					entry.BodySigilInnerImg.Size = UDim2.fromScale(iScale, iScale)
					entry.BodySigilInnerImg.ImageColor3 = if isP2
						then Color3.fromRGB(255, 238, 152)
						else Color3.fromRGB(255, 222, 118)
					local baseIT = if isP2 then 0.16 else 0.22
					entry.BodySigilInnerImg.ImageTransparency = if reduceFlashes
						then math.min(0.45, baseIT + 0.08)
						else baseIT
				end
			end

			-- Orbiting Eclipse Rune Shards (2 subtle gold in P1, 3 in P2)
			local activeShardCount = if isP2 then 3 else 2
			local shardSpeed = if inSkillAction then 4.8 elseif isP2 then 2.8 else 1.6
			local radMult = if bossState.ActionClip == "PhaseShift"
				then 1.24
				elseif bossState.ActionClip == "Slam" or bossState.ActionClip == "Charge" then 0.78
				else 1.0
			local shardCol = Color3.fromRGB(255, 208, 86)
			for si, shard in ipairs(entry.OrbitShards) do
				local showShard = not hideSecondaryVfx and si <= activeShardCount
				local tr = shard:FindFirstChildOfClass("Trail")
				local sbb = shard:FindFirstChild("ShardGlowBB")
				if showShard then
					local ang = now * shardSpeed + (si - 1) * (math.pi * 2 / activeShardCount)
					local ox = math.cos(ang) * 5.2 * radMult
					local oz = math.sin(ang) * 2.4 * radMult
					local oy = 4.4 + math.sin(ang * 2) * 0.9
					shard.Size = Vector3.new(0.38, 0.38, 0.38)
					shard.Position = Vector3.new(pos.X + ox, oy, pos.Z + oz)
					shard.Color = shardCol
					shard.Transparency = if reduceFlashes then 0.48 else 0.34
					if tr then
						tr.Enabled = true
						tr.Lifetime = 0.14
						tr.Color = ColorSequence.new(
							Color3.fromRGB(255, 232, 128),
							Color3.fromRGB(218, 164, 58)
						)
					end
					if sbb and sbb:IsA("BillboardGui") then
						sbb.Enabled = true
						local sg = sbb:FindFirstChild("Glow")
						if sg and sg:IsA("ImageLabel") then
							sg.ImageColor3 = shardCol
							sg.ImageTransparency = if reduceFlashes then 0.56 else 0.42
						end
					end
				else
					shard.Transparency = 1
					if tr then
						tr.Enabled = false
					end
					if sbb and sbb:IsA("BillboardGui") then
						sbb.Enabled = false
					end
				end
			end
			if entry.BodyFrontImg then
				if inSkillAction and not hideSecondaryVfx then
					local act = bossState.ActionClip
					local elapsed = now - bossState.ActionStartedAt
					local windupDur = math.max(0.05, bossState.ActionDuration)
					local frontDef = PixelAtlasData.Entities["vfx_boss_skills"]
					local frontClip = frontDef and frontDef.Clips["vfx_eclipse_burst"]
					local frontCount = if frontClip then #frontClip.Frames else 0
					if frontCount > 0 then
						local showFront = true
						local fIdx = 1
						local fScale = 0.75
						local fPos = UDim2.fromScale(0.5, 0.50)
						local fTrans = if reduceFlashes then 0.36 else 0.20
						local fColor = if isP2
							then Color3.fromRGB(255, 230, 128)
							else Color3.fromRGB(255, 138, 108)
						if act == "Slam" then
							if elapsed < windupDur then
								local u = math.clamp(elapsed / windupDur, 0, 1)
								fIdx = math.clamp(math.floor(u * 4) + 1, 1, frontCount)
								fScale = 1.05 - 0.57 * u
								fTrans = (if reduceFlashes then 0.48 else 0.30) - u * 0.14
							elseif elapsed < windupDur + 0.32 then
								local u = math.clamp((elapsed - windupDur) / 0.32, 0, 1)
								fIdx = math.clamp(4 + math.floor(u * 4) + 1, 1, frontCount)
								fScale = 0.58 + u * 0.72
								fTrans = (if reduceFlashes then 0.32 else 0.16) + u * 0.78
							else
								showFront = false
							end
						elseif act == "Charge" then
							if elapsed < windupDur + bossState.ChargeDuration then
								fIdx = 2 + (math.floor(elapsed * 14) % 4)
								fScale = 0.65 + math.sin(elapsed * 18) * 0.10 + 0.10
								fTrans = if reduceFlashes then 0.38 else 0.22
							elseif elapsed < windupDur + bossState.ChargeDuration + 0.30 then
								local u = (elapsed - windupDur - bossState.ChargeDuration) / 0.30
								fIdx = math.clamp(5 + math.floor(u * 3) + 1, 1, frontCount)
								fScale = 0.75 + u * 0.25
								fTrans = (if reduceFlashes then 0.42 else 0.28) + u * 0.72
							else
								showFront = false
							end
						elseif act == "Rain" then
							fPos = UDim2.fromScale(if entry.LastFlip then 0.34 else 0.66, 0.30)
							if now < bossState.RainChannelEndsAt then
								fIdx = 1 + (math.floor(elapsed * 10) % 5)
								fScale = 0.62 + math.sin(elapsed * 10) * 0.08
								fTrans = if reduceFlashes then 0.36 else 0.20
							elseif now < bossState.RainChannelEndsAt + 0.28 then
								local u = (now - bossState.RainChannelEndsAt) / 0.28
								fIdx = math.clamp(5 + math.floor(u * 3) + 1, 1, frontCount)
								fScale = 0.68 + u * 0.22
								fTrans = (if reduceFlashes then 0.38 else 0.24) + u * 0.76
							else
								showFront = false
							end
						elseif act == "PhaseShift" then
							local u = math.clamp(elapsed / (windupDur + 0.25), 0, 1)
							fIdx = math.clamp(math.floor(u * frontCount) + 1, 1, frontCount)
							fScale = 0.55 + u * 0.80
							fColor = Color3.fromRGB(255, 232, 128)
							fTrans = (if reduceFlashes then 0.34 else 0.16) + u * 0.45
						end
						if showFront then
							entry.BodyFrontImg.Visible = true
							entry.BodyFrontImg.Position = fPos
							entry.BodyFrontImg.Size = UDim2.fromScale(fScale, fScale)
							entry.BodyFrontImg.ImageColor3 = fColor
							entry.BodyFrontImg.ImageTransparency =
								math.clamp(fTrans, if reduceFlashes then 0.32 else 0.16, 1)
							local fAtlas, _, appliedF = applyFrame(
								entry.BodyFrontImg,
								"vfx_boss_skills",
								"vfx_eclipse_burst",
								fIdx,
								false,
								entry.BodyFrontLastAtlas,
								"vfx_eclipse_burst",
								entry.BodyFrontLastFrame,
								false
							)
							entry.BodyFrontLastAtlas = fAtlas
							entry.BodyFrontLastFrame = appliedF
						else
							entry.BodyFrontImg.Visible = false
						end
					else
						entry.BodyFrontImg.Visible = false
					end
				else
					entry.BodyFrontImg.Visible = false
				end
			end

			if entry.Phase2Emitter then
				entry.Phase2Emitter.Enabled = not hideSecondaryVfx
				local baseEmRate = if isP2 then 24 else 12
				entry.Phase2Emitter.Rate = baseEmRate + (if inSkillAction then 18 else 0)
				entry.Phase2Emitter.LightEmission = if reduceFlashes then 0.45 else 0.72
				entry.Phase2Emitter.Color = if isP2
					then ColorSequence.new(
						Color3.fromRGB(255, 232, 118),
						Color3.fromRGB(255, 162, 62)
					)
					else ColorSequence.new(
						Color3.fromRGB(255, 208, 92),
						Color3.fromRGB(224, 138, 56)
					)
			end
			if entry.DarkWispEmitter then
				entry.DarkWispEmitter.Enabled = not hideSecondaryVfx
				entry.DarkWispEmitter.Rate = (if isP2 then 9 else 5)
					+ (if inSkillAction then 6 else 0)
				entry.DarkWispEmitter.Color = if isP2
					then ColorSequence.new(Color3.fromRGB(48, 22, 18), Color3.fromRGB(168, 92, 34))
					else ColorSequence.new(
						Color3.fromRGB(28, 14, 32),
						Color3.fromRGB(98, 26, 48)
					)
			end
			if entry.WeaponSparkEmitter then
				entry.WeaponSparkEmitter.Enabled = not hideSecondaryVfx
				local sparkRate = if inSkillAction
					then (if isP2 then 46 else 30)
					else (if isP2 then 22 else 6)
				entry.WeaponSparkEmitter.Rate = if reduceFlashes
					then math.floor(sparkRate * 0.7)
					else sparkRate
				entry.WeaponSparkEmitter.LightEmission = if reduceFlashes then 0.58 else 0.90
			end
			if entry.BodyLight then
				entry.BodyLight.Enabled = not hideSecondaryVfx
				entry.BodyLight.Color = if isP2
					then Color3.fromRGB(255, 170, 50)
					else Color3.fromRGB(232, 44, 70)
				entry.BodyLight.Range = if isP2 then 24 else 18
				local bBright = if isP2 then 2.05 else 1.35
				if inSkillAction then
					bBright += 0.35
				end
				if reduceFlashes then
					bBright *= 0.75
				end
				entry.BodyLight.Brightness = bBright
			end

			-- Preserve baked gothic Phase 2 palette; subtle bright surge only on Slam/Charge impacts
			local surging = (
				bossState.ActionClip == "Slam"
				and (now - bossState.ActionStartedAt) >= bossState.ActionDuration
				and (now - bossState.ActionStartedAt) < bossState.ActionDuration + 0.22
			)
				or (
					bossState.ActionClip == "Charge"
					and (now - bossState.ActionStartedAt) >= bossState.ActionDuration
					and (now - bossState.ActionStartedAt)
						< bossState.ActionDuration + bossState.ChargeDuration
				)
			if surging and not reduceFlashes then
				entry.Image.ImageColor3 = Color3.fromRGB(255, 240, 206)
			else
				entry.Image.ImageColor3 = Color3.new(1, 1, 1)
			end

			-- Boss-sprite-only micro-hitstop (never pauses input, camera, server, or telegraphs)
			if now < bossState.HitstopUntil and bossState.HitstopClip ~= "" then
				clipName = bossState.HitstopClip
				frameIdx1 = bossState.HitstopFrame
			elseif bossState.IntroActive and now < bossState.IntroEndsAt then
				local dur = math.max(0.001, bossState.IntroEndsAt - bossState.IntroStartedAt)
				local p = math.clamp((now - bossState.IntroStartedAt) / dur, 0, 1)
				local introClip = bossClips["intro"]
				if introClip and #introClip.Frames > 0 then
					clipName = "intro"
					frameIdx1 =
						math.clamp(math.floor(p * #introClip.Frames) + 1, 1, #introClip.Frames)
				else
					clipName = getBossIdleClip(bossClips, false)
					local idleClip = bossClips[clipName]
					frameIdx1 = if idleClip
						then (math.floor(entry.AnimTime * idleClip.Fps) % #idleClip.Frames) + 1
						else 1
				end
			elseif bossState.ActionClip == "PhaseShift" then
				local elapsed = now - bossState.ActionStartedAt
				local psClip = bossClips["phase_shift"]
				local totalDur = math.max(0.05, bossState.ActionDuration) + 0.25
				if elapsed < totalDur and psClip and #psClip.Frames > 0 then
					clipName = "phase_shift"
					local u = math.clamp(elapsed / totalDur, 0, 0.999)
					frameIdx1 = math.clamp(math.floor(u * #psClip.Frames) + 1, 1, #psClip.Frames)
				else
					bossState.ActionClip = nil
					bossState.ForcedFlip = nil
					clipName = getBossIdleClip(bossClips, isP2)
					local idleClip = bossClips[clipName]
					frameIdx1 = if idleClip
						then (math.floor(entry.AnimTime * idleClip.Fps) % #idleClip.Frames) + 1
						else 1
				end
			elseif bossState.ActionClip == "Charge" then
				local chargeClip = bossClips["charge_windup"]
				local elapsed = now - bossState.ActionStartedAt
				local windupDur = math.max(0.05, bossState.ActionDuration)
				local dashDur = math.max(0.05, bossState.ChargeDuration)
				local recoverDur = 0.55
				if chargeClip and #chargeClip.Frames >= 12 then
					clipName = "charge_windup"
					if elapsed < windupDur then
						local u = math.clamp(elapsed / windupDur, 0, 1)
						frameIdx1 = evalTimedCurve(u, CHARGE_WINDUP_CURVE)
						if frameIdx1 >= 3 then
							targetNudgeX = if entry.LastFlip then 0.42 else -0.42
						end
					elseif elapsed < windupDur + dashDur then
						-- F5..F8 smooth 4-frame blazing dash wake loop (20 fps)
						frameIdx1 = 5 + (math.floor((elapsed - windupDur) * 20) % 4)
						targetNudgeX = if entry.LastFlip then -0.25 else 0.25
					elseif elapsed < windupDur + dashDur + recoverDur then
						local u = math.clamp((elapsed - windupDur - dashDur) / recoverDur, 0, 1)
						frameIdx1 = evalTimedCurve(u, CHARGE_RECOVER_CURVE)
						if frameIdx1 <= 10 then
							targetNudgeX = if entry.LastFlip then -0.35 else 0.35
						end
					else
						bossState.ActionClip = nil
						bossState.ForcedFlip = nil
						clipName = getBossIdleClip(bossClips, isP2)
						local idleClip = bossClips[clipName]
						frameIdx1 = if idleClip
							then (math.floor(entry.AnimTime * idleClip.Fps) % #idleClip.Frames) + 1
							else 1
					end
				else
					bossState.ActionClip = nil
					bossState.ForcedFlip = nil
					clipName = getBossIdleClip(bossClips, isP2)
					local idleClip = bossClips[clipName]
					frameIdx1 = if idleClip
						then (math.floor(entry.AnimTime * idleClip.Fps) % #idleClip.Frames) + 1
						else 1
				end
			elseif bossState.ActionClip == "Rain" then
				local rainClip = bossClips["rain_windup"]
				local elapsed = now - bossState.ActionStartedAt
				local windupDur = math.max(0.05, bossState.ActionDuration)
				local recoverDur = 0.35
				if rainClip and #rainClip.Frames >= 12 then
					clipName = "rain_windup"
					if elapsed < windupDur then
						local u = math.clamp(elapsed / windupDur, 0, 1)
						frameIdx1 = evalTimedCurve(u, RAIN_WINDUP_CURVE)
					elseif now < bossState.RainChannelEndsAt then
						-- F6..F9 smooth 4-frame halo-shatter channeling loop (12 fps)
						frameIdx1 = 6 + (math.floor((elapsed - windupDur) * 12) % 4)
					elseif now < bossState.RainChannelEndsAt + recoverDur then
						local u =
							math.clamp((now - bossState.RainChannelEndsAt) / recoverDur, 0, 0.999)
						frameIdx1 = 10 + math.clamp(math.floor(u * 3), 0, 2)
					else
						bossState.ActionClip = nil
						bossState.ForcedFlip = nil
						clipName = getBossIdleClip(bossClips, isP2)
						local idleClip = bossClips[clipName]
						frameIdx1 = if idleClip
							then (math.floor(entry.AnimTime * idleClip.Fps) % #idleClip.Frames) + 1
							else 1
					end
				else
					bossState.ActionClip = nil
					bossState.ForcedFlip = nil
					clipName = getBossIdleClip(bossClips, isP2)
					local idleClip = bossClips[clipName]
					frameIdx1 = if idleClip
						then (math.floor(entry.AnimTime * idleClip.Fps) % #idleClip.Frames) + 1
						else 1
				end
			elseif bossState.ActionClip == "Slam" then
				local slamClip = bossClips["slam"]
				local elapsed = now - bossState.ActionStartedAt
				local windupDur = math.max(0.05, bossState.ActionDuration)
				if slamClip and #slamClip.Frames >= 14 then
					clipName = "slam"
					if elapsed < windupDur then
						local u = math.clamp(elapsed / windupDur, 0, 1)
						frameIdx1 = evalTimedCurve(u, SLAM_WINDUP_CURVE)
						if frameIdx1 >= 5 then
							targetNudgeX = if entry.LastFlip then 0.30 else -0.30
						end
					else
						local after = elapsed - windupDur
						if after < 0.8 then
							local u = math.clamp(after / 0.8, 0, 1)
							frameIdx1 = evalTimedCurve(u, SLAM_RECOVERY_CURVE)
							if reduceFlashes and frameIdx1 == 7 then
								frameIdx1 = 8
							end
							if frameIdx1 >= 7 and frameIdx1 <= 9 then
								targetNudgeX = if entry.LastFlip then -0.55 else 0.55
							end
						else
							bossState.ActionClip = nil
							bossState.ForcedFlip = nil
							clipName = getBossIdleClip(bossClips, isP2)
							local idleClip = bossClips[clipName]
							frameIdx1 = if idleClip
								then (math.floor(entry.AnimTime * idleClip.Fps) % #idleClip.Frames) + 1
								else 1
						end
					end
				else
					bossState.ActionClip = nil
					bossState.ForcedFlip = nil
					clipName = getBossIdleClip(bossClips, isP2)
					local idleClip = bossClips[clipName]
					frameIdx1 = if idleClip
						then (math.floor(entry.AnimTime * idleClip.Fps) % #idleClip.Frames) + 1
						else 1
				end
			else
				clipName = if moving and bossClips["run"]
					then "run"
					else getBossIdleClip(bossClips, isP2)
				local clip = bossClips[clipName]
				if clip then
					if clipName == "run" then
						local cycleStuds = 16.0
						local norm = (entry.WalkDist / cycleStuds) % 1
						frameIdx1 = math.clamp(math.floor(norm * #clip.Frames) + 1, 1, #clip.Frames)
						if
							(frameIdx1 == 1 or frameIdx1 == 5)
							and frameIdx1 ~= entry.LastBossStepFrame
							and not hideSecondaryVfx
							and entry.StompEmitter
						then
							entry.StompEmitter:Emit(if reduceFlashes then 4 else 7)
						end
						entry.LastBossStepFrame = frameIdx1
					else
						entry.LastBossStepFrame = 0
						frameIdx1 = (math.floor(entry.AnimTime * clip.Fps) % #clip.Frames) + 1
					end
				end
			end
			if clipName ~= "run" then
				entry.LastBossStepFrame = 0
			end

			-- Dynamic scythe flame & glow tracking matched to exact Boss pose/frame
			local showScytheFx = not hideSecondaryVfx
			local sxNorm, syNorm, scWx, scWy = 0.81, 0.36, 4.2, 5.6
			if clipName == "intro" or clipName == "death" then
				showScytheFx = false
			elseif clipName == "slam" then
				if frameIdx1 <= 4 then
					sxNorm, syNorm, scWx, scWy = 0.76, 0.22, 3.2, 7.4
				elseif frameIdx1 == 5 or frameIdx1 == 6 then
					sxNorm, syNorm, scWx, scWy = 0.48, 0.16, 0.0, 8.4
				elseif frameIdx1 == 7 or frameIdx1 == 8 then
					sxNorm, syNorm, scWx, scWy = 0.78, 0.54, 3.8, 3.8
				elseif frameIdx1 >= 9 and frameIdx1 <= 11 then
					sxNorm, syNorm, scWx, scWy = 0.76, 0.78, 3.6, 1.8
				else
					sxNorm, syNorm, scWx, scWy = 0.80, 0.42, 4.0, 5.0
				end
			elseif clipName == "charge_windup" then
				sxNorm, syNorm, scWx, scWy = 0.78, 0.54, 3.8, 3.8
			elseif clipName == "rain_windup" then
				if frameIdx1 == 2 or frameIdx1 == 3 or frameIdx1 == 11 then
					sxNorm, syNorm, scWx, scWy = 0.74, 0.76, 3.2, 2.0
				else
					sxNorm, syNorm, scWx, scWy = 0.80, 0.26, 4.0, 6.8
				end
			end
			if entry.LastFlip then
				sxNorm = 1 - sxNorm
				scWx = -scWx
			end
			if entry.ScytheFlamePart then
				entry.ScytheFlamePart.Position = Vector3.new(pos.X + scWx, scWy, pos.Z + 0.35)
			end
			if entry.ScytheFlameEmitter then
				entry.ScytheFlameEmitter.Enabled = showScytheFx
				local sfBase = (if isP2 then 42 else 28) + (if inSkillAction then 16 else 0)
				entry.ScytheFlameEmitter.Rate =
					math.floor(sfBase * (if reduceFlashes then 0.8 else 1.0))
				entry.ScytheFlameEmitter.LightEmission = if reduceFlashes then 0.68 else 0.85
			end
			if entry.ScytheGlowImg then
				entry.ScytheGlowImg.Visible = showScytheFx
				if showScytheFx then
					entry.ScytheGlowImg.Position = UDim2.fromScale(sxNorm, syNorm)
					local fPulse = 1 + math.sin(now * 9.5) * 0.10
					local fBoost = if inSkillAction then 1.15 else 1.0
					entry.ScytheGlowImg.Size =
						UDim2.fromScale(0.32 * fPulse * fBoost, 0.38 * fPulse * fBoost)
					entry.ScytheGlowImg.ImageColor3 = if isP2
						then Color3.fromRGB(255, 214, 92)
						else Color3.fromRGB(255, 174, 58)
					local gT = (if inSkillAction then 0.32 else 0.44)
						+ (if reduceFlashes then 0.10 else 0)
					entry.ScytheGlowImg.ImageTransparency = math.clamp(gT, 0.24, 0.78)
				end
			end
		elseif entry.IsBeacon then
			local active = model:GetAttribute("BeaconActive") == true
			if active and not entry.BeaconActivated then
				entry.BeaconActivated = true
				entry.AnimTime = 0
			end
			entry.Image.ImageColor3 = if entry.BeaconActivated
				then Color3.new(1, 1, 1)
				else Color3.fromRGB(145, 155, 175)
			if entry.BeaconFlameEmitter then
				if entry.BeaconActivated then
					entry.BeaconFlameEmitter.Rate = if reduceFlashes then 6 else 12
					entry.BeaconFlameEmitter.Color = ColorSequence.new(
						Color3.fromRGB(255, 226, 122),
						Color3.fromRGB(255, 152, 56)
					)
					entry.BeaconFlameEmitter.Size = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.38),
						NumberSequenceKeypoint.new(1, 0),
					})
					entry.BeaconFlameEmitter.Speed = NumberRange.new(1.8, 3.6)
					entry.BeaconFlameEmitter.LightEmission = if reduceFlashes then 0.45 else 0.85
				else
					entry.BeaconFlameEmitter.Rate = 2
					entry.BeaconFlameEmitter.Color = ColorSequence.new(
						Color3.fromRGB(160, 186, 224),
						Color3.fromRGB(108, 130, 172)
					)
					entry.BeaconFlameEmitter.Size = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.22),
						NumberSequenceKeypoint.new(1, 0),
					})
					entry.BeaconFlameEmitter.Speed = NumberRange.new(1.0, 2.2)
					entry.BeaconFlameEmitter.LightEmission = 0.35
				end
			end
			clipName = if entry.BeaconActivated then "activate" else "idle"
			local clip = PixelAtlasData.Entities[entry.EntityId].Clips[clipName]
			if clip then
				if clip.Loop then
					frameIdx1 = (math.floor(entry.AnimTime * clip.Fps) % #clip.Frames) + 1
				else
					frameIdx1 =
						math.clamp(math.floor(entry.AnimTime * clip.Fps) + 1, 1, #clip.Frames)
				end
			end
		else
			local clips = PixelAtlasData.Entities[entry.EntityId].Clips
			local hp = model:GetAttribute("HP") or entry.LastHP
			if hp < entry.LastHP then
				entry.HitUntil = now + 0.18
				entry.HitFlashUntil = now + 0.08
				-- Throttled lightweight hit sparks so 50+ mobs stay silky smooth
				if not hideSecondaryVfx and vfxAnchorFolder and (now - lastMobSparkAt) >= 0.05 then
					lastMobSparkAt = now
					local spAnchor = Instance.new("Part")
					spAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
					spAnchor.Position = Vector3.new(pos.X, 2.3, pos.Z)
					spAnchor.Transparency = 1
					spAnchor.Anchored = true
					spAnchor.CanCollide = false
					spAnchor.CanQuery = false
					spAnchor.CanTouch = false
					spAnchor.CastShadow = false
					spAnchor.Parent = vfxAnchorFolder
					local sem = Instance.new("ParticleEmitter")
					sem.Texture = "rbxasset://textures/particles/sparkles_main.dds"
					sem.Color = if entry.EntityId == "mob_runner"
						then ColorSequence.new(
							Color3.fromRGB(255, 240, 224),
							Color3.fromRGB(232, 58, 82)
						)
						else ColorSequence.new(
							Color3.fromRGB(255, 232, 162),
							Color3.fromRGB(232, 152, 58)
						)
					sem.Size = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.36),
						NumberSequenceKeypoint.new(1, 0),
					})
					sem.Lifetime = NumberRange.new(0.16, 0.30)
					sem.Speed = NumberRange.new(3.5, 7.0)
					sem.SpreadAngle = Vector2.new(180, 180)
					sem.LightEmission = if reduceFlashes then 0.45 else 0.80
					sem.Rate = 0
					sem.Parent = spAnchor
					sem:Emit(4)
					task.delay(0.36, function()
						if spAnchor.Parent then
							spAnchor:Destroy()
						end
					end)
				end
			end
			entry.LastHP = hp
			-- Crisp white-warm hit-flash tint returning cleanly to normal
			local castStarted = model:GetAttribute("CastStartedAt")
			local castDur = model:GetAttribute("CastDuration")
			local isCasting = entry.EntityId == "mob_walker"
				and typeof(castStarted) == "number"
				and typeof(castDur) == "number"
				and castDur > 0
				and now >= castStarted
				and now < castStarted + castDur
			local pounceStarted = model:GetAttribute("PounceStartedAt")
			local pounceDur = model:GetAttribute("PounceDuration")
			local isPouncingWindup = entry.EntityId == "mob_runner"
				and typeof(pounceStarted) == "number"
				and typeof(pounceDur) == "number"
				and pounceDur > 0
				and now >= pounceStarted
				and now < pounceStarted + pounceDur

			if now < entry.HitFlashUntil then
				entry.Image.ImageColor3 = if reduceFlashes
					then Color3.fromRGB(235, 212, 204)
					else Color3.fromRGB(255, 224, 206)
			elseif isCasting and not reduceFlashes then
				entry.Image.ImageColor3 = Color3.fromRGB(255, 224, 168)
			elseif isPouncingWindup and not reduceFlashes then
				entry.Image.ImageColor3 = Color3.fromRGB(255, 196, 196)
			else
				entry.Image.ImageColor3 = Color3.new(1, 1, 1)
			end
			if entry.PilgrimHaloImg then
				entry.PilgrimHaloImg.Visible = not hideSecondaryVfx
				if not hideSecondaryVfx then
					local hRotSpeed = if isCasting then 92 else 18
					entry.PilgrimHaloImg.Rotation = (now * hRotSpeed + entry.BobPhase * 57.2958)
						% 360
					local hPulse = 1 + math.sin(now * 3.0 + entry.BobPhase) * 0.05
					local hScale = 0.52 * hPulse * (if isCasting then 1.15 else 1.0)
					entry.PilgrimHaloImg.Size = UDim2.fromScale(hScale, hScale)
					entry.PilgrimHaloImg.ImageColor3 = if isCasting
						then Color3.fromRGB(255, 182, 72)
						else Color3.fromRGB(255, 208, 96)
					entry.PilgrimHaloImg.ImageTransparency = if isCasting
						then (if reduceFlashes then 0.42 else 0.32)
						else (if reduceFlashes then 0.70 else 0.62)
				end
			end
			local elapsed = now - (model:GetAttribute("MeleeAt") or -math.huge)
			if now < entry.HitUntil then
				clipName = "hit"
				targetNudgeX = if entry.LastFlip then 0.35 else -0.35
				frameIdx1 = math.clamp(
					1 + math.floor((1 - (entry.HitUntil - now) / 0.18) * #clips.hit.Frames),
					1,
					#clips.hit.Frames
				)
			elseif
				isCasting
				and typeof(castStarted) == "number"
				and typeof(castDur) == "number"
			then
				clipName = "attack"
				local u = math.clamp((now - castStarted) / castDur, 0, 1)
				targetNudgeX = if entry.LastFlip then 0.25 else -0.25
				frameIdx1 = math.clamp(1 + math.floor(u * 4), 1, math.min(4, #clips.attack.Frames))
			elseif
				isPouncingWindup
				and typeof(pounceStarted) == "number"
				and typeof(pounceDur) == "number"
			then
				clipName = "attack"
				local u = math.clamp((now - pounceStarted) / pounceDur, 0, 1)
				targetNudgeX = if entry.LastFlip then 0.32 else -0.32
				frameIdx1 = math.clamp(1 + math.floor(u * 3), 1, math.min(3, #clips.attack.Frames))
			elseif entry.EntityId == "mob_walker" and elapsed >= 0 and elapsed < 0.54 then
				clipName = "attack"
				local u = math.clamp(elapsed / 0.54, 0, 0.999)
				if u < 0.35 then
					targetNudgeX = if entry.LastFlip then -0.42 else 0.42
				end
				local total = #clips.attack.Frames
				local startIdx = math.min(5, total)
				frameIdx1 =
					math.clamp(startIdx + math.floor(u * (total - startIdx + 1)), startIdx, total)
			elseif entry.EntityId == "mob_runner" and elapsed >= 0 and elapsed < 0.58 then
				clipName = "attack"
				local u = math.clamp(elapsed / 0.58, 0, 0.999)
				if u < 0.42 then
					targetNudgeX = if entry.LastFlip then -0.52 else 0.52
				end
				local total = #clips.attack.Frames
				local startIdx = math.min(4, total)
				frameIdx1 =
					math.clamp(startIdx + math.floor(u * (total - startIdx + 1)), startIdx, total)
			elseif elapsed >= 0 and elapsed < 0.46 then
				clipName = "attack"
				if elapsed < 0.14 then
					targetNudgeX = if entry.LastFlip then 0.22 else -0.22
				elseif elapsed < 0.30 then
					targetNudgeX = if entry.LastFlip then -0.48 else 0.48
				end
				frameIdx1 = math.clamp(
					1 + math.floor(elapsed / 0.46 * #clips.attack.Frames),
					1,
					#clips.attack.Frames
				)
			else
				clipName = if moving then "run" else "idle"
				local clip = clips[clipName]
				if clipName == "run" and entry.EntityId == "mob_runner" then
					-- Drive Wolf gallop cycle by real distance traveled (zero foot sliding)
					local cycleStuds = 11.0
					local norm = (entry.WalkDist / cycleStuds) % 1
					frameIdx1 = math.clamp(math.floor(norm * #clip.Frames) + 1, 1, #clip.Frames)
				elseif clipName == "run" and entry.EntityId == "mob_walker" then
					-- Stagger Pilgrim walk phase per instance while keeping attacks server-synced
					frameIdx1 = (
						math.floor((entry.AnimTime + entry.BobPhase * 0.2) * clip.Fps)
						% #clip.Frames
					) + 1
				else
					frameIdx1 = (math.floor(entry.AnimTime * clip.Fps) % #clip.Frames) + 1
				end
			end
		end
		local def = PixelAtlasData.Entities[entry.EntityId]
		local flip = entry.LastFlip and def.Clips[clipName].FlipXAllowed
		local scale = getDisplayScale(entry.EntityId)
		entry.NudgeX += (targetNudgeX - entry.NudgeX) * (1 - math.exp(-18 * math.min(dt, 0.1)))
		if scale ~= entry.Scale or flip ~= entry.RenderedFlip or math.abs(entry.NudgeX) > 0.01 then
			place(entry.Billboard, def, def.CellSize, scale, flip)
			if math.abs(entry.NudgeX) > 0.01 then
				entry.Billboard.StudsOffset += Vector3.new(entry.NudgeX, 0, 0)
			end
			entry.Scale = scale
		end
		if
			refresh
			or entry.IsBoss
			or entry.LastClip ~= clipName
			or entry.RenderedFlip ~= flip
			or (clipName ~= "idle" and clipName ~= "run")
		then
			entry.LastAtlas, entry.LastClip, entry.LastFrame, entry.RenderedFlip = applyFrame(
				entry.Image,
				entry.EntityId,
				clipName,
				frameIdx1,
				flip,
				entry.LastAtlas,
				entry.LastClip,
				entry.LastFrame,
				entry.RenderedFlip
			)
		end
		-- Articulated Combat-01 / De-AI Warden sprites carry real frame-by-frame motion:
		-- keep sx=1, sy=1, yLift=0, rot=0 and steady contact shadows (no fake jelly bounce).
		local sx = 1.0
		local sy = 1.0
		local yLift = 0.0
		local rot = 0.0

		entry.Image.Size = UDim2.fromScale(sx, sy)
		entry.Image.Position = UDim2.fromScale(0.5, 1 + yLift)
		entry.Image.Rotation = rot
		if entry.ShadowPart then
			entry.ShadowPart.Size =
				Vector3.new(entry.BaseShadowDiam * 1.18, 0.03, entry.BaseShadowDiam * 0.72)
		end
		local loaded = assets.visible(entry.Image, entry.LastAtlas)
		if loaded ~= entry.Hidden then
			entry.Hidden = loaded
			if loaded then
				for _, part in ipairs(model:GetDescendants()) do
					hidePart(entry, part)
				end
			else
				for part, saved in pairs(entry.HiddenParts) do
					if part.Parent then
						part.LocalTransparencyModifier = saved
					end
				end
				table.clear(entry.HiddenParts)
			end
		end
	end

	for i = #ghosts, 1, -1 do
		local g = ghosts[i]
		g.Elapsed += dt
		local idx = math.floor(g.Elapsed * g.Fps) + 1
		if g.Elapsed >= g.Duration then
			g.Anchor:Destroy()
			table.remove(ghosts, i)
		else
			if g.Velocity then
				g.Anchor.Position += g.Velocity * dt
			end
			local appliedAtlas, _, applied = applyFrame(
				g.Image,
				g.EntityId,
				g.ClipName,
				idx,
				g.FlipX,
				g.LastAtlas,
				g.ClipName,
				g.LastFrame,
				g.FlipX
			)
			g.LastAtlas = appliedAtlas
			g.LastFrame = applied
		end
	end

	for id, orb in pairs(activeOrbs) do
		orb.Elapsed += dt
		if orb.Elapsed >= orb.MaxLife then
			orb.Part:Destroy()
			activeOrbs[id] = nil
		else
			orb.Part.Position = orb.Origin + orb.Direction * (orb.Speed * orb.Elapsed)
			if orb.Img then
				orb.Img.Rotation = (orb.Elapsed * 240) % 360
			end
		end
	end

	for i = #activePounceLines, 1, -1 do
		local pl = activePounceLines[i]
		pl.Elapsed += dt
		if pl.Elapsed >= pl.Duration or not pl.Part.Parent then
			if pl.Part.Parent then
				pl.Part:Destroy()
			end
			table.remove(activePounceLines, i)
		else
			local u = pl.Elapsed / pl.Duration
			if pl.Image then
				pl.Image.ImageTransparency = 0.24 + u * 0.50
			else
				pl.Part.Transparency = 0.42 + u * 0.48
			end
			if pl.Stroke then
				pl.Stroke.Transparency = 0.14 + u * 0.62
			end
		end
	end
end

function PixelSpriteRenderer.Init()
	local existing = Workspace:FindFirstChild("VoxelDawnPixelGhosts")
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "VoxelDawnPixelGhosts"
	folder.Parent = Workspace
	vfxAnchorFolder = folder

	task.spawn(function()
		assets.load()
		local function watch(child: Instance)
			if child.Name == "VoxelDawnEnemies" or child.Name == "VoxelDawnBeacons" then
				watchFolder(child)
			end
		end
		Workspace.ChildAdded:Connect(watch)
		for _, child in ipairs(Workspace:GetChildren()) do
			watch(child)
		end
		Remotes.GetEvent("MobAbilityEffect").OnClientEvent:Connect(function(payload: any)
			if typeof(payload) ~= "table" then
				return
			end
			local t = payload.Type
			if t == "OrbSpawn" then
				spawnClientOrb(
					payload.Id,
					payload.Origin,
					payload.Direction,
					payload.Speed or 22,
					payload.MaxLife or 1.45
				)
			elseif t == "OrbImpact" then
				local orb = activeOrbs[payload.Id]
				if orb then
					orb.Part:Destroy()
					activeOrbs[payload.Id] = nil
				end
				if typeof(payload.Position) == "Vector3" then
					spawnOrbBurst(payload.Position, 6)
				end
			elseif t == "WolfPounceTelegraph" then
				if
					typeof(payload.Origin) == "Vector3"
					and typeof(payload.Direction) == "Vector3"
				then
					spawnWolfPounceLine(
						payload.Origin,
						payload.Direction,
						payload.Length or 11.0,
						payload.Width or 3.8,
						payload.Duration or 0.36
					)
				end
			elseif t == "WolfPounceDash" then
				if
					typeof(payload.Origin) == "Vector3"
					and typeof(payload.Direction) == "Vector3"
				then
					spawnWolfAfterimages(payload.Origin, payload.Direction)
				end
			elseif t == "ClearAll" then
				clearMobAbilities()
			end
		end)
	end)
	Remotes.GetEvent("EnemyBatchUpdate").OnClientEvent:Connect(function(kind, position)
		if typeof(kind) ~= "string" or typeof(position) ~= "Vector3" then
			return
		end
		local entityId = KIND_TO_ENTITY[kind]
		if entityId and kind ~= "CrimsonWarden" then
			spawnGhostClip(
				Vector3.new(position.X, 1, position.Z),
				entityId,
				"death",
				false,
				nil,
				nil
			)
			-- Lightweight throttled death dissolve spark burst
			local dNow = Workspace:GetServerTimeNow()
			if
				vfxAnchorFolder
				and Workspace:GetAttribute("HideSecondaryVFX") ~= true
				and (dNow - lastMobSparkAt) >= 0.05
			then
				lastMobSparkAt = dNow
				local dAnchor = Instance.new("Part")
				dAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
				dAnchor.Position = Vector3.new(position.X, 2.0, position.Z)
				dAnchor.Transparency = 1
				dAnchor.Anchored = true
				dAnchor.CanCollide = false
				dAnchor.CanQuery = false
				dAnchor.CanTouch = false
				dAnchor.CastShadow = false
				dAnchor.Parent = vfxAnchorFolder
				local dem = Instance.new("ParticleEmitter")
				dem.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				dem.Color = if kind == "Runner"
					then ColorSequence.new(
						Color3.fromRGB(224, 232, 248),
						Color3.fromRGB(232, 46, 72)
					)
					else ColorSequence.new(
						Color3.fromRGB(255, 224, 122),
						Color3.fromRGB(214, 148, 56)
					)
				dem.Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.42),
					NumberSequenceKeypoint.new(1, 0),
				})
				dem.Lifetime = NumberRange.new(0.28, 0.55)
				dem.Speed = NumberRange.new(2.2, 5.2)
				dem.SpreadAngle = Vector2.new(85, 85)
				dem.Acceleration = Vector3.new(0, 4.0, 0)
				dem.LightEmission = 0.72
				dem.Rate = 0
				dem.Parent = dAnchor
				dem:Emit(7)
				task.delay(0.65, function()
					if dAnchor.Parent then
						dAnchor:Destroy()
					end
				end)
			end
		end
	end)
	Remotes.GetEvent("BossIntroState").OnClientEvent:Connect(function(state: any)
		bossState.IntroActive = state.IntroActive == true
		bossState.IntroStartedAt = state.IntroStartedAt or 0
		bossState.IntroEndsAt = state.IntroEndsAt or 0
		if state.IntroActive == true then
			bossState.Phase = 1
			bossState.ActionClip = nil
			bossState.ForcedFlip = nil
			local dur = math.max(0.001, bossState.IntroEndsAt - bossState.IntroStartedAt)
			local slamDelay =
				math.max(0, bossState.IntroStartedAt + dur * 0.24 - Workspace:GetServerTimeNow())
			local epoch = actionEpoch
			task.delay(slamDelay, function()
				if
					epoch == actionEpoch
					and bossState.IntroActive
					and Workspace:GetAttribute("HideSecondaryVFX") ~= true
				then
					spawnGhostClip(
						Vector3.new(0, 1.06, -34),
						"vfx_boss_skills",
						"vfx_solar_pillar",
						false,
						2.35,
						nil
					)
				end
			end)
		end
	end)

	Remotes.GetEvent("BossStateChanged").OnClientEvent:Connect(function(state: any)
		bossState.Active = state.Active == true
		if typeof(state.Phase) == "number" then
			bossState.Phase = state.Phase
		end
	end)

	Remotes.GetEvent("BossTelegraph").OnClientEvent:Connect(function(payload: any)
		local atk = payload.AttackType
		local started = payload.ServerTime or Workspace:GetServerTimeNow()
		local epoch = actionEpoch
		if atk == "Slam" or atk == "Charge" or atk == "Rain" or atk == "PhaseShift" then
			bossState.ActionClip = atk
			bossState.ActionStartedAt = started
			bossState.ActionDuration = payload.Duration or 1.1
			if atk == "Charge" then
				bossState.ChargeDuration = payload.ChargeDuration or 0.42
				local cDir = payload.Direction
				if typeof(cDir) == "Vector3" and math.abs(cDir.X) > 0.08 then
					bossState.ForcedFlip = cDir.X < 0
				end
			elseif atk == "Slam" or atk == "Rain" then
				local lpChar = localPlayer.Character
				local lpRoot = lpChar and lpChar:FindFirstChild("HumanoidRootPart")
				if lpRoot and lpRoot:IsA("BasePart") then
					local dx = lpRoot.Position.X - bossState.LastPos.X
					if math.abs(dx) > 0.5 then
						bossState.ForcedFlip = dx < 0
					end
				end
				if atk == "Rain" then
					local positions = payload.Positions
					local count = if typeof(positions) == "table" then #positions else 4
					local stagger = payload.Stagger or 0.18
					bossState.RainChannelEndsAt = started
						+ (payload.Duration or 1.05)
						+ math.max(0, count - 1) * stagger
				end
			end
		end
		if atk == "Slam" then
			task.delay(
				math.max(0, started + (payload.Duration or 1.1) - Workspace:GetServerTimeNow()),
				function()
					if epoch ~= actionEpoch then
						return
					end
					if localPlayer:GetAttribute("ReduceFlashes") == false then
						bossState.HitstopUntil = Workspace:GetServerTimeNow() + 0.05
						bossState.HitstopClip = "slam"
						bossState.HitstopFrame = 7
					end
					if Workspace:GetAttribute("HideSecondaryVFX") ~= true then
						local center = payload.Center or bossState.LastPos
						local cleavePos = center
							+ Vector3.new(if bossState.LastFlip then -2.4 else 2.4, 0, 0)
						spawnGhostClip(
							cleavePos,
							"vfx_boss_skills",
							"vfx_crimson_cleave",
							bossState.LastFlip,
							2.25,
							nil
						)
						spawnGhostClip(
							center,
							"vfx_boss_skills",
							"vfx_slam_eruption",
							false,
							2.05,
							nil
						)
					end
				end
			)
		elseif atk == "PhaseShift" then
			task.delay(
				math.max(0, started + (payload.Duration or 0.7) - Workspace:GetServerTimeNow()),
				function()
					if
						epoch == actionEpoch
						and Workspace:GetAttribute("HideSecondaryVFX") ~= true
					then
						local center = payload.Center or bossState.LastPos
						spawnGhostClip(
							center,
							"vfx_boss_skills",
							"vfx_solar_pillar",
							false,
							2.35,
							nil
						)
						spawnGhostClip(
							center,
							"vfx_boss_skills",
							"vfx_eclipse_burst",
							false,
							2.45,
							nil
						)
					end
				end
			)
		elseif atk == "Charge" then
			local origin = payload.Origin or bossState.LastPos
			local dir = payload.Direction or Vector3.new(0, 0, 1)
			local flatDir = Vector3.new(dir.X, 0, dir.Z)
			if flatDir.Magnitude > 0.01 then
				flatDir = flatDir.Unit
			end
			local len = payload.Length or 32
			local travel = payload.ChargeDuration or 0.42
			local flipDir = flatDir.X < -0.05
			local waveTint = if bossState.Phase == 2 then Color3.fromRGB(255, 224, 118) else nil
			for _, frac in ipairs({ 0.08, 0.38, 0.70 }) do
				local delaySec = math.max(
					0,
					started
						+ (payload.Duration or 0.9)
						+ travel * frac
						- Workspace:GetServerTimeNow()
				)
				task.delay(delaySec, function()
					if
						epoch == actionEpoch
						and Workspace:GetAttribute("HideSecondaryVFX") ~= true
					then
						local spot = origin + flatDir * (len * frac)
						local spawnPos = Vector3.new(spot.X, 2.8, spot.Z)
						local rotDeg = computeScreenAngleDeg(spawnPos, flatDir)
						spawnGhostClip(
							spawnPos,
							"vfx_boss_skills",
							"vfx_charge_spearwave",
							false,
							2.05,
							nil,
							rotDeg,
							flatDir * 14,
							waveTint
						)
					end
				end)
			end
			-- Heavy fiery boot-skid sparks at Charge braking endpoint
			local endDelay = math.max(
				0,
				started + (payload.Duration or 0.9) + travel - Workspace:GetServerTimeNow()
			)
			task.delay(endDelay, function()
				if epoch == actionEpoch and Workspace:GetAttribute("HideSecondaryVFX") ~= true then
					spawnGhostClip(
						origin + flatDir * len,
						"vfx_boss_skills",
						"vfx_charge_skid",
						flipDir,
						1.85,
						nil
					)
				end
			end)
		elseif atk == "Rain" then
			local positions = payload.Positions
			local stagger = payload.Stagger or 0.18
			local dur = payload.Duration or 1.05
			if typeof(positions) == "table" then
				for i, spot in ipairs(positions) do
					-- Spawn meteor 0.22s BEFORE server damage (~3/14 = 0.214s) so F4 explodes on impact tick
					local leadSec = math.max(
						0,
						started + dur + (i - 1) * stagger - 0.22 - Workspace:GetServerTimeNow()
					)
					task.delay(leadSec, function()
						if
							epoch ~= actionEpoch
							or Workspace:GetAttribute("HideSecondaryVFX") == true
						then
							return
						end
						spawnGhostClip(spot, "vfx_boss_skills", "vfx_blood_meteor", false, 2.05)
					end)
				end
			end
		elseif atk == "BossDefeat" then
			-- Standalone 1.3s ash-dissolve death ghost plays even after Boss model is destroyed!
			local dur = payload.Duration or 1.30
			actionEpoch += 1
			bossState.DefeatEndsAt = Workspace:GetServerTimeNow() + dur
			bossState.HitstopUntil = Workspace:GetServerTimeNow() + 0.08
			bossState.HitstopClip = "death"
			bossState.HitstopFrame = 1
			bossState.ActionClip = nil
			local deathClip = PixelAtlasData.Entities["mob_boss_crimson_warden"].Clips["death"]
			local deathFps = if deathClip then #deathClip.Frames / math.max(0.4, dur) else 10
			spawnGhostClip(
				payload.Center or bossState.LastPos,
				"mob_boss_crimson_warden",
				"death",
				bossState.LastFlip,
				getDisplayScale("mob_boss_crimson_warden"),
				deathFps
			)
			spawnGhostClip(
				payload.Center or bossState.LastPos,
				"vfx_boss_skills",
				"vfx_boss_ash_burst",
				false,
				2.35,
				nil
			)
		end
	end)

	Remotes.GetEvent("WaveStateChanged").OnClientEvent:Connect(function(waveState: any)
		if waveState.Phase == "Victory" then
			victoryToken += 1
			local myToken = victoryToken
			local waitLeft = math.max(0, bossState.DefeatEndsAt - Workspace:GetServerTimeNow())
			task.delay(waitLeft, function()
				if victoryToken ~= myToken then
					return
				end
				for _, entry in pairs(sprites) do
					if entry.IsBeacon then
						entry.BeaconActivated = true
						entry.AnimTime = 0
					end
				end
			end)
		elseif waveState.Phase == "Intermission" or waveState.Phase == "GameOver" then
			victoryToken += 1
			actionEpoch += 1
			bossState.DefeatEndsAt = 0
			for _, g in ipairs(ghosts) do
				g.Anchor:Destroy()
			end
			table.clear(ghosts)
			clearMobAbilities()
			for _, entry in pairs(sprites) do
				if entry.IsBeacon and entry.Model:GetAttribute("BeaconActive") ~= true then
					entry.BeaconActivated = false
				end
			end
			bossState.ActionClip = nil
			bossState.ForcedFlip = nil
			bossState.IntroActive = false
		end
	end)

	RunService.RenderStepped:Connect(stepSprites)
end

return table.freeze(PixelSpriteRenderer)
