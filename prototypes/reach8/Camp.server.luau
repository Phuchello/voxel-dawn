assert(game:GetService("RunService"):IsStudio(), "Studio preview only")
local R = game:GetService("ReplicatedStorage")
local P = game:GetService("Players")
local L = require(R:WaitForChild("Layout"))
local RiverShape = require(R:WaitForChild("RiverShape"))
local guns = require(R.Weapons)
local pos = L.pos
local world = Instance.new("Folder")
world.Name = "EmberReach"

local SPAWN_LOCAL = Vector3.new(-2.5, 0, 5.5)

local function box(name, x, y, z, w, h, d, color, hidden)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = Vector3.new(w, h, d)
	p.Position = pos(x, y, z)
	p.Color = color or Color3.fromRGB(34, 43, 63)
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = hidden and 1 or 0
	p.CastShadow = false
	p.Parent = world
	return p
end

local function guard(name, x, yBase, z, w, d)
	local p = box(name, x, yBase + 2.5, z, w, 5, d, nil, true)
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function deck(name, x, y, z, w, d, tile, canCollide, color)
	local p = box(name, x, y - 1, z, w, 2, d, color or Color3.fromRGB(52, 62, 78))
	if tile then
		p:SetAttribute("Floor", tile)
	end
	if canCollide == false then
		p.CanCollide = false
	end
	return p
end

-- Invisible smooth WedgePart ramp bridging visual stepped stairs/slopes without Humanoid snagging.
-- Local WedgePart slopes up from -Z (low) to +Z (high).
local function rampN(name, x, yBottom, yTop, zSouth, zNorth, width)
	local height = math.abs(yTop - yBottom)
	local depth = math.abs(zSouth - zNorth)
	local p = Instance.new("WedgePart")
	p.Name = name
	p.Anchored = true
	p.Transparency = 1
	p.CanCollide = true
	p.CanTouch = false
	p.CastShadow = false
	p.Size = Vector3.new(width, height, depth)
	p.CFrame = CFrame.new(pos(x, (yBottom + yTop) / 2, (zSouth + zNorth) / 2))
		* CFrame.Angles(0, math.pi, 0)
	p:SetAttribute("WalkRamp", true)
	p.Parent = world
	return p
end

-- Slopes up from East (+X, low) to West (-X, high) via yaw = -pi/2.
local function rampW(name, xEast, xWest, yBottom, yTop, zCenter, width)
	local height = math.abs(yTop - yBottom)
	local depth = math.abs(xEast - xWest)
	local p = Instance.new("WedgePart")
	p.Name = name
	p.Anchored = true
	p.Transparency = 1
	p.CanCollide = true
	p.CanTouch = false
	p.CastShadow = false
	p.Size = Vector3.new(width, height, depth)
	p.CFrame = CFrame.new(pos((xEast + xWest) / 2, (yBottom + yTop) / 2, zCenter))
		* CFrame.Angles(0, -math.pi / 2, 0)
	p:SetAttribute("WalkRamp", true)
	p.Parent = world
	return p
end

-- Slopes up from West (-X, low) to East (+X, high) via yaw = +pi/2.
local function rampE(name, xWest, xEast, yBottom, yTop, zCenter, width)
	local height = math.abs(yTop - yBottom)
	local depth = math.abs(xEast - xWest)
	local p = Instance.new("WedgePart")
	p.Name = name
	p.Anchored = true
	p.Transparency = 1
	p.CanCollide = true
	p.CanTouch = false
	p.CastShadow = false
	p.Size = Vector3.new(width, height, depth)
	p.CFrame = CFrame.new(pos((xWest + xEast) / 2, (yBottom + yTop) / 2, zCenter))
		* CFrame.Angles(0, math.pi / 2, 0)
	p:SetAttribute("WalkRamp", true)
	p.Parent = world
	return p
end

-- === CONTINUOUS ANCIENT VALLEY GROUND (SINGLE SEAMLESS SLAB — ZERO STRAIGHT CUTOUT LINES!) ===
local grassCol = Color3.fromRGB(46, 66, 58)
local ridgeCol = Color3.fromRGB(54, 62, 82)
local ridgeHighCol = Color3.fromRGB(64, 72, 96)

deck("ValleyFloor", 0, 0, 0, 230.0, 190.0, "valley_grass", true, grassCol)

-- === ASYMMETRICAL NORTHERN MOUNTAIN RIDGE & SUN GATE TERRACE ===
-- GateCourt (y = +4, asymmetrical slightly offset east: x in [-12.5, +16.5], z in [-38, -24])
deck("GateCourt", 2.0, 4, -31.0, 29.0, 14.0, "r_slate", true, Color3.fromRGB(70, 78, 96))
-- Irregular NE terrace wing step for natural asymmetry
deck("GateCourtWing", 15.5, 4, -33.5, 7.0, 9.0, "r_slate", true, Color3.fromRGB(66, 74, 92))

-- Winding asymmetrical stairway leading from Central Plaza -> Sun Gate
deck("Landing", 0.5, 2, -17.5, 14.0, 6.0, "r_slate", true, Color3.fromRGB(66, 74, 92))
for i = 1, 4 do
	deck("Lower", -1.5, i * 0.5, -10.5 - i, 10.0, 1.0, "camp_step", false)
	deck("Upper", 1.5, 2 + i * 0.5, -20.5 - i, 10.0, 1.0, "camp_step", false)
end
rampN("LowerRamp", -1.5, 0, 2, -10.5, -14.5, 10.0)
rampN("UpperRamp", 1.5, 2, 4, -20.5, -24.5, 10.0)

-- Invisible mountain boundary colliders (visuals use L0 v93_valley_backdrop + v93_pine_cluster — zero untextured boxes!)
box("MountainNW_Low", -28.0, 2.2, -37.0, 32.0, 4.4, 18.0, ridgeCol, true)
box("MountainNW_Mid", -32.0, 4.6, -46.0, 36.0, 9.2, 16.0, ridgeHighCol, true)
box("MountainNW_Peak", -20.0, 6.0, -52.0, 26.0, 12.0, 18.0, ridgeHighCol, true)
box("MountainN_GapFloor", 1.5, 1.0, -54.0, 19.0, 2.0, 26.0, Color3.fromRGB(40, 48, 66), true)
box("MountainNE_Low", 28.0, 2.0, -34.0, 26.0, 4.0, 18.0, ridgeCol, true)
box("MountainNE_Mid", 32.0, 4.2, -45.0, 34.0, 8.4, 18.0, ridgeHighCol, true)
box("MountainNE_Peak", 22.0, 5.8, -53.0, 24.0, 11.6, 16.0, ridgeHighCol, true)
box("MountainGorgeE", 42.0, 2.8, -33.0, 24.0, 5.6, 17.0, ridgeCol, true)
-- Irregular waterfall cliff collision footprint (visuals use real v93_waterfall_cliff sprite — zero rectangular boxes!)
local wfCap = box("WaterfallCliffCol", 33.2, 3.0, -21.2, 19.6, 6.0, 5.2, nil, true)
wfCap.CanQuery = false
wfCap.CanTouch = false
box("MountainRimFarW", -68.0, 3.8, -42.0, 54.0, 7.6, 26.0, ridgeCol, true)
box("MountainRimFarE", 74.0, 3.5, -40.0, 56.0, 7.0, 26.0, ridgeCol, true)

-- === WEST FOOTHILL SHELF (y = +2) ===
deck("Forge", -29.5, 2, -14.0, 19.0, 14.0, "r_brick", true, Color3.fromRGB(78, 66, 62))
-- Two natural approaches: South haul ramp toward Training Yard + East ramp from Hearth
for i = 1, 4 do
	deck("ForgeStepS", -29.0, i * 0.5, -3.0 - i, 8.0, 1.0, "camp_step", false)
end
rampN("ForgeRampS", -29.0, 0, 2, -3.0, -7.0, 8.0)
for i = 1, 4 do
	deck("ForgeStepE", -16.0 - i, i * 0.5, -12.0, 1.0, 7.0, "camp_step", false)
end
rampW("ForgeRampE", -16.0, -20.0, 0, 2, -12.0, 7.0)
-- Invisible ridge colliders behind Forge (zero flat grey boxes protruding left of Forge!)
box("WestMineRidge", -52.5, 2.6, -26.0, 16.0, 5.2, 14.0, ridgeCol, true)
box("WestMineRidgeBack", -58.0, 4.0, -26.0, 22.0, 8.0, 24.0, ridgeHighCol, true)

-- === REAL WALKABLE ARCHED EAST BRIDGE (0 -> +0.75 crown -> 0, zero snagging!) ===
rampE("BridgeRampW", 24.8, 28.0, 0, 0.75, 4.5, 4.4)
local bridgeCrown = box("BridgeCrown", 30.8, 0.75 - 0.15, 4.5, 5.6, 0.3, 4.4, nil, true)
bridgeCrown:SetAttribute("WalkRamp", true)
rampW("BridgeRampE", 36.8, 33.6, 0, 0.75, 4.5, 4.4)

-- === INVISIBLE PERIMETER PLAY BOUNDS (camera stays deep inside continuous valley!) ===
-- Outer playable box: x in [-43, +49], z in [-36, +26]
guard("Guard_OuterW", -43.5, 0, -5.0, 1.0, 64.0)
guard("Guard_OuterE", 51.0, 0, -5.0, 1.0, 64.0)
guard("Guard_OuterS", 3.5, 0, 26.5, 95.0, 1.0)
guard("Guard_OuterN_W", -28.0, 0, -36.5, 32.0, 1.0)
guard("Guard_OuterN_E", 35.0, 0, -36.5, 33.0, 1.0)
-- GateCourt terrace rails (open mouth for UpperRamp at x in [-3.5, +6.5])
guard("Guard_GateN", 2.0, 4, -38.2, 30.0, 0.8)
guard("Guard_GateW", -12.8, 4, -31.0, 0.8, 14.6)
guard("Guard_GateE", 19.2, 4, -31.0, 0.8, 16.0)
guard("Guard_GateSL", -8.2, 4, -23.8, 9.4, 0.8)
guard("Guard_GateSR", 12.2, 4, -23.8, 11.4, 0.8)
-- Landing rails
guard("Guard_LandW", -6.8, 2, -17.5, 0.8, 6.4)
guard("Guard_LandE", 7.8, 2, -17.5, 0.8, 6.4)
-- Forge foothill rails (open mouths for ForgeRampS x in [-33,-25] & ForgeRampE z in [-15.5,-8.5])
guard("Guard_ForgeN", -29.5, 2, -21.2, 19.6, 0.8)
guard("Guard_ForgeW", -39.2, 2, -14.0, 0.8, 14.6)
guard("Guard_ForgeSL", -36.2, 2, -6.8, 6.4, 0.8)
guard("Guard_ForgeSR", -22.4, 2, -6.8, 5.2, 0.8)
guard("Guard_ForgeEN", -19.8, 2, -18.4, 0.8, 5.6)
guard("Guard_ForgeES", -19.8, 2, -7.6, 0.8, 1.8)
-- === V9.3 CURVED SEGMENTED RIVER SHORELINE COLLISION (derived from shared RiverShape!) ===
-- Zero straight walls at X=25/36.8! Oriented overlapping segments follow both curved banks tightly.
do
	local zMin, zMax, step = -18.5, 28.0, 2.0
	local function addShoreSeg(name, x1, z1, x2, z2)
		local mx, mz = (x1 + x2) * 0.5, (z1 + z2) * 0.5
		local dx, dz = x2 - x1, z2 - z1
		local segLen = math.sqrt(dx * dx + dz * dz) + 0.55
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = true
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Size = Vector3.new(0.65, 5.0, segLen)
		p.CFrame = CFrame.lookAt(pos(mx, 2.5, mz), pos(x2, 2.5, z2))
		p.Parent = world
	end

	local segIdx = 0
	local function addShoreSpan(spanStart, spanEnd)
		local z = spanStart
		while z < spanEnd - 0.01 do
			local zNext = math.min(spanEnd, z + step)
			segIdx += 1
			local _, _, _, xw1, xe1 = RiverShape.sample(z)
			local _, _, _, xw2, xe2 = RiverShape.sample(zNext)
			addShoreSeg("BrookW_" .. segIdx, xw1 - 0.25, z, xw2 - 0.25, zNext)
			addShoreSeg("BrookE_" .. segIdx, xe1 + 0.25, z, xe2 + 0.25, zNext)
			z = zNext
		end
	end
	-- Exact cut strictly at BridgeZMin (2.2) & BridgeZMax (6.8) — ZERO 0.7-stud corner gaps!
	addShoreSpan(zMin, RiverShape.BridgeZMin)
	addShoreSpan(RiverShape.BridgeZMax, zMax)
	-- Close north plunge-pool rim cleanly against cliff base
	local _, _, _, xwN, xeN = RiverShape.sample(zMin)
	local poolCap = guard("BrookN_Cap", (xwN + xeN) * 0.5, 0, zMin, (xeN - xwN) + 1.2, 0.8)
	poolCap.CanQuery = false
	poolCap.CanTouch = false
end
-- Arched bridge parapets seated at crown elevation (aligned to BridgeZMin / BridgeZMax)
guard("Guard_BridgeN", RiverShape.BridgeCenterX, 0.75, RiverShape.BridgeZMin - 0.12, 12.6, 0.45)
guard("Guard_BridgeS", RiverShape.BridgeCenterX, 0.75, RiverShape.BridgeZMax + 0.12, 12.6, 0.45)

-- Functional building & prop colliders
box("AmberTreeTrunk", -15.5, 2, -8.5, 2.6, 4, 2.2, nil, true)
box("GuildHouse", 18.0, 3, -15.0, 14.0, 6, 6.5, nil, true)
box("Smithy", -28.5, 4, -17.5, 14.0, 5, 5.0, nil, true)

-- === RELAY TRIAL ARENA (continuous dark valley floor below — ZERO ocean!) ===
deck("TrialFloorOuter", 0, -1.6, -110, 160, 100, nil, false, Color3.fromRGB(28, 36, 52))
deck("Trial", 0, 0, -110, 38, 32, "r_slate", true, Color3.fromRGB(62, 70, 88))
for _, z in { -126, -94 } do
	box("Bound", 0, 2, z, 38, 5, 0.5, nil, true)
end
for _, x in { -19, 19 } do
	box("Bound", x, 2, -110, 0.5, 5, 32, nil, true)
end

-- Only 6 functional sites (Dock removed in V9)
for id, s in pairs(L.Sites) do
	local v = s.Pos - L.Origin
	if id == "Gate" then
		box("GatePillarL", v.X - 4.6, v.Y + 2, v.Z, 3.2, 4, 2.5, nil, true)
		box("GatePillarR", v.X + 4.6, v.Y + 2, v.Z, 3.2, 4, 2.5, nil, true)
		box("GateThresholdBack", v.X, v.Y + 2, v.Z - 1.8, 6.2, 4, 0.8, nil, true)
	else
		local w = ({ Guild = 7.5, Fire = 4.0, Range = 3.0, Wardrobe = 6.0, Workshop = 6.5 })[id]
		box(id, v.X, v.Y + 2, v.Z, w, 4, 2.5, nil, true)
	end
end

local spawnPoint = Instance.new("SpawnLocation")
spawnPoint.Name = "Arrival"
spawnPoint.Anchored = true
spawnPoint.Transparency = 1
spawnPoint.CanCollide = false
spawnPoint.Size = Vector3.new(5, 0.2, 3)
spawnPoint.Position = pos(SPAWN_LOCAL.X, 0.1, SPAWN_LOCAL.Z)
spawnPoint.Neutral = true
spawnPoint.Duration = 0
spawnPoint.Parent = world
local event = Instance.new("RemoteEvent")
event.Name = "CampAction"
event.Parent = R
world.Parent = workspace

local clock = function()
	return workspace:GetServerTimeNow()
end
local state, ready, playing, records = {}, {}, {}, {}
local start, deadline, mask, serial = nil, nil, 0, 0
local function root(p)
	local c = p.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0 and c:FindFirstChild("HumanoidRootPart")
end
local function move(p, zone)
	local b = state[p]
	if not b then
		return
	end
	b.hits = {}
	b.nextShot = 0
	b.ammo = nil
	p:SetAttribute("LocationZone", zone)
	p:SetAttribute("Ready", false)
	local hr = root(p)
	if hr then
		hr.AssemblyLinearVelocity = Vector3.zero
		local spawnX = zone == "Arena" and 0 or SPAWN_LOCAL.X
		local spawnZ = zone == "Arena" and -110 or SPAWN_LOCAL.Z
		hr.CFrame = CFrame.new(pos(spawnX + (p.UserId % 3 - 1) * 2.5, 3.5, spawnZ))
	end
end
local function clear(p)
	ready[p] = nil
	playing[p] = nil
	deadline = nil
	p:SetAttribute("Ready", false)
end
local function add(p)
	if state[p] then
		return
	end
	state[p] = { hits = {}, nextShot = 0, lock = 0 }
	p:SetAttribute("LocationZone", "Camp")
	p.CharacterAdded:Connect(function(character)
		local h = character:WaitForChild("Humanoid")
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		clear(p)
		p:SetAttribute("LocationZone", "Camp")
		task.wait(0.05)
		local hr = character:FindFirstChild("HumanoidRootPart")
		if hr and p:GetAttribute("LocationZone") == "Camp" then
			hr.AssemblyLinearVelocity = Vector3.zero
			hr.CFrame = CFrame.new(pos(SPAWN_LOCAL.X, 3.2, SPAWN_LOCAL.Z))
		end
	end)
end
P.PlayerAdded:Connect(add)
for _, p in P:GetPlayers() do
	add(p)
end
P.PlayerRemoving:Connect(function(p)
	clear(p)
	state[p] = nil
end)
local function finish(win)
	local elapsed = clock() - start
	for p in pairs(playing) do
		if win then
			local prev = records[p.UserId]
			if not prev or elapsed < prev.time then
				records[p.UserId] = { name = p.Name, time = elapsed }
			end
		end
		move(p, "Camp")
		event:FireClient(p, win and string.format("Relay cleared   %.2fs", elapsed) or "Time up")
	end
	playing = {}
	start = nil
	mask = 0
end
local function train(p, b, t)
	if t < b.nextShot then
		return
	end
	local g = guns[b.shotgun and "PixelShotgun" or "VoxelRifle"]
	b.ammo = (b.ammo or g.MagazineSize) - 1
	b.nextShot = t + (b.ammo == 0 and g.ReloadTime or 1 / g.FireRate)
	local dmg = g.Damage * g.Pellets
	table.insert(b.hits, { t, dmg })
	while #b.hits > 0 and b.hits[1][1] < t - 5 do
		table.remove(b.hits, 1)
	end
	local total = 0
	for _, hit in b.hits do
		total += hit[2]
	end
	event:FireClient(
		p,
		string.format(
			"%s    %d damage   %.1f DPS / 5s    %s",
			g.DisplayName,
			dmg,
			total / 5,
			b.ammo == 0 and "Reloading" or tostring(b.ammo)
		),
		true
	)
	if b.ammo == 0 then
		b.ammo = nil
	end
end
event.OnServerEvent:Connect(function(p, action, id, version)
	local b, hr, t = state[p], root(p), clock()
	if not b or not hr or t < b.lock or version ~= serial then
		return
	end
	b.lock = t + 0.08
	if action == "back" then
		if ready[p] then
			clear(p)
		elseif playing[p] then
			clear(p)
			move(p, "Camp")
		end
		return
	end
	if playing[p] or L.closest(hr.Position) ~= id or not id then
		return
	end
	if action == "swap" and id == "Range" then
		if b.nextShot > t then
			return
		end
		b.shotgun = not b.shotgun
		b.ammo = nil
		event:FireClient(p, b.shotgun and "Pixel Shotgun" or "Voxel Rifle")
		return
	end
	if action ~= "use" then
		return
	end
	if id == "Gate" then
		if start then
			return
		end
		if ready[p] then
			clear(p)
		elseif not ready[p] then
			local queued = 0
			for _ in pairs(ready) do
				queued += 1
			end
			if queued >= 4 then
				return
			end
			ready[p] = true
			p:SetAttribute("Ready", true)
		end
	elseif id == "Range" then
		train(p, b, t)
	elseif id == "Wardrobe" then
		p:SetAttribute("Hat", not p:GetAttribute("Hat"))
	elseif id == "Guild" then
		local list = {}
		for _, r in pairs(records) do
			table.insert(list, r)
		end
		table.sort(list, function(a, c)
			return a.time < c.time
		end)
		local lines = {}
		for i = 1, math.min(#list, 3) do
			table.insert(lines, string.format("%d. %s   %.2fs", i, list[i].name, list[i].time))
		end
		event:FireClient(p, #lines == 0 and "No relay clears yet" or table.concat(lines, "\n"))
	else
		world:SetAttribute(id, t)
		event:FireClient(
			p,
			({
				Fire = "Hearth kindled",
				Workshop = "Bridge lanterns lit",
			})[id]
		)
	end
end)
local function sync(k, v)
	if world:GetAttribute(k) ~= v then
		world:SetAttribute(k, v)
	end
end
while true do
	local t = clock()
	local n, total = 0, 0
	for p in pairs(state) do
		local hr = root(p)
		if hr and hr.Position.Y < -7 then
			clear(p)
			move(p, "Camp")
		end
		if ready[p] and (not hr or L.closest(hr.Position) ~= "Gate") then
			clear(p)
		end
		if playing[p] and not hr then
			clear(p)
		end
		if ready[p] then
			n += 1
		end
		total += 1
	end
	if start then
		if t - start >= 45 or not next(playing) then
			finish(false)
		else
			for p in pairs(playing) do
				local hr = root(p)
				if hr then
					for i, pt in ipairs(L.Pads) do
						if (hr.Position - pt).Magnitude < 5 then
							mask = bit32.bor(mask, 2 ^ (i - 1))
						end
					end
				end
			end
			if mask == 15 then
				finish(mask == 15)
			end
		end
	elseif n > 0 and n == math.min(4, total) then
		deadline = deadline or t + 4
		if t >= deadline then
			serial += 1
			start = t
			deadline = nil
			mask = 0
			playing = ready
			ready = {}
			n = 0
			for p in pairs(playing) do
				move(p, "Arena")
			end
		end
	else
		deadline = nil
	end
	sync("Count", n)
	sync("Total", math.min(4, total))
	sync("Version", serial)
	sync("Deadline", deadline or 0)
	sync("Start", start or 0)
	sync("Mask", mask)
	task.wait(0.08)
end
