-- Local camp only. Production TopDownCamera owns movement in the real game.
local run = game:GetService("RunService")
assert(run:IsStudio())
local player = game.Players.LocalPlayer
local config = require(script.Config)
local duration = config.DASH_DURATION
local direction, root, humanoid
local started = -10
local ghosts, dust = {}, {}
local dash = {}
local label
local function board(name, parent, size)
	local anchor = Instance.new("Attachment")
	anchor.Name = name
	anchor.Parent = parent
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.Adornee = anchor
	gui.LightInfluence = 0
	gui.Enabled = false
	gui.Parent = anchor
	return { anchor = anchor, gui = gui }
end
function dash.init(im, hint)
	label = hint
	if ghosts[1] then
		return
	end
	local parent = im.Parent.Adornee.Parent
	for i = 1, 3 do
		local g = board("DashEcho", parent, im.Parent.Size)
		g.gui.SizeOffset = im.Parent.SizeOffset
		g.tex = assert(
			game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(64, 64) })
		)
		local sprite = Instance.new("ImageLabel")
		sprite.Size = UDim2.fromScale(1, 1)
		sprite.BackgroundTransparency = 1
		sprite.ImageContent = Content.fromObject(g.tex)
		sprite.ResampleMode = Enum.ResamplerMode.Pixelated
		sprite.ImageColor3 = Color3.fromRGB(121, 223, 255)
		sprite.Parent = g.gui
		g.sprite = sprite
		ghosts[i] = g
	end
	for i = 1, 14 do
		local p = board("DashDust", parent, UDim2.fromScale(0.25, 0.25))
		p.parts = {}
		for j, rect in { { 0, 0.5, 1, 0.5 }, { 0.25, 0, 0.5, 0.5 }, { 0.25, 0, 0.25, 0.25 } } do
			local chip = Instance.new("Frame")
			chip.BorderSizePixel = 0
			chip.Position = UDim2.fromScale(rect[1], rect[2])
			chip.Size = UDim2.fromScale(rect[3], rect[4])
			chip.BackgroundColor3 = ({
				Color3.fromRGB(165, 132, 101),
				Color3.fromRGB(228, 195, 149),
				Color3.fromRGB(255, 234, 183),
			})[j]
			chip.Parent = p.gui
			p.parts[j] = chip
		end
		dust[i] = p
	end
end
local function clear()
	if label then
		label.Text = "SHIFT • DASH"
	end
	root, humanoid, direction = nil, nil, nil
	started = -10
	for _, pool in { ghosts, dust } do
		for _, item in pool do
			item.gui.Enabled = false
		end
	end
end
player.CharacterRemoving:Connect(clear)
function dash.grounded(h)
	return h.FloorMaterial ~= Enum.Material.Air
		and h:GetState() ~= Enum.HumanoidStateType.Freefall
		and h:GetState() ~= Enum.HumanoidStateType.Jumping
end
function dash.start()
	local char = player.Character
	local r = char and char:FindFirstChild("HumanoidRootPart")
	local h = char and char:FindFirstChildOfClass("Humanoid")
	local now = os.clock()
	if
		not label
		or now - started < config.DASH_COOLDOWN
		or not r
		or not h
		or h.Health <= 0
		or h.Sit
		or not dash.grounded(h)
		or r.Anchored
	then
		return
	end
	local v = if h.MoveDirection.Magnitude > 0.1 then h.MoveDirection else r.CFrame.LookVector
	local flat = Vector3.new(v.X, 0, v.Z)
	if flat.Magnitude < 0.01 then
		return
	end
	direction = flat.Unit
	started, root, humanoid = now, r, h
	dash.count = 0
	dash.last = nil
	dash.leftGround = false
	label:SetAttribute("Starts", (label:GetAttribute("Starts") or 0) + 1)
	label.Text = "DASH • RECHARGING"
end
run.PreSimulation:Connect(function()
	if not root or os.clock() - started >= duration then
		return
	end
	if not root.Parent or humanoid.Health <= 0 or root.Anchored or humanoid.Sit then
		clear()
		return
	end
	root.AssemblyLinearVelocity = direction * config.DASH_SPEED
		+ Vector3.yAxis * root.AssemblyLinearVelocity.Y
end)
local dustUntil = 0
local function puff(index, pos, now, travel, strength)
	dustUntil = now + 0.45
	local side = Vector3.new(-travel.Z, 0, travel.X)
	for i = 1, 7 do
		local p = dust[index + i]
		p.start = now
		p.origin = pos + side * ((i % 3 - 1) * 0.23)
		p.drift = (
			side * ((i % 2 == 0 and 1 or -1) * i * 0.15) - travel * (0.25 + (i * 3 % 7) * 0.21)
		) * strength
		p.height = (0.18 + (i * 5 % 7) * 0.12) * strength
		p.life = 0.24 + 0.025 * i
		p.gui.Enabled = true
	end
end
-- Split the existing pool between both sides of the feet on real ground contact.
function dash.touchdown(pos, strength)
	label:SetAttribute("Landings", (label:GetAttribute("Landings") or 0) + 1)
	local now = os.clock()
	local diagonal = Vector3.new(1, 0, 0.35).Unit
	puff(0, pos, now, diagonal, strength)
	puff(7, pos, now, -diagonal, strength)
end
function dash.brake(pos, directionAtStop)
	puff(0, pos, os.clock(), -directionAtStop, 0.32)
end
function dash.pose()
	local age = os.clock() - started
	if not root or age >= duration then
		return nil
	end
	return direction, age / duration
end
local function updateTrail(im, pixels, now)
	local age = now - started
	if not root.Parent or humanoid.Health <= 0 then
		clear()
		return
	end
	if age >= config.DASH_COOLDOWN then
		label.Text = "SHIFT • DASH"
		root, humanoid, direction = nil, nil, nil
		return
	end
	local pos = im.Parent.Adornee.WorldPosition
	if not dash.grounded(humanoid) then
		dash.leftGround = true
	end
	if age < duration then
		local n = dash.count
		if n < 3 and (not dash.last or (pos - dash.last).Magnitude >= 2.1) then
			if n == 0 and not dash.leftGround then
				puff(0, pos, now, direction, 1)
			end
			dash.last = pos
			dash.count += 1
			if not player:GetAttribute("ReduceFlashes") then
				local g = ghosts[n + 1]
				g.anchor.WorldPosition = pos
				g.tex:WritePixelsBuffer(Vector2.zero, Vector2.new(64, 64), pixels)
				g.start = now
				g.gui.Enabled = true
			end
		end
	elseif dash.last then
		-- Braking on flat ground is separate from landing after a fall.
		if not dash.leftGround and (pos - dash.last).Magnitude < 10 then
			puff(7, pos, now, direction, 1)
		end
		dash.last = nil
	end
	for _, g in ghosts do
		if g.gui.Enabled then
			local t = math.min(1, (now - g.start) / 0.23)
			g.sprite.ImageTransparency = 1 - 0.52 * (1 - t) ^ 2
			g.gui.Enabled = t < 1
		end
	end
end
function dash.render(im, pixels)
	local now = os.clock()
	if root then
		updateTrail(im, pixels, now)
	end
	if dustUntil == 0 then
		return
	end
	if now >= dustUntil then
		dustUntil = 0
	end
	for _, p in dust do
		if p.gui.Enabled then
			local t = math.min(1, (now - p.start) / p.life)
			p.anchor.WorldPosition = p.origin
				+ p.drift * (2 * t - t * t)
				+ Vector3.yAxis * (4 * t * (1 - t) * p.height)
			local size = 0.13 + p.height * 0.35 * (1 - t)
			p.gui.Size = UDim2.fromScale(size, size)
			for _, chip in p.parts do
				chip.BackgroundTransparency = 0.15 + 0.85 * t * t
			end
			p.gui.Enabled = t < 1
		end
	end
end
return dash
