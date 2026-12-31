--!strict
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Input = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local HudLayout = require(Shared.HudLayout)
local Placement = require(Shared.SentryPlacement)
local Config = require(Shared.Config.Turrets)
local Classes = require(Shared.Config.Classes)
local Assets = require(Shared.Assets.VoxelAssetRegistry)
local Remotes = require(Shared.Remotes)
local player = Players.LocalPlayer
local Controller = {}
local preview = false

function Controller.IsPlacing(): boolean
	return preview
end

local function buildGhost(): (Model, BasePart, { BasePart })
	local model = Assets.CloneModel("turret_sentry")
	local plate = Instance.new("Part")
	plate.Name = "Footprint"
	plate.Size = Vector3.new(Config.Footprint, 0.08, Config.Footprint)
	plate.Material = Enum.Material.Neon
	plate.Parent = model
	local ring: { BasePart } = {}
	local steps = 40
	for _ = 1, steps do
		local segment = Instance.new("Part")
		segment.Name = "Range"
		segment.Size = Vector3.new(2 * math.pi * Config.Range / steps * 0.85, 0.05, 0.1)
		segment.Material = Enum.Material.Neon
		segment.Parent = model
		table.insert(ring, segment)
	end
	local root = model.PrimaryPart
	local center = model:GetPivot()
		* CFrame.new(0, 0.09 - (if root then root.Size.Y / 2 else 0.6), 0)
	plate.CFrame = center
	for i, part in ring do
		part.CFrame = center
			* CFrame.Angles(0, i * math.pi * 2 / #ring, 0)
			* CFrame.new(0, 0, Config.Range)
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Transparency = math.max(0.48, part.Transparency)
		end
	end
	return model, plate, ring
end

function Controller.Init()
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("VoxelDawnHUD") :: ScreenGui
	local folder = Workspace:WaitForChild("VoxelDawnSentries")
	local remote = Remotes.GetEvent("PlaceSentry")
	local button = Instance.new("TextButton")
	button.Name = "Sentry"
	button.AnchorPoint = Vector2.new(1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 12
	button.TextColor3 = Color3.new(1, 1, 1)
	button.BackgroundColor3 = Color3.fromRGB(31, 70, 92)
	button.Visible = false
	button.Parent = hud
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = button

	local function layout()
		local size = hud.AbsoluteSize
		local bounds = HudLayout.Bottom(size.X, size.Y)
		button.Size = UDim2.fromOffset(bounds.SentryWidth, bounds.SentryHeight)
		button.Position = UDim2.new(1, -bounds.Margin, 1, -bounds.SentryBottom)
	end
	hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	local ghost, plate, ring = buildGhost()
	local useButton = false
	local pinned: Vector3? = nil
	local held = false
	-- Track one world finger separately from the joystick and HUD.
	local tap: InputObject? = nil
	local origin = Vector3.zero
	local tapSlop = 12
	local balance, limit = 0, 1
	local ended = false
	local pendingUntil, noticeUntil = 0, 0
	local notice = ""
	local function close()
		tap = nil
		preview = false
		pinned = nil
		ghost.Parent = nil
	end
	local function notify(text: string)
		notice = text
		noticeUntil = os.clock() + 1.3
	end
	local function aim(pointer: Vector2?): (Vector3?, string?)
		local deck = Placement.Floor()
		local cam = Workspace.CurrentCamera
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not deck or not cam or not root or not root:IsA("BasePart") then
			return nil, "Unavailable"
		end
		if not pointer then
			if pinned then
				local fixed = pinned :: Vector3
				return fixed, Placement.Check(fixed, root.Position, deck, folder)
			end
			if useButton then
				return nil, "Tap ground"
			end
			pointer = Input:GetMouseLocation()
		end
		local ray = cam:ViewportPointToRay(pointer.X, pointer.Y)
		local y = deck.Position.Y + deck.Size.Y / 2
		if ray.Direction.Y >= -0.001 then
			return nil, "Aim at floor"
		end
		local point = ray.Origin + ray.Direction * ((y - ray.Origin.Y) / ray.Direction.Y)
		return point, Placement.Check(point, root.Position, deck, folder)
	end
	local function blocked(): string?
		if (player:GetAttribute("SentryCount") or 0) >= limit then
			return "Limit reached"
		end
		local left = (player:GetAttribute("SentryReady") or 0) - Workspace:GetServerTimeNow()
		if left > 0 then
			return `Ready in {math.ceil(left)}s`
		end
		if balance < Config.Cost then
			return "Need Diamonds"
		end
		return nil
	end
	local function toggle(fromButton: boolean)
		if not button.Visible or os.clock() < pendingUntil then
			return
		end
		noticeUntil = 0
		if not preview then
			useButton = fromButton
			preview = true
			return
		end
		local point, reason = aim(nil)
		if not point or reason or blocked() then
			close()
			return
		end
		pendingUntil = os.clock() + 2
		remote:FireServer(point)
		close()
	end
	button.Activated:Connect(function()
		toggle(true)
	end)
	Input.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Q and not held then
			held = true
			toggle(false)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			close()
		elseif preview and input.UserInputType == Enum.UserInputType.Touch and not tap then
			tap = input
			origin = input.Position
		elseif preview and input.UserInputType == Enum.UserInputType.MouseButton1 then
			pinned = aim(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
	Input.InputChanged:Connect(function(input, processed)
		if input == tap and (processed or (input.Position - origin).Magnitude > tapSlop) then
			tap = nil
		end
	end)
	Input.InputEnded:Connect(function(input, processed)
		if input == tap then
			tap = nil
			if
				preview
				and not processed
				and input.UserInputState ~= Enum.UserInputState.Cancel
				and (input.Position - origin).Magnitude <= tapSlop
			then
				pinned = aim(Vector2.new(input.Position.X, input.Position.Y))
			end
		end
		if input.KeyCode == Enum.KeyCode.Q then
			held = false
		end
	end)
	Input.WindowFocusReleased:Connect(function()
		held = false
		close()
	end)
	remote.OnClientEvent:Connect(function(message: string)
		pendingUntil = 0
		notify(message)
	end)
	Remotes.GetEvent("PlayerStateUpdate").OnClientEvent:Connect(function(state)
		balance = state.Diamonds
		limit = Classes[state.ClassId].Stats.MaxTurrets
	end)
	Remotes.GetEvent("WaveStateChanged").OnClientEvent:Connect(function(state)
		ended = state.Phase == "GameOver" or state.Phase == "Victory"
		if ended then
			close()
		end
	end)

	local elapsed = 0
	RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		if elapsed < 1 / 20 then
			return
		end
		elapsed = 0
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		button.Visible = not ended and hum ~= nil and hum.Health > 0
		if not button.Visible then
			close()
			return
		end
		local count = player:GetAttribute("SentryCount") or 0
		local reason = blocked()
		if not preview then
			local detail = if os.clock() < pendingUntil
				then "Placing..."
				elseif os.clock() < noticeUntil then notice
				elseif reason and reason ~= "Need Diamonds" then reason
				else `{Config.Cost} Diamonds`
			button.Text = `[Q] Sentry {count}/{limit}\n{detail}`
			button.BackgroundColor3 = if reason
				then Color3.fromRGB(44, 53, 68)
				else Color3.fromRGB(31, 92, 112)
			return
		end
		local point, invalid = aim(nil)
		reason = reason or invalid
		if useButton then
			button.Text = if reason
				then `{reason}\nTap to cancel`
				else "Place sentry\nTap to confirm"
		else
			button.Text = if reason then `{reason}\n[Q] Cancel` else "[Q] Place\nRMB cancel"
		end
		local tint = if reason then Color3.fromRGB(240, 155, 64) else Color3.fromRGB(65, 229, 199)
		button.BackgroundColor3 = if reason
			then Color3.fromRGB(123, 68, 25)
			else Color3.fromRGB(20, 104, 91)
		if not point then
			ghost.Parent = nil
			return
		end
		local root = ghost.PrimaryPart
		local pivot = CFrame.new(point + Vector3.new(0, if root then root.Size.Y / 2 else 0.6, 0))
		ghost:PivotTo(pivot)
		if plate.Color ~= tint then
			plate.Color = tint
			for _, part in ring do
				part.Color = tint
			end
		end
		ghost.Parent = Workspace
	end)
end
return table.freeze(Controller)
