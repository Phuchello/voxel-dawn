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
	local atkClip = bossDef and bossDef.Clips["attack"]
	local useSprite = bossDef ~= nil
		and atkClip ~= nil
		and #atkClip.Frames > 0
		and PixelSpriteAssets.ready(atkClip.Atlas)
	local flipX = flatDir.X < -0.05
	local ghostCount = 5
	local startTrans = if shouldReduceFlashes() then 0.62 else 0.45
	local fadeDur = 0.28

	for i = 1, ghostCount do
		local frac = (i - 0.5) / ghostCount
		local delaySec = travelDuration * frac
		task.delay(delaySec, function()
			if not vfxFolder or epoch ~= actionEpoch then
				return
			end
			local pos = origin + flatDir * (length * frac)
			if useSprite and bossDef and atkClip then
				local unit = (bossDef.RecommendedDisplayScale or 1.65)
					/ PixelAtlasData.Metadata.TargetTexelDensity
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
				img.ImageColor3 = Color3.fromRGB(246, 62, 82)
				img.ImageTransparency = startTrans
				local frameIdx = math.clamp(math.floor(frac * 10) + 1, 1, #atkClip.Frames)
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
				sil.Color = Color3.fromRGB(238, 52, 72)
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
	local scar = makeFloorCircle(
		Vector3.new(center.X, 1.03, center.Z),
		radius * 0.85,
		Color3.fromRGB(22, 16, 20),
		0.35
	)
	scar.Material = Enum.Material.SmoothPlastic
	scar.CFrame = CFrame.new(center.X, 1.03, center.Z) * CFrame.Angles(0, 0, math.rad(90))

	local startTime = os.clock()
	local duration = 5.0
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - startTime) / duration
		if t >= 1 then
			conn:Disconnect()
			scar:Destroy()
			return
		end
		scar.Transparency = 0.35 + t * 0.65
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

	local impactTriggered = false
	local duration = math.max(0.001, endsAt - startedAt)

	activeIntroConn = RunService.RenderStepped:Connect(function()
		local progress = math.clamp((Workspace:GetServerTimeNow() - startedAt) / duration, 0, 1)

		-- 0.40-0.90s (~progress 0.22..0.50): multi-layered sky-pillar slams onto (0, 1, -34)
		if progress >= 0.20 and progress <= 0.56 then
			local pT = (progress - 0.20) / 0.36
			local pulse = math.sin(pT * math.pi)
			local coreW = if shouldReduceFlashes() then 4.5 + 3.0 * pulse else 6.0 + 4.5 * pulse
			pillar.Size = Vector3.new(72, coreW, coreW)
			pillar.Transparency = if shouldReduceFlashes() then 0.36 else 0.10
			outerAura.Size = Vector3.new(72, coreW * 2.1, coreW * 2.1)
			outerAura.Transparency = if shouldReduceFlashes() then 0.72 else 0.56
			local rD = 4 + 26 * pT
			ring.Size = Vector3.new(0.08, rD, rD)
			ring.Transparency = 0.24 + 0.55 * pT
			local rIn = 2 + 16 * pT
			ringInner.Size = Vector3.new(0.08, rIn, rIn)
			ringInner.Transparency = 0.35 + 0.55 * pT

			if not impactTriggered and progress >= 0.46 then
				impactTriggered = true
				addSafeShake(0.9, "Intro")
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
	local outer = makeFloorCircle(
		Vector3.new(center.X, 1.07, center.Z),
		1.0,
		colOuter,
		if shouldReduceFlashes() then 0.52 else 0.25
	)
	local inner = makeFloorCircle(
		Vector3.new(center.X, 1.11, center.Z),
		0.6,
		colInner,
		if shouldReduceFlashes() then 0.62 else 0.35
	)
	local startT = os.clock()
	local dur = 0.32
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local u = math.clamp((os.clock() - startT) / dur, 0, 1)
		local ease = 1 - (1 - u) * (1 - u)
		local d1 = math.max(1, maxRadius * 2 * ease)
		local d2 = math.max(0.6, maxRadius * 1.48 * ease)
		outer.Size = Vector3.new(0.08, d1, d1)
		inner.Size = Vector3.new(0.08, d2, d2)
		outer.Transparency = (if shouldReduceFlashes() then 0.52 else 0.25) + u * 0.75
		inner.Transparency = (if shouldReduceFlashes() then 0.62 else 0.35) + u * 0.65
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
	local lance = Instance.new("Part")
	lance.Shape = Enum.PartType.Cylinder
	lance.Size = Vector3.new(38, 1.35, 1.35)
	lance.CFrame = CFrame.new(center.X, 20, center.Z) * CFrame.Angles(0, 0, math.rad(90))
	lance.Color = if shouldReduceFlashes()
		then Color3.fromRGB(224, 58, 72)
		else Color3.fromRGB(255, 146, 118)
	lance.Material = Enum.Material.Neon
	lance.Transparency = if shouldReduceFlashes() then 0.45 else 0.16
	lance.Anchored = true
	lance.CanCollide = false
	lance.CanQuery = false
	lance.CanTouch = false
	lance.CastShadow = false
	lance.Parent = vfxFolder
	local startT = os.clock()
	local dur = 0.24
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local u = math.clamp((os.clock() - startT) / dur, 0, 1)
		local w = math.max(0.1, 1.35 * (1 - u * 0.65))
		lance.Size = Vector3.new(38, w, w)
		lance.Transparency = (if shouldReduceFlashes() then 0.45 else 0.16) + u * 0.84
		if u >= 1 then
			conn:Disconnect()
			lance:Destroy()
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

	local outerColor = if isPhaseShift
		then Color3.fromRGB(255, 200, 56)
		else Color3.fromRGB(220, 34, 48)
	local innerColor = if isPhaseShift
		then Color3.fromRGB(255, 240, 120)
		else Color3.fromRGB(255, 76, 86)

	local outer = makeFloorCircle(center, radius, outerColor, 0.68)
	local inner = makeFloorCircle(center, 0.4, innerColor, 0.35)
	inner.CFrame = CFrame.new(center.X, 1.09, center.Z) * CFrame.Angles(0, 0, math.rad(90))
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
		local d = math.max(0.4, radius * 2 * t)
		inner.Size = Vector3.new(0.08, d, d)
		inner.Transparency = 0.45 - t * 0.25

		if not lanceFired and not isPhaseShift and not leaveScorch and t >= 0.72 then
			lanceFired = true
			spawnRainSkyLance(center)
		end

		if t >= 1 then
			conn:Disconnect()
			outer.Transparency = if shouldReduceFlashes() then 0.28 else 0.1
			inner.Transparency = if shouldReduceFlashes() then 0.25 else 0.05
			inner.Color = if shouldReduceFlashes()
				then (if isPhaseShift
					then Color3.fromRGB(240, 192, 64)
					else Color3.fromRGB(216, 48, 62))
				else Color3.fromRGB(255, 232, 180)
			addSafeShake(
				if isPhaseShift then 0.95 else (if leaveScorch then 0.7 else 0.35),
				if isPhaseShift then "PhaseShift" else (if leaveScorch then "Slam" else "Rain")
			)
			if isPhaseShift then
				spawnTwinShockwave(center, radius * 1.45, true)
				ScreenParticle2D.Burst("Phase2")
				spawnPixelBurst(
					Vector3.new(center.X, 2.8, center.Z),
					Color3.fromRGB(255, 224, 96),
					Color3.fromRGB(242, 62, 74),
					34,
					20
				)
			elseif leaveScorch then
				spawnTwinShockwave(center, radius * 1.40, false)
				spawnScorchMark(center, radius)
				spawnPixelBurst(
					Vector3.new(center.X, 1.8, center.Z),
					Color3.fromRGB(255, 82, 88),
					Color3.fromRGB(255, 198, 92),
					22,
					15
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

	-- Rounded start & end caps match exact swept-circle collision (3.6 stud radius -> 7.2 stud width)
	local startCap = makeFloorCircle(origin, radius, Color3.fromRGB(220, 34, 48), 0.68)
	local endCap = makeFloorCircle(endPoint, radius, Color3.fromRGB(220, 34, 48), 0.68)

	local mid = origin + flatDir * (length * 0.5)
	local baseCF =
		CFrame.lookAt(Vector3.new(mid.X, 1.06, mid.Z), Vector3.new(mid.X, 1.06, mid.Z) + flatDir)

	local outer = Instance.new("Part")
	outer.Size = Vector3.new(width, 0.08, math.max(0.1, length))
	outer.CFrame = baseCF
	outer.Color = Color3.fromRGB(220, 34, 48)
	outer.Material = Enum.Material.Neon
	outer.Transparency = 0.68
	outer.Anchored = true
	outer.CanCollide = false
	outer.CanQuery = false
	outer.CanTouch = false
	outer.CastShadow = false
	outer.Parent = vfxFolder

	local inner = Instance.new("Part")
	inner.Size = Vector3.new(width * 0.88, 0.08, 0.5)
	inner.CFrame = CFrame.lookAt(
		Vector3.new(origin.X, 1.09, origin.Z),
		Vector3.new(origin.X, 1.09, origin.Z) + flatDir
	)
	inner.Color = Color3.fromRGB(255, 92, 92)
	inner.Material = Enum.Material.Neon
	inner.Transparency = 0.35
	inner.Anchored = true
	inner.CanCollide = false
	inner.CanQuery = false
	inner.CanTouch = false
	inner.CastShadow = false
	inner.Parent = vfxFolder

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
		inner.Size = Vector3.new(width * 0.88, 0.08, curLen)
		inner.CFrame = CFrame.lookAt(
			Vector3.new(fillMid.X, 1.09, fillMid.Z),
			Vector3.new(fillMid.X, 1.09, fillMid.Z) + flatDir
		)
		if t >= 1 then
			conn:Disconnect()
			addSafeShake(0.6, "Charge")
			spawnChargeAfterimages(origin, flatDir, length, travelDuration, epoch)
			task.delay(
				math.max(0, startTime + duration + travelDuration - Workspace:GetServerTimeNow()),
				function()
					if epoch == actionEpoch and vfxFolder ~= nil then
						spawnPixelBurst(
							Vector3.new(endPoint.X, 2.0, endPoint.Z),
							Color3.fromRGB(255, 92, 88),
							Color3.fromRGB(255, 214, 112),
							12,
							12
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

	Remotes.GetEvent("BossIntroState").OnClientEvent:Connect(function(state: any)
		if state.IntroActive == true then
			playIntroPillarVFX(state.IntroStartedAt, state.IntroEndsAt)
		else
			clearIntroVFX()
		end
	end)

	Remotes.GetEvent("WaveStateChanged").OnClientEvent:Connect(function(state)
		if state.Phase == "GameOver" or state.Phase == "Intermission" then
			actionEpoch += 1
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
			for i, spot in ipairs(positions) do
				local at = start + (i - 1) * stagger
				task.delay(math.max(0, at - Workspace:GetServerTimeNow()), function()
					if
						epoch ~= actionEpoch
						or Workspace:GetServerTimeNow() >= at + payload.Duration
					then
						return
					end
					playCircleTelegraph(spot, payload.Radius, payload.Duration, false, false, at)
				end)
			end
		end
	end)
end

return table.freeze(BossTelegraphVFX)
