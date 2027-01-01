-- Local Studio fitting room. Keep the camp's character, shadow and movement controls.
local run = game:GetService("RunService")
assert(run:IsStudio())
local player = game.Players.LocalPlayer
local input = game:GetService("UserInputService")
local rig = require(script.Data)
local aim = require(script.Aim)
local size = Vector2.new(64, 64)
local tex = assert(game:GetService("AssetService"):CreateEditableImage({ Size = size }))
local content = Content.fromObject(tex)
local pixels = buffer.create(64 * 64 * 4)
local function make(kind, parent, props)
	local obj = Instance.new(kind)
	for k, v in props do
		obj[k] = v
	end
	obj.Parent = parent
	return obj
end
local at = UDim2.fromOffset
local rgb = Color3.fromRGB
local dark, light, mint = rgb(20, 31, 48), rgb(232, 238, 247), rgb(121, 226, 201)
local gui = make(
	"ScreenGui",
	player:WaitForChild("PlayerGui"),
	{ Name = "HeroWardrobe", ResetOnSpawn = false, DisplayOrder = 40 }
)
local panel = make("Frame", gui, {
	Name = "Wardrobe",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0.5, 0),
	Size = at(160, 400),
	BackgroundColor3 = dark,
	BackgroundTransparency = 0.06,
	BorderSizePixel = 0,
})
local function round(o)
	make("UICorner", o, { CornerRadius = UDim.new(0, 8) })
end
round(panel)
local scale = make("UIScale", panel, {})
local function resize()
	scale.Scale =
		math.clamp(math.min((gui.AbsoluteSize.Y - 24) / 400, gui.AbsoluteSize.X / 560), 0.45, 1)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local function text(kind, name, y, h)
	return make(kind, panel, {
		Name = name,
		Position = at(10, y),
		Size = at(140, h),
		Text = name,
		TextSize = 14,
		Font = Enum.Font.GothamBold,
		TextColor3 = light,
		BackgroundTransparency = 1,
	})
end
text("TextLabel", "WARDROBE", 5, 24).TextColor3 = mint
make("ImageLabel", panel, {
	Name = "Preview",
	Size = at(128, 128),
	Position = at(16, 29),
	BackgroundTransparency = 1,
	ImageContent = content,
	ResampleMode = Enum.ResamplerMode.Pixelated,
})
local states = { hair = true, coat = true, skirt = false, shoes = true, pack = true, rifle = true }
local actions = {}
local dirty = true
for i, item in
	{
		{ "hair", "Hair", "One" },
		{ "coat", "Hoodie", "Two" },
		{ "skirt", "Skirt", "Three" },
		{ "shoes", "Shoes", "Four" },
		{ "pack", "Backpack", "Five" },
		{ "rifle", "Rifle", "Six" },
	}
do
	local key, title, hotkey = table.unpack(item)
	local button = text("TextButton", title, 158 + 34 * (i - 1), 30)
	round(button)
	button.BackgroundTransparency = 0
	local function refresh()
		local active = states[key]
		button.Text = i .. "   " .. title .. "   " .. (if active then "ON" else "OFF")
		button.BackgroundColor3 = if active then mint else rgb(46, 62, 83)
		button.TextColor3 = if active then dark else light
		gui:SetAttribute(key, active)
	end
	local function toggle()
		states[key] = not states[key]
		dirty = true
		refresh()
	end
	actions[Enum.KeyCode[hotkey]] = toggle
	button.Activated:Connect(toggle)
	refresh()
end
text("TextLabel", "RMB Aim  •  LMB Fire", 364, 26).TextSize = 12
input.InputBegan:Connect(function(key, processed)
	if processed or input:GetFocusedTextBox() then
		return
	end
	local action = actions[key.KeyCode]
	if action then
		action()
	end
end)
local function visible(k, sideIdle)
	if k:match("^carry_") then
		return states.rifle and states[k:sub(7)] ~= false
	end
	if sideIdle and states.rifle and (k == "body" or k == "coat") then
		return false
	end
	if k:match("^hold") then
		if not states.rifle then
			return false
		end
	elseif states.rifle and (k:match("Arm$") or k:match("Sleeve$")) then
		return false
	end
	if k:match("Shoe$") then
		return states.shoes
	end
	if k:match("Foot$") then
		return not states.shoes
	end
	if k:match("Arm$") then
		return not states.coat
	end
	if k:match("Sleeve$") then
		return states.coat
	end
	return states[k] ~= false
end
local function paint(f, left, view, stage)
	buffer.fill(pixels, 0, 0)
	local bob = if stage and f <= 16 then rig.lifts[(f - 1) % 8 + 1] else 0
	local function draw(layer, dy)
		if visible(layer[1], view == "side" and f == 17) then
			local spans = layer[2]
			for i = 1, #spans, 3 do
				local value = rig.palette[spans[i + 2]]
				for p = spans[i], spans[i] + spans[i + 1] - 1 do
					local result = (if left then p + 63 - 2 * (p % 64) else p) + dy * 64
					if result >= 0 and result < 4096 then
						buffer.writeu32(pixels, 4 * result, value)
					end
				end
			end
		end
	end
	local inserted = false
	for _, layer in rig.views[view][f] do
		if stage and (layer[1] == "rifle" or layer[1]:match("^hold")) then
			if not inserted then
				for _, part in stage.parts do
					draw(part, bob)
				end
				inserted = true
			end
		else
			draw(layer, 0)
		end
	end
	tex:WritePixelsBuffer(Vector2.zero, size, pixels)
	for key, point in (if stage then stage.mount else rig.mounts[view][f]) do
		gui:SetAttribute(
			key,
			if states.rifle
				then Vector2.new(if left then 63 - point[1] else point[1], point[2] + bob)
				else nil
		)
	end
	gui:SetAttribute("Frame", f)
	gui:SetAttribute("Left", left)
	gui:SetAttribute("Facing", if view == "side" then (if left then "left" else "right") else view)
end
local previous, art, lastFrame
local travel, left = 0, false
local view = "front"
local width = 5.6
local lastAim, lastKick, lastFlip
local function update(im, pos, vel)
	if art ~= im then
		art = im
		im.Parent.Size = UDim2.fromScale(width, width)
		im.Parent.SizeOffset = Vector2.new(0, 62 / 64 - 0.5)
		im.ImageContent = content
		im.ImageRectSize = Vector2.zero
		im.ImageRectOffset = Vector2.zero
		im.ResampleMode = Enum.ResamplerMode.Pixelated
		local hum = player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = width
		end
		previous = pos
		dirty = true
	end
	local d = pos - previous
	previous = pos
	local distance = Vector2.new(d.X, d.Z).Magnitude
	local moving = vel.X * vel.X + vel.Z * vel.Z > 0.5
	local index, kick, flip, shot = aim.step(im, states.rifle)
	local bank = rig.aim[index]
	if moving and distance < width then
		local reverse = false
		if bank then
			local angle = math.rad((index - 19) * 5)
			local dot = d.X * math.cos(angle) * (if flip then -1 else 1) + d.Z * math.sin(angle)
			reverse = dot < -distance * 0.25
		end
		travel = (travel + (if reverse then -1 else 1) * distance * 64 / width) % 32
	end
	if moving then
		-- Hysteresis keeps the view stable on diagonals. Never restart the stride.
		local vertical = math.abs(vel.Z) > math.abs(vel.X) * (if view == "side" then 1.18 else 0.85)
		local nextView = if vertical then (if vel.Z < 0 then "back" else "front") else "side"
		local flip = not vertical and vel.X < 0
		if nextView ~= view or flip ~= left then
			view, left = nextView, flip
			dirty = true
		end
	end
	local f = if moving then math.round(travel / 2) % 16 + 1 else 17
	if dirty or f ~= lastFrame or index ~= lastAim or kick ~= lastKick or flip ~= lastFlip then
		if bank then
			paint(f, flip, bank.view, bank.stages[kick + 1])
		else
			paint(f, left, view)
		end
		lastAim, lastKick, lastFlip = index, kick, flip
		gui:SetAttribute("Aim", index)
		gui:SetAttribute("Kick", kick)
		lastFrame = f
		dirty = false
	end
	aim.effects(shot, gui:GetAttribute("muzzle"))
end
return { update = update }
