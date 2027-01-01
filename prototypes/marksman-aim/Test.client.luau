-- Isolated Studio QA. No remotes, weapons, hitboxes or production assets are modified.
local M = require(script.Marksman)
local data = require(script.Sprites)
local player = game:GetService("Players").LocalPlayer
local service = game:GetService("AssetService")
local screen = Instance.new("ScreenGui")
screen.Name = "MarksmanComparison"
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
local images, labels = {}, {}
local size = Vector2.new(M.Width, M.Height)
for i = 1, 2 do
	local x = 20 + (i - 1) * 468
	local image = service:CreateEditableImage({ Size = size })
	if not image then
		title.Text = "EditableImage unavailable. Try a clean local Studio session."
		return
	end
	images[i] = image
	local view = Instance.new("ImageLabel")
	view.Position = UDim2.fromOffset(x, 58)
	view.Size = UDim2.fromOffset(440, 260)
	view.BackgroundColor3 = Color3.fromRGB(45, 66, 80)
	view.ImageContent = Content.fromObject(image)
	view.ResampleMode = Enum.ResamplerMode.Pixelated
	view.Parent = root
	local line = Instance.new("Frame")
	line.Size = UDim2.new(1, 0, 0, 1)
	line.Position = UDim2.fromOffset(0, 220)
	line.BackgroundColor3 = Color3.fromRGB(124, 232, 255)
	line.BorderSizePixel = 0
	line.Parent = view
	labels[i] = ui("TextLabel", x, 320, 440, 38, "")
end
local index = 0
local playing = true
local pause = ui("TextButton", 20, 376, 210, 44, "Pause")
local function setPlay(on)
	playing = on
	pause.Text = if playing then "Pause" else "Play"
end
pause.Activated:Connect(function()
	setPlay(not playing)
end)
for i, delta in { -1, 1, 24 } do
	ui(
		"TextButton",
		20 + i * 234,
		376,
		210,
		44,
		if delta == -1 then "Previous" elseif delta == 1 then "Next" else "+1 second"
	).Activated:Connect(function()
		setPlay(false)
		index = (index + delta) % 288
	end)
end
ui(
	"TextLabel",
	20,
	432,
	920,
	32,
	"Left = uncorrected    /    Right = rear +1 px    /    Same aim and gait on both sides"
)
local last = -1
local elapsed = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	if playing then
		elapsed += dt * 24
		index = (index + math.floor(elapsed)) % 288
		elapsed %= 1
	end
	if last == index then
		return
	end
	last = index
	local state = M.sample(index / 24)
	title.Text = string.format(
		"MARKSMAN   /   %03d   /   %s   /   %s",
		index + 1,
		if state.rear then "BACK" else "FRONT",
		if state.hat then "CAP" else "NO CAP"
	)
	for i, image in images do
		local pixels, p = M.draw(data, state, i == 2)
		image:WritePixelsBuffer(Vector2.zero, size, pixels)
		labels[i].Text = string.format("Grip (%d, %d)    Muzzle (%.1f, %.1f)", p.hx, p.hy, p.mx, p.my)
	end
end)
