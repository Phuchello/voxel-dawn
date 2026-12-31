-- lune run tests/heroMotion.luau
-- Execute the real controller against a fake clock/signals and actual Motor6Ds.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local r = require("@lune/roblox")
local motion = require("../src/shared/AnimationMotion")
local function signal()
	local callbacks = {}
	return {
		Connect = function(_, callback)
			local conn = { Connected = true }
			function conn:Disconnect()
				self.Connected = false
			end
			table.insert(callbacks, { Callback = callback, Conn = conn })
			return conn
		end,
		Fire = function(_, ...)
			for _, entry in table.clone(callbacks) do
				if entry.Conn.Connected then
					entry.Callback(...)
				end
			end
		end,
		Count = function()
			local n = 0
			for _, entry in callbacks do
				if entry.Conn.Connected then
					n += 1
				end
			end
			return n
		end,
	}
end
local now = 0
local step, effect = signal(), signal()
local players = { PlayerAdded = signal(), PlayerRemoving = signal() }
local folder = r.Instance.new("Folder")
local function makeActor(id)
	local motors = {}
	for _, group in { "Leg", "Head", "Cloth" } do
		local motor = r.Instance.new("Motor6D")
		motor.Transform = r.CFrame.identity
		motor:SetAttribute("MotionGroup", group)
		motor:SetAttribute("MotionSide", 1)
		motor.Parent = folder
		motors[group] = motor
	end
	local rig = { Parent = true, DescendantAdded = signal(), DescendantRemoving = signal() }
	function rig:IsA(name)
		return name == "Model"
	end
	function rig:GetDescendants()
		return { motors.Leg, motors.Head, motors.Cloth }
	end
	local root =
		{ Parent = true, CFrame = r.CFrame.identity, AssemblyLinearVelocity = r.Vector3.zero }
	function root:IsA(name)
		return name == "BasePart"
	end
	local humanoid = { Parent = true, Health = 100, FloorMaterial = r.Enum.Material.Concrete }
	local character = {
		Root = root,
		Rig = rig,
		Humanoid = humanoid,
		ChildAdded = signal(),
		ChildRemoved = signal(),
	}
	function character:FindFirstChild(name)
		return if name == "VoxelDawnHeroRig"
			then self.Rig
			elseif name == "HumanoidRootPart" then self.Root
			else nil
	end
	function character:FindFirstChildOfClass()
		return self.Humanoid
	end
	local player = {
		UserId = id,
		Character = character,
		CharacterAdded = signal(),
		CharacterRemoving = signal(),
	}
	return player, root, humanoid, motors, rig, character
end
local a, root, humanoid, motors, rig, character = makeActor(11)
local b, remoteRoot, _, remoteMotors = makeActor(12)
function players:GetPlayers()
	return { a, b }
end
function players:GetPlayerByUserId(id)
	return if id == 11 then a elseif id == 12 then b else nil
end
local remotes = {
	GetEvent = function()
		return { OnClientEvent = effect }
	end,
}
local shared = { AnimationMotion = motion, Remotes = remotes }
local services = {
	Players = players,
	ReplicatedStorage = { Shared = shared },
	RunService = { PreSimulation = step },
}
local controller = luau.load(fs.readFile("src/client/HeroMotionController.luau"), {
	environment = {
		game = {
			GetService = function(_, name)
				return services[name]
			end,
		},
		require = function(value)
			return value
		end,
		CFrame = r.CFrame,
		Vector3 = r.Vector3,
		Enum = r.Enum,
		os = {
			clock = function()
				return now
			end,
		},
	},
})()
controller.Init()
local function tick(count)
	for _ = 1, count do
		now += 1 / 60
		step:Fire(1 / 60)
	end
end
tick(1)
local stationary = motors.Leg.Transform
root.AssemblyLinearVelocity = r.Vector3.new(0, 0, -14)
remoteRoot.AssemblyLinearVelocity = r.Vector3.new(14, 0, 0)
tick(17)
assert(motors.Leg.Transform ~= stationary and remoteMotors.Leg.Transform ~= stationary)
assert(root.CFrame == r.CFrame.identity and remoteRoot.CFrame == r.CFrame.identity)
assert(math.abs(select(1, motors.Leg.Transform:ToEulerAnglesXYZ())) < 0.6)
root.AssemblyLinearVelocity = r.Vector3.new(0, 0, -45)
tick(5)
assert(math.abs(select(1, motors.Leg.Transform:ToEulerAnglesXYZ())) < 0.9)
root.AssemblyLinearVelocity = r.Vector3.zero
tick(100)
assert(math.abs(select(1, motors.Leg.Transform:ToEulerAnglesXYZ())) < 1e-5)
effect:Fire({ WeaponId = "Sentry" })
effect:Fire({ ShooterUserId = 11 })
local shotAt = now
tick(3)
local headPitch = select(1, motors.Head.Transform:ToEulerAnglesXYZ())
local expected = math.sin(now * 2.6 + a.UserId % 17) * 0.012
	- motion.Pulse(now - shotAt, 0.22) * 0.035
assert(math.abs(headPitch - expected) < 1e-5)
humanoid.Health = 0
tick(1)
for _, motor in motors do
	assert(motor.Transform == r.CFrame.identity)
end
humanoid.Health = 100
humanoid.FloorMaterial = r.Enum.Material.Air
root.AssemblyLinearVelocity = r.Vector3.new(0, 0, -14)
tick(80)
assert(math.abs(select(1, motors.Leg.Transform:ToEulerAnglesXYZ())) < 1e-5)
character.Rig = nil
character.ChildRemoved:Fire(rig)
assert(rig.DescendantAdded:Count() == 0)
for _, motor in motors do
	assert(motor.Transform == r.CFrame.identity)
end
character.Rig = rig
character.ChildAdded:Fire(rig)
assert(rig.DescendantAdded:Count() == 1)
players.PlayerRemoving:Fire(a)
assert(character.ChildAdded:Count() == 0 and character.ChildRemoved:Count() == 0)
assert(rig.DescendantAdded:Count() == 0 and a.CharacterAdded:Count() == 0)
a.CharacterRemoving:Fire()
players.PlayerRemoving:Fire(b)
print(
	"PASS: local/remote run, strafe, dash, stop, shot, death, air, rig swap and disconnect; physics root untouched"
)

local failures = {}
local function verify(ok, label)
	if not ok then
		table.insert(failures, label)
	end
end
local function moving(motor)
	return math.abs(select(1, motor.Transform:ToEulerAnglesXYZ())) > 1e-4
end
local function spawn(id)
	local player, part, h, m, model, char = makeActor(id)
	part.AssemblyLinearVelocity = r.Vector3.new(0, 0, -14)
	players.PlayerAdded:Fire(player)
	return player, part, h, m, model, char
end
local p, oldRoot, h, m, model, char = spawn(21)
local _, newRoot, newH = makeActor(22)
newRoot.AssemblyLinearVelocity = oldRoot.AssemblyLinearVelocity
oldRoot.Parent = nil
char.Root = nil
char.ChildRemoved:Fire(oldRoot)
char.Root = newRoot
char.ChildAdded:Fire(newRoot)
tick(20)
verify(moving(m.Leg) and model.DescendantAdded:Count() == 1, "same-tick root replacement")
h.Health = 0
char.Humanoid = newH
char.ChildRemoved:Fire(h)
char.ChildAdded:Fire(newH)
tick(20)
verify(moving(m.Leg) and model.DescendantAdded:Count() == 1, "Humanoid replacement")
players.PlayerRemoving:Fire(p)

local owner, _, _, current, prev, c = spawn(23)
for n = 1, 5 do
	local _, _, _, other, nextRig = makeActor(30 + n)
	-- Two same-name models coexist. Lookup still returns the older one on add.
	c.ChildAdded:Fire(nextRig)
	c.Rig = nextRig
	prev.Parent = nil
	c.ChildRemoved:Fire(prev)
	tick(20)
	verify(
		moving(other.Leg)
			and nextRig.DescendantAdded:Count() == 1
			and prev.DescendantAdded:Count() == 0
			and current.Leg.Transform == r.CFrame.identity,
		"overlapping class swap " .. n
	)
	prev, current = nextRig, other
end
owner.CharacterRemoving:Fire(c)
verify(
	prev.DescendantAdded:Count() == 0 and c.ChildAdded:Count() == 0 and c.ChildRemoved:Count() == 0,
	"character cleanup"
)
players.PlayerRemoving:Fire(owner)

local late, _, _, control, lateRig = spawn(42)
local motor = r.Instance.new("Motor6D")
motor.Transform = r.CFrame.identity
motor.Parent = folder
lateRig.DescendantAdded:Fire(motor)
lateRig.DescendantAdded:Fire(motor)
tick(3)
motor:SetAttribute("MotionGroup", "Leg")
tick(2)
verify(motor.Transform == r.CFrame.identity, "missing side")
motor:SetAttribute("MotionSide", -1)
tick(20)
local function pitch(part)
	return select(1, part.Transform:ToEulerAnglesXYZ())
end
verify(
	moving(control.Leg) and moving(motor) and math.abs(pitch(control.Leg) + pitch(motor)) < 1e-5,
	"late attributes"
)
lateRig.DescendantRemoving:Fire(motor)
tick(2)
verify(motor.Transform == r.CFrame.identity, "removed motor")
players.PlayerRemoving:Fire(late)
verify(
	lateRig.DescendantAdded:Count() == 0 and lateRig.DescendantRemoving:Count() == 0,
	"rig cleanup"
)
local delayed, delayedRoot, _, delayedMotors, delayedRig, delayedChar = makeActor(57)
delayedChar.Root = nil
players.PlayerAdded:Fire(delayed)
verify(delayedRig.DescendantAdded:Count() == 0, "no root yet")
delayedRoot.AssemblyLinearVelocity = r.Vector3.new(0, 0, -14)
delayedChar.Root = delayedRoot
delayedChar.ChildAdded:Fire(delayedRoot)
tick(20)
verify(moving(delayedMotors.Leg) and delayedRig.DescendantAdded:Count() == 1, "late root")
delayed.CharacterRemoving:Fire(delayedChar)
local _, respawnRoot, _, respawnMotors, respawnRig, respawnChar = makeActor(57)
respawnRoot.AssemblyLinearVelocity = delayedRoot.AssemblyLinearVelocity
delayed.Character = respawnChar
delayed.CharacterAdded:Fire(respawnChar)
tick(20)
verify(moving(respawnMotors.Leg) and delayedRig.DescendantRemoving:Count() == 0, "respawn")
players.PlayerRemoving:Fire(delayed)
verify(
	respawnRig.DescendantAdded:Count() == 0 and respawnRig.DescendantRemoving:Count() == 0,
	"respawn cleanup"
)
assert(#failures == 0, table.concat(failures, ", "))
print(
	"PASS: same-tick root, Humanoid, five overlapping rigs, delayed metadata, removal and cleanup"
)

-- Measure the lowest of the eight transformed corners, independently of the pose formula.
local rigging = luau.load(fs.readFile("src/server/HeroMotionRig.luau"), {
	environment = { Instance = r.Instance, Vector3 = r.Vector3, CFrame = r.CFrame, Enum = r.Enum },
})()
local kit = r.deserializeModel(fs.readFile("src/shared/Assets/PlayerKit.rbxm"))[1]
for _, name in { "hero_marksman", "hero_engineer", "hero_mech_gunner" } do
	local model = kit[name]:Clone()
	local floor = -3 - rigging.GroundOffset(model, 3)
	rigging.Configure(model)
	local boots = {}
	for _, m in model:GetDescendants() do
		if m:IsA("Motor6D") and m.Name:match("^Motion_Boot") then
			boots[m:GetAttribute("MotionSide")] = m
		end
	end
	local function clearance(m)
		local cf = m.C0 * m.Transform * m.C1:Inverse()
		local half = m.Part1.Size / 2
		local low = math.huge
		for x = -1, 1, 2 do
			for y = -1, 1, 2 do
				for z = -1, 1, 2 do
					local corner = cf * (half * r.Vector3.new(x, y, z))
					low = math.min(low, corner.Y - floor)
				end
			end
		end
		return low
	end
	local player, body, _, _, shell = makeActor(31)
	function shell:GetDescendants()
		return model:GetDescendants()
	end
	players.PlayerAdded:Fire(player)
	for _, x in { 0, 1 } do
		body.AssemblyLinearVelocity = r.Vector3.new(x, 0, -1).Unit * 14
		tick(120)
		local mins, maxs = { math.huge, math.huge }, { -math.huge, -math.huge }
		local floating = 0
		for sample = 1, 120 do
			step:Fire(2 * math.pi / (120 * 14 * 0.8))
			local gaps = { clearance(boots[-1]), clearance(boots[1]) }
			for i, gap in gaps do
				mins[i] = math.min(mins[i], gap)
				maxs[i] = math.max(maxs[i], gap)
			end
			if math.min(gaps[1], gaps[2]) > 1e-4 then
				floating += 1
			end
		end
		print(
			string.format(
				"%s x=%d L %.7f..%.7f R %.7f..%.7f float %d",
				name,
				x,
				mins[1],
				maxs[1],
				mins[2],
				maxs[2],
				floating
			)
		)
		assert(floating == 0)
		for i = 1, 2 do
			assert(math.abs(mins[i]) < 1e-4 and maxs[i] > 0.099 and maxs[i] <= 0.1001)
		end
	end
	players.PlayerRemoving:Fire(player)
end
