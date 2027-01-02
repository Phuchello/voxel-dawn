local P = game:GetService("Players")
local R = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local me = P.LocalPlayer
local world = workspace:WaitForChild("EmberReach")
local event = R:WaitForChild("CampAction")
local L = require(R:WaitForChild("Layout"))
local pos = L.pos
local tiles = game:GetService("HttpService"):JSONDecode(script:WaitForChild("Rects").Value)
local atlas = require(script:WaitForChild("Atlas")).world
local texture = Content.fromObject(atlas)
local function clock()
	return workspace:GetServerTimeNow()
end
local function frame(im, key, n)
	local r = tiles[key][n or 1]
	im.ImageRectOffset = Vector2.new(r[1], r[2])
	im.ImageRectSize = Vector2.new(r[3], r[4])
end
local function image(parent, key)
	local im = Instance.new("ImageLabel")
	im.Size = UDim2.fromScale(1, 1)
	im.BackgroundTransparency = 1
	im.ResampleMode = Enum.ResamplerMode.Pixelated
	im.ImageContent = texture
	frame(im, key)
	im.Parent = parent
	return im
end
local function floorArt(p, key, repeatTile)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	-- Separate the translucent surface draw order from the standing sprites.
	gui.ZOffset = if key == "r_water" then -60 elseif p:GetAttribute("Floor") then -12 else -9
	if key == "r_water" then
		p.Transparency = 0
		p.Color = Color3.fromRGB(14, 24, 42)
	end
	gui.CanvasSize = Vector2.new(p.Size.X * 16, p.Size.Z * 16)
	gui.LightInfluence = 0
	gui.Parent = p
	local im = image(gui, key)
	if repeatTile then
		local step = key == "r_water" and 13 or 7
		local cols, rows = math.ceil(p.Size.X / step), math.ceil(p.Size.Z / step)
		for i = 0, cols - 1 do
			for j = 0, rows - 1 do
				local part = if i + j == 0 then im else image(gui, key)
				part.Size = UDim2.new(1 / cols, 1, 1 / rows, 1)
				part.Position = UDim2.fromScale(i / cols, j / rows)
			end
		end
	end
	return im
end
local function flat(k, x, y, z, w, d)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = Vector3.new(w, 0.02, d)
	p.Transparency = 1
	p.Position = pos(x, y + 0.015, z)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = world
	return floorArt(p, k, k == "r_water")
end
local function dress(p)
	local k = p:GetAttribute("Floor")
	if k then
		floorArt(p, k, k == "r_slate" or k == "r_brick")
	end
end
for _, p in world:GetChildren() do
	dress(p)
end
world.ChildAdded:Connect(dress)
local water = flat("r_water", 0, -3.4, 0, 160, 138)
flat("r_water", 0, -3.4, -110, 126, 78)
flat("r_dial", 0, 0.04, 2, 18, 18)
flat("r_dial", 0, 0.04, -110, 16, 16)
local anchors = Instance.new("Part")
anchors.Anchored = true
anchors.Transparency = 1
anchors.CanCollide = false
anchors.CanQuery = false
anchors.CanTouch = false
anchors.CFrame = CFrame.new(L.Origin)
anchors.Parent = world
local motion, occluders, lamps, pads = {}, {}, {}, {}
local function sprite(k, x, y, z, w, fade, alpha, h)
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(x, y + 0.19, z)
	a.Parent = anchors
	local r = tiles[k][1]
	local gui = Instance.new("BillboardGui")
	gui.Name = k
	gui.Size = UDim2.fromScale(w, h or w * r[4] / r[3])
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.Adornee = a
	gui.LightInfluence = 0
	gui.MaxDistance = 224
	gui.Parent = a
	local im = image(gui, k)
	im.ImageTransparency = alpha or 0
	if #tiles[k] > 1 then
		table.insert(motion, { im, k, x })
	end
	if fade then
		table.insert(occluders, { im, x, z, w })
	end
	return im, a, gui
end
local function prop(k, x, y, z, w)
	flat("shade", x, y + 0.05, z, w * 0.94, w * 0.27).ImageTransparency = 0.25
	return sprite(k, x, y, z, w, true)
end
local function glow(x, y, z, w)
	local im = sprite("warm", x, y - w * 0.35, z + 0.3, w, false, 0.52)
	table.insert(lamps, { im, x })
	return im
end
for i = -4, 4 do
	sprite("r_ridge", i * 26, -2, -45, 28, false, 0.11)
	sprite("r_skyline", i * 25, -1, -38, 26, false, 0.08)
	sprite("r_pine", i * 17, -2, -32, 18)
end
for _, s in { -1, 1 } do
	for _, v in
		{
			{ 14, -17, 4 },
			{ 15, -26, 4 },
			{ 16, -21, 4 },
			{ 17, 16, 0 },
			{ 15, 17, 0 },
			{ 48, -12, 0 },
			{ 49, 12, 0 },
			{
				29,
				-13,
				0,
			},
			{
				49,
				15,
				0,
			},
			{
				30,
				15,
				0,
			},
		}
	do
		prop("pine", s * v[1], v[3], v[2], 5.3)
	end
	for i = 0, 4 do
		sprite("r_drop", s * (2 + i * 3.8), -3.2, 18, 4.1, false, 0, 3.25)
		sprite("r_drop", s * (29 + i * 5), -3.2, 17, 5.2, false, 0, 3.25)
	end
	sprite("r_drop", s * 12, -0.1, -13.45, 8, false, 0, 4.2)
	sprite("r_trickle", s * 13.5, 0, -13.1, 1.1, false, 0.13, 4)
	sprite("r_spire", s * 23, -3, -18, 5.5)
	sprite("r_drop", s * 23, -3, -15, 9)
	for _, x in { 18, 28 } do
		for _, z in { -3, 5 } do
			prop("lamp_light", s * x, 0, z, 1.85)
			glow(s * x, 1, z, 5)
		end
	end
	prop("camp_banner", s * 10, 4, -20, 2.2)
	prop("burning_bowl", s * 6, 0, -5, 3.1)
	glow(s * 6, 4, -5, 11)
	prop("camp_bench", s * 8, 0, 12, 4)
	for i = 1, 9 do
		prop(i % 2 == 0 and "grass" or "moss", s * (15 + math.sin(i * 4) * 2), 0, i * 2.7 - 10, 1.3)
	end
	prop("ivy", s * 10.5, 0, -13, 1.9)
	for _, x in { 7, 15 } do
		sprite("r_post", s * x, -1.4, 18, 2)
	end
end
prop("r_gate", 0, 4.35, -23, 14)
sprite("gate_light", 0, 4.1, -22.85, 6.3, false, 0.05, 7.0)
local ring = sprite("r_shutter", 0, 11.1, -22.7, 4.55)
glow(0, 7, -22, 13)
prop("hearth_base", 0, 0, 11, 5)
local flame = sprite("fire", 0, 1.7, 11.1, 3.6)
local firelight = glow(0, 2, 11, 12)
prop("r_pavilion", -39, 0, -10, 17)
prop("forge_light", -35, 0, -8, 7)
prop("tool_rack", -44, 0, -6, 4)
prop("anvil", -40, 0, -5, 3)
prop("training_dummy", -38, 0, 8, 4.2)
prop("supply_crate", -44, 0, 11, 4)
prop("r_hall", 39, 0, -10, 15)
prop("r_records", 36, 0, -7, 4)
prop("r_desk", 43, 0, -6, 6)
prop("r_awning", 38, 0, 9, 9)
prop("books", 41, 0, 10, 2)
prop("barrel", 34, 0, 10, 2.1)
prop("r_bell", 0, -2, 33, 7)
prop("r_hoist", -5, -2, 27, 4)
for i, pt in ipairs(L.Pads) do
	local v = pt - L.Origin
	local dim = prop("beacon_dark", v.X, 0, v.Z, 3.9)
	local lit = sprite("beacon_pulse", v.X, 0, v.Z, 3.9)
	local circle = flat("ready_ring", v.X, 0.05, v.Z, 7, 7)
	pads[i] = { dim, lit, circle }
end

for _, s in { -1, 1 } do
	for i = 1, 4 do
		prop("grass", s * (10 + i * 0.5), 0, -5 + i * 0.45, 1.5)
		flat("moss", s * (10 + i), 0.06, -7 + i * 4, 2.6, 1.6)
	end
	prop("r_post", s * 8.8, 4, -15.2, 2.5)
	prop("lamp_light", s * 9, 4, -16, 1.6)
	glow(s * 9, 5, -16, 5)
	flat("r_wall", s * 12, 0.04, 16.9, 8, 1.4)
	flat("r_wall", s * 39, 0.04, 16.5, 24, 1)
end

for _, s in { -1, 1 } do
	for i = 1, 5 do
		sprite("r_drop", s * (i - 0.5) * 3.8, -3.1, -93.97, 4, false, 0, 3.1)
	end
	for _, z in { -124, -96 } do
		prop("r_post", s * 17.5, 0, z, 2)
		prop("lamp_light", s * 16, 0, z, 1.8)
	end
	flat("r_wall", s * 9, 0.05, -125, 18, 1)
	flat("r_wall", s * 9, 0.05, -95, 18, 1)
	prop("pine", s * 19, -3, -128, 6)
	prop("pine", s * 15, -3, -128, 4.8)
end
local motes = {}
for i = 1, 23 do
	local im, a = sprite("ember_spark", 0, 0, 0, 0.29)
	motes[i] = { im, a }
end
local heroes = {}
local function hero(p, root)
	local art, a, gui = sprite("front", 0, 0, 0, 4.65)
	gui.AlwaysOnTop = false
	local shadow = flat("shade", 0, 0, 0, 3.1, 1.35)
	local info = {
		art = art,
		anchor = a,
		shadow = shadow.Parent.Parent,
		root = root,
		face = "front",
		walk = 0,
	}
	heroes[p] = info
	return info
end
local function clear(p)
	local h = heroes[p]
	if h then
		h.anchor:Destroy()
		h.shadow:Destroy()
		heroes[p] = nil
	end
end
P.PlayerRemoving:Connect(clear)
local function hide(b)
	if b:IsA("BasePart") or b:IsA("Decal") then
		b.Transparency = 1
	end
end
local function connect(p)
	local function onChar(c)
		clear(p)
		c.DescendantAdded:Connect(hide)
		for _, b in c:GetDescendants() do
			hide(b)
		end
	end
	p.CharacterAdded:Connect(onChar)
	if p.Character then
		onChar(p.Character)
	end
end
P.PlayerAdded:Connect(connect)
for _, p in P:GetPlayers() do
	connect(p)
end
pcall(function()
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
end)
local hud = Instance.new("ScreenGui")
hud.Name = "EmberReach7"
hud.ResetOnSpawn = false
hud.Parent = me:WaitForChild("PlayerGui")
local function label(id, width, y, clickable)
	local f = Instance.new(clickable and "TextButton" or "TextLabel")
	f.Name = id
	f.AnchorPoint = Vector2.new(0.5, y < 0 and 1 or 0)
	f.Position = UDim2.new(0.5, 0, y < 0 and 1 or 0, y)
	f.Size = UDim2.fromOffset(width, 34)
	f.Font = Enum.Font.RobotoMono
	f.TextSize = 15
	f.TextColor3 = Color3.fromRGB(255, 221, 151)
	f.BackgroundColor3 = Color3.fromRGB(13, 21, 35)
	f.BackgroundTransparency = 0.12
	f.BorderColor3 = Color3.fromRGB(143, 107, 63)
	f.Text = ""
	f.Visible = false
	f.Parent = hud
	return f
end
local heading = label("Area", 284, 6)
local use = label("Use", 234, -30, true)
local extra = label("Extra", 202, -71, true)
local note = label("Notice", 344, 51)
local guide = label("Directions", 322, -18)
guide.TextSize = 13
guide.Text = "< Training    |    Gate ^    |    Guild >"
local nearby, noticeUntil, hitUntil = nil, 0, 0
local function send(action)
	event:FireServer(action, nearby, world:GetAttribute("Version"))
end
event.OnClientEvent:Connect(function(msg, hit)
	noticeUntil = clock() + 2.6
	note.Text = msg
	note.Size = UDim2.fromOffset(
		math.min(410, workspace.CurrentCamera.ViewportSize.X - 20),
		msg:find("\n") and 70 or 32
	)
	if hit then
		hitUntil = clock() + 0.14
	end
end)
local function interact()
	if me:GetAttribute("LocationZone") == "Arena" or me:GetAttribute("Ready") then
		send("back")
	elseif nearby then
		send("use")
	end
end
use.Activated:Connect(interact)
extra.Activated:Connect(function()
	send("swap")
end)
UIS.InputBegan:Connect(function(key, handled)
	if handled then
		return
	end
	if key.KeyCode == Enum.KeyCode.E then
		interact()
	elseif key.KeyCode == Enum.KeyCode.R and nearby == "Range" then
		send("swap")
	end
end)
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
local floors = {}
for _, p in world:GetChildren() do
	if p:GetAttribute("Floor") then
		table.insert(floors, p)
	end
end
params.FilterDescendantsInstances = floors
local lastFrame = -1
local camAt = nil
local beat = 0
Run:BindToRenderStep("ReachCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local cam = workspace.CurrentCamera
	local t = clock()
	local v = root.Position - L.Origin
	local arena = me:GetAttribute("LocationZone") == "Arena"
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 26
	local focus = arena and pos(0, 0, -110)
		or pos(math.clamp(v.X, -37, 37), math.clamp(v.Y - 3, -2, 4), math.clamp(v.Z - 7, -25, 27))
	if not camAt or (camAt - focus).Magnitude > 42 then
		camAt = focus
	end
	camAt = camAt:Lerp(focus, 1 - math.exp(-dt * 8))
	local zoom = math.max(1, 1.26 * cam.ViewportSize.Y / cam.ViewportSize.X)
	cam.CFrame = CFrame.lookAt(camAt + Vector3.new(0, 75, 58) * zoom, camAt)
	for _, p in P:GetPlayers() do
		local c = p.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if r then
			local h = heroes[p] or hero(p, r)
			h.art.ImageColor3 = if p == me
				then Color3.new(1, 1, 1)
				else Color3.fromRGB(175, 235, 255)
			local vel = r.AssemblyLinearVelocity
			local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
			if math.abs(vel.Z) > 2 then
				h.face = vel.Z < 0 and "back" or "front"
			end
			local key = h.face .. (p:GetAttribute("Hat") and "_hat" or "")
			if key ~= h.key then
				frame(h.art, key)
				h.key = key
			end
			h.walk += speed * dt * 1.1
			local walking = speed > 1
			local floor = workspace:Raycast(r.Position, Vector3.new(0, -18, 0), params)
			local foot = r.Position - Vector3.new(0, 2.63, 0)
			h.shadow.CFrame = CFrame.new(floor and floor.Position + Vector3.new(0, 0.1, 0) or foot)
			h.anchor.Position = foot
				- L.Origin
				+ Vector3.new(
					0,
					walking and math.abs(math.sin(h.walk)) * 0.19 or math.sin(t * 3) * 0.05,
					0
				)
			h.art.Rotation = walking and math.sin(h.walk) * 3 or 0
		else
			clear(p)
		end
	end
	beat += dt
	if beat < 1 / 24 then
		return
	end
	beat = 0
	local tickId = math.floor(t * 9)
	if tickId ~= lastFrame then
		lastFrame = tickId
		for _, a in motion do
			frame(a[1], a[2], 1 + (tickId + a[3]) % #tiles[a[2]])
		end
	end
	local heated = t - (world:GetAttribute("Fire") or 0) < 15
	local forged = t - (world:GetAttribute("Workshop") or 0) < 20
	ring.Rotation = (t * 10) % 360
	water.Parent.Brightness = 0.87 + 0.1 * math.sin(t * 0.9)
	for _, a in lamps do
		a[1].ImageTransparency = (forged and 0.19 or 0.5) + 0.08 * math.sin(t * 5 + a[2])
	end
	firelight.ImageTransparency = (heated and 0.08 or 0.39) + 0.07 * math.sin(t * 8)
	flame.Size = UDim2.fromScale(1, heated and 1.4 or 1)
	for i, m in motes do
		local u = (t * 0.48 + i * 0.618) % 1
		local x = i % 3 == 0 and 0 or i % 2 == 0 and -6 or 6
		local z = x == 0 and 11 or -5
		m[2].Position = Vector3.new(
			x + math.sin(i + u * 4) * 1.35,
			(x == 0 and 3 or 5) + u * (heated and 7 or 4),
			z + 0.25
		)
		m[1].ImageTransparency = u
	end
	for _, a in occluders do
		local fade = math.abs(v.X - a[2]) < a[4] * 0.55 and v.Z < a[3] and v.Z > a[3] - a[4] * 1.2
		a[1].ImageTransparency = fade and 0.63 or 0
		if a[1].Parent.Name == "r_bell" then
			a[1].Rotation = math.max(0, 1 - (t - (world:GetAttribute("Dock") or 0)) / 3)
				* math.sin(t * 9)
				* 7
		end
		if a[1].Parent.Name == "training_dummy" then
			a[1].Rotation = t < hitUntil and 11 or 0
		end
	end
	local start = world:GetAttribute("Start") or 0
	local deadline = world:GetAttribute("Deadline") or 0
	local n = world:GetAttribute("Count") or 0
	local total = world:GetAttribute("Total") or 1
	local ready = me:GetAttribute("Ready")
	nearby = L.closest(root.Position)
	local count = 0
	for i, a in pads do
		local lit = bit32.band(world:GetAttribute("Mask") or 0, 2 ^ (i - 1)) ~= 0
		a[1].Visible = not lit
		a[2].Visible = lit
		a[3].ImageTransparency = lit and 0 or 0.64
		if lit then
			count += 1
		end
	end
	heading.Visible = true
	guide.Visible = not arena and not nearby and math.abs(v.X) < 16 and v.Z < 14
	heading.Text = if arena
		then string.format(
			"BEACONS  %d / 4   |   %02ds",
			count,
			math.max(0, math.ceil(45 - t + start))
		)
		elseif deadline > 0 then "SUN GATE   /   " .. math.max(0, math.ceil(deadline - t))
		elseif start > 0 then "RELAY IN PROGRESS"
		elseif n > 0 or nearby == "Gate" then string.format(
			"SUN GATE   /   READY %d OF %d",
			n,
			total
		)
		elseif v.X < -20 then "WEST   /   TRAINING YARD"
		elseif v.X > 20 then "EAST   /   GUILD HALL"
		elseif v.Z > 17 then "SOUTH   /   EMBER DOCK"
		else "EMBER REACH   /   GATE NORTH"
	note.Visible = noticeUntil > t
	use.Visible = arena or ready or nearby ~= nil and (nearby ~= "Gate" or start == 0)
	extra.Visible = nearby == "Range" and not arena
	extra.Text = "[R]  Switch weapon"
	use.Text = "[E]  "
		.. (
			arena and "Return to camp"
			or ready and "Cancel ready"
			or nearby == "Gate" and "Ready for relay"
			or nearby == "Range" and "Fire at dummy"
			or nearby and L.Sites[nearby].Name
			or ""
		)
end)
