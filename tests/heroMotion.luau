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
		motor:SetAttribute("MotionGroup", group)
		motor:SetAttribute("MotionSide", 1)
		motor.Parent = folder
		motors[group] = motor
	end
	local rig = { Parent = true, DescendantAdded = signal() }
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
	local humanoid = { Health = 100, FloorMaterial = r.Enum.Material.Concrete }
	local character = { ChildAdded = signal(), ChildRemoved = signal() }
	function character:FindFirstChild(name)
		return if name == "VoxelDawnHeroRig"
			then rig
			elseif name == "HumanoidRootPart" then root
			else nil
	end
	function character:FindFirstChildOfClass()
		return humanoid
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
character.ChildRemoved:Fire(rig)
assert(rig.DescendantAdded:Count() == 0)
for _, motor in motors do
	assert(motor.Transform == r.CFrame.identity)
end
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
