assert(game:GetService("RunService"):IsStudio(), "Studio preview only")
local R = game:GetService("ReplicatedStorage")
local P = game:GetService("Players")
local L = require(R:WaitForChild("Layout"))
local guns = require(R.Weapons)
local pos = L.pos
local world = Instance.new("Folder")
world.Name = "EmberReach"

local function box(name, x, y, z, w, h, d, hidden)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = Vector3.new(w, h, d)
	p.Position = pos(x, y, z)
	p.Color = Color3.fromRGB(34, 43, 63)
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = hidden and 1 or 0
	p.CastShadow = false
	p.Parent = world
	return p
end

local function guard(name, x, yBase, z, w, d)
	local p = box(name, x, yBase + 2, z, w, 4, d, true)
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function deck(name, x, y, z, w, d, tile, canCollide)
	local p = box(name, x, y - 1, z, w, 2, d)
	p:SetAttribute("Floor", tile or "r_slate")
	if canCollide == false then
		p.CanCollide = false
	end
	return p
end

-- Invisible smooth WedgePart ramp bridging visual stepped stairs without Humanoid snagging.
-- Local WedgePart slopes up from -Z (low) to +Z (high). Yaw=pi makes north (-Z) the high end.
local function ramp(name, x, yBottom, yTop, zSouth, zNorth, width)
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

-- Shore strips share a single world-space texture.
for _, row in
	{
		{ -26, -20, -38, 35 },
		{ -20, -16, -43, 40 },
		{ -16, -10, -46, 43 },
		{ -10, -4, -47, 41 },
		{ -4, 3, -46, 38 },
		{ 3, 9, -45, 37 },
		{ 9, 13, -43, 34 },
		{ 13, 16, -37, 28 },
		{ 16, 18, -28, 17 },
	}
do
	local n, s, w, e = table.unpack(row)
	deck("Meadow", (w + e) / 2, 0, (n + s) / 2, e - w, s - n, "ground")
end
deck("GateCourt", 0, 4, -30, 31, 14)
deck("Landing", 0, 2, -16.5, 15, 5)
for i = 1, 4 do
	deck("Lower", 0, i * 0.5, -9.5 - i, 13, 1, "camp_step", false)
	deck("Upper", 0, 2 + i * 0.5, -18.5 - i, 13, 1, "camp_step", false)
	deck("ForgeStep", -33, i * 0.5, -3.5 - i, 9, 1, "camp_step", false)
	deck("DockStep", -3, -i * 0.5, 17.5 + i, 9, 1, "camp_step", false)
end
ramp("LowerRamp", 0, 0, 2, -10, -14, 13)
ramp("UpperRamp", 0, 2, 4, -19, -23, 13)
ramp("ForgeRamp", -33, 0, 2, -4, -8, 9)
ramp("DockRamp", -3, -2, 0, 22, 18, 9)

deck("Forge", -33, 2, -14, 19, 12, "r_brick")
deck("Dock", -3, -2, 26, 13, 8, "r_bridge")
deck("Footbridge", 40, 0, 8, 12, 5, "r_bridge")

-- Invisible perimeter guard rails prevent accidental water falls while preserving stair/bridge mouths.
-- GateCourt (y=4, x in [-15.5, 15.5], z in [-37, -23], Upper mouth x in [-6.5, 6.5])
guard("Guard_GateN", 0, 4, -37.2, 31.8, 0.8)
guard("Guard_GateW", -15.7, 4, -30, 0.8, 14.8)
guard("Guard_GateE", 15.7, 4, -30, 0.8, 14.8)
guard("Guard_GateSL", -11.2, 4, -22.8, 9.4, 0.8)
guard("Guard_GateSR", 11.2, 4, -22.8, 9.4, 0.8)
-- Landing (y=2, x in [-7.5, 7.5], z in [-19, -14])
guard("Guard_LandW", -7.7, 2, -16.5, 0.8, 5.4)
guard("Guard_LandE", 7.7, 2, -16.5, 0.8, 5.4)
-- Forge (y=2, x in [-42.5, -23.5], z in [-20, -8], ForgeStep mouth x in [-37.5, -28.5])
guard("Guard_ForgeN", -33, 2, -20.2, 19.8, 0.8)
guard("Guard_ForgeW", -42.7, 2, -14, 0.8, 12.8)
guard("Guard_ForgeE", -23.3, 2, -14, 0.8, 12.8)
guard("Guard_ForgeSL", -40.2, 2, -7.8, 5.4, 0.8)
guard("Guard_ForgeSR", -25.8, 2, -7.8, 5.4, 0.8)
-- Dock (y=-2, x in [-9.5, 3.5], z in [22, 30], DockStep mouth x in [-7.5, 1.5])
guard("Guard_DockS", -3, -2, 30.2, 13.8, 0.8)
guard("Guard_DockW", -9.7, -2, 26, 0.8, 8.8)
guard("Guard_DockE", 3.7, -2, 26, 0.8, 8.8)
guard("Guard_DockNL", -8.6, -2, 21.8, 2.2, 0.8)
guard("Guard_DockNR", 2.6, -2, 21.8, 2.2, 0.8)
-- Footbridge vista edges (east end stops cleanly before open water)
guard("Guard_BridgeN", 40, 0, 5.3, 12.4, 0.6)
guard("Guard_BridgeS", 40, 0, 10.7, 12.4, 0.6)
guard("Guard_BridgeE", 46.2, 0, 8, 0.8, 6.0)
-- Meadow shoreline outer rails (openings left for DockStep [-7.5, 1.5] and Footbridge [5.5, 10.5])
guard("Guard_ShoreSW1", -17.9, 0, 18.2, 20.6, 0.8)
guard("Guard_ShoreSE1", 9.4, 0, 18.2, 15.6, 0.8)
guard("Guard_ShoreSW2", -32.7, 0, 16.2, 9.8, 0.8)
guard("Guard_ShoreSE2", 22.7, 0, 16.2, 11.4, 0.8)
guard("Guard_ShoreSW3", -40.2, 0, 13.2, 6.4, 0.8)
guard("Guard_ShoreSE3", 31.2, 0, 13.2, 6.4, 0.8)
guard("Guard_ShoreW1", -47.2, 0, -7, 0.8, 13.0)
guard("Guard_ShoreW2", -46.2, 0, 6, 0.8, 14.0)
guard("Guard_ShoreW3", -43.4, 0, 14.5, 0.8, 3.8)
guard("Guard_ShoreE1", 43.2, 0, -13, 0.8, 6.8)
guard("Guard_ShoreE2", 41.2, 0, -7, 0.8, 6.8)
guard("Guard_ShoreE3", 38.2, 0, -0.5, 0.8, 6.8)
guard("Guard_ShoreE4", 37.2, 0, 4.2, 0.8, 2.8)
guard("Guard_ShoreE5", 34.2, 0, 11.2, 0.8, 4.2)

box("Maple", -16, 2, -8, 2.4, 4, 2, true)
box("GuildHouse", 26, 3, -19, 16, 6, 8, true)
box("Smithy", -33, 4, -17, 15, 5, 5, true)
deck("Trial", 0, 0, -110, 38, 32)
for _, z in { -126, -94 } do
	box("Bound", 0, 2, z, 38, 5, 0.5, true)
end
for _, x in { -19, 19 } do
	box("Bound", x, 2, -110, 0.5, 5, 32, true)
end
for id, s in pairs(L.Sites) do
	local v = s.Pos - L.Origin
	if id == "Gate" then
		-- Walkable Sun Gate archway: solid left/right stone pillars + back breach threshold stopper.
		-- Keeps exact 6.0-stud center opening walkable to match A-016 sun_gate_stone art.
		box("GatePillarL", v.X - 4.6, v.Y + 2, v.Z, 3.2, 4, 2.5, true)
		box("GatePillarR", v.X + 4.6, v.Y + 2, v.Z, 3.2, 4, 2.5, true)
		box("GateThresholdBack", v.X, v.Y + 2, v.Z - 1.8, 6.2, 4, 0.8, true)
	else
		local w = ({ Guild = 8, Fire = 4, Range = 3, Wardrobe = 6, Workshop = 7, Dock = 4 })[id]
		box(id, v.X, v.Y + 2, v.Z, w, 4, 2.5, true)
	end
end

local spawnPoint = Instance.new("SpawnLocation")
spawnPoint.Name = "Arrival"
spawnPoint.Anchored = true
spawnPoint.Transparency = 1
spawnPoint.CanCollide = false
spawnPoint.Size = Vector3.new(5, 0.2, 3)
spawnPoint.Position = pos(-1.5, 0.1, 3.2)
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
		local spawnX = zone == "Arena" and 0 or -1.5
		local spawnZ = zone == "Arena" and -110 or 3.2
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
			hr.CFrame = CFrame.new(pos(-1.5, 3.0, 3.2))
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
				Dock = "Echo across the inlet",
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
