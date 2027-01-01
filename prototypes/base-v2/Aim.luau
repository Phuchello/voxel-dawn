-- Studio-only visual firing preview. Does not send damage or interact with the range remote.
local input = game:GetService("UserInputService")
local player = game.Players.LocalPlayer
local weapon = require(game.ReplicatedStorage.Weapons).VoxelRifle
local period = 1 / weapon.FireRate
local aim = {}
local sight = Instance.new("ScreenGui")
sight.Name = "RifleSight"
sight.IgnoreGuiInset = true
sight.ResetOnSpawn = false
sight.DisplayOrder = 30
sight.Parent = player.PlayerGui
local function bar(parent, name, color)
	local item = Instance.new("Frame")
	item.Name = name
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	item.Parent = parent
	return item
end
local white = Color3.fromRGB(255, 247, 190)
local gold = weapon.TracerColor
local cross = bar(sight, "Reticle", white)
cross.BackgroundTransparency = 1
cross.Size = UDim2.fromOffset(1, 1)
cross.Visible = false
for i = 0, 3 do
	local tick = bar(cross, "Tick", white)
	tick.Size = UDim2.fromOffset(6, 2)
	tick.Rotation = i * 90
	tick.Position = UDim2.fromOffset(math.cos(i * math.pi / 2) * 11, math.sin(i * math.pi / 2) * 11)
	local edge = Instance.new("UIStroke")
	edge.Thickness = 1
	edge.Color = Color3.fromRGB(44, 36, 29)
	edge.Parent = tick
end
local trace = bar(sight, "Tracer", gold)
local rig = require(script.Parent.Data)
local function effect(name, spans)
	local image =
		assert(game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(64, 64) }))
	local data = buffer.create(64 * 64 * 4)
	for i = 1, #spans, 3 do
		for p = spans[i], spans[i] + spans[i + 1] - 1 do
			buffer.writeu32(data, p * 4, rig.palette[spans[i + 2]])
		end
	end
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(64, 64), data)
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.ImageContent = Content.fromObject(image)
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.Visible = false
	label.Parent = sight
	return label
end
local bolt = effect("SunSeed", rig.magic.bolt)
local flare = effect("MuzzleFlash", rig.magic.flash)
local charge, cancelUntil = nil, 0
local windup = { 5, 6, 7, 8, 1, 9 }
local recovery = { 10, 11, 12, 13, 14 }
local chargeTime = 0.28
local chargeStep, unwind = 0, 0
local releaseWorld, targetWorld, depth
local glow = bar(sight, "SeedLight", white)
glow.Visible = false
local motes = {}
for i = 1, 3 do
	local mote = bar(sight, "Amber", Color3.fromRGB(255, 193, 68))
	mote.Visible = false
	motes[i] = mote
end
trace.Visible = false

local aiming, firing, queued = false, false, false
local nextShot, lastShot, hold = 0, -1, 0
local seq = 0
local cursor, origin, px, shotStart, shotEnd
local left = false
local staffIndex
local function reset()
	staffIndex = nil
	aiming, firing, queued = false, false, false
	hold, nextShot, lastShot, charge, cancelUntil, shotStart = 0, 0, -1, nil, 0, nil
	bolt.Visible = false
	cross.Visible = false
	flare.Visible = false
	trace.Visible = false
	chargeStep, unwind = 0, 0
	glow.Visible = false
	for _, mote in motes do
		mote.Visible = false
	end
end
aim.reset = reset
function aim.swap()
	local keepAim = aiming
	reset()
	aiming = keepAim
end
local function underUI()
	local m = input:GetMouseLocation()
	for _, v in player.PlayerGui:GetGuiObjectsAtPosition(m.X, m.Y) do
		if v:IsA("GuiButton") or v:FindFirstAncestor("HeroWardrobe") then
			return true
		end
	end
	return false
end
input.InputBegan:Connect(function(key, processed)
	local k = key.UserInputType
	if processed or input:GetFocusedTextBox() then
		return
	end
	if k == Enum.UserInputType.MouseButton2 and not underUI() then
		aiming = true
	end
	if k == Enum.UserInputType.MouseButton1 and not underUI() then
		firing = true
		queued = true
	end
end)
input.InputEnded:Connect(function(key)
	if key.UserInputType == Enum.UserInputType.MouseButton2 then
		aiming = false
	end
	if key.UserInputType == Enum.UserInputType.MouseButton1 then
		firing = false
	end
end)
input.WindowFocusReleased:Connect(reset)
input.TextBoxFocused:Connect(reset)
function aim.step(im, equipped, staff, reloading, switching)
	local now = os.clock()
	local cam = workspace.CurrentCamera
	local anchor = im.Parent.Adornee
	local p, onScreen = cam:WorldToViewportPoint(anchor.WorldPosition)
	depth = p.Z
	if not equipped or not onScreen or p.Z <= 0 then
		reset()
	end
	local shot = false
	if switching then
		firing, queued = false, false
	end
	if staff then
		-- Keep a fresh press through recovery only while the button stays down.
		-- Consuming it at windup prevents a long hold from repeating.
		local interrupted = not firing or underUI()
		if interrupted or charge then
			queued = false
		end
		if charge and interrupted then
			unwind = chargeStep
			charge = nil
			cancelUntil = now + 0.1 + unwind * 0.035
			hold = cancelUntil
		elseif charge and now - charge >= chargeTime then
			shot = true
			charge = nil
		elseif not charge and queued and now >= nextShot and now >= cancelUntil then
			charge = now
			queued = false
		end
	else
		shot = not reloading and (queued or firing) and now >= nextShot and not underUI()
		queued = false
	end
	if shot then
		nextShot = now + (if staff then 0.62 else period)
		lastShot = now
		hold = now + (if staff then 0.36 else 0.22)
	end
	local active = aiming or firing or charge ~= nil or now < hold
	cross.Visible = active
	if not active then
		staffIndex = nil
		return 0, 0, false, false
	end
	cursor = input:GetMouseLocation()
	cross.Position = UDim2.fromOffset(cursor.X, cursor.Y)
	px = im.Parent.Size.X.Scale
		* cam.ViewportSize.Y
		/ (128 * p.Z * math.tan(math.rad(cam.FieldOfView / 2)))
	origin = Vector2.new(p.X - 32 * px, p.Y - 62 * px)
	local delta = cursor - (origin + Vector2.new(32, 36) * px)
	if math.abs(delta.X) > 5 then
		left = delta.X < 0
	end
	local angle = math.deg(math.atan2(delta.Y, math.abs(delta.X)))
	local index = math.clamp(math.round(angle / 5) + 19, 1, 37)
	if staff then
		-- Avoid alternating side/front/back sprites on tiny diagonal cursor movements.
		if staffIndex and math.abs(angle - (staffIndex - 19) * 5) < 3.5 then
			index = staffIndex
		end
		staffIndex = index
	end
	local age = now - lastShot
	local kick = if age < 0.04 then 2 elseif age < 0.085 then 1 else 0
	if staff then
		if now < cancelUntil then
			local remaining = cancelUntil - now
			local step = math.clamp(math.ceil((remaining - 0.1) / 0.035), 0, unwind)
			kick = if step > 0
				then windup[step]
				elseif remaining > 0.05 then 3
				elseif aiming then 5
				else 4
		elseif charge then
			chargeStep = math.min(#windup, 1 + math.floor((now - charge) / chargeTime * #windup))
			kick = windup[chargeStep]
		elseif age < 0.075 then
			kick = 2
		elseif age < 0.30 then
			kick = recovery[math.min(#recovery, 1 + math.floor((age - 0.075) / 0.045))]
		elseif age < 0.36 and not aiming and not firing then
			kick = 5
		else
			kick = 0
		end
	end
	return index, kick, left, shot
end
function aim.effects(shot, muzzle, staff)
	local bright = not player:GetAttribute("ReduceFlashes")
	local tip = if muzzle and origin then origin + (muzzle + Vector2.new(0.5, 0.5)) * px else nil
	local gathering = staff and charge ~= nil and tip ~= nil and bright
	glow.Visible = gathering
	for _, mote in motes do
		mote.Visible = gathering
	end
	if gathering then
		local t = math.clamp((os.clock() - charge) / chargeTime, 0, 1)
		local size = math.max(2, math.round(px * (1 + t * 2)))
		glow.Position = UDim2.fromOffset(tip.X, tip.Y)
		glow.Size = UDim2.fromOffset(size, size)
		glow.BackgroundTransparency = 0.7 - 0.6 * t
		for i, mote in motes do
			local theta = 2 * math.pi * i / 3 + t * 1.8
			local pos = tip + Vector2.new(math.cos(theta), math.sin(theta)) * (9 - 7 * t) * px
			mote.Position = UDim2.fromOffset(math.round(pos.X), math.round(pos.Y))
			mote.Size = UDim2.fromOffset(2, 2)
			mote.BackgroundTransparency = 0.6 * (1 - t)
		end
	end
	if shot and muzzle then
		seq += 1
		sight:SetAttribute("Shots", seq)
		shotStart = tip
		shotEnd = cursor
		if staff then
			local cam = workspace.CurrentCamera
			local function onPlane(point)
				local ray = cam:ViewportPointToRay(point.X, point.Y)
				return ray.Origin
					+ ray.Direction * (depth / ray.Direction:Dot(cam.CFrame.LookVector))
			end
			releaseWorld, targetWorld = onPlane(shotStart), onPlane(shotEnd)
		end
		sight:SetAttribute("MuzzlePx", shotStart)
		sight:SetAttribute("TargetPx", shotEnd)
	end
	local age = os.clock() - lastShot
	trace.Visible = not staff and shotStart ~= nil and age < 0.085
	flare.Visible = trace.Visible and age < 0.05 and bright
	bolt.Visible = staff and shotStart ~= nil and age < 0.36
	if not trace.Visible and not bolt.Visible then
		return
	end
	local d = shotEnd - shotStart
	local rot = math.deg(math.atan2(d.Y, d.X))
	if staff then
		local t = age / 0.36
		-- Keep the flight line fixed in the camp when the camera follows a runner.
		local point =
			workspace.CurrentCamera:WorldToViewportPoint(releaseWorld:Lerp(targetWorld, t))
		bolt.Position = UDim2.fromOffset(point.X, point.Y)
		bolt.Rotation = rot
		local size = math.round(math.clamp(px * 38, 32, 100) * (0.55 + 0.45 * math.min(1, t * 6)))
		bolt.Size = UDim2.fromOffset(size, size)
		bolt.ImageTransparency = math.max(0, (t - 0.8) * 5)
		return
	end
	local u = math.min(age / 0.08, 1)
	local a = shotStart + d * math.max(0, u * 1.5 - 0.5)
	local b = shotStart + d * math.min(1, u * 2 + 0.45)
	local mid = (a + b) * 0.5
	trace.Position = UDim2.fromOffset(mid.X, mid.Y)
	trace.Rotation = rot
	trace.Size = UDim2.fromOffset((b - a).Magnitude, 2)
	trace.BackgroundTransparency = math.min(1, 0.12 + u * 0.8)
	flare.Position = UDim2.fromOffset(shotStart.X, shotStart.Y)
	local size = math.round(math.clamp(px * 44, 36, 105) * (1 - u * 0.6))
	flare.Size = UDim2.fromOffset(size, size)
	flare.Rotation = rot
end
return aim
