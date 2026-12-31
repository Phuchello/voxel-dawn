-- lune run tests/buyHud.luau
-- Simulate GUI sizing and input callbacks. Studio still owns actual hit testing.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rbx = require("@lune/roblox")
local function signal()
	return {
		Connect = function(self, callback)
			local previous = self.fire
			self.fire = function(...)
				if previous then
					previous(...)
				end
				callback(...)
			end
		end,
	}
end
local resize = signal()
local objects, events, calls = {}, {}, {}
local function create(kind)
	local item = {
		ClassName = kind,
		Visible = true,
		Activated = signal(),
		AbsoluteSize = rbx.Vector2.new(640, 360),
		GetPropertyChangedSignal = function()
			return resize
		end,
	}
	table.insert(objects, item)
	return item
end
local function find(name)
	for _, item in objects do
		if item.Name == name or item.ClassName == name then
			return item
		end
	end
	error(name)
end
local function event(name)
	if not events[name] then
		events[name] = {
			OnClientEvent = signal(),
			FireServer = function(_, id, tier)
				table.insert(calls, { name, id, tier })
			end,
		}
	end
	return events[name]
end
local layout = require("../src/shared/HudLayout")
local config = {
	Upgrades = require("../src/shared/Config/Upgrades"),
	Weapons = {
		PixelShotgun = { MagazineSize = 6, FireRate = 1.6, DisplayName = "Shotgun" },
		VoxelRifle = { MagazineSize = 30, FireRate = 8, DisplayName = "Rifle" },
	},
}
local player = {
	CharacterRemoving = signal(),
	GetAttribute = function() end,
	WaitForChild = function()
		return {
			FindFirstChild = function()
				return nil
			end,
		}
	end,
	Character = {
		GetAttribute = function() end,
		FindFirstChild = function()
			return {
				IsA = function()
					return true
				end,
			}
		end,
		FindFirstChildOfClass = function()
			return { Health = 100 }
		end,
	},
}
local dashCount = 0
local input = {
	TouchEnabled = true,
	WindowFocusReleased = signal(),
	InputBegan = signal(),
	InputEnded = signal(),
}
local run = { RenderStepped = signal(), Heartbeat = signal() }
local services = {
	Players = { LocalPlayer = player },
	RunService = run,
	UserInputService = input,
	ReplicatedStorage = {
		Shared = { HudLayout = layout, Config = config, Remotes = { GetEvent = event } },
	},
}
local placing = false
local modules = {
	SentryController = {
		IsPlacing = function()
			return placing
		end,
	},
	CombatVFX = {},
	TopDownCamera = {
		SetAutoTarget = function() end,
		GetDashCooldownAlpha = function()
			return 1
		end,
		TryDash = function()
			dashCount += 1
		end,
		GetAimPosition = function()
			return rbx.Vector3.zero
		end,
	},
}
local now = 10
local enemy = { Position = rbx.Vector3.new(0, 3, -8) }
local selected = enemy
modules.AutoAim = function()
	return selected
end
local env = {
	workspace = {
		CurrentCamera = {},
		FindFirstChild = function()
			return {}
		end,
	},
	game = {
		GetService = function(_, key)
			return services[key]
		end,
	},
	script = { Parent = {
		WaitForChild = function(_, name)
			return modules[name]
		end,
	} },
	require = function(module)
		return module
	end,
	Instance = { new = create },
	os = {
		clock = function()
			return now
		end,
	},
}
for _, key in { "Vector3", "Vector2", "UDim2", "UDim", "Color3", "Enum" } do
	env[key] = rbx[key]
end
local function loadClient(name)
	return luau.load(fs.readFile("src/client/" .. name .. ".luau"), { environment = env })()
end
modules.PlayerAudio = loadClient("PlayerAudio")
modules.PlayerIcons = loadClient("PlayerIcons")
-- Exercise the controller's active-wave inputs independently of the HUD's
-- initial grant-before-first-wave scenario below. Restore delivery before grants.
modules.CombatHUD = table.clone(loadClient("CombatHUD"))
local updateWave = modules.CombatHUD.UpdateWaveState
modules.CombatHUD.UpdateWaveState = function() end
loadClient("WeaponController").Init()
event("WaveStateChanged").OnClientEvent.fire({ Phase = "Active", Wave = 1, EnemiesRemaining = 2 })
local dashButton = find("DashTouch")
dashButton.Activated.fire()
assert(dashCount == 1)
local modeButton = find("AutoFireBtn")
assert(modeButton.Text == "[X] AUTO AIM + FIRE")
local function step()
	now += 0.15
	run.Heartbeat.fire()
end
step()
step()
assert(#calls == 1 and calls[1][3] == enemy.Position)
run.Heartbeat.fire()
assert(#calls == 1)
placing = true
dashButton.Activated.fire()
assert(dashCount == 1)
step()
placing = false
event("BossStateChanged").OnClientEvent.fire({ IntroActive = true })
dashButton.Activated.fire()
assert(dashCount == 1)
step()
step()
assert(#calls == 1)
event("BossStateChanged").OnClientEvent.fire({ IntroActive = false })
step()
step()
assert(#calls == 2)
selected = nil
step()
step()
assert(#calls == 2)
modeButton.Activated.fire()
assert(modeButton.Text == "[X] AIM + AUTO FIRE")
step()
assert(#calls == 3)
input.InputBegan.fire({ KeyCode = rbx.Enum.KeyCode.X }, false)
assert(modeButton.Text == "[X] MANUAL")
step()
assert(#calls == 3)
table.clear(calls)
print("PASS: three aim modes, empty room, cooldown, sentry and boss intro")

local shop, gui, boost = find("Buy"), find("ScreenGui"), find("Boost")
for _, size in
	{
		{ 360, 340 },
		{ 360, 360 },
		{ 360, 390 },
		{ 360, 398 },
		{ 360, 399 },
		{ 360, 400 },
		{ 360, 511 },
		{ 360, 512 },
		{ 360, 568 },
		{ 360, 574 },
		{ 500, 512 },
		{ 500, 574 },
		{ 800, 600 },
		{ 360, 640 },
		{ 390, 844 },
		{ 480, 320 },
		{ 568, 320 },
		{ 599, 450 },
		{ 640, 360 },
		{ 695, 375 },
		{ 696, 375 },
		{ 712, 400 },
		{ 1100, 665 },
		{ 640, 360 },
	}
do
	local w, h = unpack(size)
	gui.AbsoluteSize = rbx.Vector2.new(w, h)
	resize.fire()
	assert(find("Card").Size.X.Offset == math.min(420, w - 24))
	-- Mirror #19 ba0d509. Boss and dialogue use different anchors.
	local bounds = layout.Bottom(w, h)
	local right = w - bounds.Margin
	local bottom = h - bounds.SentryBottom
	local boxes = { { right - bounds.SentryWidth, bottom - bounds.SentryHeight, right, bottom } }
	local obstacles = {}
	local function add(label, x, y, width, height)
		table.insert(obstacles, { label, x, y, x + width, y + height })
	end
	local function centered(label, y, width, height)
		add(label, (w - width) / 2, y, width, height)
	end
	local top = if w < 480 and h >= 340 and h < 399 then h - 284 else bounds.SideTop
	if bounds.Lift == 0 then
		local wide = w >= 780
		local width = if wide
			then 404
			else math.clamp(w - 2 * (bounds.Margin + bounds.Side + 8), 188, 404)
		local bar = if wide then 46 elseif h < 350 then 38 else 44
		local quote = if wide then 22 elseif h < 350 then 16 else 20
		centered("Boss", h - 134 - bar, width, bar)
		-- Desktop quote has a transparent 500px label. Check its center column.
		centered("Quote", h - (if wide then 186 else 138 + bar) - quote, width, quote)
	elseif top >= 224 then
		centered("Boss", 154, math.min(w - 20, 340), 42)
		centered("Quote", 200, math.min(w - 20, 340), 20)
	else
		local left = math.min(w - 170, 190)
		local mid = top >= 156
		add("Flash", w - 156, 101, 72, if mid then 20 else 22)
		add("Shake", w - 80, 101, 72, if mid then 20 else 22)
		if mid then
			centered("Boss", 124, math.min(w - 20, 340), 32)
			add("Quote", 8, 102, left, 18)
		else
			add("Boss", 8, 94, left, 21)
			centered("Quote", h - 15, math.min(w - 16, 340), 15)
		end
	end
	local function compareBoss(name, x, y, x2, y2)
		for _, box in obstacles do
			local label, l, t, r, b = table.unpack(box)
			local dx, dy = math.min(x2, r) - math.max(x, l), math.min(y2, b) - math.max(y, t)
			if dx > 0 and dy > 0 then
				local detail = `{w}x{h}: {label} vs {name} overlaps {dx}x{dy}`
				error(detail)
			end
		end
	end
	compareBoss("Sentry", table.unpack(boxes[1]))
	for _, name in { "Buy", "DiamondCard", "CenterPanel", "DashBg", "AutoFireBtn" } do
		local item = find(name)
		local scale = if name == "CenterPanel" then find("UIScale").Scale else 1
		local width, height = item.Size.X.Offset * scale, item.Size.Y.Offset * scale
		local x = w * item.Position.X.Scale + item.Position.X.Offset - item.AnchorPoint.X * width
		local y = h + item.Position.Y.Offset - height
		assert(x >= 0 and y >= 0 and x + width <= w and y + height <= h, name)
		for _, b in boxes do
			assert(
				x + width <= b[1] or x >= b[3] or y + height <= b[2] or y >= b[4],
				name .. " overlap at " .. w
			)
		end
		compareBoss(name, x, y, x + width, y + height)
		table.insert(boxes, { x, y, x + width, y + height })
		if name == "Buy" then
			for _, id in { "HP", "Damage", "Boost" } do
				local row = find(id)
				assert(
					row.Size.Y.Offset >= 38 and row.Position.Y.Offset + row.Size.Y.Offset <= height
				)
			end
		end
		item.AbsolutePosition = rbx.Vector2.new(x, y)
		item.AbsoluteSize = rbx.Vector2.new(width, height)
	end
end
local function balance(amount, canChoose, canFate)
	event("PlayerStateUpdate").OnClientEvent.fire({
		WeaponId = "VoxelRifle",
		Ammo = 30,
		FireRate = 8.64,
		CanChooseClass = canChoose,
		CanChooseFate = if canFate == nil then canChoose else canFate,
		MaxAmmo = 30,
		Diamonds = amount,
		Levels = { HP = 0, Damage = 0, Boost = 0 },
	})
end
local function press(kind, processed)
	local pos = shop.AbsolutePosition
	local action = {
		UserInputType = kind,
		Position = rbx.Vector3.new(
			pos.X + shop.AbsoluteSize.X * (boost.Position.X.Scale + boost.Size.X.Scale / 2),
			pos.Y + boost.Position.Y.Offset + 20,
			0
		),
	}
	input.InputBegan.fire(action, processed)
	run.Heartbeat.fire()
	input.InputEnded.fire(action)
	boost.Activated.fire()
end
local types = rbx.Enum.UserInputType
balance(0)
press(types.MouseButton1, false)
assert(#calls == 0)
balance(100)
press(types.MouseButton1, false)
press(types.Touch, true)
input.InputBegan.fire({ UserInputType = types.Keyboard, KeyCode = rbx.Enum.KeyCode.Z }, false)
assert(#calls == 3)
for _, call in calls do
	assert(call[1] == "BuyUpgrade" and call[2] == "Boost")
end
placing = true
input.InputBegan.fire(
	{ UserInputType = types.MouseButton1, Position = rbx.Vector3.new(320, 180, 0) },
	false
)
run.Heartbeat.fire()
assert(#calls == 3)
placing = false
input.InputBegan.fire(
	{ UserInputType = types.MouseButton1, Position = rbx.Vector3.new(320, 180, 0) },
	false
)
run.Heartbeat.fire()
assert(calls[4][1] == "FireWeapon")
modules.CombatHUD.UpdateWaveState = updateWave
local function switchHeld(weapon, rate, ammo)
	event("PlayerStateUpdate").OnClientEvent.fire({
		WeaponId = weapon,
		Ammo = ammo,
		MaxAmmo = ammo,
		FireRate = rate,
		Diamonds = 100,
		Levels = { HP = 0, Damage = 0, Boost = 0 },
	})
end
switchHeld("PixelShotgun", 1.6, 6)
now += 1
step()
assert(#calls == 5 and calls[5][1] == "FireWeapon" and calls[5][2] == "PixelShotgun")
input.InputEnded.fire({ UserInputType = types.MouseButton1 })
now += 1
step()
assert(#calls == 5)
table.remove(calls)
switchHeld("VoxelRifle", 8, 30)
print("PASS: held manual fire survives rifle to shotgun until release")
print("PASS: bottom HUD resize, Boost disabled/enabled, mouse, touch, Z and arena fire")

local wave = event("WaveStateChanged").OnClientEvent.fire
balance(100, true)
assert(not find("ClassPicker").Visible and not find("FatePicker").Visible)
wave({ Phase = "Intermission", Wave = 1 })
assert(boost.TextScaled and string.find(boost.Text, "30", 1, true))
gui.AbsoluteSize = rbx.Vector2.new(1100, 665)
resize.fire()
assert(string.find(boost.Text, "30 Diamonds", 1, true))
local target = {
	PrimaryPart = {},
	FindFirstChild = function()
		return nil
	end,
}
local function mark(model)
	event("PlayerStateUpdate").OnClientEvent.fire({
		WeaponId = "VoxelRifle",
		Ammo = 30,
		MaxAmmo = 30,
		FireRate = 8.32,
		Diamonds = 100,
		Levels = { HP = 0, Damage = 0, Boost = 0 },
		MarkedTarget = model,
		MarkRemaining = 3,
	})
end
assert(find("ClassPicker").Visible)
find("Engineer").Activated.fire()
assert(calls[5][1] == "SelectClass" and calls[5][2] == "Engineer")
input.InputBegan.fire({ UserInputType = types.Keyboard, KeyCode = rbx.Enum.KeyCode.Five }, false)
assert(calls[6][2] == "MechGunner")
balance(100, false)
assert(not find("ClassPicker").Visible)
mark(target)
assert(find("PersonalLock").Adornee == target.PrimaryPart and find("PersonalLock").Enabled)
mark(nil)
assert(not find("PersonalLock").Enabled)
print("PASS: class picker, click, keyboard, server lock and personal marker")
balance(100, true)
assert(find("FatePicker").Visible)
find("Blast3").Activated.fire()
assert(calls[7][1] == "SelectFatebound" and calls[7][2] == "Blast" and calls[7][3] == 3)
input.InputBegan.fire({ UserInputType = types.Keyboard, KeyCode = rbx.Enum.KeyCode.Six }, false)
assert(calls[8][2] == "Split" and calls[8][3] == 2)
balance(100, false)
assert(not find("FatePicker").Visible)
print("PASS: Fatebound picker and keyboard")

-- One result surface, even with a repeated phase update or late player stats.
local banner, modal = find("TopBanner"), find("EndModalBackdrop")
local title, stats = find("ResultTitle"), find("ResultStats")
for _, phase in { "GameOver", "Victory" } do
	local number = if phase == "GameOver" then 1 else 5
	wave({ Phase = "Active", Wave = number })
	assert(banner.Visible and not modal.Visible)
	for _ = 1, 2 do
		wave({ Phase = phase, Wave = number, CanSkip = true })
		assert(
			modal.Visible
				and modal.Active
				and not banner.Visible
				and not find("SkipWaveBtn").Visible
		)
	end
	event("PlayerStateUpdate").OnClientEvent.fire({
		WeaponId = "VoxelRifle",
		Ammo = 12,
		MaxAmmo = 30,
		FireRate = 8.64,
		Kills = 3,
		Diamonds = 39,
		Levels = { HP = 0, Damage = 0, Boost = 0 },
	})
	assert(title.Text == (if phase == "GameOver" then "GAME OVER" else "DAWN REACHED - VICTORY!"))
	assert(stats.Text:find("Kills: 3  -  39 Diamonds", 1, true))
	local before = #calls
	find("RestartBtn").Activated.fire()
	assert(#calls == before + 1 and calls[#calls][1] == "RestartMatch")
	wave({ Phase = "Intermission", Wave = 1, CanSkip = true })
	assert(banner.Visible and not modal.Visible and find("SkipWaveBtn").Visible)
end
print("PASS: single end card, late stats, Play Again and restored banner")

-- A's delayed Dawn banner is centered at 24% of the usable viewport.
for _, size in { { 360, 340 }, { 640, 360 }, { 480, 320 }, { 360, 640 } } do
	local w, h = table.unpack(size)
	gui.AbsoluteSize = rbx.Vector2.new(w, h)
	resize.fire()
	wave({ Phase = "Victory", Wave = 5 })
	local card = find("Card")
	local top = card.Position.Y.Offset - card.Size.Y.Offset / 2
	local dawnBottom = 0.24 * h + (if w < 480 then 34 else 38)
	assert(top > dawnBottom and top + card.Size.Y.Offset <= h)
	assert(stats.Position.Y.Offset + stats.Size.Y.Offset <= card.Size.Y.Offset - 70)
	local before = #calls
	find("RestartBtn").Activated.fire()
	assert(#calls == before + 1 and calls[#calls][1] == "RestartMatch")
	wave({ Phase = "Intermission", Wave = 1 })
	assert(not modal.Visible and banner.Visible)
	wave({ Phase = "Active", Wave = 1, EnemiesRemaining = 7 })
	assert(not modal.Visible)
end
print("PASS: Dawn clearance and immediate replay before delayed reveal")

local function locked()
	local before = #calls
	assert(not find("ClassPicker").Visible and not find("FatePicker").Visible)
	find("Engineer").Activated.fire()
	find("Blast3").Activated.fire()
	for _, key in { rbx.Enum.KeyCode.Five, rbx.Enum.KeyCode.Six } do
		input.InputBegan.fire({ UserInputType = types.Keyboard, KeyCode = key }, false)
	end
	assert(#calls == before)
end
for _, snapshot in
	{
		{ Phase = "Active", Wave = 1 },
		{ Phase = "Intermission", Wave = 2 },
		{ Phase = "GameOver", Wave = 1 },
		{ Phase = "Victory", Wave = 5 },
		{},
	}
do
	wave({ Phase = "Intermission", Wave = 1 })
	locked()
	balance(100, true)
	assert(find("ClassPicker").Visible and find("FatePicker").Visible)
	wave(snapshot)
	locked()
	balance(100, true)
	locked()
end
print("PASS: stale grants, hidden clicks, hotkeys and replay")

-- The old round must not authorize input, even when the next grant arrives early.
for _, classOnly in { true, false } do
	wave({ Phase = "Victory", Wave = 5 })
	balance(0, not classOnly, classOnly)
	locked()
	wave({ Phase = "Intermission", Wave = 1 })
	locked()
	balance(0, classOnly, not classOnly)
	assert(find("ClassPicker").Visible == classOnly)
	assert(find("FatePicker").Visible == not classOnly)
	local before = #calls
	find("Engineer").Activated.fire()
	find("Blast3").Activated.fire()
	for _, key in { rbx.Enum.KeyCode.Five, rbx.Enum.KeyCode.Six } do
		input.InputBegan.fire({ UserInputType = types.Keyboard, KeyCode = key }, false)
	end
	local remote = if classOnly then "SelectClass" else "SelectFatebound"
	assert(
		#calls == before + 2 and calls[before + 1][1] == remote and calls[before + 2][1] == remote
	)
	assert(calls[before + 1][2] == (if classOnly then "Engineer" else "Blast"))
	assert(calls[before + 2][2] == (if classOnly then "MechGunner" else "Split"))
end
print("PASS: replay discards early grants and restores only fresh Class or Fate input")

wave({ Phase = "Intermission", Wave = 1, WaitingForPlayers = true, CanSkip = false })
assert(not find("SkipWaveBtn").Visible)
local waitingLabel
for _, object in objects do
	if object.Text == "Waiting for players..." then
		waitingLabel = object
	end
end
assert(waitingLabel)
wave({ Phase = "Intermission", Wave = 1, CanSkip = true, IntermissionLeft = 5 })
assert(find("SkipWaveBtn").Visible and waitingLabel.Text == "Starting in 5s...")
print("PASS: initial wait and skip visibility")

wave({ Phase = "GameOver", Wave = 1 })
dashButton.Activated.fire()
assert(dashCount == 1)
wave({ Phase = "Intermission", Wave = 1 })
dashButton.Activated.fire()
assert(dashCount == 1)
wave({ Phase = "Active", Wave = 1 })
dashButton.Activated.fire()
assert(dashCount == 2)
print("PASS: touch Dash is blocked during placement, intro, results and intermission")
