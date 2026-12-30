-- Studio-only local visual experiment. No remotes are sent by this module.
local RunService = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")
local assets = require(script.Parent.PixelSpriteAssets)
local remote = require(game:GetService("ReplicatedStorage").Shared.Remotes)
local key = "marksman-preview"
local cyan, enabled = true, true
local class, weapon = "Marksman", "VoxelRifle"
local lastShot = -100
local stride = 0
local southFacing = 0
local hidden = {}
local attached = {}
local rig, gun, root, billboard, shadow, sprite

local function mask(part)
	if part:IsA("BasePart") and hidden[part] == nil then
		hidden[part] = part.LocalTransparencyModifier
		part.LocalTransparencyModifier = 1
	end
end
local function clear()
	for _, connection in attached do
		connection:Disconnect()
	end
	table.clear(attached)
	for p, old in hidden do
		if p.Parent then
			p.LocalTransparencyModifier = old
		end
	end
	table.clear(hidden)
	if billboard then
		billboard:Destroy()
	end
	if shadow then
		shadow:Destroy()
	end
	rig, gun, root, billboard, shadow, sprite = nil, nil, nil, nil, nil, nil
	stride = 0
	lastShot = -100
end
local function mount(body, rifle, hrp)
	clear()
	rig, gun, root = body, rifle, hrp
	billboard = Instance.new("BillboardGui")
	billboard.Name = "MarksmanPreview"
	billboard.Adornee = hrp
	billboard.Size = UDim2.fromScale(4, 4)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 1 - hrp.Position.Y, 0)
	billboard.StudsOffset = Vector3.new(0, 22 / 12, 0)
	billboard.AlwaysOnTop = false
	billboard.LightInfluence = 0
	billboard.MaxDistance = 0
	sprite = Instance.new("ImageLabel")
	sprite.Name = "Hero"
	sprite.BackgroundTransparency = 1
	sprite.Size = UDim2.fromScale(1, 1)
	sprite.ResampleMode = Enum.ResamplerMode.Pixelated
	sprite.ImageRectSize = Vector2.new(48, 48)
	assets.assign(sprite, key)
	sprite.Parent = billboard
	billboard.Parent = hrp
	shadow = Instance.new("Part")
	shadow.Name = "LocalHeroShadow"
	shadow.Shape = Enum.PartType.Cylinder
	shadow.Anchored = true
	shadow.Size = Vector3.new(0.025, 1.1, 2.45)
	shadow.Transparency = 0.48
	shadow.Color = Color3.fromRGB(6, 9, 20)
	shadow.CanCollide = false
	shadow.CanQuery = false
	shadow.CanTouch = false
	shadow.CastShadow = false
	shadow.Parent = workspace
	for _, model in { rig, gun } do
		table.insert(attached, model.DescendantAdded:Connect(mask))
		for _, part in model:GetDescendants() do
			mask(part)
		end
	end
end
local function tickPreview(dt)
	local character = player.Character
	local body = character and character:FindFirstChild("VoxelDawnHeroRig")
	local rifle = character and character:FindFirstChild("VoxelDawnEquippedGun")
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if
		not enabled
		or class ~= "Marksman"
		or weapon ~= "VoxelRifle"
		or not body
		or not rifle
		or not hrp
		or not hum
		or hum.Health <= 0
		or not assets.ready(key)
	then
		if root then
			clear()
		end
		return
	end
	if rig ~= body or gun ~= rifle or root ~= hrp then
		mount(body, rifle, hrp)
	end
	local pos = hrp.Position
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 1 - pos.Y, 0)
	shadow.CFrame = CFrame.new(pos.X, 1.085, pos.Z) * CFrame.Angles(0, 0, math.pi / 2)
	local aim = hrp.CFrame.LookVector
	if aim.X < -0.08 then
		southFacing = 4
	elseif aim.X > 0.08 then
		southFacing = 0
	end
	local direction = if aim.Z > 0.35
		then southFacing
		elseif math.abs(aim.X) < 0.383 then 1
		elseif aim.X < 0 then 2
		else 3
	local velocity = hrp.AssemblyLinearVelocity
	local speed = math.sqrt(velocity.X ^ 2 + velocity.Z ^ 2)
	local now = os.clock()
	local frame
	if speed > 0.8 then
		stride = (stride + dt * speed * 2) % 8
		frame = 2 + math.floor(stride)
	else
		frame = math.floor(now * 2) % 2
	end
	local age = now - lastShot
	if age < 0.055 then
		frame = 10
	elseif age < 0.105 then
		frame = 11
	elseif age < 0.13 then
		frame = 12
	end
	local offset = Vector2.new(frame * 48, (direction + (if cyan then 5 else 0)) * 48)
	if sprite.ImageRectOffset ~= offset then
		sprite.ImageRectOffset = offset
	end
end
return function()
	if not RunService:IsStudio() then
		return
	end
	remote.GetEvent("PlayerStateUpdate").OnClientEvent:Connect(function(state)
		class = state.ClassId or "Marksman"
		weapon = state.WeaponId
	end)
	remote.GetEvent("WeaponEffect").OnClientEvent:Connect(function(effect)
		if effect.ShooterUserId == player.UserId and effect.WeaponId == "VoxelRifle" then
			lastShot = os.clock()
		end
	end)
	input.InputBegan:Connect(function(action, processed)
		if processed then
			return
		end
		if action.KeyCode == Enum.KeyCode.J then
			enabled = not enabled
		elseif action.KeyCode == Enum.KeyCode.K then
			cyan = not cyan
		end
	end)
	player.CharacterRemoving:Connect(clear)
	RunService.RenderStepped:Connect(function(dt)
		if not enabled and not root then
			return
		end
		local ok, reason = pcall(tickPreview, dt)
		if not ok then
			enabled = false
			clear()
			warn("[MarksmanPreview] reverted to voxel", reason)
		end
	end)
end
