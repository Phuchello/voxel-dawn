-- lune run tests/buyHud.luau
-- Simulate GUI sizing and input callbacks. Studio still owns actual hit testing.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rbx = require("@lune/roblox")
local function signal()
	return {
		Connect = function(self, callback)
			self.fire = callback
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
	Weapons = { VoxelRifle = { MagazineSize = 30, FireRate = 8, DisplayName = "Rifle" } },
}
local player = {
	WaitForChild = function()
		return {
			FindFirstChild = function()
				return nil
			end,
		}
	end,
	Character = {
		FindFirstChildOfClass = function()
			return { Health = 100 }
		end,
	},
}
local input = { InputBegan = signal(), InputEnded = signal() }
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
		GetAimPosition = function()
			return rbx.Vector3.zero
		end,
	},
}
local env = {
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
			return 10
		end,
	},
}
for _, key in { "Vector3", "Vector2", "UDim2", "UDim", "Color3", "Enum" } do
	env[key] = rbx[key]
end
local function loadClient(name)
	return luau.load(fs.readFile("src/client/" .. name .. ".luau"), { environment = env })()
end
modules.CombatHUD = loadClient("CombatHUD")
loadClient("WeaponController").Init()
local shop, gui, boost = find("Buy"), find("ScreenGui"), find("Boost")
for _, size in
	{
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
	-- #19 at 8b5743a: BossHUD and mutator bounds. Studio still needs to check clipping.
	local bounds = layout.Bottom(w, h)
	local right = w - bounds.Margin
	local bottom = h - bounds.SentryBottom
	local boxes = {
		{ 18, 118, 334, 152 },
		{ right - bounds.SentryWidth, bottom - bounds.SentryHeight, right, bottom },
	}
	local function compareBoss(name, x, y, x2, y2)
		local overlapX = math.min(x2, w / 2 + 202) - math.max(x, w / 2 - 202)
		local overlapY = math.min(y2, h - 134) - math.max(y, h - 180)
		if overlapX > 0 and overlapY > 0 then
			error(`#19 8b5743a: {w}x{h} Boss vs {name} overlaps {overlapX}x{overlapY}`)
		end
	end
	compareBoss("Sentry", table.unpack(boxes[2]))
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
local function balance(amount, canChoose)
	event("PlayerStateUpdate").OnClientEvent.fire({
		WeaponId = "VoxelRifle",
		Ammo = 30,
		FireRate = 8.64,
		CanChooseClass = canChoose,
		CanChooseFate = canChoose,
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
print("PASS: bottom HUD resize, Boost disabled/enabled, mouse, touch, Z and arena fire")

balance(100, true)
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
