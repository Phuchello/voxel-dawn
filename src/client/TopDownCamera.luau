--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

local TopDownCamera = {}

local localPlayer = Players.LocalPlayer
local rng = Random.new()

local shakeIntensity = 0
local currentCamPos = Vector3.new(0, GameConfig.CAMERA_HEIGHT, GameConfig.CAMERA_BACK_OFFSET)
local currentLookPos = Vector3.zero
local autoMode = false
local tracked: BasePart? = nil
local currentAimWorldPos = Vector3.zero
local lastDashTime = -10
local isDashing = false
local dashVelocity = Vector3.zero
local dashEndTime = 0

local function getCharacterParts(): (BasePart?, Humanoid?)
	local character = localPlayer.Character
	if not character then
		return nil, nil
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if hrp and hrp:IsA("BasePart") and humanoid then
		return hrp, humanoid
	end
	return nil, nil
end

local function computeAimPoint(hrp: BasePart): Vector3
	local camera = Workspace.CurrentCamera
	if not camera then
		return hrp.Position + hrp.CFrame.LookVector * 12
	end
	local mousePos = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mousePos.X, mousePos.Y)
	local planeY = hrp.Position.Y
	if math.abs(ray.Direction.Y) > 0.001 then
		local t = (planeY - ray.Origin.Y) / ray.Direction.Y
		if t > 0 then
			return ray.Origin + ray.Direction * t
		end
	end
	return hrp.Position + hrp.CFrame.LookVector * 12
end

function TopDownCamera.AddShake(amount: number)
	shakeIntensity = math.min(shakeIntensity + amount, 1.8)
end

function TopDownCamera.SetAutoTarget(enabled: boolean, target: BasePart?)
	autoMode = enabled
	tracked = target
end

function TopDownCamera.GetAimPosition(): Vector3
	return currentAimWorldPos
end

function TopDownCamera.GetDashCooldownAlpha(): number
	local elapsed = os.clock() - lastDashTime
	return math.clamp(elapsed / GameConfig.DASH_COOLDOWN, 0, 1)
end

function TopDownCamera.TryDash()
	local now = os.clock()
	if now - lastDashTime < GameConfig.DASH_COOLDOWN then
		return
	end
	local hrp, humanoid = getCharacterParts()
	if not hrp or not humanoid or humanoid.Health <= 0 then
		return
	end

	local moveDir = humanoid.MoveDirection
	local dashDir: Vector3
	if moveDir.Magnitude > 0.1 then
		dashDir = Vector3.new(moveDir.X, 0, moveDir.Z).Unit
	else
		local look = hrp.CFrame.LookVector
		dashDir = Vector3.new(look.X, 0, look.Z).Unit
	end

	lastDashTime = now
	isDashing = true
	dashEndTime = now + GameConfig.DASH_DURATION
	dashVelocity = dashDir * GameConfig.DASH_SPEED
	shakeIntensity = math.min(shakeIntensity + 0.35, 1.8)
end

function TopDownCamera.Init()
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = GameConfig.CAMERA_FOV
	end

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.LeftShift then
			TopDownCamera.TryDash()
		end
	end)

	local function setupCharacter(_character: Model)
		local _, humanoid = getCharacterParts()
		if humanoid then
			humanoid.AutoRotate = false
		end
	end

	if localPlayer.Character then
		setupCharacter(localPlayer.Character)
	end
	localPlayer.CharacterAdded:Connect(setupCharacter)

	RunService.RenderStepped:Connect(function(dt: number)
		local activeCam = Workspace.CurrentCamera
		if not activeCam then
			return
		end
		if activeCam.CameraType ~= Enum.CameraType.Scriptable then
			activeCam.CameraType = Enum.CameraType.Scriptable
		end

		local hrp, humanoid = getCharacterParts()
		if not hrp or not humanoid then
			return
		end

		humanoid.AutoRotate = false

		-- Dash velocity impulse
		if isDashing then
			if os.clock() >= dashEndTime then
				isDashing = false
			else
				local curVel = hrp.AssemblyLinearVelocity
				hrp.AssemblyLinearVelocity = Vector3.new(dashVelocity.X, curVel.Y, dashVelocity.Z)
			end
		end

		-- Aim ray intersection on character plane
		local target = tracked
		currentAimWorldPos = if not autoMode
			then computeAimPoint(hrp)
			elseif target and target.Parent then target.Position
			else hrp.Position + humanoid.MoveDirection * 10
		local toAim = Vector3.new(
			currentAimWorldPos.X - hrp.Position.X,
			0,
			currentAimWorldPos.Z - hrp.Position.Z
		)
		if toAim.Magnitude > 0.4 then
			local targetYaw = math.atan2(-toAim.X, -toAim.Z)
			local targetCF = CFrame.new(hrp.Position) * CFrame.Angles(0, targetYaw, 0)
			hrp.CFrame = hrp.CFrame:Lerp(targetCF, math.min(1, dt * 22))
		end

		-- Subtle look-ahead toward cursor for crisp tactical visibility
		local lookAheadOffset = Vector3.zero
		if not autoMode and toAim.Magnitude > 0.1 then
			local clampedMag = math.min(toAim.Magnitude * 0.18, GameConfig.CAMERA_LOOK_AHEAD)
			lookAheadOffset = toAim.Unit * clampedMag
		end

		local desiredLook = hrp.Position + lookAheadOffset
		local desiredCam = hrp.Position
			+ Vector3.new(0, GameConfig.CAMERA_HEIGHT, GameConfig.CAMERA_BACK_OFFSET)
			+ lookAheadOffset * 0.65

		local alpha = math.min(1, dt * GameConfig.CAMERA_SMOOTHNESS)
		currentCamPos = currentCamPos:Lerp(desiredCam, alpha)
		currentLookPos = currentLookPos:Lerp(desiredLook, alpha)

		-- Decaying camera shake
		local shakeOffset = Vector3.zero
		if shakeIntensity > 0.01 then
			shakeOffset = Vector3.new(
				rng:NextNumber(-shakeIntensity, shakeIntensity),
				rng:NextNumber(-shakeIntensity * 0.6, shakeIntensity * 0.6),
				rng:NextNumber(-shakeIntensity, shakeIntensity)
			)
			shakeIntensity = math.max(0, shakeIntensity - dt * 6.5)
		end

		activeCam.CFrame =
			CFrame.lookAt(currentCamPos + shakeOffset, currentLookPos + shakeOffset * 0.4)
	end)
end

return table.freeze(TopDownCamera)
