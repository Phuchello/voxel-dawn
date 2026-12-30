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
	Classes = require("../src/shared/Config/Classes"),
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
			Assets = {
				VoxelAssetRegistry = {
					GetAssetIdForWeapon = function(id)
						return id
					end,
					CloneModel = function()
						return new("Model")
					end,
				},
			},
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
local wave, crit, roll, kill = 1, 0, 0.5, true
local reloadDelay, finishReload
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
					return roll
				end,
			}
		end,
	},
	task = {
		defer = function(callback)
			callback()
		end,
		spawn = function() end,
		delay = function(seconds, callback)
			reloadDelay = seconds
			finishReload = callback
		end,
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
local resetCount = 0
wallet.Init({
	GetAliveCount = function()
		return 1
	end,
	GetEnemiesFolder = function()
		return enemies
	end,
	ApplyDamage = function(_, amount)
		damage = amount
		return true, kill, rbx.Vector3.zero, nil, 12
	end,
}, {
	GetWeaponMount = function()
		return nil
	end,
	SetPlayerClass = function(player, id)
		player.rig = id
	end,
	ResetPlayerClass = function(player)
		player.rig = "Marksman"
	end,
}, function()
	return phase
end, function()
	return wave
end, function()
	return crit
end, function()
	resetCount += 1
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
assert(damage == 31 and snapshots[a].Diamonds == 104)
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

local selectClass = events.SelectClass.OnServerEvent.fire
local fire = events.FireWeapon.OnServerEvent.fire
local aim = rbx.Vector3.new(10, 0, 0)
local late = join()
selectClass(late, "Engineer")
assert(wallet.GetClassId(late) == "Marksman")
phase = "Intermission"
wave = 2
selectClass(late, "MechGunner")
assert(wallet.GetClassId(late) == "Marksman")
wallet.ResetAllPlayers()
wave = 1
selectClass(a, "Fake")
selectClass(a, {})
assert(wallet.GetClassId(a) == "Marksman")
selectClass(a, "Engineer")
selectClass(a, "MechGunner")
assert(a.rig == "Engineer" and a.Character.Humanoid.MaxHealth == 120)
assert(snapshots[a].CanChooseClass == false and snapshots[a].FireRate == 8)
wallet.AwardDiamondsToAll(100)
purchase("HP")
assert(a.Character.Humanoid.MaxHealth == 140)
a.Character = spawnHero()
a.CharacterAdded.fire(a.Character)
assert(a.Character.Humanoid.MaxHealth == 140)
local mech = join()
selectClass(mech, "MechGunner")
assert(mech.rig == "MechGunner" and mech.Character.Humanoid.Health == 110)
assert(math.abs(snapshots[mech].ReloadDuration - 1.35 / 1.12) < 0.001)
selectClass(late, "Marksman")
assert(snapshots[late].FireRate == 8 * 1.08)
phase = "Active"
kill = false
enemy:SetAttribute("EnemyId", 42)
fire(mech, "VoxelRifle", aim)
assert(damage == 24 and wallet.GetMarkedEnemyId(mech) == 42)
assert(snapshots[mech].MarkedTarget == enemy and wallet.GetMarkedEnemyId(a) == nil)
roll = 0.35
fire(late, "VoxelRifle", aim)
assert(damage == 27)
now += 1
crit = 0.10
fire(late, "VoxelRifle", aim)
assert(damage == 47)
now += 1
roll = 0.41
fire(late, "VoxelRifle", aim)
assert(damage == 27)
now += 2
assert(wallet.GetMarkedEnemyId(mech) == nil)
fire(mech, "VoxelRifle", aim)
assert(wallet.GetMarkedEnemyId(mech) == 42)
events.ReloadWeapon.OnServerEvent.fire(mech)
assert(math.abs(reloadDelay - 1.35 / 1.12) < 0.001 and snapshots[mech].IsReloading)
now += reloadDelay
finishReload()
assert(not snapshots[mech].IsReloading and snapshots[mech].Ammo == 30)
mech.Character.Humanoid.Health = 0
assert(wallet.GetMarkedEnemyId(mech) == nil)
wallet.ResetAllPlayers()
assert(wallet.GetClassId(a) == "Marksman" and a.Character.Humanoid.MaxHealth == 100)
assert(wallet.GetClassId(b) == nil)
print("PASS: class window, rig request, HP stacking, crit, rate, reload, personal mark and reset")

assert(resetCount > 0)
wallet.ResetAllPlayers()
wallet.AwardDiamondsToAll(30)
purchase("Boost")
local before = snapshots[late].Diamonds
kill = true
wallet.FireSentry(a, enemy, rbx.Vector3.zero, 18)
assert(snapshots[a].Diamonds == 14 and snapshots[a].Kills == 1)
wallet.FireSentry(a, enemy, rbx.Vector3.zero, 18)
assert(snapshots[a].Diamonds == 29 and snapshots[a].Combo == 2)
assert(snapshots[late].Diamonds == before and snapshots[late].Kills == 0)
print("PASS: sentry owner, Boost, combo and reset hook")
