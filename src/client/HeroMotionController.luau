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
	Joints: { Joint },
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
	for _, joint in ipairs(actor.Joints) do
		if joint.Motor.Parent then
			joint.Motor.Transform = CFrame.identity
		end
	end
	actors[player] = nil
end

local function attach(player: Player, character: Model, rig: Model)
	detach(player)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid then
		return
	end
	local actor: Actor = {
		Rig = rig,
		Root = root,
		Humanoid = humanoid,
		Joints = {},
		Added = nil,
		Phase = (player.UserId % 31) / 31 * math.pi * 2,
		Gait = 0,
		Forward = 0,
		Strafe = 0,
		Cloth = 0,
		ShotAt = -math.huge,
	}
	local function track(inst: Instance)
		if inst:IsA("Motor6D") then
			local group = inst:GetAttribute("MotionGroup")
			if typeof(group) == "string" then
				table.insert(actor.Joints, {
					Motor = inst,
					Group = group,
					Side = if inst:GetAttribute("MotionSide") == -1 then -1 else 1,
				})
			end
		end
	end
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
			if rig and rig:IsA("Model") and (not actors[player] or actors[player].Rig ~= rig) then
				attach(player, character, rig)
			end
		end
		table.insert(characterConnections, character.ChildAdded:Connect(refresh))
		table.insert(
			characterConnections,
			character.ChildRemoved:Connect(function(child)
				if actors[player] and actors[player].Rig == child then
					detach(player)
				end
			end)
		)
		refresh()
	end
	table.insert(connections, player.CharacterAdded:Connect(characterAdded))
	table.insert(connections, player.CharacterRemoving:Connect(clearCharacter))
	if player.Character then
		characterAdded(player.Character)
	end
end

local function step(dt: number)
	local now = os.clock()
	for player, actor in pairs(actors) do
		if not actor.Rig.Parent or not actor.Root.Parent then
			detach(player)
			continue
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
		for _, joint in ipairs(actor.Joints) do
			if not joint.Motor.Parent then
				continue
			end
			if not alive then
				joint.Motor.Transform = CFrame.identity
				continue
			end
			local pose = CFrame.identity
			if joint.Group == "Leg" then
				local stride = math.sin(actor.Phase + (if joint.Side < 0 then math.pi else 0))
					* gait
				local pitch = stride * 0.48 * actor.Forward - dash * 0.3
				local roll = stride * 0.30 * actor.Strafe
				pose = CFrame.Angles(pitch, 0, roll)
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
