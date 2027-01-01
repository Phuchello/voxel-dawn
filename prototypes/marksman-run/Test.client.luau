-- Isolated Studio QA. No remotes, weapons, hitboxes or production assets are modified.
local M = require(script.Motion)
local data = require(script.Sprites)
local player = game:GetService("Players").LocalPlayer
local service = game:GetService("AssetService")
local screen = Instance.new("ScreenGui")
screen.Name = "RunWardrobe"
screen.ResetOnSpawn = false
screen.Parent = player:WaitForChild("PlayerGui")
local root = Instance.new("Frame")
root.Size = UDim2.fromOffset(960, 480)
root.Position = UDim2.fromScale(0.5, 0.5)
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.BackgroundColor3 = Color3.fromRGB(12, 23, 38)
root.Parent = screen
local scale = Instance.new("UIScale")
scale.Parent = root
local function fit()
	local size = screen.AbsoluteSize
	scale.Scale = math.min(size.X / 960, size.Y / 480, 1)
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()
local function ui(kind, x, y, w, h, text)
	local item = Instance.new(kind)
	item.Size = UDim2.fromOffset(w, h)
	item.Position = UDim2.fromOffset(x, y)
	item.BackgroundColor3 = Color3.fromRGB(29, 49, 70)
	item.BorderSizePixel = 0
	item.TextColor3 = Color3.fromRGB(213, 243, 255)
	item.TextSize = 16
	item.Font = Enum.Font.GothamBold
	item.Text = text
	item.Parent = root
	return item
end
local title = ui("TextLabel", 12, 10, 936, 36, "MARKSMAN  /  80 PX  /  5 STUDS")
local size = Vector2.new(160, 160)
local views = {}
for i = 1, 2 do
	local image = service:CreateEditableImage({ Size = size })
	if not image then
		title.Text = "EditableImage unavailable"
		return
	end
	views[i] = image
	local v = Instance.new("ImageLabel")
	v:SetAttribute("Left", 12 + (i - 1) * 328)
	v.Position = UDim2.fromOffset(12 + (i - 1) * 328, 73)
	v.Size = UDim2.fromOffset(320, 320)
	v.ImageContent = Content.fromObject(image)
	v.BackgroundColor3 = Color3.fromRGB(49, 66, 78)
	v.ResampleMode = Enum.ResamplerMode.Pixelated
	v.Parent = root
	local line = Instance.new("Frame")
	line.Position = UDim2.fromOffset(0, 234)
	line.Size = UDim2.new(1, 0, 0, 1)
	line.BackgroundColor3 = Color3.fromRGB(118, 213, 209)
	line.BorderSizePixel = 0
	line.Parent = v
end
local look = { hair = true, cap = true, coat = "coat", boots = true, scarf = true, gun = false }
local native = false
ui("TextButton", 12, 48, 648, 24, "Zoom 1x / 2x").Activated:Connect(function()
	native = not native
	for _, item in root:GetChildren() do
		if item:IsA("ImageLabel") then
			local scaleFactor = if native then 1 else 2
			item.Size = UDim2.fromOffset(160 * scaleFactor, 160 * scaleFactor)
			item.Position = UDim2.fromOffset(item:GetAttribute("Left") + 160 - 80 * scaleFactor, 233 - 80 * scaleFactor)
			item.Frame.Position = UDim2.fromOffset(0, 117 * scaleFactor)
		end
	end
end)
local playing, phase, aim = true, 0, 0
local function draw()
	local f = math.floor(phase)
	title.Text = string.format(
		"MARKSMAN   /   RUN %d OF 8   /   %s   /   AIM %d°",
		f + 1,
		if playing then "PLAYING" else "PAUSED",
		aim * 45
	)
	for i, v in views do
		local buf = M.draw(data, 1 + f + (i - 1) * 8, look, aim, f % 4 == 0)
		v:WritePixelsBuffer(Vector2.zero, size, buf)
	end
end
local row = 0
local function button(text, action)
	local b = ui("TextButton", 676, 56 + row * 40, 270, 35, text)
	b.Activated:Connect(function()
		action()
		draw()
	end)
	row += 1
end
button("Play / Pause", function()
	playing = not playing
end)
button("Next pose", function()
	playing = false
	phase = (math.floor(phase) + 1) % 8
end)
button("Plain base", function()
	look = {}
end)
button("Short jacket", function()
	look = { coat = "jacket", hair = true, gun = look.gun }
end)
button("Long coat + scarf", function()
	look = { coat = "coat", hair = true, scarf = true, boots = true, cap = true, gun = look.gun }
end)
for _, key in { "hair", "cap", "scarf", "boots", "gun" } do
	button("Toggle " .. key, function()
		look[key] = not look[key]
	end)
end
ui("TextButton", 12, 404, 648, 52, "Rotate rifle 45°").Activated:Connect(function()
	aim = (aim + 1) % 8
	look.gun = true
	draw()
end)
draw()
game:GetService("RunService").Heartbeat:Connect(function(dt)
	if not playing then
		return
	end
	local old = math.floor(phase)
	phase = (phase + dt * 8) % 8
	if old ~= math.floor(phase) then
		draw()
	end
end)
