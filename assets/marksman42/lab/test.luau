-- Run with Lune from the directory containing MarksmanPreview.luau.
local fs = require("@lune/fs")
local r = require("@lune/roblox")
local luau = require("@lune/luau")
local function signal()
	return {
		Connect = function(self, fn)
			self.fire = fn
		end,
	}
end
local function model()
	local part = {
		LocalTransparencyModifier = 0.25,
		Parent = true,
		IsA = function()
			return true
		end,
	}
	return {
		part = part,
		GetDescendants = function()
			return { part }
		end,
		DescendantAdded = {
			Connect = function()
				return { Disconnect = function() end }
			end,
		},
	}
end
local hero, gun = model(), model()
local root = { Position = r.Vector3.new(0, 4, 0), CFrame = r.CFrame.new(), AssemblyLinearVelocity = r.Vector3.zero }
local hum = { Health = 100 }
local character = {
	FindFirstChild = function(_, n)
		return ({ VoxelDawnHeroRig = hero, VoxelDawnEquippedGun = gun, HumanoidRootPart = root })[n]
	end,
	FindFirstChildOfClass = function()
		return hum
	end,
}
local player = { Character = character, UserId = 2, CharacterRemoving = signal() }
local run = {
	RenderStepped = signal(),
	IsStudio = function()
		return true
	end,
}
local keys = signal()
local state, fx = signal(), signal()
local ready = false
local services = {
	RunService = run,
	Players = { LocalPlayer = player },
	UserInputService = { InputBegan = keys },
	ReplicatedStorage = {
		Shared = {
			Remotes = {
				GetEvent = function(n)
					return { OnClientEvent = if n == "PlayerStateUpdate" then state else fx }
				end,
			},
		},
	},
}
local objects = {}
local env = {
	game = {
		GetService = function(_, n)
			return services[n]
		end,
	},
	workspace = {},
	require = function(m)
		return m
	end,
	script = {
		Parent = {
			PixelSpriteAssets = {
				ready = function()
					return ready
				end,
				assign = function() end,
			},
		},
	},
	Instance = {
		new = function(k)
			local inst = {
				Destroy = function(self)
					self.dead = true
				end,
			}
			objects[k] = inst
			return inst
		end,
	},
}
for _, key in { "CFrame", "Vector2", "Vector3", "Enum", "Color3", "UDim2" } do
	env[key] = r[key]
end
luau.load(fs.readFile("MarksmanPreview.luau"), { environment = env })()()
local function tick(show)
	run.RenderStepped.fire(0.016)
	for _, m in { hero, gun } do
		assert(m.part.LocalTransparencyModifier == (if show then 1 else 0.25))
	end
	if show then
		assert(not objects.ImageLabel.dead)
	elseif objects.BillboardGui then
		assert(objects.BillboardGui.dead and objects.Part.dead)
	end
end
tick(false)
ready = true
tick(true)
local function press(k)
	keys.fire({ KeyCode = k }, false)
end
press(r.Enum.KeyCode.K)
tick(true)
assert(objects.ImageLabel.ImageRectOffset.Y == 48)
fx.fire({ ShooterUserId = 2, WeaponId = "VoxelRifle" })
tick(true)
assert(objects.ImageLabel.ImageRectOffset.X == 480)
press(r.Enum.KeyCode.J)
tick(false)
press(r.Enum.KeyCode.J)
tick(true)
for _, pair in
	{
		{ "Marksman", "PixelShotgun" },
		{ "Engineer", "VoxelRifle" },
		{ "MechGunner", "VoxelRifle" },
		{
			"Marksman",
			"VoxelRifle",
		},
	}
do
	state.fire({ ClassId = pair[1], WeaponId = pair[2] })
	tick(pair[1] == "Marksman" and pair[2] == "VoxelRifle")
end
hum.Health = 0
tick(false)
hum.Health = 100
hero, gun = model(), model()
tick(true)
player.CharacterRemoving.fire()
assert(hero.part.LocalTransparencyModifier == 0.25 and gun.part.LocalTransparencyModifier == 0.25)
print("PASS: atlas readiness, masking, scarf, firing, toggle, shotgun, classes, death, respawn, removal")
hero, gun = model(), model()
root.AssemblyLinearVelocity = r.Vector3.new(9, 0, 0)
for _, pair in { { -1, 4 }, { -0.01, 4 }, { 0.01, 4 }, { 1, 0 }, { 0, 0 } } do
	root.CFrame = { LookVector = r.Vector3.new(pair[1], 0, 1).Unit }
	tick(true)
	assert(objects.ImageLabel.ImageRectOffset.Y == 48 * pair[2])
	fx.fire({ ShooterUserId = 2, WeaponId = "VoxelRifle" })
	tick(true)
	assert(objects.ImageLabel.ImageRectOffset.X == 480)
end
press(r.Enum.KeyCode.K)
tick(true)
assert(objects.ImageLabel.ImageRectOffset.Y == 240)
print("PASS: south left/right, deadband, horizontal movement, flash, cyan")
