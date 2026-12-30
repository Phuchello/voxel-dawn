local input = game:GetService("UserInputService")
local player = game:GetService("Players").LocalPlayer
local run = game:GetService("RunService")
local Game = require(script:WaitForChild("Game"))
local render = require(script:WaitForChild("Scene"))
local images = require(script:WaitForChild("Textures"))
local texture = Content.fromObject(images.sprites)
local tiles = game:GetService("HttpService"):JSONDecode(script:WaitForChild("Tiles").Value)
local gui = Instance.new("ScreenGui")
gui.Name = "EmberReach"
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local matte = Instance.new("Frame")
matte.Size = UDim2.fromScale(1, 1)
matte.BackgroundColor3 = Color3.fromRGB(8, 12, 23)
matte.Parent = gui
local scene = Instance.new("Frame")
scene.Name = "Stage"
scene.Size = UDim2.fromOffset(900, 540)
scene.AnchorPoint = Vector2.new(0.5, 0.5)
scene.Position = UDim2.fromScale(0.5, 0.5)
scene.BackgroundColor3 = Color3.fromRGB(17, 28, 51)
scene.ClipsDescendants = true
scene.BorderSizePixel = 0
scene.Parent = matte
local scale = Instance.new("UIScale")
scale.Parent = scene
local function resize()
	scale.Scale = math.max(0.1, math.min(matte.AbsoluteSize.X / 900, matte.AbsoluteSize.Y / 540))
end
matte:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
pcall(function()
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
end)
local pool, used = {}, {}
local state = Game.new()
local function get(id, class, z)
	local e = pool[id]
	if not e then
		e = Instance.new(class)
		e.Name = id
		if class == "ImageLabel" then
			e.AnchorPoint = Vector2.new(0.5, 1)
			e.ImageContent = texture
			e.ResampleMode = Enum.ResamplerMode.Pixelated
			e.BackgroundTransparency = 1
		else
			e.AnchorPoint = Vector2.new(0.5, 0.5)
			e.Font = Enum.Font.RobotoMono
			e.BorderColor3 = Color3.fromRGB(137, 106, 68)
			e.BorderSizePixel = 1
		end
		e.Parent = scene
		pool[id] = e
	end
	used[id] = true
	if e.ZIndex ~= z then
		e.ZIndex = z
	end
	return e
end
local function position(e, x, y, w, h)
	local pos = UDim2.fromOffset(math.round(x), math.round(y))
	local size = UDim2.fromOffset(math.round(w), math.round(h))
	if e.Position ~= pos then
		e.Position = pos
	end
	if e.Size ~= size then
		e.Size = size
	end
end
local function draw(id, k, frame, x, y, w, h, alpha, z, rotation)
	local e = get(id, "ImageLabel", z)
	local r = tiles[k][frame]
	local off = Vector2.new(r[1], r[2])
	local size = Vector2.new(r[3], r[4])
	position(e, x, y, w, h)
	if e.ImageRectOffset ~= off then
		e.ImageRectOffset = off
	end
	if e.ImageRectSize ~= size then
		e.ImageRectSize = size
	end
	if math.abs(e.Rotation - rotation) > 0.15 then
		e.Rotation = rotation
	end
	local tr = 1 - math.clamp(alpha, 0, 1)
	if math.abs(e.ImageTransparency - tr) > 0.007 then
		e.ImageTransparency = tr
	end
end
local function text(id, str, x, y, w, h, sz, hot, index)
	local fresh = not pool[id]
	local e = get(id, index and "TextButton" or "TextLabel", index and 3010 or (id == "panel" and 3000 or 3002))
	if index and fresh then
		e.Activated:Connect(function()
			Game.action(state, index)
		end)
	end
	position(e, x, y, w, h)
	e.BackgroundColor3 = hot and index and Color3.fromRGB(244, 182, 97) or Color3.fromRGB(12, 21, 37)
	e.TextColor3 = hot and index and Color3.fromRGB(31, 23, 18)
		or hot and Color3.fromRGB(255, 207, 130)
		or Color3.fromRGB(212, 235, 246)
	e.TextSize = sz
	if e.Text ~= str then
		e.Text = str
	end
end
local function button(i, str, x, y, w, h, hot)
	text("Choice" .. i, str, x, y, w, h, state.page == "camp" and 14 or 17, hot, i)
end
local key = Enum.KeyCode
local actions = { [key.V] = 8, [key.One] = 1, [key.Two] = 2, [key.Three] = 3, [key.R] = 4 }
input.InputBegan:Connect(function(io, handled)
	if handled or input:GetFocusedTextBox() then
		return
	end
	if io.KeyCode == key.E then
		if state.page == "camp" then
			Game.action(state, 4)
		elseif state.page == "gate" then
			Game.action(state, 1)
		end
	elseif actions[io.KeyCode] then
		if state.page ~= "camp" or io.KeyCode ~= key.R then
			if io.KeyCode ~= key.V or state.page == "camp" then
				Game.action(state, actions[io.KeyCode])
			end
		end
	elseif io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
		local p = (Vector2.new(io.Position.X, io.Position.Y) - scene.AbsolutePosition) / scale.Scale
		if p.X >= 0 and p.X < 900 and p.Y >= 0 and p.Y < 480 and state.ox then
			Game.tap(state, p.X + state.ox, p.Y + state.oy)
		end
	end
end)
local function down(a, b)
	return (input:IsKeyDown(a) or input:IsKeyDown(b)) and 1 or 0
end
run.RenderStepped:Connect(function(dt)
	local x, y = 0, 0
	if not input:GetFocusedTextBox() then
		x = down(key.D, key.Right) - down(key.A, key.Left)
		y = down(key.S, key.Down) - down(key.W, key.Up)
	end
	local ticks = math.clamp(math.ceil(dt * 50), 1, 10)
	for _ = 1, ticks do
		Game.step(state, math.min(dt, 0.2) / ticks, x, y)
	end
	table.clear(used)
	render(Game, state, tiles, draw, text, button)
	for id, e in pairs(pool) do
		if e.Visible ~= (used[id] == true) then
			e.Visible = used[id] == true
		end
	end
	if gui:GetAttribute("Look") ~= state.hair * 100 + state.coat * 10 + state.scarf then
		gui:SetAttribute("Look", state.hair * 100 + state.coat * 10 + state.scarf)
	end
	if gui:GetAttribute("Interaction") ~= state.eventName then
		gui:SetAttribute("Interaction", state.eventName)
	end
	if gui:GetAttribute("Page") ~= state.page then
		gui:SetAttribute("Page", state.page)
	end
end)
