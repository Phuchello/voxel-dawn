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
	Fatebounds = require("../src/shared/Config/Fatebounds"),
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
local fate = luau.load(fs.readFile("src/server/FateboundService.luau"), { environment = env })()
env.script = { Parent = { FateboundService = fate } }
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

local choose = events.SelectFatebound.OnServerEvent.fire
phase, wave = "Intermission", 1
wallet.ResetAllPlayers()
assert(snapshots[a].FateId == "Split" and snapshots[a].FateTier == 2)
choose(a, "Twinfire", 2)
choose(a, "Blast", 4)
wave = 2
choose(a, "Blast", 2)
wave = 1
selectClass(a, "Marksman")
assert(snapshots[a].CanChooseFate)
choose(a, "Blast", 3)
choose(a, "Split", 2)
assert(snapshots[a].FateId == "Blast" and snapshots[a].FateTier == 3)
phase = "Active"
choose(late, "Blast", 2)
local shots
events.WeaponEffect.FireAllClients = function(_, payload)
	shots = payload.Shots
end
kill, roll = false, 0.99
now += 2
fire(late, "VoxelRifle", aim)
assert(#shots == 3 and shots[2].Effect == "Split")
fire(a, "VoxelRifle", aim)
assert(#shots == 1)
kill = true
now += 2
fire(a, "VoxelRifle", aim)
assert(#shots == 2 and shots[2].Effect == "Blast")
kill, roll = false, 0
events.SwitchWeapon.OnServerEvent.fire(a, "PixelShotgun")
now += 2
fire(a, "PixelShotgun", aim)
assert(#shots == config.Weapons.PixelShotgun.Pellets + 1 and shots[#shots].Effect == "Blast")
wallet.ResetAllPlayers()
assert(snapshots[a].FateId == "Split" and snapshots[a].FateTier == 2)
print("PASS: selection, phase, reset, crit, kill, single proc per volley")

local states, parts, pushes = {}, {}, {}
for id, x in { 4, 8, 10, 13, -4 } do
	local model = new("Model")
	model:SetAttribute("EnemyId", id)
	model.Parent = enemies
	local body = new("Part")
	body.Parent = model
	parts[id] = body
	states[id] = { HP = 100, Position = rbx.Vector3.new(x, 0, 0), Model = model }
end
local api = {
	GetEnemiesFolder = function()
		return enemies
	end,
	GetEnemyState = function(id)
		return states[id]
	end,
	ApplyKnockback = function(id, _, force)
		pushes[id] = force
		return true
	end,
}
local trigger = {
	Source = enemy,
	Center = rbx.Vector3.zero,
	Direction = rbx.Vector3.new(0, 0, -1),
	Damage = 100,
}
local function resolve(id, tier, expected)
	local hits = {}
	local results = {}
	fate.Resolve(id, tier, trigger, api, function(model, amount)
		assert(model ~= enemy and amount == expected)
		local index = model:GetAttribute("EnemyId")
		table.insert(hits, index)
		return true, index == 2, states[index].Position, nil
	end, results)
	return table.concat(hits, ",")
end
services.Workspace.Raycast = function(_, origin, dir, params)
	local filter = params.FilterDescendantsInstances
	assert(not table.find(filter, enemy))
	for id, state in states do
		if table.find(filter, state.Model) then
			return { Position = origin + dir.Unit * 3, Instance = parts[id] }
		end
	end
	return nil
end
assert(resolve("Split", 2, 45) == "1,1")
assert(resolve("Split", 3, 75) == "1,2,1,2")
services.Workspace.Raycast = function(_, _, dir)
	return if dir.X < 0 then {} else nil
end
assert(resolve("Blast", 2, 60) == "1,2" and next(pushes) == nil)
assert(resolve("Blast", 3, 95) == "1,2,3")
assert(pushes[1] == 10 and pushes[2] == nil and pushes[3] == 10)
print("PASS: Split damage and piercing, Blast radius, cover and survivor knockback")

-- Same-tick input bursts, switching and stale reload callbacks in Wave 5.
phase, wave = "Active", 5
wallet.ResetAllPlayers()
now += 2
local switch = events.SwitchWeapon.OnServerEvent.fire
switch(a, "VoxelRifle")
local full = snapshots[a].Ammo
for _, bad in { 0 / 0, math.huge, -math.huge } do
	fire(a, "VoxelRifle", rbx.Vector3.new(bad, 0, 1))
end
assert(snapshots[a].Ammo == full)
for _ = 1, 100 do
	fire(a, "VoxelRifle", aim)
end
assert(snapshots[a].Ammo == full - 1)
events.ReloadWeapon.OnServerEvent.fire(a)
local oldReload = finishReload
now += 0.25
switch(a, "PixelShotgun")
for _ = 1, 100 do
	switch(a, "VoxelRifle")
end
assert(snapshots[a].WeaponId == "PixelShotgun")
now += 2
oldReload()
switch(a, "VoxelRifle")
assert(snapshots[a].Ammo == full - 1 and not snapshots[a].IsReloading)
wallet.ResetAllPlayers()
assert(snapshots[a].Ammo == full)
print("PASS: Wave 5 fire/switch bursts, invalid aim, magazine persistence and restart")
-- Auto-fire waits for ammo. Re-equipping an empty gun must re-arm the reload.
services.Workspace.Raycast = function()
	return nil
end
for _ = 1, full do
	now += 1
	fire(a, "VoxelRifle", aim)
end
assert(snapshots[a].Ammo == 0 and snapshots[a].IsReloading)
switch(a, "PixelShotgun")
now += 0.25
switch(a, "VoxelRifle")
assert(snapshots[a].Ammo == 0 and snapshots[a].IsReloading)
now += reloadDelay
finishReload()
assert(snapshots[a].Ammo == full and not snapshots[a].IsReloading)
print("PASS: empty re-equipped magazine resumes reload")
