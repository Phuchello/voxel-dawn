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
local function deck(name, x, y, z, w, d, tile)
	local p = box(name, x, y - 1, z, w, 2, d)
	p:SetAttribute("Floor", tile or "r_slate")
	return p
end
deck("Plaza", 0, 0, 2, 38, 32)
deck("GateCourt", 0, 4, -22, 32, 16)
for i = 1, 8 do
	deck("GateStep", 0, i * 0.5, -5.5 - i, 16, 1, "r_steps")
end
for _, k in { -1, 1 } do
	deck("Bridge", 23 * k, 0, 1, 8, 8, "r_bridge")
	deck("District", 39 * k, 0, 1, 24, 32)
	box("GateRim", 12 * k, 1, -13.8, 8, 5, 1, true)
	for _, z in { -3, 5 } do
		box("Rail", 23 * k, 1, z, 8, 2, 0.4, true)
	end
end
for i = 1, 4 do
	deck("DockStep", 0, -i * 0.5, 17.5 + i, 10, 1, "r_steps")
end
deck("Dock", 0, -2, 29, 14, 14, "r_brick")
deck("Trial", 0, 0, -110, 38, 32)
for _, z in { -126, -94 } do
	box("Bound", 0, 2, z, 38, 5, 0.5, true)
end
for _, x in { -19, 19 } do
	box("Bound", x, 2, -110, 0.5, 5, 32, true)
end
for id, s in pairs(L.Sites) do
	local v = s.Pos - L.Origin
	local w = ({ Gate = 12, Guild = 8, Fire = 4, Range = 3, Wardrobe = 6, Workshop = 7, Dock = 4 })[id]
	box(id, v.X, v.Y + 2, v.Z, w, 4, 2.5, true)
end
local spawnPoint = Instance.new("SpawnLocation")
spawnPoint.Name = "Arrival"
spawnPoint.Anchored = true
spawnPoint.Transparency = 1
spawnPoint.CanCollide = false
spawnPoint.Size = Vector3.new(5, 0.2, 3)
spawnPoint.Position = pos(0, 0.1, 4)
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
		hr.CFrame = CFrame.new(pos((p.UserId % 3 - 1) * 2.5, 3.5, zone == "Arena" and -110 or 4))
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
