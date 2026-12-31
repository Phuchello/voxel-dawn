-- Temporary player-local gallery. No saves, network messages or character changes.
local rig = require(script.Rig)
local player = game:GetService("Players").LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local run = game:GetService("RunService")
local studio = game:GetService("AssetService")
local old = pg:FindFirstChild("BaseV2")
if old then
	old:Destroy()
end
local previous = pg:FindFirstChild("MarksmanBaseReview")
if previous then
	previous:Destroy()
end
local function make(kind, parent, props)
	local item = Instance.new(kind)
	for k, v in props do
		item[k] = v
	end
	item.Parent = parent
	return item
end
local function paint(image, style, back, elf, f, mirror)
	local bytes = buffer.create(48 * 48 * 4)
	local row = style + (back and 5 or 0) + (elf and 10 or 0)
	for _, id in rig.frames[row * 14 + f + 1] do
		local spans = rig.sprites[id]
		for i = 1, #spans, 3 do
			local rgba = rig.rgb[spans[i + 2] + 1]
			for j = spans[i], spans[i] + spans[i + 1] - 1 do
				local x = j % 48
				buffer.writeu32(bytes, (if mirror then j + 47 - 2 * x else j) * 4, rgba)
			end
		end
	end
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(48, 48), bytes)
end
local function texture()
	local image = studio:CreateEditableImage({ Size = Vector2.new(48, 48) })
	assert(image, "Image budget exhausted")
	return image
end
local textures = { texture(), texture() }
local ui = make("ScreenGui", pg, { Name = "BaseV2", DisplayOrder = 60, ResetOnSpawn = false })
local rgb = Color3.fromRGB
local at = UDim2.fromOffset
local navy, ink, muted, mint =
	rgb(19, 29, 45), rgb(235, 245, 252), rgb(149, 173, 196), rgb(125, 233, 196)
local function box(parent, x, y, w, h, color)
	return make(
		"Frame",
		parent,
		{ Position = at(x, y), Size = at(w, h), BackgroundColor3 = color, BorderSizePixel = 0 }
	)
end
local panel = box(ui, 0, 0, 664, 412, navy)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
local scale = make("UIScale", panel, {})
local function resize()
	scale.Scale = math.min(1, ui.AbsoluteSize.X / 680, ui.AbsoluteSize.Y / 432)
end
resize()
ui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
local function label(parent, text, x, y, w, h, color, size)
	return make("TextLabel", parent, {
		Position = at(x, y),
		Size = at(w, h),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = size,
		TextColor3 = color,
		Text = text,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end
local function button(parent, id, text, x, y, w)
	return make("TextButton", parent, {
		Name = id,
		Position = at(x, y),
		Size = at(w, 34),
		BackgroundColor3 = rgb(43, 61, 82),
		BorderSizePixel = 0,
		TextColor3 = ink,
		Text = text,
		TextSize = 14,
		Font = Enum.Font.GothamBold,
	})
end
label(panel, "VOXEL DAWN", 20, 10, 165, 34, mint, 20)
label(panel, "CHARACTER STUDIO    /    V2", 197, 10, 315, 34, muted, 13)
local style, elf, mode, elapsed, f = 1, false, "Idle", 0, 0
local cache = ""
local controls = {}
local function option(id, text, x, y, w, action, selected)
	local b = button(panel, id, text, x, y, w)
	controls[b] = selected
	b.Activated:Connect(function()
		action()
		cache = ""
	end)
end
label(panel, "HAIR", 20, 61, 145, 20, muted, 13)
for i, name in { "No hair", "M02   /   Silver", "F02   /   Ponytail", "Hazel", "Onyx" } do
	option("Hair" .. i, name, 20, 88 + (i - 1) * 39, 164, function()
		style = i - 1
	end, function()
		return style == i - 1
	end)
end
label(panel, "EARS", 20, 290, 145, 20, muted, 13)
for i, name in { "Human", "Elf" } do
	option(name, name, 20 + (i - 1) * 84, 316, 80, function()
		elf = i == 2
	end, function()
		return elf == (i == 2)
	end)
end
for i, name in { "FRONT", "BACK" } do
	local x = 200 + (i - 1) * 224
	local tile = box(panel, x, 61, 216, 289, rgb(178, 201, 220))
	label(tile, name, 14, 8, 150, 24, navy, 13)
	box(tile, 0, 240, 216, 49, rgb(155, 183, 205))
	box(tile, 0, 239, 216, 1, rgb(93, 136, 163))
	make("ImageLabel", tile, {
		Position = at(12, 60),
		Size = at(192, 192),
		BackgroundTransparency = 1,
		ImageContent = Content.fromObject(textures[i]),
		ResampleMode = Enum.ResamplerMode.Pixelated,
	})
end
local status = label(panel, "", 20, 364, 175, 34, mint, 14)
for i, name in { "Idle", "Run", "Stop", "Pause", "Step" } do
	option(name, name, 200 + (i - 1) * 90, 364, 84, function()
		if name == "Step" then
			mode = "Pause"
			f = (f + 1) % 14
		else
			mode = name
		end
		elapsed = 0
	end, function()
		return mode == name
	end)
end
local camp = pg:FindFirstChild("EmberReach7")
if not camp and game:GetService("ReplicatedStorage"):FindFirstChild("Layout") then
	camp = pg:WaitForChild("EmberReach7", 15)
end
local legacy = camp and camp:WaitForChild("SwitchStyle", 5)
local legacyChange
if legacy then
	legacy.Visible = false
	legacyChange = legacy:GetPropertyChangedSignal("Visible"):Connect(function()
		if legacy.Visible then
			legacy.Visible = false
		end
	end)
end
local mini = button(ui, "Return", "V2   /   Customize", 16, 12, 208)
mini.AnchorPoint = Vector2.new(1, 0)
mini.Position = UDim2.new(1, -12, 0, 8)
mini.Visible = false
local open = button(panel, "Try", if camp then "Try in camp" else "Reset", 499, 10, 107)
local close = button(panel, "Close", "X", 614, 10, 34)
local target, overlay, original
local function restore()
	if overlay then
		overlay:Destroy()
		overlay = nil
	end
	if target and target.Parent then
		target.Visible = original
	end
	target = nil
end
local function attach()
	restore()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	local nearest = 10
	for _, v in workspace:GetDescendants() do
		if
			v.Name == "Marksman"
			and v:IsA("BillboardGui")
			and v.Adornee
			and v.Adornee:IsA("Attachment")
		then
			local dist = (v.Adornee.WorldPosition - root.Position).Magnitude
			if dist < nearest then
				target = v:FindFirstChildOfClass("ImageLabel")
				nearest = dist
			end
		end
	end
	if not target then
		return false
	end
	original = target.Visible
	target.Visible = false
	overlay = make("ImageLabel", target.Parent, {
		Name = "V2Preview",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ImageContent = Content.fromObject(textures[1]),
		ResampleMode = Enum.ResamplerMode.Pixelated,
	})
	return true
end
open.Activated:Connect(function()
	if not camp then
		style, elf, mode, elapsed = 1, false, "Idle", 0
		cache = ""
		return
	end
	if attach() then
		mini.Text = rig.names[style + 1]
			.. (if elf then "  /  Elf" else "  /  Human")
			.. "  ·  Edit"
		panel.Visible = false
		mini.Visible = true
		mode = "Idle"
		elapsed = 0
	else
		open.Text = "Retry"
	end
end)
local function show()
	restore()
	panel.Visible = true
	mini.Visible = false
end
mini.Activated:Connect(show)
close.Activated:Connect(function()
	ui:Destroy()
end)
local rear, left = false, false
local connection
connection = run.RenderStepped:Connect(function(dt)
	if mini.Visible then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and target and target.Parent then
			local v = root.AssemblyLinearVelocity
			if v.X * v.X + v.Z * v.Z > (if mode == "Run" then 0.25 else 1.5625) then
				if math.abs(v.X) > math.max(1, math.abs(v.Z) * 0.15) then
					left = v.X < 0
				end
				if math.abs(v.Z) > math.max(1, math.abs(v.X) * 0.15) then
					rear = v.Z < 0
				end
				if mode ~= "Run" then
					mode = "Run"
					elapsed = 0
				end
			elseif mode == "Run" then
				mode = "Stop"
				elapsed = 0
			end
			if ui:GetAttribute("Rear") ~= rear or overlay:GetAttribute("Rear") ~= rear then
				overlay.ImageContent = Content.fromObject(textures[if rear then 2 else 1])
				overlay:SetAttribute("Rear", rear)
				ui:SetAttribute("Rear", rear)
			end
		else
			show()
		end
	end
	elapsed += dt
	if mode == "Stop" and elapsed >= 0.375 then
		mode = "Idle"
		elapsed = 0
	end
	if mode == "Idle" then
		f = if elapsed % 3.25 > 3.11 then 2 elseif elapsed % 1.6 > 0.95 then 1 else 0
	elseif mode == "Run" then
		f = 3 + math.floor(elapsed * 8) % 8
	elseif mode == "Stop" then
		f = 11 + math.floor(elapsed * 8)
	end
	local mirror = mini.Visible and left and f >= 3 and f <= 11
	local key = table.concat({ style, tostring(elf), mode, f, tostring(mirror) }, "/")
	if key == cache then
		return
	end
	cache = key
	ui:SetAttribute("Pose", key)
	for i, t in textures do
		paint(t, style, i == 2, elf, f, mirror)
	end
	for b, selected in controls do
		local active = selected()
		b.BackgroundColor3 = if active then mint else rgb(43, 61, 82)
		b.TextColor3 = if active then navy else ink
	end
	status.Text = string.format("%02d   /   %s", f + 1, string.upper(rig.poses[f + 1]))
end)
ui.Destroying:Connect(function()
	connection:Disconnect()
	if legacyChange then
		legacyChange:Disconnect()
		legacy.Visible = true
	end
	restore()
	for _, v in textures do
		v:Destroy()
	end
end)
