--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PixelAtlasData = require(ReplicatedStorage.Shared.Config.PixelAtlasData)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PixelSpriteAssets = require(script.Parent.PixelSpriteAssets)
local ScreenParticle2D = require(script.Parent.ScreenParticle2D)

type CameraApi = {
	AddShake: (number) -> (),
	ShakePreset: ((string) -> ())?,
}

local BossTelegraphVFX = {}

local localPlayer = Players.LocalPlayer
local vfxFolder: Folder? = nil
local cameraApi: CameraApi? = nil
local actionEpoch = 0
local bossPhase = 1
local activeIntroConn: RBXScriptConnection? = nil
local activeIntroParts: { BasePart } = {}

local BOSS_INTRO_POS = Vector3.new(0, 1.06, -34)

local function shouldReduceFlashes(): boolean
	return localPlayer:GetAttribute("ReduceFlashes") ~= false
end

local function shouldReduceShake(): boolean
	return localPlayer:GetAttribute("ReduceCameraShake") == true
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
		sg.Brightness = 1.4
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
	part.Material = Enum.Material.Neon
	part.Transparency = transparency
	return part, nil
end

local function makeFloorCircle(
	center: Vector3,
	radius: number,
	color: Color3,
	transparency: number
): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.08, radius * 2, radius * 2)
	part.CFrame = CFrame.new(center.X, 1.06, center.Z) * CFrame.Angles(0, 0, math.rad(90))
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Transparency = transparency
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = vfxFolder
	return part
end

local function clearIntroVFX()
	if activeIntroConn then
		activeIntroConn:Disconnect()
		activeIntroConn = nil
	end
	for _, p in ipairs(activeIntroParts) do
		p:Destroy()
	end
	table.clear(activeIntroParts)
end

local function shouldHideSecondaryVFX(): boolean
	return Workspace:GetAttribute("HideSecondaryVFX") == true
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
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.6, 0.35),
		NumberSequenceKeypoint.new(1, 0),
	})
	em.Lifetime = NumberRange.new(0.28, 0.58)
	em.Speed = NumberRange.new(speed * 0.55, speed)
	em.SpreadAngle = Vector2.new(82, 82)
	em.Drag = 3.5
	em.LightEmission = if shouldReduceFlashes() then 0.55 else 0.9
	em.Rate = 0
	em.Parent = anchor
	em:Emit(count)

	task.delay(0.85, function()
		if anchor.Parent then
			anchor:Destroy()
		end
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
	local hotColor = if isGold then Color3.fromRGB(255, 224, 96) else Color3.fromRGB(255, 86, 56)
	local coolColor = Color3.fromRGB(36, 18, 22)
	local cracks: { Part } = {}
	for i = 1, 6 do
		local ang = (i - 1) * (math.pi / 3) + (if i % 2 == 0 then 0.22 else -0.14)
		local len = radius * (if i % 2 == 0 then 1.08 else 0.86)
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local p = Instance.new("Part")
		p.Name = "SlamGroundFissure"
		p.Size = Vector3.new(0.42, 0.04, len)
		local mid = Vector3.new(center.X, 1.045, center.Z) + dir * (len * 0.45)
		p.CFrame = CFrame.lookAt(mid, mid + dir)
		p.Color = hotColor
		p.Material = Enum.Material.Neon
		p.Transparency = if shouldReduceFlashes() then 0.42 else 0.16
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = vfxFolder
		table.insert(cracks, p)
	end
	local startT = os.clock()
	local dur = 3.2
	local baseTrans = if shouldReduceFlashes() then 0.42 else 0.16
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local u = math.clamp((os.clock() - startT) / dur, 0, 1)
		for _, p in ipairs(cracks) do
			if p.Parent then
				p.Color = hotColor:Lerp(coolColor, math.min(1, u * 1.4))
				p.Transparency = baseTrans + u * (1 - baseTrans)
			end
		end
		if u >= 1 then
			conn:Disconnect()
			for _, p in ipairs(cracks) do
				p:Destroy()
			end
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
	pillar.Size = Vector3.new(72, 10, 10)
	pillar.CFrame = CFrame.new(center.X, 37, center.Z) * CFrame.Angles(0, 0, math.rad(90))
	pillar.Color = if shouldReduceFlashes()
		then Color3.fromRGB(240, 192, 68)
		else Color3.fromRGB(255, 238, 152)
	pillar.Material = Enum.Material.Neon
	pillar.Transparency = if shouldReduceFlashes() then 0.48 else 0.14
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CanQuery = false
	pillar.CanTouch = false
	pillar.CastShadow = false
	pillar.Parent = vfxFolder

	local startT = os.clock()
	local dur = 0.50
	local baseTrans = if shouldReduceFlashes() then 0.48 else 0.14
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local u = math.clamp((os.clock() - startT) / dur, 0, 1)
		local w = math.max(0.5, 10 * (1 + u * 0.85))
		pillar.Size = Vector3.new(72, w, w)
		pillar.Transparency = baseTrans + u * (1 - baseTrans)
		if u >= 1 then
			conn:Disconnect()
			pillar:Destroy()
		end
	end)
end

local function spawnRainChannelHalo(center: Vector3, duration: number)
	if not vfxFolder or shouldHideSecondaryVFX() then
		return
	end
	local baseTrans = if shouldReduceFlashes() then 0.42 else 0.16
	local ring, ringImg = makePixelFloorDecal(
		center,
		13.5,
		13.5,
		1.055,
		"decal_rain_sigil",
		Color3.new(1, 1, 1),
		baseTrans,
		-80,
		0
	)
	local startT = os.clock()
	local epoch = actionEpoch
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - startT
		if epoch ~= actionEpoch or elapsed >= duration or not ring.Parent then
			conn:Disconnect()
			ring:Destroy()
			return
		end
		local u = elapsed / math.max(0.05, duration)
		local pulse = 1 + math.sin(elapsed * 10) * 0.10
		local d = (13.5 + u * 4.5) * pulse
		ring.Size = Vector3.new(d, 0.04, d)
		if ringImg then
			ringImg.Rotation = (elapsed * 65) % 360
			ringImg.ImageTransparency = baseTrans + u * 0.35
		else
			ring.Transparency = baseTrans + u * 0.35
		end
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
	local ghostCount = 6
	local startTrans = if shouldReduceFlashes() then 0.62 else 0.42
	local fadeDur = 0.34
	local ghostTint = if bossPhase == 2
		then Color3.fromRGB(255, 198, 72)
		else Color3.fromRGB(246, 62, 82)

	for i = 1, ghostCount do
		local frac = (i - 0.5) / ghostCount
		local delaySec = travelDuration * frac
		task.delay(delaySec, function()
			if not vfxFolder or epoch ~= actionEpoch then
				return
			end
			local pos = origin + flatDir * (length * frac)
			-- Ground-skid ember trail along dash path
			if i == 1 or i == 3 or i == 5 then
				spawnPixelBurst(
					Vector3.new(pos.X, 1.35, pos.Z),
					ghostTint,
					Color3.fromRGB(255, 212, 112),
					6,
					9
				)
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
				-- Prefer blazing dash loop frames F4..F6 on charge_windup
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
				local c: RBXScriptConnection
				c = RunService.RenderStepped:Connect(function()
					local u = (os.clock() - startT) / fadeDur
					if u >= 1 or not anchor.Parent then
						c:Disconnect()
						anchor:Destroy()
						return
					end
					img.ImageTransparency = startTrans + u * (1 - startTrans)
				end)
			else
				local sil = Instance.new("Part")
				sil.Size = Vector3.new(3.2, 5.2, 1.4)
				sil.CFrame = CFrame.lookAt(
					Vector3.new(pos.X, 3.6, pos.Z),
					Vector3.new(pos.X, 3.6, pos.Z) + flatDir
				)
				sil.Color = ghostTint
				sil.Material = Enum.Material.Neon
				sil.Transparency = startTrans
				sil.Anchored = true
				sil.CanCollide = false
				sil.CanQuery = false
				sil.CanTouch = false
				sil.CastShadow = false
				sil.Parent = vfxFolder

				local startT = os.clock()
				local c: RBXScriptConnection
				c = RunService.RenderStepped:Connect(function()
					local u = (os.clock() - startT) / fadeDur
					if u >= 1 or not sil.Parent then
						c:Disconnect()
						sil:Destroy()
						return
					end
					sil.Transparency = startTrans + u * (1 - startTrans)
				end)
			end
		end)
	end
end

local function spawnScorchMark(center: Vector3, radius: number)
	if not vfxFolder then
		return
	end
	local hotTint = if bossPhase == 2 then Color3.fromRGB(255, 224, 128) else Color3.new(1, 1, 1)
	local coolTint = Color3.fromRGB(92, 68, 76)
	local scar, scarImg = makePixelFloorDecal(
		center,
		radius * 1.65,
		radius * 1.65,
		1.038,
		"decal_slam_crater",
		hotTint,
		0.05,
		-110,
		(math.random() * math.pi * 2)
	)
	local startTime = os.clock()
	local duration = 4.6
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - startTime) / duration
		if t >= 1 then
			conn:Disconnect()
			scar:Destroy()
			return
		end
		if scarImg then
			scarImg.ImageColor3 = hotTint:Lerp(coolTint, math.min(1, t * 1.35))
			scarImg.ImageTransparency = 0.05 + t * 0.95
		else
			scar.Transparency = 0.35 + t * 0.65
		end
	end)
end

local function playIntroPillarVFX(startedAt: number, endsAt: number)
	clearIntroVFX()
	if not vfxFolder or Workspace:GetServerTimeNow() >= endsAt then
		return
	end

	-- Multi-layered sky pillar (bright inner core + wide outer crimson aura)
	local pillar = Instance.new("Part")
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Size = Vector3.new(72, 6, 6)
	pillar.CFrame = CFrame.new(BOSS_INTRO_POS.X, 37, BOSS_INTRO_POS.Z)
		* CFrame.Angles(0, 0, math.rad(90))
	pillar.Color = if shouldReduceFlashes()
		then Color3.fromRGB(224, 52, 68)
		else Color3.fromRGB(255, 168, 174)
	pillar.Material = Enum.Material.Neon
	pillar.Transparency = 1
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CanQuery = false
	pillar.CanTouch = false
	pillar.CastShadow = false
	pillar.Parent = vfxFolder
	table.insert(activeIntroParts, pillar)

	local outerAura = Instance.new("Part")
	outerAura.Shape = Enum.PartType.Cylinder
	outerAura.Size = Vector3.new(72, 12, 12)
	outerAura.CFrame = pillar.CFrame
	outerAura.Color = Color3.fromRGB(210, 26, 48)
	outerAura.Material = Enum.Material.Neon
	outerAura.Transparency = 1
	outerAura.Anchored = true
	outerAura.CanCollide = false
	outerAura.CanQuery = false
	outerAura.CanTouch = false
	outerAura.CastShadow = false
	outerAura.Parent = vfxFolder
	table.insert(activeIntroParts, outerAura)

	local ring = makeFloorCircle(BOSS_INTRO_POS, 2.0, Color3.fromRGB(238, 54, 72), 0.72)
	table.insert(activeIntroParts, ring)

	local ringInner = makeFloorCircle(
		Vector3.new(BOSS_INTRO_POS.X, 1.10, BOSS_INTRO_POS.Z),
		1.2,
		Color3.fromRGB(255, 198, 96),
		0.85
	)
	table.insert(activeIntroParts, ringInner)

	local duration = math.max(0.001, endsAt - startedAt)
	local initialProgress = math.clamp((Workspace:GetServerTimeNow() - startedAt) / duration, 0, 1)
	local impactTriggered = initialProgress > 0.56
	local hideSec = shouldHideSecondaryVFX()

	activeIntroConn = RunService.RenderStepped:Connect(function()
		local progress = math.clamp((Workspace:GetServerTimeNow() - startedAt) / duration, 0, 1)

		-- 0.40-0.90s (~progress 0.22..0.50): multi-layered sky-pillar slams onto (0, 1, -34)
		if progress >= 0.20 and progress <= 0.56 then
			local pT = (progress - 0.20) / 0.36
			local pulse = math.sin(pT * math.pi)
			local coreW = if shouldReduceFlashes() then 4.5 + 3.0 * pulse else 6.0 + 4.5 * pulse
			pillar.Size = Vector3.new(72, coreW, coreW)
			pillar.Transparency = if shouldReduceFlashes() then 0.36 else 0.10
			if not hideSec then
				outerAura.Size = Vector3.new(72, coreW * 2.1, coreW * 2.1)
				outerAura.Transparency = if shouldReduceFlashes() then 0.72 else 0.56
				local rIn = 2 + 16 * pT
				ringInner.Size = Vector3.new(0.08, rIn, rIn)
				ringInner.Transparency = 0.35 + 0.55 * pT
			else
				outerAura.Transparency = 1
				ringInner.Transparency = 1
			end
			local rD = 4 + 26 * pT
			ring.Size = Vector3.new(0.08, rD, rD)
			ring.Transparency = 0.24 + 0.55 * pT

			if not impactTriggered and progress >= 0.46 then
				impactTriggered = true
				addSafeShake(0.9, "Intro")
				if not hideSec then
					ScreenParticle2D.Burst("Intro")
					spawnScorchMark(BOSS_INTRO_POS, 9.5)
					spawnPixelBurst(
						Vector3.new(BOSS_INTRO_POS.X, 2.0, BOSS_INTRO_POS.Z),
						Color3.fromRGB(255, 86, 94),
						Color3.fromRGB(255, 212, 118),
						26,
						16
					)
				end
			end
		elseif progress > 0.56 and progress < 0.78 then
			local fadeT = (progress - 0.56) / 0.22
			pillar.Transparency = math.min(1, 0.36 + fadeT * 0.64)
			outerAura.Transparency = math.min(1, 0.72 + fadeT * 0.28)
			ring.Transparency = math.min(1, 0.55 + fadeT * 0.45)
			ringInner.Transparency = math.min(1, 0.72 + fadeT * 0.28)
		else
			pillar.Transparency = 1
			outerAura.Transparency = 1
			ring.Transparency = if progress < 0.20 then 0.72 - progress * 2.2 else 1
			ringInner.Transparency = if progress < 0.20 then 0.85 - progress * 1.6 else 1
		end

		if progress >= 1 then
			clearIntroVFX()
		end
	end)
end

local function playBossDefeatBurst(center: Vector3, radius: number, duration: number)
	if not vfxFolder then
		return
	end
	addSafeShake(1.1, "Death")
	ScreenParticle2D.Burst("Dawn")
	-- Rising golden ash & ember shower synced with Boss dissolution ghost
	spawnPixelBurst(
		Vector3.new(center.X, 2.8, center.Z),
		Color3.fromRGB(255, 224, 96),
		Color3.fromRGB(255, 118, 64),
		34,
		18
	)

	local flashColor = if shouldReduceFlashes()
		then Color3.fromRGB(224, 162, 92)
		else Color3.fromRGB(255, 248, 220)
	local startTrans = if shouldReduceFlashes() then 0.35 else 0.05
	local flash = makeFloorCircle(center, 1.0, flashColor, startTrans)
	local rays: { { Part: Part, Angle: number } } = {}
	for i = 1, 8 do
		local angle = (i - 1) * (math.pi / 4)
		local ray = Instance.new("Part")
		ray.Size = Vector3.new(0.45, 0.25, 4)
		ray.Color = Color3.fromRGB(255, 214, 128)
		ray.Material = Enum.Material.Neon
		ray.Transparency = startTrans
		ray.Anchored = true
		ray.CanCollide = false
		ray.CanQuery = false
		ray.CanTouch = false
		ray.CastShadow = false
		ray.Parent = vfxFolder
		table.insert(rays, { Part = ray, Angle = angle })
	end

	local burstDur = math.min(0.65, duration)
	local startTime = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = math.clamp((os.clock() - startTime) / burstDur, 0, 1)
		local d = math.max(1, radius * 2 * t)
		flash.Size = Vector3.new(0.12, d, d)
		flash.Transparency = startTrans + t * (1 - startTrans)

		for _, item in ipairs(rays) do
			local dist = 2 + radius * 1.15 * t
			local dir = Vector3.new(math.cos(item.Angle), 0, math.sin(item.Angle))
			local pos = Vector3.new(center.X, 2.2, center.Z) + dir * dist
			item.Part.CFrame = CFrame.lookAt(pos, pos + dir)
			item.Part.Size = Vector3.new(0.45 * (1 - t * 0.5), 0.25, 4 + 6 * t)
			item.Part.Transparency = startTrans + t * (1 - startTrans)
		end

		if t >= 1 then
			conn:Disconnect()
			flash:Destroy()
			for _, item in ipairs(rays) do
				item.Part:Destroy()
			end
		end
	end)
end

local function spawnTwinShockwave(center: Vector3, maxRadius: number, isGold: boolean)
	if not vfxFolder or shouldHideSecondaryVFX() then
		return
	end
	local colOuter = if isGold then Color3.fromRGB(255, 212, 82) else Color3.fromRGB(246, 52, 72)
	local colInner = if isGold then Color3.fromRGB(255, 248, 198) else Color3.fromRGB(255, 196, 98)
	local baseO = if shouldReduceFlashes() then 0.42 else 0.10
	local baseI = if shouldReduceFlashes() then 0.50 else 0.18
	local outer, outerImg = makePixelFloorDecal(
		center,
		2.0,
		2.0,
		1.072,
		"decal_shockwave_ring",
		colOuter,
		baseO,
		-70,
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
		-65,
		math.rad(22.5)
	)
	local startT = os.clock()
	local dur = 0.34
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local u = math.clamp((os.clock() - startT) / dur, 0, 1)
		local ease = 1 - (1 - u) * (1 - u)
		local d1 = math.max(1.2, maxRadius * 2 * ease)
		local d2 = math.max(0.8, maxRadius * 1.48 * ease)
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
		if u >= 1 then
			conn:Disconnect()
			outer:Destroy()
			inner:Destroy()
		end
	end)
end

local function spawnRainSkyLance(center: Vector3)
	if not vfxFolder or shouldHideSecondaryVFX() then
		return
	end
	-- Diagonal 45-degree falling comet streak matching the pixel meteor angle
	local startPt = Vector3.new(center.X + 12.0, 23.0, center.Z - 7.0)
	local endPt = Vector3.new(center.X, 1.3, center.Z)
	local baseTrans = if shouldReduceFlashes() then 0.44 else 0.16

	local lance = Instance.new("Part")
	lance.Name = "RainCometStreak"
	lance.Size = Vector3.new(0.45, 0.45, 7.5)
	lance.CFrame = CFrame.lookAt(startPt, endPt)
	lance.Color = if shouldReduceFlashes()
		then Color3.fromRGB(224, 58, 72)
		else Color3.fromRGB(255, 118, 62)
	lance.Material = Enum.Material.Neon
	lance.Transparency = baseTrans
	lance.Anchored = true
	lance.CanCollide = false
	lance.CanQuery = false
	lance.CanTouch = false
	lance.CastShadow = false
	lance.Parent = vfxFolder

	local core = Instance.new("Part")
	core.Name = "RainCometCore"
	core.Size = Vector3.new(0.22, 0.22, 5.2)
	core.CFrame = lance.CFrame
	core.Color = Color3.fromRGB(255, 226, 138)
	core.Material = Enum.Material.Neon
	core.Transparency = baseTrans
	core.Anchored = true
	core.CanCollide = false
	core.CanQuery = false
	core.CanTouch = false
	core.CastShadow = false
	core.Parent = vfxFolder

	local startT = os.clock()
	local dur = 0.24
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local u = math.clamp((os.clock() - startT) / dur, 0, 1)
		local pos = startPt:Lerp(endPt, u)
		local scale = 1 - u * 0.60
		local cf = CFrame.lookAt(pos, endPt)
		lance.CFrame = cf
		lance.Size = Vector3.new(
			math.max(0.08, 0.45 * scale),
			math.max(0.08, 0.45 * scale),
			7.5 * (1 - u * 0.35)
		)
		lance.Transparency = baseTrans + u * (1 - baseTrans)
		core.CFrame = cf
		core.Size = Vector3.new(
			math.max(0.05, 0.22 * scale),
			math.max(0.05, 0.22 * scale),
			5.2 * (1 - u * 0.4)
		)
		core.Transparency = baseTrans + u * (1 - baseTrans)
		if u >= 1 then
			conn:Disconnect()
			lance:Destroy()
			core:Destroy()
		end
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
	if not vfxFolder then
		return
	end

	local outerColor = if isPhaseShift then Color3.fromRGB(255, 224, 96) else Color3.new(1, 1, 1)
	local innerColor = if isPhaseShift then Color3.fromRGB(255, 232, 120) else Color3.new(1, 1, 1)

	local outer, outerImg = makePixelFloorDecal(
		center,
		radius * 2,
		radius * 2,
		1.058,
		"telegraph_ring_outer",
		outerColor,
		0.12,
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
		0.38,
		-84,
		0
	)
	local lanceFired = false

	local epoch = actionEpoch
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		if epoch ~= actionEpoch then
			conn:Disconnect()
			outer:Destroy()
			inner:Destroy()
			return
		end
		local t = math.clamp((Workspace:GetServerTimeNow() - startTime) / duration, 0, 1)
		local d = math.max(0.8, radius * 2 * t)
		inner.Size = Vector3.new(d, 0.04, d)
		if outerImg then
			outerImg.Rotation = t * 42
		end
		if innerImg then
			innerImg.ImageTransparency = 0.42 - t * 0.22
		else
			inner.Transparency = 0.45 - t * 0.25
		end

		if not lanceFired and not isPhaseShift and not leaveScorch and t >= 0.72 then
			lanceFired = true
			spawnRainSkyLance(center)
		end

		if t >= 1 then
			conn:Disconnect()
			if outerImg then
				outerImg.ImageTransparency = if shouldReduceFlashes() then 0.30 else 0.08
			else
				outer.Transparency = if shouldReduceFlashes() then 0.28 else 0.1
			end
			if innerImg then
				innerImg.ImageTransparency = if shouldReduceFlashes() then 0.28 else 0.05
			else
				inner.Transparency = if shouldReduceFlashes() then 0.25 else 0.05
			end
			addSafeShake(
				if isPhaseShift then 0.95 else (if leaveScorch then 0.7 else 0.35),
				if isPhaseShift then "PhaseShift" else (if leaveScorch then "Slam" else "Rain")
			)
			if isPhaseShift then
				spawnTwinShockwave(center, radius * 1.45, true)
				spawnPhase2Pillar(center)
				ScreenParticle2D.Burst("Phase2")
				spawnPixelBurst(
					Vector3.new(center.X, 2.8, center.Z),
					Color3.fromRGB(255, 224, 96),
					Color3.fromRGB(242, 62, 74),
					34,
					20
				)
			elseif leaveScorch then
				local isGold = bossPhase == 2
				spawnTwinShockwave(center, radius * 1.40, isGold)
				spawnGroundFissures(center, radius, isGold)
				spawnScorchMark(center, radius)
				spawnPixelBurst(
					Vector3.new(center.X, 1.8, center.Z),
					if isGold then Color3.fromRGB(255, 214, 78) else Color3.fromRGB(255, 82, 88),
					Color3.fromRGB(255, 198, 92),
					22,
					15
				)
			else
				-- Staggered Blood Rain meteor impact burst & compact shockwave
				spawnTwinShockwave(center, radius * 1.15, false)
				spawnPixelBurst(
					Vector3.new(center.X, 1.6, center.Z),
					Color3.fromRGB(255, 78, 72),
					Color3.fromRGB(255, 178, 86),
					10,
					11
				)
			end
			task.delay(0.14, function()
				outer:Destroy()
				inner:Destroy()
			end)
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
	if not vfxFolder then
		return
	end
	local flatDir = Vector3.new(dir.X, 0, dir.Z).Unit
	local radius = capRadius or (width * 0.5)
	local endPoint = origin + flatDir * length
	local yaw = math.atan2(-flatDir.X, -flatDir.Z)

	-- Rounded start & end caps match exact swept-circle collision (3.6 stud radius -> 7.2 stud width)
	local startCap, startCapImg = makePixelFloorDecal(
		origin,
		radius * 2,
		radius * 2,
		1.056,
		"telegraph_ring_outer",
		Color3.new(1, 1, 1),
		0.25,
		-86,
		yaw
	)
	local endCap, endCapImg = makePixelFloorDecal(
		endPoint,
		radius * 2,
		radius * 2,
		1.056,
		"telegraph_ring_outer",
		Color3.new(1, 1, 1),
		0.20,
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
		Color3.new(1, 1, 1),
		0.14,
		-84,
		yaw
	)
	if outerImg then
		-- SurfaceGui Top maps image top (y=0) to local +Z; rotate 180 deg so chevrons point forward along -Z/flatDir
		outerImg.Rotation = 180
	end
	local inner = Instance.new("Part")
	inner.Size = Vector3.new(width * 0.66, 0.05, 0.5)
	inner.CFrame = CFrame.lookAt(
		Vector3.new(origin.X, 1.075, origin.Z),
		Vector3.new(origin.X, 1.075, origin.Z) + flatDir
	)
	inner.Color = Color3.fromRGB(255, 168, 56)
	inner.Material = Enum.Material.Neon
	inner.Transparency = 0.78
	inner.Anchored = true
	inner.CanCollide = false
	inner.CanQuery = false
	inner.CanTouch = false
	inner.CastShadow = false
	inner.Parent = vfxFolder
	local _ = startCapImg
	local _2 = endCapImg

	local epoch = actionEpoch
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		if epoch ~= actionEpoch then
			conn:Disconnect()
			startCap:Destroy()
			endCap:Destroy()
			outer:Destroy()
			inner:Destroy()
			return
		end
		local t = math.clamp((Workspace:GetServerTimeNow() - startTime) / duration, 0, 1)
		local curLen = math.max(0.2, length * t)
		local fillMid = origin + flatDir * (curLen * 0.5)
		inner.Size = Vector3.new(width * 0.72, 0.05, curLen)
		inner.CFrame = CFrame.lookAt(
			Vector3.new(fillMid.X, 1.075, fillMid.Z),
			Vector3.new(fillMid.X, 1.075, fillMid.Z) + flatDir
		)
		if outerImg then
			outerImg.ImageTransparency = 0.24 - math.sin(t * math.pi * 4) * 0.08
		end
		if t >= 1 then
			conn:Disconnect()
			addSafeShake(0.6, "Charge")
			spawnChargeAfterimages(origin, flatDir, length, travelDuration, epoch)
			task.delay(
				math.max(0, startTime + duration + travelDuration - Workspace:GetServerTimeNow()),
				function()
					if epoch == actionEpoch and vfxFolder ~= nil then
						spawnTwinShockwave(endPoint, 6.5, bossPhase == 2)
						spawnPixelBurst(
							Vector3.new(endPoint.X, 2.0, endPoint.Z),
							if bossPhase == 2
								then Color3.fromRGB(255, 212, 78)
								else Color3.fromRGB(255, 92, 88),
							Color3.fromRGB(255, 214, 112),
							14,
							13
						)
					end
					outer:Destroy()
					inner:Destroy()
					startCap:Destroy()
					endCap:Destroy()
				end
			)
		end
	end)
end

function BossTelegraphVFX.Init(topDownCamApi: CameraApi)
	cameraApi = topDownCamApi

	local existing = Workspace:FindFirstChild("VoxelDawnBossVFX")
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "VoxelDawnBossVFX"
	folder.Parent = Workspace
	vfxFolder = folder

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
			clearIntroVFX()
		end
	end)

	Remotes.GetEvent("WaveStateChanged").OnClientEvent:Connect(function(state)
		if state.Phase == "GameOver" or state.Phase == "Intermission" then
			actionEpoch += 1
			bossPhase = 1
			clearIntroVFX()
		end
	end)
	local event = Remotes.GetEvent("BossTelegraph")
	event.OnClientEvent:Connect(function(payload: any)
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
					if epoch ~= actionEpoch or Workspace:GetServerTimeNow() >= at + dur then
						return
					end
					playCircleTelegraph(spot, payload.Radius, dur, false, false, at)
				end)
			end
		end
	end)
end

return table.freeze(BossTelegraphVFX)
