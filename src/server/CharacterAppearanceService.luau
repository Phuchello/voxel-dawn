--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VoxelAssetRegistry = require(ReplicatedStorage.Shared.Assets.VoxelAssetRegistry)

local HeroMotionRig = require(script.Parent.HeroMotionRig)

local CharacterAppearanceService = {}

local HERO_RIG_NAME = "VoxelDawnHeroRig"
local GUN_MODEL_NAME = "VoxelDawnEquippedGun"

local playerClasses: { [Player]: string } = {}

local function hideDefaultInstance(inst: Instance)
	if inst:IsA("BasePart") then
		-- Keep HumanoidRootPart invisible & physical; hide all avatar mesh/body parts
		inst.Transparency = 1
		inst.CastShadow = false
	elseif inst:IsA("Decal") then
		inst.Transparency = 1
	elseif
		inst:IsA("Accessory")
		or inst:IsA("CharacterMesh")
		or inst:IsA("Shirt")
		or inst:IsA("Pants")
		or inst:IsA("ShirtGraphic")
	then
		inst:Destroy()
	end
end

local function stripDefaultAvatar(character: Model)
	for _, desc in ipairs(character:GetDescendants()) do
		if desc:FindFirstAncestor(HERO_RIG_NAME) or desc:FindFirstAncestor(GUN_MODEL_NAME) then
			continue
		end
		if desc.Name == HERO_RIG_NAME or desc.Name == GUN_MODEL_NAME then
			continue
		end
		hideDefaultInstance(desc)
	end
end

local function applyHeroRig(player: Player, character: Model)
	if player.Character ~= character or not character.Parent or not playerClasses[player] then
		return
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return
	end

	local height = HeroMotionRig.RootHeight(character, hrp)
	if not height then
		return
	end
	local classId = playerClasses[player]
	stripDefaultAvatar(character)

	local existing = character:FindFirstChild(HERO_RIG_NAME)
	if existing then
		existing:Destroy()
	end

	local assetId = VoxelAssetRegistry.GetAssetIdForClass(classId)
	local rig = VoxelAssetRegistry.CloneModel(assetId)
	rig.Name = HERO_RIG_NAME

	local rigRoot = rig.PrimaryPart or rig:FindFirstChild("Root")
	if not rigRoot or not rigRoot:IsA("BasePart") then
		rig:Destroy()
		return
	end

	-- Ensure all parts in the visual hero rig are massless & non-colliding
	for _, desc in ipairs(rig:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = false
			desc.CanCollide = false
			desc.CanQuery = false
			desc.CanTouch = false
			desc.Massless = true
		end
	end

	local offset = HeroMotionRig.GroundOffset(rig, height)
	HeroMotionRig.Configure(rig)
	rig:PivotTo(hrp.CFrame * CFrame.new(0, offset, 0))
	rig.Parent = character

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hrp
	weld.Part1 = rigRoot
	weld.Parent = rigRoot
end

local function onPlayerAdded(player: Player)
	playerClasses[player] = playerClasses[player] or "Marksman"

	local function onCharacterAdded(character: Model)
		-- Catch late-loading default Roblox avatar accessories and hide them immediately
		character.ChildAdded:Connect(function(child: Instance)
			if child.Name == HERO_RIG_NAME or child.Name == GUN_MODEL_NAME then
				return
			end
			task.defer(function()
				if child.Parent == character then
					-- Reuse this listener for late rig inputs. No yielding across respawns.
					if
						(
							child:IsA("Humanoid")
							or child.Name == "HumanoidRootPart"
							or child.Name == "Left Leg"
						) and not character:FindFirstChild(HERO_RIG_NAME)
					then
						applyHeroRig(player, character)
					end
					hideDefaultInstance(child)
					for _, desc in ipairs(child:GetDescendants()) do
						hideDefaultInstance(desc)
					end
				end
			end)
		end)

		task.defer(function()
			if not character:FindFirstChild(HERO_RIG_NAME) then
				applyHeroRig(player, character)
			end
		end)
	end

	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

function CharacterAppearanceService.Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		playerClasses[player] = nil
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end
end

function CharacterAppearanceService.ResetPlayerClass(player: Player)
	playerClasses[player] = "Marksman"
end

function CharacterAppearanceService.SetPlayerClass(player: Player, classId: string)
	playerClasses[player] = classId
	if player.Character then
		applyHeroRig(player, player.Character)
	end
end

function CharacterAppearanceService.GetWeaponMount(character: Model): BasePart?
	local rig = character:FindFirstChild(HERO_RIG_NAME)
	if rig then
		local mount = rig:FindFirstChild("WeaponMount", true)
		if mount and mount:IsA("BasePart") then
			return mount
		end
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	return nil
end

return table.freeze(CharacterAppearanceService)
