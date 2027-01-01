--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PixelAtlasData = require(ReplicatedStorage.Shared.Config.PixelAtlasData)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local AdaptiveQuality = require(script.Parent.AdaptiveQuality)
local PixelSpriteAssets = require(script.Parent.PixelSpriteAssets)
local QualityPolicy = require(script.Parent.QualityPolicy)
local ScreenParticle2D = require(script.Parent.ScreenParticle2D)

type CameraApi = {
	AddShake: (number) -> (),
	ShakePreset: ((string) -> ())?,
}

type ScheduledTask = {
	Decorative: boolean,
	Epoch: number,
	Step: (number) -> boolean,
	Cleanup: () -> (),
}

type TierBudget = {
	Name: string,
	Particles: number,
	HideSecondary: boolean,
}

local BossTelegraphVFX = {}

local DANGER_RED = Color3.fromRGB(255, 64, 72)
local ECLIPSE_GOLD = Color3.fromRGB(245, 201, 107)
local ECLIPSE_GOLD_SOFT = Color3.fromRGB(255, 224, 138)
local DEEP_VIOLET = Color3.fromRGB(116, 62, 168)
local BOSS_INTRO_POS = Vector3.new(0, 1.06, -34)

local localPlayer = Players.LocalPlayer
local vfxFolder: Folder? = nil
local cameraApi: CameraApi? = nil
local actionEpoch = 0
local bossPhase = 1
local activeTasks: { ScheduledTask } = {}
local schedulerConn: RBXScriptConnection? = nil
local inited = false

local function getTierBudget(): TierBudget
	local attr = localPlayer:GetAttribute("VDGraphicsTier")
	local name = if typeof(attr) == "string" then attr else AdaptiveQuality.current().name
	local level = QualityPolicy.levels[2]
	for _, entry in ipairs(QualityPolicy.levels) do
		if entry.name == name then
			level = entry
			break
		end
	end
	return {
		Name = level.name,
		Particles = level.particles,
		HideSecondary = level.name == "Low",
	}
end

local function isInCamp(): boolean
	return localPlayer:GetAttribute("LocationZone") == "Camp"
end

local function shouldReduceFlashes(): boolean
	return localPlayer:GetAttribute("ReduceFlashes") ~= false
end

local function shouldReduceShake(): boolean
	return localPlayer:GetAttribute("ReduceCameraShake") == true
end

local function shouldHideSecondaryVFX(): boolean
	return isInCamp()
		or getTierBudget().HideSecondary
		or Workspace:GetAttribute("HideSecondaryVFX") == true
end

local function publishTelemetry()
	Workspace:SetAttribute("VDBossVfxConnections", if schedulerConn then 1 else 0)
	Workspace:SetAttribute("VDBossVfxTasks", #activeTasks)
end

local function scheduleTask(
	decorative: boolean,
	epoch: number,
	step: (number) -> boolean,
	cleanup: () -> ()
)
	table.insert(activeTasks, {
		Decorative = decorative,
		Epoch = epoch,
		Step = step,
		Cleanup = cleanup,
	})
	publishTelemetry()
end

local function clearTasks(decorativeOnly: boolean?)
	for i = #activeTasks, 1, -1 do
		local t = activeTasks[i]
		if not decorativeOnly or t.Decorative then
			table.remove(activeTasks, i)
			t.Cleanup()
		end
	end
	publishTelemetry()
end

local function startScheduler()
	if schedulerConn then
		return
	end
	schedulerConn = RunService.RenderStepped:Connect(function(dt: number)
		local camp = isInCamp()
		local hideSec = camp or getTierBudget().HideSecondary
		if camp and #activeTasks > 0 then
			clearTasks(false)
			return
		end
		for i = #activeTasks, 1, -1 do
			local taskItem = activeTasks[i]
			if taskItem.Epoch ~= actionEpoch or (taskItem.Decorative and hideSec) then
				table.remove(activeTasks, i)
				taskItem.Cleanup()
			else
				local done = taskItem.Step(dt)
				if done then
					table.remove(activeTasks, i)
					taskItem.Cleanup()
				end
			end
		end
		Workspace:SetAttribute("VDBossVfxTasks", #activeTasks)
	end)
	publishTelemetry()
end

local function addSafeShake(intensity: number, preset: string?)
	if cameraApi and not shouldReduceShake() then
		if preset and cameraApi.ShakePreset then
			cameraApi.ShakePreset(preset)
		else
			cameraApi.AddShake(intensity)
		end
	end
end

local function destroyIfAlive(inst: Instance?)
	if inst and inst.Parent then
		inst:Destroy()
	end
end

local function makePixelFloorDecal(
	center: Vector3,
	sizeX: number,
	sizeZ: number,
	y: number,
	clipName: string,
	tintColor: Color3,
	transparency: number,
	zOffset: number,
	yawRad: number?
): (Part, ImageLabel?)
	local part = Instance.new("Part")
	part.Name = `FloorDecal_{clipName}`
	part.Size = Vector3.new(sizeX, 0.04, sizeZ)
	part.CFrame = CFrame.new(center.X, y, center.Z) * CFrame.Angles(0, yawRad or 0, 0)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = vfxFolder

	local floorDef = PixelAtlasData.Entities["vfx_boss_floor"]
	local clip = floorDef and floorDef.Clips[clipName]
	if clip and #clip.Frames > 0 and PixelSpriteAssets.ready(clip.Atlas) then
		local r = clip.Frames[1]
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Top
		sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		sg.CanvasSize = Vector2.new(r[3], r[4])
		sg.LightInfluence = 0
		sg.Brightness = 1.45
		sg.ZOffset = zOffset
		sg.AlwaysOnTop = false
		sg.ResetOnSpawn = false
		sg.Adornee = part
		sg.Parent = part

		local img = Instance.new("ImageLabel")
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.Size = UDim2.fromScale(1, 1)
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		img.ImageRectOffset = Vector2.new(r[1], r[2])
		img.ImageRectSize = Vector2.new(r[3], r[4])
		img.ImageColor3 = tintColor
		img.ImageTransparency = transparency
		PixelSpriteAssets.assign(img, clip.Atlas)
		img.Parent = sg
		return part, img
	end

	-- Safe geometric fallback when pixel atlas has not finished loading
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.06, sizeX, sizeZ)
	part.CFrame = CFrame.new(center.X, y, center.Z) * CFrame.Angles(0, 0, math.rad(90))
	part.Color = tintColor
	part.Material = Enum.Material.SmoothPlastic
	part.Transparency = transparency
	return part, nil
end

local function makeFloorRing(
	center: Vector3,
	radius: number,
	color: Color3,
	transparency: number,
	zOffset: number
): (Part, Frame, UIStroke)
	local part = Instance.new("Part")
	part.Name = "BossFloorRing"
	part.Size = Vector3.new(radius * 2, 0.04, radius * 2)
	part.CFrame = CFrame.new(center.X, 1.056, center.Z)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = vfxFolder

	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(128, 128)
	sg.LightInfluence = 0
	sg.Brightness = 1.35
	sg.ZOffset = zOffset
	sg.AlwaysOnTop = false
	sg.ResetOnSpawn = false
	sg.Adornee = part
	sg.Parent = part

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Parent = sg

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 4
	stroke.Transparency = transparency
	stroke.Parent = frame

	return part, frame, stroke
end

local function spawnPixelBurst(
	pos: Vector3,
	color1: Color3,
	color2: Color3,
	count: number,
	speed: number
)
	if not vfxFolder or shouldHideSecondaryVFX() then
		return
	end
	local scaledCount = math.max(1, math.round(count * getTierBudget().Particles))
	local anchor = Instance.new("Part")
	anchor.Size = Vector3.new(0.4, 0.4, 0.4)
	anchor.Position = pos
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Parent = vfxFolder

	local em = Instance.new("ParticleEmitter")
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	em.Color = ColorSequence.new(color1, color2)
	em.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.48),
		NumberSequenceKeypoint.new(0.6, 0.28),
		NumberSequenceKeypoint.new(1, 0),
	})
	em.Lifetime = NumberRange.new(0.24, 0.50)
	em.Speed = NumberRange.new(speed * 0.5, speed)
	em.SpreadAngle = Vector2.new(82, 82)
	em.Drag = 3.5
	em.LightEmission = if shouldReduceFlashes() then 0.42 else 0.72
	em.Rate = 0
	em.Parent = anchor
	em:Emit(scaledCount)

	task.delay(0.75, function()
		destroyIfAlive(anchor)
	end)
end

local function getBossDisplayScale(): number
	local override = Workspace:GetAttribute("BossDisplayScale")
	if typeof(override) == "number" and override > 0.2 and override < 5 then
		return override
	end
	local bossDef = PixelAtlasData.Entities["mob_boss_crimson_warden"]
	return (bossDef and bossDef.RecommendedDisplayScale) or 1.0
end

local function spawnGroundFissures(center: Vector3, radius: number, isGold: boolean)
	if not vfxFolder or shouldHideSecondaryVFX() then
		return
	end
	local tier = getTierBudget()
	local fissureCount = if tier.Name == "Medium" then 4 else 6
	local hotColor = if isGold then ECLIPSE_GOLD_SOFT else DEEP_VIOLET
	local coolColor = Color3.fromRGB(32, 22, 42)
	local cracks: { Part } = {}
	for i = 1, fissureCount do
		local ang = (i - 1) * (math.pi * 2 / fissureCount) + (if i % 2 == 0 then 0.22 else -0.14)
		local len = radius * (if i % 2 == 0 then 1.02 else 0.82)
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local p = Instance.new("Part")
		p.Name = "SlamGroundFissure"
		p.Size = Vector3.new(0.32, 0.04, len)
		local mid = Vector3.new(center.X, 1.045, center.Z) + dir * (len * 0.45)
		p.CFrame = CFrame.lookAt(mid, mid + dir)
		p.Color = hotColor
		p.Material = Enum.Material.SmoothPlastic
		p.Transparency = if shouldReduceFlashes() then 0.52 else 0.34
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = vfxFolder
		table.insert(cracks, p)
	end
	local startT = os.clock()
	local dur = 2.6
	local baseTrans = if shouldReduceFlashes() then 0.52 else 0.34
	local epoch = actionEpoch
	scheduleTask(true, epoch, function()
		local u = math.clamp((os.clock() - startT) / dur, 0, 1)
		for _, p in ipairs(cracks) do
			if p.Parent then
				p.Color = hotColor:Lerp(coolColor, math.min(1, u * 1.4))
				p.Transparency = baseTrans + u * (1 - baseTrans)
			end
		end
		return u >= 1
	end, function()
		for _, p in ipairs(cracks) do
			destroyIfAlive(p)
		end
	end)
end

local function spawnPhase2Pillar(center: Vector3)
	if not vfxFolder or shouldHideSecondaryVFX() then
		return
	end
	local pillar = Instance.new("Part")
	pillar.Name = "Phase2SolarPillar"
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Size = Vector3.new(58, 7.2, 7.2)
	pillar.CFrame = CFrame.new(center.X, 30, center.Z) * CFrame.Angles(0, 0, math.rad(90))
	pillar.Color = if shouldReduceFlashes() then ECLIPSE_GOLD else ECLIPSE_GOLD_SOFT
	pillar.Material = Enum.Material.SmoothPlastic
	pillar.Transparency = if shouldReduceFlashes() then 0.58 else 0.38
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CanQuery = false
	pillar.CanTouch = false
	pillar.CastShadow = false
	pillar.Parent = vfxFolder

	local startT = os.clock()
	local dur = 0.44
	local baseTrans = if shouldReduceFlashes() then 0.58 else 0.38
	scheduleTask(true, actionEpoch, function()
		local u = math.clamp((os.clock() - startT) / dur, 0, 1)
		local w = math.max(0.5, 7.2 * (1 + u * 0.7))
		pillar.Size = Vector3.new(58, w, w)
		pillar.Transparency = baseTrans + u * (1 - baseTrans)
		return u >= 1
	end, function()
		destroyIfAlive(pillar)
	end)
end

local function spawnRainChannelHalo(center: Vector3, duration: number)
	if not vfxFolder or shouldHideSecondaryVFX() then
		return
	end
	local baseTrans = if shouldReduceFlashes() then 0.54 else 0.36
	local ring, ringImg = makePixelFloorDecal(
		center,
		11.0,
		11.0,
		1.052,
		"decal_rain_sigil",
		ECLIPSE_GOLD,
		baseTrans,
		-92,
		0
	)
	local startT = os.clock()
	local epoch = actionEpoch
	scheduleTask(true, epoch, function()
		local elapsed = os.clock() - startT
		if elapsed >= duration or not ring.Parent then
			return true
		end
		local u = elapsed / math.max(0.05, duration)
		local pulse = 1 + math.sin(elapsed * 8) * 0.06
		local d = (11.0 + u * 2.8) * pulse
		ring.Size = Vector3.new(d, 0.04, d)
		if ringImg then
			ringImg.Rotation = (elapsed * 52) % 360
			ringImg.ImageTransparency = baseTrans + u * 0.38
		else
			ring.Transparency = baseTrans + u * 0.38
		end
		return false
	end, function()
		destroyIfAlive(ring)
	end)
end

local function spawnChargeAfterimages(
	origin: Vector3,
	flatDir: Vector3,
	length: number,
	travelDuration: number,
	epoch: number
)
	if not vfxFolder or shouldHideSecondaryVFX() then
		return
	end
	local tier = getTierBudget()
	local bossDef = PixelAtlasData.Entities["mob_boss_crimson_warden"]
	local atkClip = bossDef
		and (
			bossDef.Clips["charge_windup"]
			or bossDef.Clips[if bossPhase == 2 then "idle_phase2" else "idle"]
			or bossDef.Clips["idle"]
		)
	local useSprite = bossDef ~= nil
		and atkClip ~= nil
		and #atkClip.Frames > 0
		and PixelSpriteAssets.ready(atkClip.Atlas)
	local flipX = flatDir.X < -0.05
	local ghostCount = if tier.Name == "Medium" then 3 else 4
	local startTrans = if shouldReduceFlashes() then 0.68 else 0.54
	local fadeDur = 0.28
	local ghostTint = if bossPhase == 2 then ECLIPSE_GOLD else DEEP_VIOLET

	for i = 1, ghostCount do
		local frac = (i - 0.5) / ghostCount
		local delaySec = travelDuration * frac
		task.delay(delaySec, function()
			if not vfxFolder or epoch ~= actionEpoch or shouldHideSecondaryVFX() then
				return
			end
			local pos = origin + flatDir * (length * frac)
			if i == 1 or i == ghostCount then
				spawnPixelBurst(Vector3.new(pos.X, 1.35, pos.Z), ghostTint, ECLIPSE_GOLD_SOFT, 4, 8)
			end
			if useSprite and bossDef and atkClip then
				local unit = getBossDisplayScale() / PixelAtlasData.Metadata.TargetTexelDensity
				local cell = bossDef.CellSize
				local anchor = Instance.new("Part")
				anchor.Name = "ChargeSpriteGhost"
				anchor.Size = Vector3.new(0.2, 0.2, 0.2)
				anchor.Position = Vector3.new(pos.X, 1.0, pos.Z)
				anchor.Transparency = 1
				anchor.Anchored = true
				anchor.CanCollide = false
				anchor.CanQuery = false
				anchor.CanTouch = false
				anchor.CastShadow = false
				anchor.Parent = vfxFolder

				local bb = Instance.new("BillboardGui")
				bb.Adornee = anchor
				bb.Size = UDim2.fromScale(cell[1] * unit, cell[2] * unit)
				if bossDef.FeetAnchorPx then
					bb.StudsOffset = Vector3.new(
						(cell[1] / 2 - bossDef.FeetAnchorPx[1]) * unit * (if flipX then -1 else 1),
						(bossDef.FeetAnchorPx[2] - cell[2] / 2) * unit,
						0
					)
				end
				bb.AlwaysOnTop = false
				bb.LightInfluence = 0
				bb.Parent = anchor

				local img = Instance.new("ImageLabel")
				img.Size = UDim2.fromScale(1, 1)
				img.AnchorPoint = Vector2.new(0.5, 1)
				img.Position = UDim2.fromScale(0.5, 1)
				img.BackgroundTransparency = 1
				img.BorderSizePixel = 0
				img.ResampleMode = Enum.ResamplerMode.Pixelated
				img.ImageColor3 = ghostTint
				img.ImageTransparency = startTrans
				local frameIdx = if #atkClip.Frames >= 6
					then 4 + ((i - 1) % 3)
					else math.clamp(((i - 1) % #atkClip.Frames) + 1, 1, #atkClip.Frames)
				local r = atkClip.Frames[frameIdx]
				PixelSpriteAssets.assign(img, atkClip.Atlas)
				if flipX and atkClip.FlipXAllowed then
					img.ImageRectOffset = Vector2.new(r[1] + r[3], r[2])
					img.ImageRectSize = Vector2.new(-r[3], r[4])
				else
					img.ImageRectOffset = Vector2.new(r[1], r[2])
					img.ImageRectSize = Vector2.new(r[3], r[4])
				end
				img.Parent = bb

				local startT = os.clock()
				scheduleTask(true, epoch, function()
					local u = (os.clock() - startT) / fadeDur
					if u >= 1 or not anchor.Parent then
						return true
					end
					img.ImageTransparency = startTrans + u * (1 - startTrans)
					return false
				end, function()
					destroyIfAlive(anchor)
				end)
			end
		end)
	end
end

local function spawnScorchMark(center: Vector3, radius: number)
	if not vfxFolder or shouldHideSecondaryVFX() then
		return
	end
	local hotTint = if bossPhase == 2 then ECLIPSE_GOLD_SOFT else DEEP_VIOLET
	local coolTint = Color3.fromRGB(58, 46, 68)
	local scar, scarImg = makePixelFloorDecal(
		center,
		radius * 1.45,
		radius * 1.45,
		1.038,
		"decal_slam_crater",
		hotTint,
		0.18,
		-115,
		math.random() * math.pi * 2
	)
	local startTime = os.clock()
	local duration = 3.8
	scheduleTask(true, actionEpoch, function()
		local t = (os.clock() - startTime) / duration
		if t >= 1 then
			return true
		end
		if scarImg then
			scarImg.ImageColor3 = hotTint:Lerp(coolTint, math.min(1, t * 1.35))
			scarImg.ImageTransparency = 0.18 + t * 0.82
		else
			scar.Transparency = 0.45 + t * 0.55
		end
		return false
	end, function()
		destroyIfAlive(scar)
	end)
end

local function playIntroPillarVFX(startedAt: number, endsAt: number)
	if not vfxFolder or isInCamp() or Workspace:GetServerTimeNow() >= endsAt then
		return
	end
	local epoch = actionEpoch
	local hideSec = shouldHideSecondaryVFX()
	local reduce = shouldReduceFlashes()

	local pillar = Instance.new("Part")
	pillar.Name = "BossIntroPillar"
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Size = Vector3.new(58, 4.8, 4.8)
	pillar.CFrame = CFrame.new(BOSS_INTRO_POS.X, 30, BOSS_INTRO_POS.Z)
		* CFrame.Angles(0, 0, math.rad(90))
	pillar.Color = if reduce then ECLIPSE_GOLD else ECLIPSE_GOLD_SOFT
	pillar.Material = Enum.Material.SmoothPlastic
	pillar.Transparency = 1
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CanQuery = false
	pillar.CanTouch = false
	pillar.CastShadow = false
	pillar.Parent = vfxFolder

	local ring, _, ringStroke = makeFloorRing(BOSS_INTRO_POS, 2.0, DANGER_RED, 0.35, -88)
	local ringInner, _, ringInnerStroke =
		makeFloorRing(BOSS_INTRO_POS, 1.2, ECLIPSE_GOLD, 0.65, -86)

	local duration = math.max(0.001, endsAt - startedAt)
	local initialProgress = math.clamp((Workspace:GetServerTimeNow() - startedAt) / duration, 0, 1)
	local impactTriggered = initialProgress > 0.56

	scheduleTask(false, epoch, function()
		local progress = math.clamp((Workspace:GetServerTimeNow() - startedAt) / duration, 0, 1)
		if progress >= 0.20 and progress <= 0.56 then
			local pT = (progress - 0.20) / 0.36
			local pulse = math.sin(pT * math.pi)
			local coreW = if reduce then 3.6 + 2.4 * pulse else 4.8 + 3.2 * pulse
			pillar.Size = Vector3.new(58, coreW, coreW)
			pillar.Transparency = if reduce then 0.52 else 0.32
			local rD = 4 + 22 * pT
			ring.Size = Vector3.new(rD, 0.04, rD)
			ringStroke.Transparency = 0.22 + 0.55 * pT
			if not hideSec then
				local rIn = 2 + 14 * pT
				ringInner.Size = Vector3.new(rIn, 0.04, rIn)
				ringInnerStroke.Transparency = 0.42 + 0.50 * pT
			else
				ringInnerStroke.Transparency = 1
			end

			if not impactTriggered and progress >= 0.46 then
				impactTriggered = true
				addSafeShake(0.9, "Intro")
				if not hideSec then
					ScreenParticle2D.Burst("Intro")
					spawnScorchMark(BOSS_INTRO_POS, 9.0)
					spawnPixelBurst(
						Vector3.new(BOSS_INTRO_POS.X, 2.0, BOSS_INTRO_POS.Z),
						DEEP_VIOLET,
						ECLIPSE_GOLD,
						22,
						15
					)
				end
			end
		elseif progress > 0.56 and progress < 0.78 then
			local fadeT = (progress - 0.56) / 0.22
			pillar.Transparency = math.min(1, 0.52 + fadeT * 0.48)
			ringStroke.Transparency = math.min(1, 0.55 + fadeT * 0.45)
			ringInnerStroke.Transparency = math.min(1, 0.72 + fadeT * 0.28)
		else
			pillar.Transparency = 1
			ringStroke.Transparency = if progress < 0.20 then 0.72 - progress * 2.0 else 1
			ringInnerStroke.Transparency = 1
		end
		return progress >= 1
	end, function()
		destroyIfAlive(pillar)
		destroyIfAlive(ring)
		destroyIfAlive(ringInner)
	end)
end

local function playBossDefeatBurst(center: Vector3, radius: number, duration: number)
	if not vfxFolder or isInCamp() then
		return
	end
	addSafeShake(1.0, "Death")
	if not shouldHideSecondaryVFX() then
		ScreenParticle2D.Burst("Dawn")
		spawnPixelBurst(
			Vector3.new(center.X, 2.8, center.Z),
			ECLIPSE_GOLD_SOFT,
			DEEP_VIOLET,
			28,
			16
		)
	end

	local startTrans = if shouldReduceFlashes() then 0.48 else 0.22
	local flash, _, flashStroke = makeFloorRing(center, 1.0, ECLIPSE_GOLD_SOFT, startTrans, -72)
	local burstDur = math.min(0.60, duration)
	local startTime = os.clock()
	local epoch = actionEpoch
	scheduleTask(true, epoch, function()
		local t = math.clamp((os.clock() - startTime) / burstDur, 0, 1)
		local d = math.max(1, radius * 2 * t)
		flash.Size = Vector3.new(d, 0.04, d)
		flashStroke.Transparency = startTrans + t * (1 - startTrans)
		return t >= 1
	end, function()
		destroyIfAlive(flash)
	end)
end

local function spawnTwinShockwave(center: Vector3, maxRadius: number, isGold: boolean)
	if not vfxFolder or shouldHideSecondaryVFX() then
		return
	end
	local colOuter = if isGold then ECLIPSE_GOLD else DEEP_VIOLET
	local colInner = if isGold then ECLIPSE_GOLD_SOFT else ECLIPSE_GOLD
	local baseO = if shouldReduceFlashes() then 0.50 else 0.24
	local baseI = if shouldReduceFlashes() then 0.58 else 0.34
	local outer, outerImg = makePixelFloorDecal(
		center,
		2.0,
		2.0,
		1.072,
		"decal_shockwave_ring",
		colOuter,
		baseO,
		-76,
		0
	)
	local inner, innerImg = makePixelFloorDecal(
		center,
		1.2,
		1.2,
		1.088,
		"decal_shockwave_ring",
		colInner,
		baseI,
		-72,
		math.rad(22.5)
	)
	local startT = os.clock()
	local dur = 0.32
	scheduleTask(true, actionEpoch, function()
		local u = math.clamp((os.clock() - startT) / dur, 0, 1)
		local ease = 1 - (1 - u) * (1 - u)
		local d1 = math.max(1.2, maxRadius * 1.9 * ease)
		local d2 = math.max(0.8, maxRadius * 1.4 * ease)
		outer.Size = Vector3.new(d1, 0.04, d1)
		inner.Size = Vector3.new(d2, 0.04, d2)
		if outerImg then
			outerImg.Rotation = u * 35
			outerImg.ImageTransparency = baseO + u * (1 - baseO)
		else
			outer.Transparency = baseO + u * (1 - baseO)
		end
		if innerImg then
			innerImg.Rotation = -u * 50
			innerImg.ImageTransparency = baseI + u * (1 - baseI)
		else
			inner.Transparency = baseI + u * (1 - baseI)
		end
		return u >= 1
	end, function()
		destroyIfAlive(outer)
		destroyIfAlive(inner)
	end)
end

local function spawnRainSkyLance(center: Vector3)
	if not vfxFolder or shouldHideSecondaryVFX() then
		return
	end
	local startPt = Vector3.new(center.X + 10.0, 20.0, center.Z - 6.0)
	local endPt = Vector3.new(center.X, 1.3, center.Z)
	local baseTrans = if shouldReduceFlashes() then 0.56 else 0.34

	local lance = Instance.new("Part")
	lance.Name = "RainCometStreak"
	lance.Size = Vector3.new(0.32, 0.32, 6.2)
	lance.CFrame = CFrame.lookAt(startPt, endPt)
	lance.Color = DANGER_RED
	lance.Material = Enum.Material.SmoothPlastic
	lance.Transparency = baseTrans
	lance.Anchored = true
	lance.CanCollide = false
	lance.CanQuery = false
	lance.CanTouch = false
	lance.CastShadow = false
	lance.Parent = vfxFolder

	local startT = os.clock()
	local dur = 0.22
	scheduleTask(true, actionEpoch, function()
		local u = math.clamp((os.clock() - startT) / dur, 0, 1)
		local pos = startPt:Lerp(endPt, u)
		local scale = 1 - u * 0.55
		lance.CFrame = CFrame.lookAt(pos, endPt)
		lance.Size = Vector3.new(
			math.max(0.08, 0.32 * scale),
			math.max(0.08, 0.32 * scale),
			6.2 * (1 - u * 0.35)
		)
		lance.Transparency = baseTrans + u * (1 - baseTrans)
		return u >= 1
	end, function()
		destroyIfAlive(lance)
	end)
end

local function playCircleTelegraph(
	center: Vector3,
	radius: number,
	duration: number,
	isPhaseShift: boolean,
	leaveScorch: boolean,
	startTime: number
)
	if not vfxFolder or isInCamp() then
		return
	end

	-- Danger telegraphs stay bright Danger Red #FF4048 across ALL tiers & ReduceFlashes
	local outerColor = if isPhaseShift then ECLIPSE_GOLD else DANGER_RED
	local innerColor = if isPhaseShift then ECLIPSE_GOLD_SOFT else DANGER_RED

	local outer, outerImg = makePixelFloorDecal(
		center,
		radius * 2,
		radius * 2,
		1.058,
		"telegraph_ring_outer",
		outerColor,
		0.08,
		-88,
		0
	)
	local inner, innerImg = makePixelFloorDecal(
		center,
		0.8,
		0.8,
		1.070,
		"telegraph_ring_fill",
		innerColor,
		0.42,
		-84,
		0
	)
	local lanceFired = false
	local epoch = actionEpoch

	scheduleTask(false, epoch, function()
		local t = math.clamp((Workspace:GetServerTimeNow() - startTime) / duration, 0, 1)
		local d = math.max(0.8, radius * 2 * t)
		inner.Size = Vector3.new(d, 0.04, d)
		if outerImg then
			outerImg.Rotation = t * 42
		end
		if innerImg then
			innerImg.ImageTransparency = 0.44 - t * 0.24
		else
			inner.Transparency = 0.46 - t * 0.26
		end

		if not lanceFired and not isPhaseShift and not leaveScorch and t >= 0.72 then
			lanceFired = true
			spawnRainSkyLance(center)
		end

		if t >= 1 then
			if outerImg then
				outerImg.ImageTransparency = if shouldReduceFlashes() then 0.26 else 0.06
			else
				outer.Transparency = if shouldReduceFlashes() then 0.28 else 0.1
			end
			if innerImg then
				innerImg.ImageTransparency = if shouldReduceFlashes() then 0.28 else 0.08
			else
				inner.Transparency = if shouldReduceFlashes() then 0.28 else 0.08
			end
			addSafeShake(
				if isPhaseShift then 0.85 else (if leaveScorch then 0.65 else 0.30),
				if isPhaseShift then "PhaseShift" else (if leaveScorch then "Slam" else "Rain")
			)
			if isPhaseShift then
				spawnTwinShockwave(center, radius * 1.35, true)
				spawnPhase2Pillar(center)
				if not shouldHideSecondaryVFX() then
					ScreenParticle2D.Burst("Phase2")
				end
				spawnPixelBurst(
					Vector3.new(center.X, 2.8, center.Z),
					ECLIPSE_GOLD_SOFT,
					DEEP_VIOLET,
					28,
					18
				)
			elseif leaveScorch then
				local isGold = bossPhase == 2
				spawnTwinShockwave(center, radius * 1.30, isGold)
				spawnGroundFissures(center, radius, isGold)
				spawnScorchMark(center, radius)
				spawnPixelBurst(
					Vector3.new(center.X, 1.8, center.Z),
					if isGold then ECLIPSE_GOLD_SOFT else ECLIPSE_GOLD,
					DEEP_VIOLET,
					18,
					14
				)
			else
				spawnTwinShockwave(center, radius * 1.1, false)
				spawnPixelBurst(
					Vector3.new(center.X, 1.6, center.Z),
					DANGER_RED,
					ECLIPSE_GOLD,
					8,
					10
				)
			end
			task.delay(0.14, function()
				destroyIfAlive(outer)
				destroyIfAlive(inner)
			end)
			return true
		end
		return false
	end, function()
		if not (Workspace:GetServerTimeNow() >= startTime + duration) then
			destroyIfAlive(outer)
			destroyIfAlive(inner)
		end
	end)
end

local function playChargeTelegraph(
	origin: Vector3,
	dir: Vector3,
	length: number,
	width: number,
	duration: number,
	capRadius: number?,
	startTime: number,
	travelDuration: number
)
	if not vfxFolder or isInCamp() then
		return
	end
	local flatDir = Vector3.new(dir.X, 0, dir.Z).Unit
	local radius = capRadius or (width * 0.5)
	local endPoint = origin + flatDir * length
	local yaw = math.atan2(-flatDir.X, -flatDir.Z)

	local startCap = makePixelFloorDecal(
		origin,
		radius * 2,
		radius * 2,
		1.056,
		"telegraph_ring_outer",
		DANGER_RED,
		0.18,
		-86,
		yaw
	)
	local endCap = makePixelFloorDecal(
		endPoint,
		radius * 2,
		radius * 2,
		1.056,
		"telegraph_ring_outer",
		DANGER_RED,
		0.14,
		-86,
		yaw
	)
	local mid = origin + flatDir * (length * 0.5)
	local outer, outerImg = makePixelFloorDecal(
		mid,
		width,
		math.max(0.2, length),
		1.058,
		"telegraph_charge_lane",
		DANGER_RED,
		0.10,
		-84,
		yaw
	)
	if outerImg then
		outerImg.Rotation = 180
	end

	-- Pixel-crisp SurfaceGui progress fill (replaces harsh 3D Material.Neon brick)
	local inner = Instance.new("Part")
	inner.Name = "ChargeFillPlate"
	inner.Size = Vector3.new(width * 0.72, 0.04, 0.5)
	inner.CFrame = CFrame.lookAt(
		Vector3.new(origin.X, 1.072, origin.Z),
		Vector3.new(origin.X, 1.072, origin.Z) + flatDir
	)
	inner.Transparency = 1
	inner.Anchored = true
	inner.CanCollide = false
	inner.CanQuery = false
	inner.CanTouch = false
	inner.CastShadow = false
	inner.Parent = vfxFolder
	local fillGui = Instance.new("SurfaceGui")
	fillGui.Face = Enum.NormalId.Top
	fillGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	fillGui.CanvasSize = Vector2.new(32, 64)
	fillGui.LightInfluence = 0
	fillGui.Brightness = 1.25
	fillGui.ZOffset = -82
	fillGui.AlwaysOnTop = false
	fillGui.ResetOnSpawn = false
	fillGui.Adornee = inner
	fillGui.Parent = inner
	local fillFrame = Instance.new("Frame")
	fillFrame.Size = UDim2.fromScale(1, 1)
	fillFrame.BackgroundColor3 = DANGER_RED
	fillFrame.BackgroundTransparency = 0.62
	fillFrame.BorderSizePixel = 0
	fillFrame.Parent = fillGui

	local epoch = actionEpoch
	local finishedNormally = false
	scheduleTask(false, epoch, function()
		local t = math.clamp((Workspace:GetServerTimeNow() - startTime) / duration, 0, 1)
		local curLen = math.max(0.2, length * t)
		local fillMid = origin + flatDir * (curLen * 0.5)
		inner.Size = Vector3.new(width * 0.72, 0.04, curLen)
		inner.CFrame = CFrame.lookAt(
			Vector3.new(fillMid.X, 1.072, fillMid.Z),
			Vector3.new(fillMid.X, 1.072, fillMid.Z) + flatDir
		)
		if outerImg then
			outerImg.ImageTransparency = 0.16 - math.sin(t * math.pi * 4) * 0.06
		end
		if t >= 1 then
			finishedNormally = true
			addSafeShake(0.55, "Charge")
			spawnChargeAfterimages(origin, flatDir, length, travelDuration, epoch)
			task.delay(
				math.max(0, startTime + duration + travelDuration - Workspace:GetServerTimeNow()),
				function()
					if epoch == actionEpoch and vfxFolder ~= nil then
						spawnTwinShockwave(endPoint, 6.0, bossPhase == 2)
						spawnPixelBurst(
							Vector3.new(endPoint.X, 2.0, endPoint.Z),
							if bossPhase == 2 then ECLIPSE_GOLD_SOFT else DEEP_VIOLET,
							ECLIPSE_GOLD,
							12,
							12
						)
					end
					destroyIfAlive(outer)
					destroyIfAlive(inner)
					destroyIfAlive(startCap)
					destroyIfAlive(endCap)
				end
			)
			return true
		end
		return false
	end, function()
		if not finishedNormally then
			destroyIfAlive(outer)
			destroyIfAlive(inner)
			destroyIfAlive(startCap)
			destroyIfAlive(endCap)
		end
	end)
end

function BossTelegraphVFX.Init(topDownCamApi: CameraApi)
	cameraApi = topDownCamApi

	if schedulerConn then
		schedulerConn:Disconnect()
		schedulerConn = nil
	end
	clearTasks(false)

	local existing = Workspace:FindFirstChild("VoxelDawnBossVFX")
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "VoxelDawnBossVFX"
	folder.Parent = Workspace
	vfxFolder = folder

	startScheduler()

	if inited then
		return
	end
	inited = true

	localPlayer:GetAttributeChangedSignal("LocationZone"):Connect(function()
		if isInCamp() then
			actionEpoch += 1
			clearTasks(false)
		end
	end)

	Remotes.GetEvent("BossStateChanged").OnClientEvent:Connect(function(state: any)
		if typeof(state.Phase) == "number" then
			bossPhase = state.Phase
		end
	end)

	Remotes.GetEvent("BossIntroState").OnClientEvent:Connect(function(state: any)
		if state.IntroActive == true then
			bossPhase = 1
			playIntroPillarVFX(state.IntroStartedAt, state.IntroEndsAt)
		else
			clearTasks(false)
		end
	end)

	Remotes.GetEvent("WaveStateChanged").OnClientEvent:Connect(function(state)
		if state.Phase == "GameOver" or state.Phase == "Intermission" then
			actionEpoch += 1
			bossPhase = 1
			clearTasks(false)
		end
	end)

	Remotes.GetEvent("BossTelegraph").OnClientEvent:Connect(function(payload: any)
		local attackType = payload.AttackType
		local start = payload.ServerTime or Workspace:GetServerTimeNow()
		local epoch = actionEpoch
		if attackType == "Slam" then
			playCircleTelegraph(
				payload.Center,
				payload.Radius,
				payload.Duration,
				false,
				true,
				start
			)
		elseif attackType == "PhaseShift" then
			playCircleTelegraph(
				payload.Center,
				payload.Radius,
				payload.Duration,
				true,
				false,
				start
			)
		elseif attackType == "BossDefeat" then
			actionEpoch += 1
			playBossDefeatBurst(payload.Center, payload.Radius or 18, payload.Duration or 1.30)
		elseif attackType == "Charge" then
			playChargeTelegraph(
				payload.Origin,
				payload.Direction,
				payload.Length,
				payload.Width,
				payload.Duration,
				payload.CapRadius,
				start,
				payload.ChargeDuration or 0.42
			)
		elseif attackType == "Rain" then
			local positions = payload.Positions
			local stagger = payload.Stagger or 0.18
			local dur = payload.Duration or 1.05
			if typeof(positions) == "table" and #positions > 0 then
				local enemiesFolder = Workspace:FindFirstChild("VoxelDawnEnemies")
				if enemiesFolder then
					for _, child in ipairs(enemiesFolder:GetChildren()) do
						if
							child:IsA("Model")
							and child:GetAttribute("EnemyKind") == "CrimsonWarden"
							and child.PrimaryPart
						then
							spawnRainChannelHalo(
								child.PrimaryPart.Position,
								dur + math.max(0, #positions - 1) * stagger
							)
							break
						end
					end
				end
			end
			for i, spot in ipairs(positions) do
				local at = start + (i - 1) * stagger
				task.delay(math.max(0, at - Workspace:GetServerTimeNow()), function()
					if
						epoch ~= actionEpoch
						or isInCamp()
						or Workspace:GetServerTimeNow() >= at + dur
					then
						return
					end
					playCircleTelegraph(spot, payload.Radius, dur, false, false, at)
				end)
			end
		end
	end)
end

return table.freeze(BossTelegraphVFX)
