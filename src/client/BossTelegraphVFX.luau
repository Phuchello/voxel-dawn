--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

type CameraApi = {
	AddShake: (number) -> (),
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

local function addSafeShake(intensity: number)
	if cameraApi and not shouldReduceShake() then
		cameraApi.AddShake(intensity)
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

local function playIntroPillarVFX(startedAt: number, endsAt: number)
	clearIntroVFX()
	if not vfxFolder or Workspace:GetServerTimeNow() >= endsAt then
		return
	end

	local pillar = Instance.new("Part")
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Size = Vector3.new(68, 8, 8)
	pillar.CFrame = CFrame.new(BOSS_INTRO_POS.X, 35, BOSS_INTRO_POS.Z)
		* CFrame.Angles(0, 0, math.rad(90))
	pillar.Color = if shouldReduceFlashes()
		then Color3.fromRGB(210, 48, 62)
		else Color3.fromRGB(255, 118, 128)
	pillar.Material = Enum.Material.Neon
	pillar.Transparency = 1
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CanQuery = false
	pillar.CanTouch = false
	pillar.CastShadow = false
	pillar.Parent = vfxFolder
	table.insert(activeIntroParts, pillar)

	local ring = makeFloorCircle(BOSS_INTRO_POS, 2.0, Color3.fromRGB(224, 48, 62), 0.72)
	table.insert(activeIntroParts, ring)

	local impactTriggered = false
	local duration = math.max(0.001, endsAt - startedAt)

	activeIntroConn = RunService.RenderStepped:Connect(function()
		local progress = math.clamp((Workspace:GetServerTimeNow() - startedAt) / duration, 0, 1)

		-- 0.40-0.90s (~progress 0.22..0.50): sky-pillar slams down onto (0, 1, -34)
		if progress >= 0.20 and progress <= 0.56 then
			local pT = (progress - 0.20) / 0.36
			local width = if shouldReduceFlashes()
				then 5.5 + 3.5 * math.sin(pT * math.pi)
				else 7 + 5 * math.sin(pT * math.pi)
			pillar.Size = Vector3.new(68, width, width)
			pillar.Transparency = if shouldReduceFlashes() then 0.38 else 0.12
			local rD = 4 + 24 * pT
			ring.Size = Vector3.new(0.08, rD, rD)
			ring.Transparency = 0.28 + 0.55 * pT

			if not impactTriggered and progress >= 0.48 then
				impactTriggered = true
				addSafeShake(0.85)
			end
		elseif progress > 0.56 and progress < 0.75 then
			local fadeT = (progress - 0.56) / 0.19
			pillar.Transparency = math.min(1, 0.38 + fadeT * 0.62)
			ring.Transparency = math.min(1, 0.6 + fadeT * 0.4)
		else
			pillar.Transparency = 1
			ring.Transparency = if progress < 0.20 then 0.72 - progress * 2 else 1
		end

		if progress >= 1 then
			clearIntroVFX()
		end
	end)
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

local function playBossDefeatBurst(center: Vector3, radius: number, duration: number)
	if not vfxFolder then
		return
	end
	addSafeShake(1.1)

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

		if t >= 1 then
			conn:Disconnect()
			outer.Transparency = if shouldReduceFlashes() then 0.28 else 0.1
			inner.Transparency = if shouldReduceFlashes() then 0.25 else 0.05
			inner.Color = if shouldReduceFlashes()
				then (if isPhaseShift
					then Color3.fromRGB(240, 192, 64)
					else Color3.fromRGB(216, 48, 62))
				else Color3.fromRGB(255, 232, 180)
			addSafeShake(if isPhaseShift then 0.9 else 0.7)
			if leaveScorch then
				spawnScorchMark(center, radius)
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
			addSafeShake(0.6)
			task.delay(
				math.max(0, startTime + duration + travelDuration - Workspace:GetServerTimeNow()),
				function()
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
