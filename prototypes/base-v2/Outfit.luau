-- Local Studio fitting room. Keep the camp's character, shadow and movement controls.
local run = game:GetService("RunService")
assert(run:IsStudio())
local player = game.Players.LocalPlayer
local input = game:GetService("UserInputService")
local rig = require(script.Data)
local aim = require(script.Aim)
local dash = require(script.Dash)
local life = require(script.Life)
local stride = require(script.Stride)
local idle = require(script.Idle)
local pickup = require(script.Pickup)
local rescue = rig.rescue and require(script.Rescue)
local rescueFrame
local pickupFrame = 0
local waving, drawingBow = false, false
local gestureFrame, gestureAt = 0, nil
local victoryFrame, victoryAt = 0, nil
local holdTick
local idleSince, nextBlink
local look, gaze, reach = 0, 0, 0
local function disableJump(character)
	local hum = character:WaitForChild("Humanoid")
	hum.AutoJumpEnabled = false
	hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
end
player.CharacterAdded:Connect(disableJump)
if player.Character then
	task.spawn(disableJump, player.Character)
end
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
local panelHeight = if rig.longbowEast then 674 elseif rig.waveEast then 648 elseif rig.potionEast then 622 elseif rescue then 596 elseif rig.victoryEast then 542 elseif rig.pickupVertical then 514 else 486
local panel = make("Frame", gui, {
	Name = "Wardrobe",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0.5, 0),
	Size = at(160, panelHeight),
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
		math.clamp(math.min((gui.AbsoluteSize.Y - 24) / panelHeight, gui.AbsoluteSize.X / 560), 0.45, 1)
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
local preview = make("ImageButton", panel, {
	Name = "Preview",
	AutoButtonColor = false,
	Size = at(112, 112),
	Position = at(24, 29),
	BackgroundTransparency = 1,
	ImageContent = content,
	ResampleMode = Enum.ResamplerMode.Pixelated,
})
local sheetPreview = rig.pickupEast ~= nil
local states = {
	hair = not sheetPreview or rig.pickupWear ~= nil,
	coat = not sheetPreview or rig.pickupWear ~= nil,
	skirt = false,
	shoes = not sheetPreview or rig.pickupWear ~= nil,
	pack = not sheetPreview or rig.pickupWear ~= nil,
	rifle = not sheetPreview or rig.pickupWear ~= nil,
	staff = false,
}
local actions, refreshers = {}, {}
local dirty = true
local stillIdle
local function syncIdleZone()
	stillIdle = player:GetAttribute("LocationZone") == "Arena"
	idleSince = nil
	gui:SetAttribute("StillIdle", stillIdle)
	dirty = true
end
player:GetAttributeChangedSignal("LocationZone"):Connect(syncIdleZone)
syncIdleZone()
-- Solo visual preview. Never change health, velocity or the weapon clock.
local hitAt, hitSide = -1, 0
local function hit()
	if life.phase ~= "Alive" then
		return
	end
	local now = os.clock()
	if now - hitAt < 0.18 then
		return
	end
	hitAt = now
	hitSide = if gui:GetAttribute("Left") then 1 else -1
	gui:SetAttribute("Hits", (gui:GetAttribute("Hits") or 0) + 1)
end
local healthConnection
local function watchHealth(char)
	local hum = char:WaitForChild("Humanoid")
	if char ~= player.Character then
		return
	end
	if healthConnection then
		healthConnection:Disconnect()
	end
	hitAt = -1
	local last = hum.Health
	if last <= 0 then
		life.ko()
	end
	healthConnection = hum.HealthChanged:Connect(function(hp)
		if hp <= 0 then
			hitAt = -1
			life.ko()
		elseif hp < last then
			hit()
		end
		last = hp
	end)
end
player.CharacterAdded:Connect(watchHealth)
if player.Character then
	task.spawn(watchHealth, player.Character)
end
actions[Enum.KeyCode.H] = hit
preview.Activated:Connect(hit)
local testHit = text("TextButton", "H • HIT", 141, 18)
testHit.Size = at(60, 18)
local testLife = text("TextButton", "K • REVIVE", 141, 18)
testLife.Position = at(72, 141)
testLife.Size = at(78, 18)
testLife.TextColor3 = mint
testLife.TextSize = 11
actions[Enum.KeyCode.K] = life.preview
testLife.Activated:Connect(life.preview)
testHit.TextSize = 11
testHit.TextColor3 = rgb(255, 164, 144)
testHit.Activated:Connect(hit)
local reloadTime = require(game.ReplicatedStorage.Weapons).VoxelRifle.ReloadTime
local reloadAt, reloadLeft
local swapAt, swapFrom
local swapDuration = 0.35
local function swapFrame(now)
	if not swapAt then
		return 0
	end
	if now - swapAt >= swapDuration then
		swapAt = nil
		return 0
	end
	return math.clamp(1 + math.floor((now - swapAt) * 6 / swapDuration), 1, 6)
end
local function stopSwap()
	swapAt = nil
	gui:SetAttribute("SwapFrame", 0)
	dirty = true
end
input.WindowFocusReleased:Connect(stopSwap)
input.TextBoxFocused:Connect(stopSwap)
local function cancelReload()
	reloadAt = nil
	gui:SetAttribute("ReloadFrame", 0)
end
input.WindowFocusReleased:Connect(cancelReload)
input.TextBoxFocused:Connect(cancelReload)
local function reload()
	if
		states.rifle
		and life.phase == "Alive"
		and not swapAt
		and not reloadAt
		and not dash.pose()
	then
		reloadAt = os.clock()
		reloadLeft = gui:GetAttribute("Left") == true
	end
end
actions[Enum.KeyCode.T] = reload
for i, item in
	{
		{ "hair", "Hair", "One" },
		{ "coat", "Hoodie", "Two" },
		{ "skirt", "Skirt", "Three" },
		{ "shoes", "Shoes", "Four" },
		{ "pack", "Backpack", "Five" },
		{ "rifle", "Rifle", "Six" },
		{ "staff", "Staff", "Seven" },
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
	refreshers[key] = refresh
	local function toggle()
		if rescue then rescue.cancel() end
		if key == "staff" or key == "rifle" then
			victoryAt = nil
		end
		pickup.cancel()
		idleSince = nil
		states[key] = not states[key]
		if key == "rifle" or key == "staff" then
			gestureAt = nil
			cancelReload()
			local other = if key == "rifle" then "staff" else "rifle"
			if states[other] and life.phase == "Alive" then
				local now = os.clock()
				local old = swapFrame(now)
				-- Reverse from the current hand height on rapid re-selection.
				swapAt = now - math.max(0, if old == 0 then 0 else 5 - old) * swapDuration / 6
				swapFrom = other
				aim.swap()
			else
				stopSwap()
				aim.reset()
			end
			states[other] = false
			refreshers[other]()
		end
		dirty = true
		refresh()
	end
	actions[Enum.KeyCode[hotkey]] = toggle
	button.Activated:Connect(toggle)
	refresh()
end
local reloadButton = text("TextButton", "T • RELOAD", 398, 26)
reloadButton.TextSize = 12
reloadButton.TextColor3 = mint
reloadButton.Activated:Connect(reload)
local pickupButton = text("TextButton", "F • PICK UP", 455, 26)
pickupButton.TextSize = 12
if sheetPreview then
	pickupButton.Text = "F • PICK UP (7)"
end
pickupButton.TextColor3 = mint
pickupButton.Activated:Connect(pickup.start)
actions[Enum.KeyCode.F] = pickup.start
if rig.pickupVertical then
	local chestButton = text("TextButton", "C • OPEN CHEST", 482, 26)
	chestButton.TextSize = 12
	chestButton.TextColor3 = rgb(255, 213, 116)
	chestButton.Activated:Connect(pickup.startChest)
	actions[Enum.KeyCode.C] = pickup.startChest
end
local function victoryPoses()
	if states.staff then
		return rig.victoryStaff
	end
	return if states.rifle then rig.victoryEast else rig.victoryUnarmed
end
if rig.victoryEast then
	local button = text("TextButton", "V • VICTORY", 509, 26)
	button.TextSize = 12
	button.TextColor3 = mint
	local function cheer()
		if victoryPoses() and life.phase == "Alive" and pickupFrame == 0 and not victoryAt then
			victoryAt = os.clock()
		end
	end
	button.Activated:Connect(cheer)
	actions[Enum.KeyCode.V] = cheer
	local function cancel()
		victoryAt = nil
	end
	input.WindowFocusReleased:Connect(cancel)
	input.TextBoxFocused:Connect(cancel)
end
if rescue then
	for i, key in { Enum.KeyCode.Y, Enum.KeyCode.U } do
		local button = text("TextButton", if i==1 then "Y • GET HELP" else "U • HELP ALLY", 536+26*(i-1), 26)
		button.TextSize = 12
		button.TextColor3 = mint
		local function playPair()
			rescue.start(i==2)
		end
		actions[key]=playPair
		button.Activated:Connect(playPair)
	end
	input.WindowFocusReleased:Connect(rescue.cancel)
	input.TextBoxFocused:Connect(rescue.cancel)
end
local function gestureButton(key, label, y, wave, bow)
	local button = text("TextButton", label, y, 26)
	button.TextSize = 12
	button.TextColor3 = mint
	local function play()
		if not gestureAt and life.phase == "Alive" and pickupFrame == 0 and not victoryAt and not rescueFrame then
			waving, drawingBow = wave, bow == true
			gestureAt = os.clock()
		end
	end
	actions[key] = play
	button.Activated:Connect(play)
end
if rig.potionEast then
	gestureButton(Enum.KeyCode.P, "P • DRINK POTION", 588, false)
end
if rig.waveEast then
	gestureButton(Enum.KeyCode.G, "G • WAVE", 614, true)
end
if rig.longbowEast then
	gestureButton(Enum.KeyCode.L, "L • TEST LONGBOW", 640, false, true)
end
local function stopGesture()
	gestureAt = nil
end
input.WindowFocusReleased:Connect(stopGesture)
input.TextBoxFocused:Connect(stopGesture)
input.WindowFocusReleased:Connect(pickup.cancel)
input.TextBoxFocused:Connect(pickup.cancel)
local dashHint = text("TextButton", "SHIFT • DASH", 422, 32)
-- Check support on press, even if the finger stays down until landing.
dashHint.InputBegan:Connect(function(key)
	if
		key.UserInputType == Enum.UserInputType.Touch
		or key.UserInputType == Enum.UserInputType.MouseButton1
	then
		if life.phase == "Alive" then
			dash.start()
		end
	end
end)
dashHint.TextColor3 = mint
dashHint.TextSize = 12
actions[Enum.KeyCode.LeftShift] = function()
	if life.phase == "Alive" then
		dash.start()
	end
end
local deck = workspace:FindFirstChild("EmberReach")
	and workspace.EmberReach:FindFirstChild("FallQA")
if deck then
	local function returnToDeck()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root or dash.pose() then
			return
		end
		local arena = player:GetAttribute("LocationZone") == "Arena"
		local platform = if arena then workspace.EmberReach.FallArenaQA else deck
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = platform.CFrame + Vector3.new(1, platform.Size.Y / 2 + 3.1, 0)
	end
	local reset = text("TextButton", "B • BỤC THỬ", 0, 30)
	reset.Position = at(10, -34)
	reset.BackgroundColor3 = dark
	reset.BackgroundTransparency = 0
	round(reset)
	reset.Activated:Connect(returnToDeck)
	actions[Enum.KeyCode.B] = returnToDeck
end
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
	local picking = pickupFrame > 0 and pickup.reaching(pickupFrame)
	if picking and (k:match("Arm$") or k:match("Sleeve$")) then
		return false
	end
	local armed = not picking and life.phase == "Alive" and (states.rifle or states.staff)
	if k == "rifle" or k == "staff" then
		return armed
	end
	if k:match("^carry_") then
		return (armed or picking or reach > 0) and states[k:sub(7)] ~= false
	end
	if sideIdle and (armed or picking or reach > 0) and (k == "body" or k == "coat") then
		return false
	end
	if k:match("^hold") then
		if not armed then
			return false
		end
	elseif armed and (k:match("Arm$") or k:match("Sleeve$")) then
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
-- The sprite's toe follows a discrete pose, while the root moves continuously.
-- Align the supporting foot around mid-stance in camera space. Never move the root.
local function support(f, travel, view, left, d, bank)
	if f == 17 or bank or d.Magnitude < 0.0001 then
		return "", 0, 0
	end
	local frame = (f - 1) % 8
	if frame > 4 then
		return "", 0, 0
	end
	local first = f <= 8
	local phase = (travel + 1) % 16 - 1
	local side = view == "side"
	local back = view == "back"
	local prefix = if side
		then (if first then "far" else "near")
		elseif first == back then "l"
		else "r"
	local direction = d.Unit
	local dy = workspace.CurrentCamera.CFrame.UpVector.Z
	local x = direction.X * (4 - phase)
	local y = direction.Y * -dy * (4 - phase)
	if side then
		x += (if left then -1 else 1) * (frame * 2 - 4)
	else
		y += (if back then -1 else 1) * (frame - 2)
	end
	-- Keep the ankle connected during diagonal turns and within the 64px cell.
	return prefix, math.clamp(math.round(x), -3, 3), math.clamp(math.round(y), -2, 2)
end
-- Only redraw on changes of the integer pose. Never advance the stride during rest.
local rng = Random.new()
local chest, headLift, lid = 0, 0, 0
local function rest(now, active, facing)
	if not active then
		idleSince = nil
		return 0, 0, 0, "Rest", 0, 0, 0
	end
	if not idleSince then
		idleSince = now
		nextBlink = now + rng:NextNumber(1.1, 2.4)
	end
	local phase = (now - idleSince) % 3.8
	local age = now - nextBlink
	local blink = 0
	if age >= 0.18 then
		nextBlink = now + rng:NextNumber(2.8, 5.3)
	elseif age >= 0 and facing ~= "back" then
		blink = if age < 0.045 or age >= 0.12 then 1 else 2
	end
	if stillIdle then
		return 0, 0, blink, "Rest", 0, 0, 0
	end
	local action, turn, eyes, arms, lift, stretchLid, head =
		idle.pose(now - idleSince, states.rifle or states.staff)
	if action == "Stretch" then
		return -lift,
			-head,
			if facing == "back" then 0 else math.max(blink, stretchLid),
			action,
			turn,
			eyes,
			arms
	end
	-- Shoulders rise first and settle last. One source pixel at native scale.
	return if phase >= 0.72 and phase < 2.2 then -1 else 0,
		if phase >= 0.91 and phase < 2.02 then -1 else 0,
		blink,
		action,
		turn,
		if facing == "back" then 0 else eyes,
		arms
end

-- Coordinates in the idle base after the source's -1 row offset, before mirroring.
-- Edit only the two eye regions, below the fringe and above the cheek shading.
local function eyelid(view, x, y, value)
	local side = view == "side"
	local first = if side then 28 else 24
	local second = if side then 40 else 35
	local start = if x >= second then second else first
	local width = if side and start == second then 3 else 6
	local u = x - start
	if u < 0 or u >= width then
		return value
	end
	local edge = u == 0 or u == width - 1
	local line = if lid == 1 then 23 else 24
	if y == line then
		return if edge then 0xff504071 else 0xff372333
	end
	if lid == 1 and y > line then
		return value
	end
	return if y == 25 then 0xff93bafa else 0xffa2cefd
end

local lean, dip, tuck = 0, 0, 0
local function paint(f, left, view, stage, foot, dx, dyFoot)
	buffer.fill(pixels, 0, 0)
	local bob = if stage and f <= 16 then rig.lifts[(f - 1) % 8 + 1] else 0
	local function draw(layer, dy)
		if visible(layer[1], view == "side" and f == 17) then
			local spans = layer[2]
			local name = layer[1]
			if tuck > 0 and (name:match("Leg$") or name:match("Foot$") or name:match("Shoe$")) then
				dy -= tuck
			end
			local sideBase = view == "side" and (name == "body" or name == "carry_body")
			local face = lid > 0 and (name == "head" or sideBase)
			local torso = chest ~= 0
				and (
					name == "body"
					or name == "coat"
					or name == "carry_body"
					or name == "carry_coat"
				)
			if name == "head" or name == "hair" then
				dy += headLift
			elseif
				chest ~= 0
				and (
					name == "pack"
					or name == "rifle"
					or name == "staff"
					or name:match("^hold")
					or name:match("Arm$")
					or name:match("Sleeve$")
				)
			then
				dy += chest
			end
			local shift = 0
			local leg = false
			if foot ~= "" then
				local k = layer[1]
				leg = k == foot .. "Leg"
				if leg or k == foot .. "Shoe" or k == foot .. "Foot" then
					shift = dx + dyFoot * 64
				end
			end
			for i = 1, #spans, 3 do
				local value = rig.palette[spans[i + 2]]
				for p = spans[i], spans[i] + spans[i + 1] - 1 do
					local result = (if left then p + 63 - 2 * (p % 64) else p) + dy * 64
					if
						look ~= 0
						and (name == "head" or name == "hair" or (sideBase and p < 31 * 64))
					then
						result += if left then -look else look
					end
					if leg and shift ~= 0 then
						local weight = math.clamp((math.floor(p / 64) - 50) / 5, 0, 1)
						result += math.round(weight * dx)
						local stretch = math.round(weight * dyFoot)
						-- Fill any extra shin rows when the planted ankle moves down.
						for row = 0, stretch - 1 do
							buffer.writeu32(pixels, 4 * (result + 64 * row), value)
						end
						result += 64 * stretch
					else
						result += shift
					end
					local color = value
					if face and p >= 21 * 64 and p < 26 * 64 then
						color = eyelid(view, p % 64, math.floor(p / 64), value)
					end
					if torso and p < 41 * 64 then
						-- Bridge each exposed waist row, leaving the lower body fixed.
						if p >= 40 * 64 then
							for row = 0, -chest - 1 do
								buffer.writeu32(pixels, 4 * (result - row * 64), color)
							end
						end
						result += 64 * (if sideBase and p < 32 * 64 then headLift else chest)
					end
					if result >= 0 and result < 4096 then
						buffer.writeu32(pixels, 4 * result, color)
					end
				end
			end
			-- Move the finished eye strips together, before drawing the fringe.
			if gaze ~= 0 and lid == 0 and (name == "head" or sideBase) then
				local side = view == "side"
				local sign = if left then -1 else 1
				local function glance(x, w)
					local start = if left then 64 - x - w - look else x + look
					local delta = sign * gaze
					for y = 21, 25 do
						local row = (y + dy + (if sideBase then headLift else 0)) * 64 + start
						buffer.copy(pixels, 4 * (row + delta), pixels, 4 * row, w * 4)
						buffer.writeu32(
							pixels,
							4 * (if delta > 0 then row else row + w - 1),
							if y == 25 then 0xff93bafa else 0xffa2cefd
						)
					end
				end
				glance(if side then 28 else 24, 6)
				if not side then
					glance(35, 6)
				end
			end
		end
	end
	local inserted = false
	local raised = if reach > 0 then idle.arms(rig, view, reach) else nil
	if raised and view == "side" then
		-- The farther hand passes behind the cheek, not across the face.
		for _, arm in raised do
			if arm[1]:sub(1, 1) == "r" then
				draw(arm, 0)
			end
		end
	end
	for _, layer in rig.views[view][f] do
		if raised then
			if layer[1]:match("Arm$") or layer[1]:match("Sleeve$") then
				continue
			end
			if not inserted and (layer[1] == "head" or layer[1] == "hair") then
				for _, arm in raised do
					if view ~= "side" or arm[1]:sub(1, 1) == "l" then
						draw(arm, 0)
					end
				end
				inserted = true
			end
		end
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
	-- Crouch through the knees and incline the upper body as a single pose.
	-- Work bottom-up so a lowered row never overwrites an unread source row.
	if dip > 0 or lean ~= 0 then
		for y = 60, 0, -1 do
			local weight = math.clamp((58 - y) / 13, 0, 1)
			local drop = math.round(dip * weight)
			local shift = math.round(lean * weight)
			local row = 64 * y
			local dest = 64 * (y + drop)
			buffer.copy(
				pixels,
				4 * (dest + math.max(0, shift)),
				pixels,
				4 * (row + math.max(0, -shift)),
				4 * (64 - math.abs(shift))
			)
			if shift ~= 0 then
				local gap = if shift > 0 then 0 else 64 + shift
				buffer.fill(pixels, 4 * (dest + gap), 0, 4 * math.abs(shift))
			end
		end
		buffer.fill(pixels, 0, 0, 256 * dip)
	end
	if gestureFrame and gestureFrame > 0 then
		pickup.drawVictory(pixels, (if drawingBow then rig.longbowEast elseif waving then rig.waveEast else rig.potionEast)[gestureFrame], left, states)
	elseif rescueFrame and rescueFrame.stage == 0 then
		rescue.draw(pixels, rig, rescueFrame, states, left, false)
	elseif victoryFrame > 0 then
		pickup.drawVictory(pixels, victoryPoses()[victoryFrame], left, states)
	elseif pickupFrame > 0 then
		if pickup.useSheet(rig, states) then
			pickup.drawSheet(pixels, rig, left, pickupFrame, states, view, holdTick)
		else
			pickup.draw(pixels, rig, idle, view, left, states.coat, pickupFrame)
		end
	elseif life.phase ~= "Alive" then
		life.draw(pixels)
	end
	tex:WritePixelsBuffer(Vector2.zero, size, pixels)
	for key, point in (if stage then stage.mount else rig.mounts[view][f]) do
		local y = point[2] + bob + chest
		local weight = math.clamp((58 - y) / 13, 0, 1)
		gui:SetAttribute(
			key,
			if life.phase == "Alive"
					and pickupFrame == 0
					and victoryFrame == 0
					and not rescueFrame
					and (not gestureFrame or gestureFrame == 0)
					and (states.rifle or states.staff)
				then Vector2.new(
					(if left then 63 - point[1] else point[1]) + math.round(lean * weight),
					y + math.round(dip * weight)
				)
				else nil
		)
	end
	if stage and not stage.mount.grip then
		gui:SetAttribute("grip", nil)
		gui:SetAttribute("support", nil)
	end
	if not stage or not stage.mount.seed then
		gui:SetAttribute("seed", nil)
	end
	if stage and not stage.mount.muzzle then
		gui:SetAttribute("muzzle", nil)
	end
	if rig.longbowEast then
		local mount = drawingBow and gestureFrame and gestureFrame > 0 and rig.longbowEast[gestureFrame].mount
		for i, key in { "BowGrip", "BowNock", "ArrowRest" } do
			local x = mount and mount[2*i-1]
			gui:SetAttribute(key, if x then Vector2.new(if left then 63-x else x, mount[2*i]) else nil)
		end
	end
	gui:SetAttribute("Frame", f)
	gui:SetAttribute("Breath", -chest)
	gui:SetAttribute("HeadLift", -headLift)
	gui:SetAttribute("Blink", lid)
	gui:SetAttribute("Left", left)
	gui:SetAttribute("Facing", if view == "side" then (if left then "left" else "right") else view)
end
local previous, art, lastFrame
local lastLivingAnchor
local travel, left = 0, false
local view = if sheetPreview then "side" else "front"
local width = 5.6
local lastAim, lastKick, lastFlip
local lastX, lastY = 0, 0
local airborne, impact, settle, lead = false, 0, 0, 0
local function fallPose(im, vy, now)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if
		not hum
		or hum.Health <= 0
		or hum.Sit
		or hum:GetState() == Enum.HumanoidStateType.Swimming
	then
		airborne, impact, settle = false, 0, 0
		return nil, 0, 0
	end
	if not dash.grounded(hum) then
		if not airborne then
			dirty = true
			lead = if travel < 16 then 0 else 8
			impact, settle = 0, 0
		end
		airborne = true
		impact = math.max(impact, -vy)
		-- Leave the ledge on the current stride, tuck briefly, then extend to land.
		if impact < 5 then
			return math.round(travel / 2) % 16 + 1, 0, 0
		end
		if impact < 22 then
			return 7 + lead, 0, 2
		end
		return 1 + lead, 0, if impact < 34 then 1 else 0
	end
	if airborne then
		airborne = false
		dirty = true
		if impact > 8 then
			settle = now + (if impact > 32 then 0.18 elseif impact > 18 then 0.13 else 0.07)
		end
		if impact > 18 then
			dash.touchdown(im.Parent.Adornee.WorldPosition, math.clamp(impact / 65, 0.32, 1))
		end
	end
	local remaining = settle - now
	if remaining > 0 then
		return nil,
			if remaining > 0.12 and impact > 32 then 3 elseif remaining > 0.07 then 2 else 1,
			0
	end
	return nil, 0, 0
end
local function update(im, pos, vel)
	if art ~= im then
		gestureAt = nil
		if rescue then rescue.cancel() end
		victoryAt = nil
		pickup.cancel()
		art = im
		stride.reset()
		lastLivingAnchor = nil
		im.Parent.Size = UDim2.fromScale(width, width)
		im.Parent.SizeOffset = Vector2.new(0, 62 / 64 - 0.5)
		im.ImageContent = content
		im.ImageRectSize = Vector2.zero
		im.ImageRectOffset = Vector2.zero
		im.ResampleMode = Enum.ResamplerMode.Pixelated
		dash.init(im, dashHint)
		previous = pos
		travel = 0
		airborne, impact, settle = false, 0, 0
		idleSince = nil
		dirty = true
	end
	local d = pos - previous
	previous = pos
	local distance = Vector2.new(d.X, d.Z).Magnitude
	local now = os.clock()
	local redraw, bend = life.step(now, vel.X * vel.X + vel.Z * vel.Z > 0.5)
	-- The hidden Roblox body can tumble when its joints break. Keep the
	-- dissolving sprite at its last living position without moving the root.
	local anchor = im.Parent.Adornee
	if life.phase == "Falling" or life.phase == "Down" then
		if lastLivingAnchor then
			anchor.WorldPosition = lastLivingAnchor
		end
	else
		lastLivingAnchor = anchor.WorldPosition
	end
	if gui:GetAttribute("LifePhase") ~= life.phase then
		gui:SetAttribute("LifePhase", life.phase)
		dirty = true
		idleSince = nil
		if life.phase ~= "Alive" then
			stride.reset()
			look, gaze, reach = 0, 0, 0
			pickup.cancel()
			pickupFrame = 0
			gestureAt, gestureFrame = nil, 0
			gui:SetAttribute("PotionFrame", 0)
			gui:SetAttribute("WaveFrame", 0)
			gui:SetAttribute("LongbowFrame", 0)
			victoryAt, victoryFrame = nil, 0
			gui:SetAttribute("VictoryFrame", 0)
			gui:SetAttribute("PickupFrame", 0)
			gui:SetAttribute("IdleAction", "Rest")
			gui:SetAttribute("Stride", "Normal")
			cancelReload()
			stopSwap()
			hitAt = -1
			airborne, impact, settle = false, 0, 0
			gui:SetAttribute("Reacting", false)
			gui:SetAttribute("Dashing", false)
			gui:SetAttribute("Airborne", false)
			gui:SetAttribute("Landing", 0)
			gui:SetAttribute("Tuck", 0)
			gui:SetAttribute("Aim", 0)
			gui:SetAttribute("Kick", 0)
		end
	end
	if life.phase ~= "Alive" then
		if rescue then
			rescue.cancel()
			rescueFrame = nil
			gui:SetAttribute("RescueFrame", nil)
		end
		aim.reset()
		im.ImageColor3 = Color3.new(1, 1, 1)
		preview.ImageColor3 = im.ImageColor3
		if redraw or dirty then
			chest, headLift, lid = 0, 0, if view ~= "back" and bend >= 3 then 2 else 0
			lean, dip, tuck =
				if life.phase == "Falling" then (if left then -2 else 2) else 0, bend, 0
			paint(17, left, view, nil, "", 0, 0)
			dirty = false
		end
		dash.render(im, pixels)
		return
	end
	local airFrame, compression, knees = fallPose(im, vel.Y, now)
	local dashDir, progress = dash.pose()
	if dashDir then
		vel = dashDir
	end
	local moving = vel.X * vel.X + vel.Z * vel.Z > 0.5
	if reloadAt and (dashDir or now - reloadAt >= reloadTime) then
		cancelReload()
	end
	local swap = swapFrame(now)
	if gui:GetAttribute("SwapFrame") ~= swap then
		gui:SetAttribute("SwapFrame", swap)
		dirty = true
	end
	local index, kick, flip, shot =
		aim.step(im, states.rifle or states.staff, states.staff, reloadAt ~= nil, swap > 0)
	local bank = (if states.staff then rig.magic.banks else rig.aim)[index]
	if reloadAt then
		local frame =
			math.clamp(1 + math.floor((now - reloadAt) * #rig.reload / reloadTime), 1, #rig.reload)
		index, kick, flip = 19, -frame, reloadLeft
		bank = rig.aim[index]
		gui:SetAttribute("ReloadFrame", frame)
	end
	if moving and not airFrame and distance < width then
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
		local facingLeft = not vertical and vel.X < 0
		if nextView ~= view or facingLeft ~= left then
			view, left = nextView, facingLeft
			dirty = true
		end
	end
	local f = if moving then math.round(travel / 2) % 16 + 1 else 17
	local nextLean, nextDip = 0, compression
	if airFrame then
		f = airFrame
	end
	if dashDir and not airFrame and compression == 0 then
		nextDip = if progress < 0.25 then 3 elseif progress < 0.8 then 2 else 1
		-- The carried rifle already reaches column 61 of the 64px cell.
		local allowance = if bank then 1 elseif states.rifle then 2 else 3
		nextLean = math.round(dashDir.X * allowance)
		f = if progress < 0.2 then 5 elseif progress < 0.78 then 7 else 9
		knees = 0
	end
	local age = now - hitAt
	local reacting = age < 0.31
	local flash = if age < 0.14 and not player:GetAttribute("ReduceFlashes")
		then math.clamp((0.14 - age) / 0.09, 0, 1)
		else 0
	local tint = Color3.new(1, 1 - flash * 0.68, 1 - flash * 0.74)
	im.ImageColor3 = tint
	preview.ImageColor3 = tint
	if gui:GetAttribute("Reacting") ~= reacting then
		gui:SetAttribute("Reacting", reacting)
	end
	if reacting and not dashDir then
		-- Shift the whole upper pose, including hand sockets, while feet stay planted.
		local recoil = if age < 0.075 then 2 elseif age < 0.15 then 1 else 0
		nextLean = hitSide * math.min(recoil, if bank then 1 else 2)
		if not airborne then
			local hitBend = if age < 0.075
				then 1
				elseif age < 0.17 then 3
				elseif age < 0.23 then 2
				else 1
			nextDip = math.max(nextDip, hitBend)
		end
	end
	local gait = "Normal"
	if
		dashDir
		or airFrame
		or airborne
		or compression > 0
		or reacting
		or swap > 0
		or reloadAt
		or distance >= width
	then
		stride.reset()
	else
		local dust
		gait, nextLean, nextDip, dust =
			stride.step(now, Vector2.new(vel.X, vel.Z), game.StarterPlayer.CharacterWalkSpeed)
		if bank then
			-- Keep the sight line stable and leave clearance at the muzzle.
			nextLean = math.clamp(nextLean, -1, 1)
			nextDip = math.max(0, nextDip - 1)
		end
		if dust then
			dash.brake(anchor.WorldPosition, Vector3.new(dust.X, 0, dust.Y))
		end
	end
	if gui:GetAttribute("Stride") ~= gait then
		gui:SetAttribute("Stride", gait)
	end
	if lean ~= nextLean or dip ~= nextDip or knees ~= tuck then
		lean, dip, tuck = nextLean, nextDip, knees
		dirty = true
	end
	if gui:GetAttribute("Dashing") ~= (dashDir ~= nil) then
		gui:SetAttribute("Dashing", dashDir ~= nil)
	end
	local resting = swap == 0
		and not reacting
		and not moving
		and not bank
		and not airborne
		and compression == 0
		and gait == "Normal"
	local sheet = pickup.useSheet(rig, states)
	if sheetPreview and gui:GetAttribute("SevenPose") ~= sheet then
		gui:SetAttribute("SevenPose", sheet)
		pickupButton.Text = if sheet then "F • PICK UP (7)" else "F • PICK UP"
	end
	local nextPickup, nextHold = pickup.step(
		now,
		resting and not dashDir and not reloadAt and distance < width,
		sheet,
		states.rifle or states.staff
	)
	if nextPickup > 0 and sheet and not rig.pickupVertical then
		-- Legacy rigs only have a horizontal sheet.
		view = "side"
	end
	if holdTick ~= nextHold then
		holdTick = nextHold
		dirty = true
	end
	if pickupFrame ~= nextPickup then
		pickupFrame = nextPickup
		gui:SetAttribute("PickupFrame", pickupFrame)
		dirty = true
	end
	local nextVictory = 0
	if victoryAt and victoryPoses() and resting and not dashDir and not reloadAt and pickupFrame == 0 and distance < width then
		nextVictory = pickup.victoryKey(now - victoryAt)
	end
	if nextVictory == 0 then
		victoryAt = nil
	else
		view = "side"
	end
	if nextVictory ~= victoryFrame then
		victoryFrame = nextVictory
		gui:SetAttribute("VictoryFrame", victoryFrame)
		dirty = true
	end
	if rescue then
		local pair = rescue.step(now, resting and not dashDir and not reloadAt and pickupFrame == 0 and victoryFrame == 0 and distance < width, states.rifle or states.staff)
		if pair and (not rescueFrame or pair.n ~= rescueFrame.n or pair.phase ~= rescueFrame.phase or pair.h ~= rescueFrame.h or pair.stage ~= rescueFrame.stage or pair.gap ~= rescueFrame.gap) then
			view = "side"
			rescue.partner(im, pair, rig, states, left)
			gui:SetAttribute("RescueFrame", pair.phase .. pair.n)
			dirty = true
		elseif not pair and rescueFrame then
			gui:SetAttribute("RescueFrame", nil)
			dirty = true
		end
		rescueFrame = pair
	end
	local nextGesture = 0
	if gestureAt and resting and not dashDir and not reloadAt and pickupFrame == 0
		and victoryFrame == 0 and not rescueFrame and distance < width then
		nextGesture = pickup.gestureKey(now - gestureAt, states.staff or states.rifle, waving, drawingBow)
	end
	-- Each gesture sheet faces sideways only while painted. Preserve movement facing on exit.
	if nextGesture == 0 then
		gestureAt = nil
	end
	if nextGesture ~= gestureFrame then
		gestureFrame = nextGesture
		gui:SetAttribute("PotionFrame", if waving or drawingBow then 0 else gestureFrame)
		gui:SetAttribute("LongbowFrame", if drawingBow then math.max(0, gestureFrame) else 0)
		gui:SetAttribute("WaveFrame", if waving then gestureFrame else 0)
		dirty = true
	end
	local torsoY, headY, blink, action, turn, eyes, arms =
		rest(now, resting and pickupFrame == 0 and victoryFrame == 0 and not rescueFrame and gestureFrame == 0, view)
	if gui:GetAttribute("IdleAction") ~= action then
		gui:SetAttribute("IdleAction", action)
	end
	if
		torsoY ~= chest
		or headY ~= headLift
		or blink ~= lid
		or turn ~= look
		or eyes ~= gaze
		or arms ~= reach
	then
		look, gaze, reach = turn, eyes, arms
		chest, headLift, lid = torsoY, headY, blink
		dirty = true
	end
	local foot, dx, dy = support(
		f,
		travel,
		view,
		left,
		Vector2.new(d.X, d.Z),
		bank or dashDir or airborne or distance >= width
	)
	if
		dirty
		or f ~= lastFrame
		or index ~= lastAim
		or kick ~= lastKick
		or flip ~= lastFlip
		or dx ~= lastX
		or dy ~= lastY
	then
		if gestureFrame ~= 0 then
			local weapon = if states.staff then "staff" else "rifle"
			local stage = if gestureFrame < 0 then rig.swap.side[weapon][-gestureFrame] else nil
			paint(17, left, "side", stage, "", 0, 0)
		elseif rescueFrame and rescueFrame.stage > 0 then
			paint(17, left, "side", rescue.carry(rig, rescueFrame, states), "", 0, 0)
		elseif pickupFrame > 0 then
			local weapon = if states.staff then "staff" elseif states.rifle then "rifle" else nil
			paint(
				17,
				left,
				view,
				if sheet and pickupFrame <= 26
					then nil
					else pickup.stage(rig, view, pickupFrame, weapon),
				"",
				0,
				0
			)
		elseif swap > 0 and swap < 6 then
			local facing = if bank then bank.view else view
			local poses = rig.swap[facing]
			local target = if states.staff then "staff" else "rifle"
			local stage = if swap <= 2
				then poses[swapFrom][swap]
				elseif swap == 3 then poses.clear
				else poses[target][6 - swap]
			paint(f, if bank then flip else left, facing, stage, foot, dx, dy)
		elseif bank then
			local pose = if kick < 0 then rig.reload[-kick] else bank.stages[kick + 1]
			paint(f, flip, bank.view, pose, "", 0, 0)
		else
			local carry = if states.staff
				then rig.magic.banks[if view == "back" then 8 elseif view == "front" then 26 else 19].stages[5]
				else nil
			paint(f, left, view, carry, foot, dx, dy)
		end
		lastX, lastY = dx, dy
		gui:SetAttribute("Plant", foot)
		gui:SetAttribute("PlantX", dx)
		gui:SetAttribute("PlantY", dy)
		lastAim, lastKick, lastFlip = index, kick, flip
		gui:SetAttribute("Aim", index)
		gui:SetAttribute("Kick", kick)
		gui:SetAttribute("Airborne", airborne)
		gui:SetAttribute("Tuck", tuck)
		gui:SetAttribute("Landing", compression)
		lastFrame = f
		dirty = false
	end
	dash.render(im, pixels)
	aim.effects(shot, gui:GetAttribute(if states.staff then "seed" else "muzzle"), states.staff)
end
return { update = update }
