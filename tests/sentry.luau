-- lune run tests/sentry.luau
-- Real TurretService and placement code. Fake clock, raycast, wallet and enemy registry.
local rbx = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local new = rbx.Instance.new
local v = rbx.Vector3.new
local function signal()
	return {
		Connect = function(self, callback)
			self.fire = callback
		end,
	}
end
local function folder(parent, name)
	local f = new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local world = folder(nil, "World")
local arena = folder(world, "VoxelDawnArena")
local pads = folder(world, "VoxelDawnBeacons")
local enemies = folder(world, "Enemies")
local function part(parent, name, pos, size)
	local p = new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = rbx.CFrame.new(pos)
	p.Position = pos
	p.CanCollide = true
	p.Parent = parent
	return p
end
local deck = part(arena, "ArenaFloor", v(0, 0.5, 0), v(96, 1, 96))
part(arena, "ArenaSpawn", v(0, 1, 0), v(6, 0.5, 6)).CanCollide = false
part(arena, "CoverCrate_1", v(12, 3, 0), v(5.5, 4, 5.5))
part(pads, "Pedestal", v(-12, 2, 0), v(3.6, 2.2, 3.6))
local function clone()
	local m = new("Model")
	m.PrimaryPart = part(m, "Root", v(0, 0, 0), v(2, 1, 2))
	part(m, "Muzzle", v(0, 1, -1), v(0.2, 0.2, 0.2))
	return m
end
local now, phase, blocked = 10, "Intermission", false
rbx.implementMethod("Folder", "GetServerTimeNow", function()
	return now
end)
rbx.implementMethod("Folder", "WaitForChild", function(self, name)
	return self:FindFirstChild(name)
end)
rbx.implementMethod("Folder", "Raycast", function(_, origin, delta, params)
	assert(params.RespectCanCollide)
	if blocked and (origin + delta).X > 10 then
		return true
	end
	return nil
end)
rbx.implementMethod("Model", "PivotTo", function(self, cf)
	self.Muzzle.Position = cf.Position + v(0, 1, 0)
end)
local players = { PlayerRemoving = signal() }
local run = { Heartbeat = signal() }
local remote = {
	OnServerEvent = signal(),
	FireClient = function(_, player, msg)
		player.msg = msg
	end,
}
local shared = {
	Config = {
		Turrets = require("../src/shared/Config/Turrets"),
		Classes = require("../src/shared/Config/Classes"),
	},
	Assets = { VoxelAssetRegistry = { CloneModel = clone } },
	Remotes = {
		GetEvent = function()
			return remote
		end,
	},
}
local services = {
	Players = players,
	Workspace = world,
	RunService = run,
	ReplicatedStorage = {
		Shared = shared,
	},
}
local env = {
	game = {
		GetService = function(_, id)
			return services[id]
		end,
	},
	script = { Parent = shared },
	require = function(x)
		return x
	end,
	Instance = rbx.Instance,
	Vector3 = rbx.Vector3,
	CFrame = rbx.CFrame,
	Enum = rbx.Enum,
	Color3 = rbx.Color3,
	RaycastParams = {
		new = function()
			return {}
		end,
	},
}
local function loadModule(path)
	return luau.load(fs.readFile("src/" .. path .. ".luau"), { environment = env })()
end
shared.SentryPlacement = loadModule("shared/SentryPlacement")
local service = loadModule("server/TurretService")
local function player(id, class)
	local hero = new("Model")
	local hum = new("Humanoid")
	hum.Health = 100
	hum.Parent = hero
	part(hero, "HumanoidRootPart", v(0, 3, 0), v(1, 2, 1))
	return {
		Parent = players,
		Character = hero,
		UserId = id,
		class = class,
		balance = 400,
		SetAttribute = function(self, k, value)
			self[k] = value
		end,
	}
end
local a, b, c = player(1, "MechGunner"), player(2, "Engineer"), player(3, "Marksman")
local hits, targets = {}, {}
local reads = 0
local function enemy(id, x, z)
	local model = new("Model")
	model:SetAttribute("EnemyId", id)
	model.Parent = enemies
	targets[id] = { Id = id, Position = v(x, 2, z), HP = 100, Model = model }
end
service.Init({
	GetClassId = function(p)
		return p.class
	end,
	GetMarkedEnemyId = function(p)
		return p.mark
	end,
	TrySpendDiamonds = function(p, cost)
		if cost > p.balance then
			return false
		end
		p.balance -= cost
		return true
	end,
	FireSentry = function(p, model, _, amount)
		table.insert(hits, { p, model:GetAttribute("EnemyId"), amount })
	end,
}, {
	GetEnemiesFolder = function()
		return enemies
	end,
	GetEnemyState = function(id)
		reads += 1
		return targets[id]
	end,
}, function()
	return phase
end)
local units = world.VoxelDawnSentries
local place = remote.OnServerEvent.fire
local spot = v(0, 999, 10)
local function reject(p, point)
	now += 1
	local before = p.balance
	local count = #units:GetChildren()
	place(p, point)
	assert(p.balance == before and #units:GetChildren() == count)
end
reject(a, {})
reject(a, v(0 / 0, 0, 0))
reject(a, v(math.huge, 0, 0))
reject(a, v(0, 0, 19))
reject(a, v(4.9, 0, 0))
reject(a, v(7.5, 0, 0))
reject(a, v(-8.5, 0, 0))
assert(shared.SentryPlacement.Check(v(47, 1, 0), v(42, 1, 0), deck, units) == "Outside arena")
a.balance = 79
reject(a, spot)
a.balance = 400
phase = "Victory"
reject(a, spot)
phase = "Intermission"
now += 1
place(a, spot, 1)
place(b, spot)
assert(a.balance == 320 and b.balance == 400 and b.msg == "Occupied")
assert(#units:GetChildren() == 1 and units:GetChildren()[1]:GetAttribute("FootprintCenter").Y == 1)
reject(a, v(6, 0, 10))
assert(a.msg == "Cooling down")
reject(b, v(3.9, 0, 10))
enemy(9, 2, 10)
enemy(2, -2, 10)
enemy(11, 15, 10)
enemy(12, 0, 36)
local function tick()
	now += 0.6
	run.Heartbeat.fire(0.6)
end
tick()
assert(#hits == 0)
phase = "Active"
a.mark = 12
tick()
assert(hits[1][2] == 2 and hits[1][3] == 21)
a.mark = 11
tick()
assert(hits[2][2] == 11 and hits[2][3] == 29)
blocked = true
tick()
assert(hits[3][2] == 2)
targets[2].Model:Destroy()
tick()
assert(hits[4][2] == 9)
a.Character.Humanoid.Health = 0
tick()
assert(#hits == 4)
reject(a, v(6, 0, 10))
a.Character.Humanoid.Health = 100
tick()
assert(#hits == 5)
now += 10
place(a, v(6, 0, 10))
now += 10
reject(a, v(-6, 0, 10))
assert(a.SentryCount == 2 and a.msg == "Limit reached")
place(c, v(-6, 0, 10))
now += 10
reject(c, v(-12, 0, 10))
assert(c.SentryCount == 1 and c.msg == "Limit reached")
for i = 1, 3 do
	now += 6
	place(b, v((i - 2) * 6, 0, -10))
end
assert(b.SentryCount == 3 and #units:GetChildren() == 6)
reject(b, v(-12, 0, -10))
assert(b.msg == "Limit reached")
-- Same server timestamp. A burst cannot charge for more units.
for _ = 1, 100 do
	place(b, spot)
end
assert(#units:GetChildren() == 6 and b.balance == 160)
players.PlayerRemoving.fire(b)
assert(#units:GetChildren() == 3)
service.ResetAll()
assert(#units:GetChildren() == 0 and a.SentryCount == 0 and c.SentryReady == 0)
-- Synthetic Wave 5 stress case. Fake enemies never lose HP.
blocked = false
for _, model in enemies:GetChildren() do
	model:Destroy()
end
table.clear(targets)
local crew = {}
for j, z in { -12, -6, 6, 12 } do
	local owner = player(10 + j, "Engineer")
	table.insert(crew, owner)
	for _, x in { -6, 0, 6 } do
		now += 8
		place(owner, v(x, 0, z))
	end
	assert(owner.SentryCount == 3, owner.msg)
end
assert(#units:GetChildren() == 12)
for _, count in { 30, 50 } do
	for id = #enemies:GetChildren() + 1, count do
		enemy(id, id % 7 - 3, id % 9 - 4)
	end
	targets[1].IsBoss = true
	reads = 0
	local initial = #hits
	local start = os.clock()
	for _ = 1, 30 do
		tick()
	end
	assert(reads == count * 30 and #hits - initial == 360)
	print(
		"PASS: 12 Sentries",
		count,
		"targets, single shared scan, mock ms/scan",
		(os.clock() - start) * 1000 / 30
	)
end
service.ResetAll()
for _, owner in crew do
	assert(owner.SentryCount == 0)
end
print(
	"PASS: footprint, invalid input, balance, contention, cooldown, caps, range, mark, cover, ties, pause, leave, reset"
)

-- Drive the actual client input callbacks with a fixed camera and artificial UI events.
local clientWorld = new("Workspace")
clientWorld.CurrentCamera = new("Camera")
rbx.implementMethod("Workspace", "WaitForChild", function()
	return units
end)
rbx.implementMethod("Workspace", "GetServerTimeNow", function()
	return now
end)
rbx.implementMethod("Camera", "ViewportPointToRay", function(_, x, z)
	return { Origin = v(x, 8, z), Direction = v(0, -1, 0) }
end)
rbx.implementMethod("Model", "GetPivot", function()
	return rbx.CFrame.new()
end)
local hud = { AbsoluteSize = rbx.Vector2.new(640, 360), GetPropertyChangedSignal = signal }
local gui = {
	WaitForChild = function()
		return hud
	end,
}
local user = player(4, "Marksman")
user.WaitForChild = function()
	return gui
end
user.GetAttribute = function(self, key)
	return self[key]
end
players.LocalPlayer = user
services.Workspace = clientWorld
local input = {
	InputBegan = signal(),
	InputChanged = signal(),
	InputEnded = signal(),
	WindowFocusReleased = signal(),
	GetMouseLocation = function()
		return rbx.Vector2.new(0, 10)
	end,
}
services.UserInputService = input
run.RenderStepped = signal()
shared.HudLayout = require("../src/shared/HudLayout")
local calls = {}
local remotes = {
	PlaceSentry = remote,
	PlayerStateUpdate = { OnClientEvent = signal() },
	WaveStateChanged = { OnClientEvent = signal() },
}
remote.OnClientEvent = signal()
remote.FireServer = function(_, point)
	table.insert(calls, point)
end
shared.Remotes.GetEvent = function(key)
	return remotes[key]
end
local button = { Activated = signal() }
env.Instance = {
	new = function(kind)
		if kind == "TextButton" then
			return button
		end
		if kind == "UICorner" then
			return {}
		end
		local instance = new(kind)
		if kind == "Part" then
			instance.Transparency = 0
		end
		return instance
	end,
}
env.Vector2 = rbx.Vector2
env.UDim = rbx.UDim
env.UDim2 = rbx.UDim2
env.os = {
	clock = function()
		return now
	end,
}
local controller = loadModule("client/SentryController")
controller.Init()
remotes.PlayerStateUpdate.OnClientEvent.fire({ ClassId = "Marksman", Diamonds = 80 })
local q = { KeyCode = rbx.Enum.KeyCode.Q }
local function frame()
	run.RenderStepped.fire(0.06)
end
frame()
input.InputBegan.fire(q, false)
frame()
input.InputBegan.fire(q, false)
assert(controller.IsPlacing() and #calls == 0)
input.InputEnded.fire(q)
input.InputBegan.fire(q, false)
input.InputEnded.fire(q)
assert(not controller.IsPlacing() and #calls == 1 and calls[1] == v(0, 1, 10))
remote.OnClientEvent.fire("Deployed")
input.InputBegan.fire(q, false)
input.InputEnded.fire(q)
input.InputBegan.fire({ UserInputType = rbx.Enum.UserInputType.MouseButton2 }, false)
assert(not controller.IsPlacing() and #calls == 1)
button.Activated.fire()
frame()
local finger = { UserInputType = rbx.Enum.UserInputType.Touch, Position = v(6, 10, 0) }
input.InputBegan.fire(finger, false)
input.InputEnded.fire(finger, false)
frame()
button.Activated.fire()
assert(#calls == 2 and calls[2] == v(6, 1, 10))
print("PASS: Q release, confirm, right-click cancel, touch and pinned floor point")
