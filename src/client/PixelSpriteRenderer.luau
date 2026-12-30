--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PixelAtlasData = require(ReplicatedStorage.Shared.Config.PixelAtlasData)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

type SpriteEntry = {
	Model: Model,
	Root: BasePart,
	EntityId: string,
	Billboard: BillboardGui,
	Image: ImageLabel,
	LastAtlas: string,
	LastClip: string,
	RenderedFlip: boolean,
	MovingUntil: number,
	LastHP: number,
	HitUntil: number,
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
	IsBoss: boolean,
	IsBeacon: boolean,
	BeaconActivated: boolean,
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
}

local PixelSpriteRenderer = {}

local bobRng = Random.new()
local localPlayer = Players.LocalPlayer
local sprites: { [Model]: SpriteEntry } = {}
local ghosts: { GhostVFX } = {}
local vfxAnchorFolder: Folder? = nil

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
	LastPos = Vector3.new(0, 1.06, -34),
	LastFlip = false,
	DefeatEndsAt = 0,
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
	entry.Billboard:Destroy()
	sprites[model] = nil
end

local function attachSprite(model: Model, root: BasePart, entityId: string)
	if sprites[model] or not allClipsReady(entityId) then
		return
	end
	local def = PixelAtlasData.Entities[entityId]
	if not def or not def.CellSize then
		return
	end

	local bb = Instance.new("BillboardGui")
	bb.Name = "PixelSpriteBB"
	bb.Adornee = root
	bb.StudsOffsetWorldSpace = Vector3.new(0, 1 - root.Position.Y, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.Parent = root

	local img = Instance.new("ImageLabel")
	img.Name = "Sprite"
	img.AnchorPoint = Vector2.new(0.5, 1) -- Feet-anchored for crisp squash-and-stretch
	img.Position = UDim2.fromScale(0.5, 1)
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	img.ScaleType = Enum.ScaleType.Stretch
	img.Parent = bb

	local shDiam = if entityId == "mob_boss_crimson_warden"
		then 6.4
		elseif entityId == "dawn_beacon" then 4.2
		elseif entityId == "mob_runner" then 3.2
		else 3.0

	local entry: SpriteEntry = {
		Model = model,
		Root = root,
		EntityId = entityId,
		Billboard = bb,
		Image = img,
		LastAtlas = "",
		LastClip = "",
		RenderedFlip = false,
		MovingUntil = 0,
		LastHP = model:GetAttribute("HP") or 0,
		HitUntil = 0,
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
		IsBoss = entityId == "mob_boss_crimson_warden",
		IsBeacon = entityId == "dawn_beacon",
		BeaconActivated = false,
	}

	-- Grounded contact shadow disc for depth & crisp 2.5D spatial anchoring
	local shadow = Instance.new("Part")
	shadow.Name = "SpriteContactShadow"
	shadow.Shape = Enum.PartType.Cylinder
	shadow.Size = Vector3.new(0.03, shDiam, shDiam)
	shadow.CFrame = CFrame.new(root.Position.X, 1.02, root.Position.Z)
		* CFrame.Angles(0, 0, math.rad(90))
	shadow.Color = Color3.fromRGB(8, 10, 16)
	shadow.Material = Enum.Material.SmoothPlastic
	shadow.Transparency = 0.50
	shadow.Anchored = true
	shadow.CanCollide = false
	shadow.CanQuery = false
	shadow.CanTouch = false
	shadow.CastShadow = false
	shadow.Parent = vfxAnchorFolder or Workspace
	entry.ShadowPart = shadow

	-- Persistent rotating Eclipse Aura Ring + Phase 1 ember flame trail for Boss
	if entry.IsBoss then
		local aura = Instance.new("Part")
		aura.Name = "BossEclipseAura"
		aura.Size = Vector3.new(11.5, 0.03, 11.5)
		aura.CFrame = CFrame.new(root.Position.X, 1.038, root.Position.Z)
		aura.Transparency = 1
		aura.Anchored = true
		aura.CanCollide = false
		aura.CanQuery = false
		aura.CanTouch = false
		aura.CastShadow = false
		aura.Parent = vfxAnchorFolder or Workspace

		if assets.ready("atlas_env_package_a.png") then
			local envEntity = PixelAtlasData.Entities["env_arena_pack"]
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
			if glowClip and #glowClip.Frames > 0 then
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

			local sealClip = envEntity and envEntity.Clips["sundial_seal"]
			if sealClip and #sealClip.Frames > 0 then
				local sr = sealClip.Frames[1]
				local sealImg = Instance.new("ImageLabel")
				sealImg.Size = UDim2.fromScale(1, 1)
				sealImg.AnchorPoint = Vector2.new(0.5, 0.5)
				sealImg.Position = UDim2.fromScale(0.5, 0.5)
				sealImg.BackgroundTransparency = 1
				sealImg.ResampleMode = Enum.ResamplerMode.Pixelated
				sealImg.ImageRectOffset = Vector2.new(sr[1], sr[2])
				sealImg.ImageRectSize = Vector2.new(sr[3], sr[4])
				sealImg.ImageColor3 = Color3.fromRGB(255, 78, 92)
				sealImg.ImageTransparency = 0.18
				sealImg.ZIndex = 2
				assets.assign(sealImg, "atlas_env_package_a.png")
				sealImg.Parent = sg
				entry.AuraSealImg = sealImg
			end
		end
		entry.AuraPart = aura

		local em = Instance.new("ParticleEmitter")
		em.Name = "BossEmberAura"
		em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		em.Color = ColorSequence.new(Color3.fromRGB(255, 86, 98), Color3.fromRGB(255, 196, 86))
		em.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(1, 0),
		})
		em.Lifetime = NumberRange.new(0.45, 0.95)
		em.Rate = 14
		em.Speed = NumberRange.new(2.0, 4.4)
		em.SpreadAngle = Vector2.new(55, 55)
		em.LightEmission = 0.85
		em.Parent = root
		entry.Phase2Emitter = em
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
	fpsOverride: number?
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
	place(bb, def, cell, dispScale, flipX and clip.FlipXAllowed)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.Parent = anchor

	local img = Instance.new("ImageLabel")
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ResampleMode = Enum.ResamplerMode.Pixelated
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

local function stepSprites(dt: number)
	local now = Workspace:GetServerTimeNow()
	local reduceFlashes = localPlayer:GetAttribute("ReduceFlashes") ~= false

	for model, entry in pairs(sprites) do
		if not model.Parent or not entry.Root.Parent then
			detachSprite(model)
			continue
		end

		local pos = entry.Root.Position
		if entry.ShadowPart then
			entry.ShadowPart.CFrame = CFrame.new(pos.X, 1.02, pos.Z)
				* CFrame.Angles(0, 0, math.rad(90))
		end
		local delta = Vector3.new(pos.X - entry.LastPos.X, 0, pos.Z - entry.LastPos.Z)
		if delta.Magnitude > 0.04 then
			entry.MovingUntil = now + 0.12
		end
		local moving = now < entry.MovingUntil
		if math.abs(delta.X) > 0.03 then
			entry.LastFlip = delta.X < 0
		end
		entry.LastPos = pos
		entry.AnimTime += dt
		if delta.Magnitude > 0.01 then
			entry.WalkDist += delta.Magnitude
		end

		local hideSecondaryVfx = Workspace:GetAttribute("HideSecondaryVFX") == true
		local clipName = "idle"
		local frameIdx1 = 1

		if entry.IsBoss then
			bossState.LastPos = pos
			bossState.LastFlip = entry.LastFlip
			local isP2 = bossState.Phase == 2
			local targetPhase = if isP2 then 2 else 1
			local bossClips = PixelAtlasData.Entities[entry.EntityId].Clips

			-- Boss Eclipse Aura ring tracks Boss feet & shifts crimson -> molten gold in Phase 2
			if entry.AuraPart then
				entry.AuraPart.CFrame = CFrame.new(pos.X, 1.038, pos.Z)
				local pulse = 1 + math.sin(now * (if isP2 then 4.5 else 2.8)) * 0.06
				local sz = (if isP2 then 14.0 else 11.5) * pulse
				entry.AuraPart.Size = Vector3.new(sz, 0.03, sz)
				local sg = entry.AuraPart:FindFirstChildOfClass("SurfaceGui")
				if sg then
					sg.Enabled = not hideSecondaryVfx
				end
			end
			if entry.AuraSealImg then
				entry.AuraSealImg.Rotation = (now * (if isP2 then 38 else 18)) % 360
			end
			if entry.AuraPhase ~= targetPhase then
				entry.AuraPhase = targetPhase
				if entry.AuraGlowImg then
					entry.AuraGlowImg.ImageColor3 = if isP2
						then Color3.fromRGB(255, 178, 52)
						else Color3.fromRGB(224, 38, 62)
					entry.AuraGlowImg.ImageTransparency = if isP2 then 0.24 else 0.36
				end
				if entry.AuraSealImg then
					entry.AuraSealImg.ImageColor3 = if isP2
						then Color3.fromRGB(255, 226, 98)
						else Color3.fromRGB(255, 78, 92)
					entry.AuraSealImg.ImageTransparency = if isP2 then 0.10 else 0.18
				end
			end
			if entry.Phase2Emitter then
				entry.Phase2Emitter.Enabled = not hideSecondaryVfx
				entry.Phase2Emitter.Rate = if reduceFlashes
					then (if isP2 then 16 else 8)
					else (if isP2 then 26 else 14)
				entry.Phase2Emitter.LightEmission = if reduceFlashes then 0.52 else 0.88
				entry.Phase2Emitter.Color = if isP2
					then ColorSequence.new(
						Color3.fromRGB(255, 232, 98),
						Color3.fromRGB(255, 92, 68)
					)
					else ColorSequence.new(
						Color3.fromRGB(255, 86, 98),
						Color3.fromRGB(255, 196, 86)
					)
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
				if chargeClip and #chargeClip.Frames >= 10 then
					clipName = "charge_windup"
					if elapsed < windupDur then
						-- F1..F3 crouch, pull-back, visor glint charge lock
						local u = elapsed / windupDur
						frameIdx1 = 1 + math.clamp(math.floor(u * 3), 0, 2)
					elseif elapsed < windupDur + dashDur then
						-- F4..F6 blazing dash wake loop (18 fps)
						frameIdx1 = 4 + (math.floor((elapsed - windupDur) * 18) % 3)
					elseif elapsed < windupDur + dashDur + recoverDur then
						-- F7..F10 fiery boot-skid anchor-brake & recovery
						local u = (elapsed - windupDur - dashDur) / recoverDur
						frameIdx1 = 7 + math.clamp(math.floor(u * 4), 0, 3)
					else
						bossState.ActionClip = nil
						clipName = getBossIdleClip(bossClips, isP2)
						local idleClip = bossClips[clipName]
						frameIdx1 = if idleClip
							then (math.floor(entry.AnimTime * idleClip.Fps) % #idleClip.Frames) + 1
							else 1
					end
				else
					bossState.ActionClip = nil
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
				if rainClip and #rainClip.Frames >= 10 then
					clipName = "rain_windup"
					if elapsed < windupDur then
						-- F1..F4 staff plant & halo crack
						local u = elapsed / windupDur
						frameIdx1 = 1 + math.clamp(math.floor(u * 4), 0, 3)
					elseif now < bossState.RainChannelEndsAt then
						-- F5..F7 halo-shatter sky channeling loop (10 fps)
						frameIdx1 = 5 + (math.floor((elapsed - windupDur) * 10) % 3)
					elseif now < bossState.RainChannelEndsAt + recoverDur then
						-- F8..F10 shards descend & arm lowers
						local u = (now - bossState.RainChannelEndsAt) / recoverDur
						frameIdx1 = 8 + math.clamp(math.floor(u * 3), 0, 2)
					else
						bossState.ActionClip = nil
						clipName = getBossIdleClip(bossClips, isP2)
						local idleClip = bossClips[clipName]
						frameIdx1 = if idleClip
							then (math.floor(entry.AnimTime * idleClip.Fps) % #idleClip.Frames) + 1
							else 1
					end
				else
					bossState.ActionClip = nil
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
				if slamClip and #slamClip.Frames >= 12 then
					clipName = "slam"
					if elapsed < windupDur then
						-- F1..F5 wind-up -> overhead lock -> blazing peak hold
						local u = elapsed / windupDur
						frameIdx1 = 1 + math.clamp(math.floor(u * 5), 0, 4)
					else
						local after = elapsed - windupDur
						if after < 0.8 then
							-- F6 (impact flash, skipped if ReduceFlashes!) -> F7 smear -> F8 eruption -> F9..F12 recovery
							frameIdx1 = 6 + math.clamp(math.floor((after / 0.8) * 7), 0, 6)
							if reduceFlashes and frameIdx1 == 6 then
								frameIdx1 = 7
							end
						else
							bossState.ActionClip = nil
							clipName = getBossIdleClip(bossClips, isP2)
							local idleClip = bossClips[clipName]
							frameIdx1 = if idleClip
								then (math.floor(entry.AnimTime * idleClip.Fps) % #idleClip.Frames) + 1
								else 1
						end
					end
				else
					bossState.ActionClip = nil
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
					else
						frameIdx1 = (math.floor(entry.AnimTime * clip.Fps) % #clip.Frames) + 1
					end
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
			end
			entry.LastHP = hp
			local elapsed = now - (model:GetAttribute("MeleeAt") or -math.huge)
			if now < entry.HitUntil then
				clipName = "hit"
				frameIdx1 = math.clamp(
					1 + math.floor((1 - (entry.HitUntil - now) / 0.18) * #clips.hit.Frames),
					1,
					#clips.hit.Frames
				)
			elseif elapsed >= 0 and elapsed < 0.46 then
				clipName = "attack"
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
		if scale ~= entry.Scale or flip ~= entry.RenderedFlip then
			place(entry.Billboard, def, def.CellSize, scale, flip)
			entry.Scale = scale
		end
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
			entry.ShadowPart.Size = Vector3.new(0.03, entry.BaseShadowDiam, entry.BaseShadowDiam)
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
		end
	end)
	Remotes.GetEvent("BossIntroState").OnClientEvent:Connect(function(state: any)
		bossState.IntroActive = state.IntroActive == true
		bossState.IntroStartedAt = state.IntroStartedAt or 0
		bossState.IntroEndsAt = state.IntroEndsAt or 0
		if state.IntroActive == true then
			bossState.Phase = 1
			bossState.ActionClip = nil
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
			elseif atk == "Rain" then
				local positions = payload.Positions
				local count = if typeof(positions) == "table" then #positions else 4
				local stagger = payload.Stagger or 0.18
				bossState.RainChannelEndsAt = started
					+ (payload.Duration or 1.05)
					+ math.max(0, count - 1) * stagger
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
						bossState.HitstopFrame = 6
					end
					if Workspace:GetAttribute("HideSecondaryVFX") ~= true then
						local center = payload.Center or bossState.LastPos
						spawnGhostClip(
							center,
							"vfx_package_a",
							"fire_slash",
							bossState.LastFlip,
							1.85,
							nil
						)
						spawnGhostClip(center, "vfx_package_a", "explosion_big", false, 1.9, nil)
						spawnGhostClip(center, "vfx_package_a", "impact_red_big", false, 1.6, nil)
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
						spawnGhostClip(center, "vfx_package_a", "explosion_big", false, 2.1, nil)
						spawnGhostClip(center, "vfx_package_a", "impact_red_big", false, 1.8, nil)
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
			for _, frac in ipairs({ 0.15, 0.50, 0.85 }) do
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
						spawnGhostClip(
							origin + flatDir * (len * frac),
							"vfx_package_a",
							"fire_slash",
							bossState.LastFlip,
							1.5,
							nil
						)
					end
				end)
			end
		elseif atk == "Rain" then
			local positions = payload.Positions
			local stagger = payload.Stagger or 0.18
			local dur = payload.Duration or 1.05
			if typeof(positions) == "table" then
				for i, spot in ipairs(positions) do
					task.delay(
						math.max(
							0,
							started + dur + (i - 1) * stagger - Workspace:GetServerTimeNow()
						),
						function()
							if
								epoch ~= actionEpoch
								or Workspace:GetAttribute("HideSecondaryVFX") == true
							then
								return
							end
							spawnGhostClip(spot, "vfx_package_a", "blood_burst_big", false, 1.4)
						end
					)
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
				"vfx_package_a",
				"impact_red_big",
				false,
				2.0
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
			for _, entry in pairs(sprites) do
				if entry.IsBeacon and entry.Model:GetAttribute("BeaconActive") ~= true then
					entry.BeaconActivated = false
				end
			end
			bossState.ActionClip = nil
			bossState.IntroActive = false
		end
	end)

	RunService.RenderStepped:Connect(stepSprites)
end

return table.freeze(PixelSpriteRenderer)
