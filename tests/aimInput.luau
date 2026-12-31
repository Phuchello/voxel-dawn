-- Lune integration harness for #49. Two controller instances, shared target models.
-- Mock UI, input routing, ray hits, placement geometry, clock and remotes.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local r = require("@lune/roblox")
local v = r.Vector3.new
local types = r.Enum.UserInputType

local function signal()
	local callbacks = {}
	return {
		Connect = function(_, fn)
			table.insert(callbacks, fn)
		end,
		fire = function(...)
			for _, fn in callbacks do
				fn(...)
			end
		end,
	}
end

local enemies = r.Instance.new("Folder")
local function enemy(id, x)
	local model = r.Instance.new("Model")
	model:SetAttribute("EnemyId", id)
	model:SetAttribute("EnemyKind", "Walker")
	model:SetAttribute("HP", 100)
	local part = r.Instance.new("Part")
	part.Position = v(x, 1, 0)
	part.Parent = model
	model.PrimaryPart = part
	model.Parent = enemies
	return part
end
local west, east = enemy(1, -12), enemy(2, 12)
local manual = v(0, 0, -18)
local function noop() end
local function client(start)
	local clock = 10
	local input = {
		InputBegan = signal(),
		InputChanged = signal(),
		InputEnded = signal(),
		WindowFocusReleased = signal(),
	}
	input.GetMouseLocation = function()
		return r.Vector2.new(0, -18)
	end
	local run = { Heartbeat = signal(), RenderStepped = signal() }
	local humanoid = { Health = 100, MoveDirection = v(0, 0, 0) }
	local root = {
		CFrame = r.CFrame.identity,
		AssemblyLinearVelocity = v(0, 4, 0),
		IsA = function(_, kind)
			return kind == "BasePart"
		end,
	}
	local muzzle = { IsA = root.IsA }
	local gun = {
		FindFirstChild = function(_, name)
			return if name == "Muzzle" then muzzle else nil
		end,
	}
	local character = {
		GetAttribute = noop,
		FindFirstChildOfClass = function()
			return humanoid
		end,
		FindFirstChild = function(_, name)
			if name == "HumanoidRootPart" then
				return root
			end
			if name == "VoxelDawnEquippedGun" then
				return gun
			end
		end,
	}
	local hud = { AbsoluteSize = r.Vector2.new(640, 360), GetPropertyChangedSignal = signal }
	local player = {
		CharacterAdded = signal(),
		Character = character,
		CharacterRemoving = signal(),
		GetAttribute = noop,
		WaitForChild = function()
			return {
				WaitForChild = function()
					return hud
				end,
			}
		end,
	}
	local camera = {
		WorldToViewportPoint = function(_, p)
			return p, true
		end,
		ViewportPointToRay = function(_, x, y)
			return { Origin = v(x, 8, y), Direction = v(0, -1, 0) }
		end,
	}
	local world = {
		CurrentCamera = camera,
		WaitForChild = function()
			return {}
		end,
		GetServerTimeNow = function()
			return clock
		end,
		FindFirstChild = function(_, name)
			return if name == "VoxelDawnEnemies" then enemies else nil
		end,
		Raycast = function(_, origin, delta)
			assert(origin == muzzle.Position)
			return { Instance = if delta.X < 0 then west else east }
		end,
	}
	local events, shots, placements = {}, {}, {}
	local function event(name)
		if not events[name] then
			events[name] = {
				OnClientEvent = signal(),
				FireServer = function(_, a, b)
					if name == "FireWeapon" then
						table.insert(shots, b)
					elseif name == "PlaceSentry" then
						table.insert(placements, a)
					else
						error("Unexpected remote " .. name)
					end
				end,
			}
		end
		return events[name]
	end
	local button = { Activated = signal() }
	local shared = {
		HudLayout = require("../src/shared/HudLayout"),
		Config = {
			GameConfig = require("../src/shared/Config/GameConfig"),
			Turrets = require("../src/shared/Config/Turrets"),
			Classes = require("../src/shared/Config/Classes"),
		},
		Assets = {
			VoxelAssetRegistry = {
				CloneModel = function()
					return {
						GetPivot = function()
							return r.CFrame.identity
						end,
						GetDescendants = function()
							return {}
						end,
						PivotTo = noop,
					}
				end,
			},
		},
		SentryPlacement = {
			Floor = function()
				return { Position = v(0, 0, 0), Size = v(60, 2, 60) }
			end,
			Check = noop,
		},
		Remotes = { GetEvent = event },
	}
	local services = {
		Players = { LocalPlayer = player },
		ReplicatedStorage = { Shared = shared },
		Workspace = world,
		UserInputService = input,
		RunService = run,
	}
	local dash
	local modules = {
		CombatHUD = {
			Init = function(...)
				dash = select(9, ...)
			end,
			SetAutoFire = noop,
			SetAutoTarget = noop,
			UpdatePlayerState = noop,
			UpdateWaveState = noop,
			IsOverPurchaseOrClass = function()
				return false
			end,
		},

		CombatVFX = {},
		PlayerAudio = noop,
	}
	local env = {
		game = {
			GetService = function(_, name)
				return services[name]
			end,
		},
		workspace = world,
		script = {
			Parent = {
				WaitForChild = function(_, name)
					return assert(modules[name], name)
				end,
			},
		},
		require = function(m)
			return m
		end,
		os = {
			clock = function()
				return clock
			end,
		},
		Random = {
			new = function()
				return {
					NextNumber = function()
						return 0
					end,
				}
			end,
		},
		Instance = {
			new = function(kind)
				return if kind == "TextButton" then button else {}
			end,
		},
		RaycastParams = {
			new = function()
				return {}
			end,
		},
	}
	for _, k in { "Vector3", "Vector2", "Color3", "Enum", "CFrame", "UDim", "UDim2" } do
		env[k] = r[k]
	end
	local function load(path)
		return luau.load(fs.readFile("src/" .. path .. ".luau"), { environment = env })()
	end
	shared.Config.Weapons = load("shared/Config/Weapons")
	shared.Config.Enemies = load("shared/Config/Enemies")
	modules.TopDownCamera = load("client/TopDownCamera")
	modules.TopDownCamera.Init()
	modules.AutoAim = load("client/AutoAim")
	modules.SentryController = load("client/SentryController")
	load("client/WeaponController").Init()
	modules.SentryController.Init()
	local function wave(phase)
		event("WaveStateChanged").OnClientEvent.fire({ Phase = phase, Wave = 1 })
	end
	event("PlayerStateUpdate").OnClientEvent.fire({
		WeaponId = "VoxelRifle",
		FireRate = 8,
		Ammo = 30,
		ClassId = "Marksman",
		Diamonds = 100,
	})
	wave("Active")
	local function move(x)
		root.Position = v(x, 0, 0)
		muzzle.Position = v(x, 3, 0)
	end
	move(start)
	local function step()
		clock += 0.15
		run.RenderStepped.fire(0.15)
		run.Heartbeat.fire()
	end
	return {
		dash = dash,
		root = root,
		humanoid = humanoid,
		step = step,
		move = move,
		wave = wave,
		shots = shots,
		placements = placements,
		input = input,
		toggle = button.Activated.fire,
		placing = modules.SentryController.IsPlacing,
	}
end
local a, b = client(-6), client(6)
local function both()
	a.step()
	b.step()
end
local function last(c)
	return c.shots[#c.shots]
end
local touch = { UserInputType = types.Touch, Position = v(4, 10, 0) }
local mouse = { UserInputType = types.MouseButton1, Position = v(320, 180, 0) }
local stick = { UserInputType = types.Touch, Position = v(65, 285, 0) }
a.input.InputBegan.fire(stick, true)
both()
for i = 1, 20 do
	a.move(-6 + i % 3)
	b.move(6 - i % 3)
	both()
	assert(#a.shots == i and #b.shots == i)
	assert(last(a) == west.Position and last(b) == east.Position)
end
local config = require("../src/shared/Config/GameConfig")
a.humanoid.MoveDirection = v(0, 0, -1)
a.dash()
local before = #a.shots
both()
assert(a.root.AssemblyLinearVelocity == v(0, 4, -config.DASH_SPEED))
assert(#a.shots == before + 1 and last(a) == west.Position)
assert(b.root.AssemblyLinearVelocity == v(0, 4, 0))
a.input.InputEnded.fire(stick)
both()
a.root.AssemblyLinearVelocity = v(0, 4, 0)
a.input.InputBegan.fire({ KeyCode = r.Enum.KeyCode.LeftShift }, false)
both()
assert(a.root.AssemblyLinearVelocity == v(0, 4, 0), "Shift must respect touch cooldown")
print(
	"PASS: Dash follows movement, preserves vertical speed and auto target, shares Shift cooldown"
)
a.input.InputBegan.fire(mouse, false)
both()
both()
assert(last(a) == manual and last(b) == east.Position)
a.input.InputEnded.fire(mouse)
both()
both()
assert(last(a) == west.Position)
print("PASS: moving origins, independent targets, processed touch, mouse override and release")

local function quiet(c)
	local n = #c.shots
	both()
	both()
	assert(#c.shots == n)
end
local function resumes(c, target)
	local n = #c.shots
	both()
	both()
	assert(#c.shots > n and last(c) == target.Position)
end
local other = #b.shots
a.toggle()
assert(a.placing())
a.input.InputBegan.fire(touch, true)
quiet(a)
a.toggle()
assert(not a.placing() and #a.placements == 0 and #b.shots == other + 2)
resumes(a, west)
a.toggle()
a.input.InputBegan.fire(touch, false)
quiet(a)
a.input.WindowFocusReleased.fire()
assert(not a.placing() and #a.placements == 0)
resumes(a, west)
a.toggle()
a.input.InputEnded.fire(touch, false) -- stale release after focus loss
a.toggle()
assert(#a.placements == 0 and not a.placing())
a.toggle()
a.input.InputBegan.fire(stick, true)
a.input.InputBegan.fire(touch, false)
a.input.InputChanged.fire(stick, true)
a.input.InputEnded.fire(touch, false)
a.input.InputEnded.fire(stick, true)
local swipe = { UserInputType = types.Touch, Position = v(9, 12, 0) }
a.input.InputBegan.fire(swipe, false)
swipe.Position = v(40, 60, 0)
a.input.InputChanged.fire(swipe, false)
swipe.Position = v(9, 12, 0)
a.input.InputEnded.fire(swipe, false)
a.input.InputBegan.fire(swipe, false)
a.input.InputEnded.fire(swipe, true)
a.input.InputBegan.fire(swipe, false)
swipe.UserInputState = r.Enum.UserInputState.Cancel
a.input.InputEnded.fire(swipe, false)
a.root.AssemblyLinearVelocity = v(0, 4, 0)
a.dash()
quiet(a)
assert(a.root.AssemblyLinearVelocity == v(0, 4, 0))
a.toggle()
assert(#a.placements == 1 and a.placements[1] == v(4, 1, 10))
resumes(a, west)
print("PASS: Sentry pauses one client, cancel, focus loss, pin survives UI touch and confirm")

b.toggle()
b.input.InputBegan.fire(touch, false)
b.wave("GameOver")
quiet(b)
assert(not b.placing() and #b.placements == 0)
b.wave("Intermission")
quiet(b)
east.Parent:SetAttribute("HP", 0)
b.wave("Active")
resumes(b, west)
assert(last(a) == west.Position)
print("PASS: replay clears placement, no intermission shots, reacquires a living target")

for x = -1, 1 do
	for z = -1, 1 do
		if x == 0 and z == 0 then
			continue
		end
		local dir = v(x, 0, z).Unit
		for _ = 1, math.ceil(config.DASH_COOLDOWN / 0.15) do
			both()
		end
		a.humanoid.MoveDirection = dir
		a.dash()
		resumes(a, west)
		assert(
			(a.root.AssemblyLinearVelocity - v(0, 4, 0) - dir * config.DASH_SPEED).Magnitude < 0.001
		)
	end
end
print("PASS: eight simulated movement directions with auto aim after replay")
