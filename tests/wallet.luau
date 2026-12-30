-- Run from the repository root with: lune run tests/wallet.luau (Lune 0.10.4)
-- Exercise the real WeaponService callbacks without starting a Roblox server.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rbx = require("@lune/roblox")
local new = rbx.Instance.new
rbx.implementMethod("Model", "WaitForChild", function(model, name)
	return model:FindFirstChild(name)
end)
local now = 1
local phase = "Intermission"
local events, snapshots = {}, {}
local function signal()
	return {
		Connect = function(self, callback)
			self.fire = callback
		end,
	}
end
local function getEvent(name)
	if not events[name] then
		events[name] = {
			OnServerEvent = signal(),
			FireClient = function(_, player, state)
				state.Levels = table.clone(state.Levels)
				snapshots[player] = state
			end,
			FireAllClients = function() end,
		}
	end
	return events[name]
end

local function spawnHero()
	local hero = new("Model")
	local hum = new("Humanoid")
	hum.MaxHealth = 100
	hum.Health = 100
	hum.Parent = hero
	local root = new("Part")
	root.Name = "HumanoidRootPart"
	root.CFrame = rbx.CFrame.new()
	root.Position = rbx.Vector3.zero
	root.Parent = hero
	return hero
end
local players = {
	PlayerAdded = signal(),
	PlayerRemoving = signal(),
	GetPlayers = function()
		return {}
	end,
}
local enemies = new("Folder")
local enemy = new("Model")
enemy.Parent = enemies
local part = new("Part")
part.Parent = enemy
local config = {
	GameConfig = require("../src/shared/Config/GameConfig"),
	Upgrades = require("../src/shared/Config/Upgrades"),
	Weapons = luau.load(
		fs.readFile("src/shared/Config/Weapons.luau"),
		{ environment = { Color3 = rbx.Color3 } }
	)(),
}
local services = {
	Players = players,
	ReplicatedStorage = {
		Shared = {
			Assets = { VoxelAssetRegistry = {} },
			Config = config,
			Remotes = { GetEvent = getEvent },
		},
	},
	Workspace = {
		FindFirstChild = function()
			return nil
		end,
		Raycast = function()
			return { Position = rbx.Vector3.zero, Instance = part }
		end,
	},
}
local env = {
	game = {
		GetService = function(_, name)
			return services[name]
		end,
	},
	require = function(module)
		return module
	end,
	os = {
		clock = function()
			return now
		end,
	},
	Random = {
		new = function()
			return {
				NextNumber = function()
					return 0.5
				end,
			}
		end,
	},
	task = {
		defer = function(callback)
			callback()
		end,
		spawn = function() end,
	},
	Vector3 = rbx.Vector3,
	CFrame = rbx.CFrame,
	Enum = rbx.Enum,
	RaycastParams = {
		new = function()
			return {}
		end,
	},
}
local wallet = luau.load(fs.readFile("src/server/WeaponService.luau"), { environment = env })()
local damage
wallet.Init({
	GetAliveCount = function()
		return 1
	end,
	GetEnemiesFolder = function()
		return enemies
	end,
	ApplyDamage = function(_, amount)
		damage = amount
		return true, true, rbx.Vector3.zero, nil, 12
	end,
}, {}, function()
	return phase
end)
local function join()
	local player = { Parent = players, CharacterAdded = signal() }
	players.PlayerAdded.fire(player)
	player.Character = spawnHero()
	return player
end
local a, b = join(), join()
local buy = events.BuyUpgrade.OnServerEvent.fire
local function purchase(id)
	now += 1
	buy(a, id, 1) -- extra client-supplied "price" must be ignored
end
local spend = wallet.TrySpendDiamonds
wallet.AwardDiamondsToAll(50)
for _, bad in { 0, -1, 1.5, 0 / 0, math.huge, "40", 51 } do
	assert(not spend(a, bad))
end
for _, blocked in { "GameOver", "Victory", "Unknown" } do
	phase = blocked
	assert(not spend(a, 1))
end
phase = nil
assert(not spend(a, 1))
phase = "Active"
a.Character.Humanoid.Health = 0
assert(not spend(a, 1))
a.Character.Humanoid.Health = 35
purchase({})
purchase("Unknown")
assert(spend(a, 40) and not spend(a, 30))
assert(spend(b, 30) and not spend(b, 40))
assert(snapshots[a].Diamonds == 10 and snapshots[b].Diamonds == 20)
purchase("HP")
assert(snapshots[a].Levels.HP == 0)
wallet.AwardDiamondsToAll(100)
purchase("HP")
buy(a, "HP")
assert(a.Character.Humanoid.MaxHealth == 120 and a.Character.Humanoid.Health == 55)
assert(snapshots[a].Diamonds == 70 and not spend(a, 100))
assert(spend(b, 100) and snapshots[b].Diamonds == 20)
phase = "Intermission"
a.Character = spawnHero()
a.CharacterAdded.fire(a.Character)
a.CharacterAdded.fire(a.Character)
assert(a.Character.Humanoid.Health == 120 and a.Character.Humanoid.MaxHealth == 120)
wallet.AwardDiamondsToAll(100)
purchase("Damage")
purchase("Boost")
assert(snapshots[a].Diamonds == 90)
phase = "Active"
events.FireWeapon.OnServerEvent.fire(a, "VoxelRifle", rbx.Vector3.new(10, 0, 0))
assert(damage == 25 and snapshots[a].Diamonds == 104)
assert(snapshots[b].Kills == 0 and snapshots[b].Diamonds == 120)
wallet.AwardDiamondsToAll(20)
assert(snapshots[a].Diamonds == 124)
assert(config.Upgrades.Damage(22, 2, 1.75) == 50)
assert(config.Upgrades.KillReward(12, 1, 20) == 24)
wallet.AwardDiamondsToAll(2000)
for id, cap in { HP = 5, Damage = 5, Boost = 3 } do
	for _ = 2, cap do
		purchase(id)
	end
	local balance = snapshots[a].Diamonds
	purchase(id)
	assert(snapshots[a].Levels[id] == cap and snapshots[a].Diamonds == balance)
end
wallet.ResetAllPlayers()
assert(snapshots[a].Diamonds == 0 and snapshots[b].Diamonds == 0)
assert(a.Character.Humanoid.MaxHealth == 100)
for _, level in snapshots[a].Levels do
	assert(level == 0)
end
wallet.AwardDiamondsToAll(100)
players.PlayerRemoving.fire(b)
assert(not spend(b, 1))
assert(spend(a, 100))
purchase("HP")
assert(snapshots[a].Diamonds == 0 and snapshots[a].Levels.HP == 0)
print("PASS: wallet, BUY, HP respawn, shot damage, rewards, caps, reset, leave")
