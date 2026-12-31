--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Motion = require(ReplicatedStorage.Shared.AnimationMotion)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

type Joint = { Motor: Motor6D, Group: string, Side: number }
type Actor = {
	Rig: Model,
	Root: BasePart,
	Humanoid: Humanoid,
	Joints: { [Motor6D]: Joint },
	Boots: { [number]: Motor6D },
	Pending: { [Motor6D]: boolean },
	Removing: RBXScriptConnection?,
	Added: RBXScriptConnection?,
	Phase: number,
	Gait: number,
	Forward: number,
	Strafe: number,
	Cloth: number,
	ShotAt: number,
}

local HeroMotionController = {}
local actors: { [Player]: Actor } = {}
local watchers: { [Player]: { RBXScriptConnection } } = {}
local clearCharacters: { [Player]: () -> () } = {}

local function detach(player: Player)
	local actor = actors[player]
	if not actor then
		return
	end
	if actor.Added then
		actor.Added:Disconnect()
	end
	if actor.Removing then
		actor.Removing:Disconnect()
	end
	for _, joint in actor.Joints do
		if joint.Motor.Parent then
			joint.Motor.Transform = CFrame.identity
		end
	end
	actors[player] = nil
end

-- Metadata may replicate later than the motor. Retry only unresolved motors.
local function resolve(actor: Actor, motor: Motor6D)
	local group = motor:GetAttribute("MotionGroup")
	local side = motor:GetAttribute("MotionSide")
	if group == nil or (group == "Leg" and side ~= -1 and side ~= 1) then
		actor.Pending[motor] = true
		return
	end
	actor.Pending[motor] = nil
	if group == "Leg" or group == "Cloth" or group == "Head" then
		if
			group == "Leg"
			and (
				motor.Name == "Motion_Boot"
				or motor.Name == "Motion_BootL"
				or motor.Name == "Motion_BootR"
			)
		then
			actor.Boots[side] = motor
		end
		actor.Joints[motor] = { Motor = motor, Group = group, Side = if side == -1 then -1 else 1 }
	end
end

local function attach(player: Player, rig: Model, root: BasePart, humanoid: Humanoid)
	local actor: Actor = {
		Rig = rig,
		Root = root,
		Humanoid = humanoid,
		Joints = {},
		Boots = {},
		Pending = {},
		Removing = nil,
		Added = nil,
		Phase = (player.UserId % 31) / 31 * math.pi * 2,
		Gait = 0,
		Forward = 0,
		Strafe = 0,
		Cloth = 0,
		ShotAt = -math.huge,
	}
	local function track(inst: Instance)
		if inst:IsA("Motor6D") and not actor.Joints[inst] then
			resolve(actor, inst)
		end
	end
	actor.Removing = rig.DescendantRemoving:Connect(function(inst)
		if inst:IsA("Motor6D") then
			actor.Pending[inst] = nil
			if actor.Joints[inst] then
				local side = actor.Joints[inst].Side
				if actor.Boots[side] == inst then
					actor.Boots[side] = nil
				end
				actor.Joints[inst] = nil
				inst.Transform = CFrame.identity
			end
		end
	end)
	for _, inst in ipairs(rig:GetDescendants()) do
		track(inst)
	end
	actor.Added = rig.DescendantAdded:Connect(track)
	actors[player] = actor
end

local function watch(player: Player)
	local connections: { RBXScriptConnection } = {}
	watchers[player] = connections
	local characterConnections: { RBXScriptConnection } = {}
	local function clearCharacter()
		detach(player)
		for _, conn in ipairs(characterConnections) do
			conn:Disconnect()
		end
		table.clear(characterConnections)
	end
	clearCharacters[player] = clearCharacter
	local function characterAdded(character: Model)
		clearCharacter()
		local function refresh()
			local rig = character:FindFirstChild("VoxelDawnHeroRig")
			local root = character:FindFirstChild("HumanoidRootPart")
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local active = actors[player]
			if
				active
				and active.Rig == rig
				and active.Root == root
				and active.Humanoid == humanoid
			then
				return
			end
			detach(player)
			if rig and rig:IsA("Model") and root and root:IsA("BasePart") and humanoid then
				attach(player, rig, root, humanoid)
			end
		end
		-- An add can still resolve to the old same-name rig. Re-query on removal too.
		table.insert(characterConnections, character.ChildAdded:Connect(refresh))
		table.insert(characterConnections, character.ChildRemoved:Connect(refresh))
		refresh()
	end
	table.insert(connections, player.CharacterAdded:Connect(characterAdded))
	table.insert(connections, player.CharacterRemoving:Connect(clearCharacter))
	if player.Character then
		characterAdded(player.Character)
	end
end

local function bottom(cf: CFrame, half: Vector3): number
	return cf.Y
		- math.abs(cf.RightVector.Y) * half.X
		- math.abs(cf.UpVector.Y) * half.Y
		- math.abs(cf.LookVector.Y) * half.Z
end

-- All five joints on a side share the hip pivot and the same corrected pose.
local function legPose(actor: Actor, side: number, dash: number): CFrame
	local stride = side * math.sin(actor.Phase) * actor.Gait
	local rotation =
		CFrame.Angles(stride * 0.48 * actor.Forward - dash * 0.3, 0, stride * 0.30 * actor.Strafe)
	local lift = math.abs(stride) * 0.10
	local motor = actor.Boots[side]
	if motor and motor.Part1 then
		local half = motor.Part1.Size / 2
		local rest = motor.C1:Inverse()
		-- Keep the stance sole at its rest height, lift only the swinging foot.
		lift = bottom(rest, half) - bottom(rotation * rest, half) + math.max(0, stride) * 0.10
	end
	return CFrame.new(0, lift, 0) * rotation
end

local function step(dt: number)
	local now = os.clock()
	for player, actor in pairs(actors) do
		if not actor.Rig.Parent or not actor.Root.Parent then
			detach(player)
			continue
		end
		for motor in actor.Pending do
			resolve(actor, motor)
		end
		local velocity = actor.Root.CFrame:VectorToObjectSpace(actor.Root.AssemblyLinearVelocity)
		local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		local alive = actor.Humanoid.Health > 0
		local grounded = actor.Humanoid.FloorMaterial ~= Enum.Material.Air
		local target = if alive and grounded then math.clamp(speed / 14, 0, 1) else 0
		actor.Gait = Motion.Damp(actor.Gait, target, 14, dt)
		actor.Forward = Motion.Damp(actor.Forward, math.clamp(-velocity.Z / 14, -1, 1), 12, dt)
		actor.Strafe = Motion.Damp(actor.Strafe, math.clamp(velocity.X / 14, -1, 1), 12, dt)
		actor.Cloth = Motion.Damp(actor.Cloth, math.min(speed / 14, 2), 5, dt)
		actor.Phase += math.min(speed, 22) * math.min(dt, 0.1) * 0.8
		local gait = actor.Gait
		local kick = if alive then Motion.Pulse(now - actor.ShotAt, 0.22) else 0
		local breath = if alive then math.sin(now * 2.6 + player.UserId % 17) else 0
		local dash = if alive and grounded then math.clamp((speed - 23) / 20, 0, 1) else 0
		local left = legPose(actor, -1, dash)
		local right = legPose(actor, 1, dash)
		for _, joint in actor.Joints do
			if not joint.Motor.Parent then
				continue
			end
			if not alive then
				joint.Motor.Transform = CFrame.identity
				continue
			end
			local pose = CFrame.identity
			if joint.Group == "Leg" then
				pose = if joint.Side < 0 then left else right
			elseif joint.Group == "Cloth" then
				pose = CFrame.Angles(
					-actor.Cloth * 0.25 + breath * 0.025,
					math.sin(now * 5) * 0.045 * (gait + 0.2),
					-actor.Strafe * 0.10
				)
			elseif joint.Group == "Head" then
				pose = CFrame.Angles(breath * 0.012 - kick * 0.035, 0, -actor.Strafe * gait * 0.025)
			end
			joint.Motor.Transform = pose
		end
	end
end

function HeroMotionController.Init()
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player)
		local clear = clearCharacters[player]
		if clear then
			clear()
		end
		clearCharacters[player] = nil
		for _, conn in ipairs(watchers[player] or {}) do
			conn:Disconnect()
		end
		watchers[player] = nil
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		watch(player)
	end
	Remotes.GetEvent("WeaponEffect").OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" or typeof(payload.ShooterUserId) ~= "number" then
			return
		end
		local player = Players:GetPlayerByUserId(payload.ShooterUserId)
		local actor = if player then actors[player] else nil
		if actor then
			actor.ShotAt = os.clock()
		end
	end)
	RunService.PreSimulation:Connect(step)
end

return table.freeze(HeroMotionController)
