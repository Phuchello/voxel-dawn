--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CameraShaker = require(ReplicatedStorage.Shared.ThirdParty.CameraShaker)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

local TopDownCamera = {}

local localPlayer = Players.LocalPlayer

local currentCamPos = Vector3.new(0, GameConfig.CAMERA_HEIGHT, GameConfig.CAMERA_BACK_OFFSET)
local currentLookPos = Vector3.zero
local currentAimWorldPos = Vector3.zero
local lastDashTime = -10
local isDashing = false
local dashVelocity = Vector3.zero
local dashEndTime = 0

-- Powered by Sleitnick/RbxCameraShaker (MIT) updated directly inside RenderStepped
local shaker = CameraShaker.new(Enum.RenderPriority.Camera.Value, function() end)

local function shakeScale(): number
	return if localPlayer:GetAttribute("ReduceCameraShake") == true then 0.22 else 1.0
end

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
	local s = math.clamp(amount, 0.05, 2.0) * shakeScale()
	shaker:ShakeOnce(
		s * 1.65,
		9.0,
		0.02,
		0.34,
		Vector3.new(0.42, 0.22, 0.42),
		Vector3.new(0.25, 0.15, 0.35)
	)
end

function TopDownCamera.ShakePreset(kind: string)
	local mult = shakeScale()
	if kind == "Intro" then
		shaker:ShakeOnce(
			2.8 * mult,
			11,
			0.02,
			0.55,
			Vector3.new(0.55, 0.35, 0.55),
			Vector3.new(0.5, 0.2, 0.4)
		)
	elseif kind == "PhaseShift" then
		shaker:ShakeOnce(
			3.2 * mult,
			13,
			0.03,
			0.72,
			Vector3.new(0.60, 0.35, 0.60),
			Vector3.new(0.65, 0.2, 0.55)
		)
	elseif kind == "Death" then
		shaker:ShakeOnce(
			3.8 * mult,
			9.5,
			0.04,
			0.95,
			Vector3.new(0.75, 0.40, 0.75),
			Vector3.new(0.75, 0.25, 0.65)
		)
	elseif kind == "Slam" then
		shaker:ShakeOnce(
			2.2 * mult,
			10,
			0.01,
			0.42,
			Vector3.new(0.48, 0.28, 0.48),
			Vector3.new(0.35, 0.1, 0.35)
		)
	elseif kind == "Charge" then
		shaker:ShakeOnce(
			1.65 * mult,
			12,
			0.02,
			0.36,
			Vector3.new(0.42, 0.18, 0.42),
			Vector3.new(0.25, 0.15, 0.25)
		)
	elseif kind == "Rain" then
		shaker:ShakeOnce(
			0.85 * mult,
			8.5,
			0.01,
			0.22,
			Vector3.new(0.28, 0.18, 0.28),
			Vector3.new(0.15, 0.1, 0.15)
		)
	else
		TopDownCamera.AddShake(0.6)
	end
end

function TopDownCamera.GetAimPosition(): Vector3
	return currentAimWorldPos
end

function TopDownCamera.GetDashCooldownAlpha(): number
	local elapsed = os.clock() - lastDashTime
	return math.clamp(elapsed / GameConfig.DASH_COOLDOWN, 0, 1)
end

local function tryDash()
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
	shaker:ShakeOnce(
		0.75 * shakeScale(),
		8.0,
		0.01,
		0.18,
		Vector3.new(0.25, 0.1, 0.25),
		Vector3.new(0.08, 0.04, 0.08)
	)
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
			tryDash()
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
		currentAimWorldPos = computeAimPoint(hrp)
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
		if toAim.Magnitude > 0.1 then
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

		-- Smooth EZ-Camera-Shake offset layered cleanly on top of top-down & FOV=9 2D views
		local shakeCF = shaker:Update(dt)
		activeCam.CFrame = CFrame.lookAt(currentCamPos, currentLookPos) * shakeCF
	end)
end

return table.freeze(TopDownCamera)
