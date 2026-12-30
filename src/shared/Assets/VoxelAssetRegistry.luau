--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EnemiesConfig = require(ReplicatedStorage.Shared.Config.Enemies)

export type AssetCategory = "Heroes" | "Weapons" | "Enemies" | "Turrets" | "Environment"

local VoxelAssetRegistry = {}

local ROOT_FOLDER_NAME = "Assets"
local CATEGORIES: { AssetCategory } = {
	"Heroes",
	"Weapons",
	"Enemies",
	"Turrets",
	"Environment",
}

local ASSET_CATEGORIES: { [string]: AssetCategory } = table.freeze({
	hero_marksman = "Heroes",
	hero_engineer = "Heroes",
	hero_mech_gunner = "Heroes",
	wpn_voxel_rifle = "Weapons",
	wpn_pixel_shotgun = "Weapons",
	mob_walker = "Enemies",
	mob_runner = "Enemies",
	mob_brute = "Enemies",
	mob_boss_crimson_warden = "Enemies",
	turret_sentry = "Turrets",
	env_prop_crate = "Environment",
})

local CLASS_ASSET_IDS: { [string]: string } = table.freeze({
	Marksman = "hero_marksman",
	Engineer = "hero_engineer",
	MechGunner = "hero_mech_gunner",
})

local WEAPON_ASSET_IDS: { [string]: string } = table.freeze({
	VoxelRifle = "wpn_voxel_rifle",
	PixelShotgun = "wpn_pixel_shotgun",
})

local ENEMY_ASSET_IDS: { [string]: string } = table.freeze({
	Walker = "mob_walker",
	Runner = "mob_runner",
	Brute = "mob_brute",
	CrimsonWarden = "mob_boss_crimson_warden",
})

local function makePart(
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	anchored: boolean,
	canQuery: boolean,
	parent: Instance
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.Anchored = anchored
	part.CanCollide = false
	part.CanQuery = canQuery
	part.CanTouch = false
	part.Massless = not anchored
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function weldPart(part0: BasePart, part1: BasePart)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = part0
	weld.Part1 = part1
	weld.Parent = part1
end

local function ensurePrimaryPart(model: Model): BasePart?
	if model.PrimaryPart then
		return model.PrimaryPart
	end
	local root = model:FindFirstChild("Root") or model:FindFirstChild("Body")
	if root and root:IsA("BasePart") then
		model.PrimaryPart = root
		return root
	end
	local first = model:FindFirstChildWhichIsA("BasePart", true)
	if first then
		model.PrimaryPart = first
		return first
	end
	return nil
end

local function buildHeroFallback(assetId: string): Model
	local model = Instance.new("Model")
	model.Name = assetId

	local coatColor = Color3.fromRGB(48, 72, 108)
	local trimColor = Color3.fromRGB(82, 208, 255)
	local accentColor = Color3.fromRGB(220, 88, 72)

	if assetId == "hero_engineer" then
		coatColor = Color3.fromRGB(72, 78, 92)
		trimColor = Color3.fromRGB(255, 198, 72)
		accentColor = Color3.fromRGB(240, 168, 52)
	elseif assetId == "hero_mech_gunner" then
		coatColor = Color3.fromRGB(64, 58, 94)
		trimColor = Color3.fromRGB(168, 128, 255)
		accentColor = Color3.fromRGB(255, 118, 92)
	end

	local skinColor = Color3.fromRGB(238, 206, 178)
	local pantColor = Color3.fromRGB(38, 42, 54)

	-- Root / Torso (front faces -Z)
	local root = makePart(
		"Root",
		Vector3.new(1.9, 2.0, 1.1),
		coatColor,
		Enum.Material.SmoothPlastic,
		false,
		false,
		model
	)
	root.CFrame = CFrame.new(0, 0, 0)
	model.PrimaryPart = root

	local function addPiece(
		name: string,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		material: Enum.Material
	): Part
		local p = makePart(name, size, color, material, false, false, model)
		p.CFrame = root.CFrame * offset
		weldPart(root, p)
		return p
	end

	-- Blocky voxel head + glowing tactical visor
	addPiece(
		"Head",
		Vector3.new(1.65, 1.55, 1.55),
		CFrame.new(0, 1.82, 0),
		skinColor,
		Enum.Material.SmoothPlastic
	)
	addPiece(
		"Visor",
		Vector3.new(1.45, 0.36, 0.22),
		CFrame.new(0, 1.92, -0.78),
		trimColor,
		Enum.Material.Neon
	)

	-- Class-distinct silhouette read from top-down angle
	if assetId == "hero_marksman" then
		addPiece(
			"Hood",
			Vector3.new(1.85, 0.6, 1.75),
			CFrame.new(0, 2.52, 0.08),
			Color3.fromRGB(34, 48, 72),
			Enum.Material.SmoothPlastic
		)
		addPiece(
			"Scarf",
			Vector3.new(2.05, 0.42, 1.35),
			CFrame.new(0, 1.02, 0.1),
			accentColor,
			Enum.Material.SmoothPlastic
		)
		addPiece(
			"CapeTail",
			Vector3.new(1.3, 1.4, 0.24),
			CFrame.new(0, 0.25, 0.72) * CFrame.Angles(math.rad(-14), 0, 0),
			accentColor,
			Enum.Material.SmoothPlastic
		)
	elseif assetId == "hero_engineer" then
		addPiece(
			"HardHat",
			Vector3.new(1.86, 0.55, 1.86),
			CFrame.new(0, 2.58, 0),
			accentColor,
			Enum.Material.SmoothPlastic
		)
		addPiece(
			"Backpack",
			Vector3.new(1.45, 1.45, 0.75),
			CFrame.new(0, 0.15, 0.88),
			Color3.fromRGB(92, 98, 112),
			Enum.Material.Metal
		)
		addPiece(
			"PackCore",
			Vector3.new(0.65, 0.65, 0.2),
			CFrame.new(0, 0.2, 1.28),
			trimColor,
			Enum.Material.Neon
		)
	else
		addPiece(
			"Helmet",
			Vector3.new(1.9, 0.65, 1.85),
			CFrame.new(0, 2.52, 0),
			Color3.fromRGB(48, 44, 72),
			Enum.Material.Metal
		)
		addPiece(
			"ShoulderL",
			Vector3.new(1.0, 0.85, 1.35),
			CFrame.new(-1.35, 0.75, 0),
			accentColor,
			Enum.Material.Metal
		)
		addPiece(
			"ShoulderR",
			Vector3.new(1.0, 0.85, 1.35),
			CFrame.new(1.35, 0.75, 0),
			accentColor,
			Enum.Material.Metal
		)
		addPiece(
			"ChestCore",
			Vector3.new(0.7, 0.7, 0.18),
			CFrame.new(0, 0.2, -0.58),
			trimColor,
			Enum.Material.Neon
		)
	end

	-- Voxel arms (right arm extends forward slightly to hold weapon cleanly)
	addPiece(
		"ArmL",
		Vector3.new(0.72, 1.45, 0.72),
		CFrame.new(-1.32, 0.05, -0.15),
		coatColor,
		Enum.Material.SmoothPlastic
	)
	addPiece(
		"ArmR",
		Vector3.new(0.72, 0.72, 1.45),
		CFrame.new(1.32, 0.15, -0.55),
		coatColor,
		Enum.Material.SmoothPlastic
	)

	-- Voxel legs + boots
	addPiece(
		"LegL",
		Vector3.new(0.78, 1.45, 0.82),
		CFrame.new(-0.5, -1.7, 0),
		pantColor,
		Enum.Material.SmoothPlastic
	)
	addPiece(
		"LegR",
		Vector3.new(0.78, 1.45, 0.82),
		CFrame.new(0.5, -1.7, 0),
		pantColor,
		Enum.Material.SmoothPlastic
	)
	addPiece(
		"BootL",
		Vector3.new(0.82, 0.4, 1.0),
		CFrame.new(-0.5, -2.35, -0.08),
		Color3.fromRGB(24, 28, 36),
		Enum.Material.SmoothPlastic
	)
	addPiece(
		"BootR",
		Vector3.new(0.82, 0.4, 1.0),
		CFrame.new(0.5, -2.35, -0.08),
		Color3.fromRGB(24, 28, 36),
		Enum.Material.SmoothPlastic
	)

	-- Standard weapon mount (artist models should include a part named "WeaponMount" facing -Z)
	local mount = addPiece(
		"WeaponMount",
		Vector3.new(0.2, 0.2, 0.2),
		CFrame.new(1.32, 0.15, -1.45),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic
	)
	mount.Transparency = 1
	mount.CastShadow = false

	return model
end

local function buildWeaponFallback(assetId: string): Model
	local model = Instance.new("Model")
	model.Name = assetId

	local isShotgun = assetId == "wpn_pixel_shotgun"
	local bodySize = if isShotgun
		then Vector3.new(0.54, 0.62, 2.2)
		else Vector3.new(0.42, 0.54, 2.75)
	local bodyColor = if isShotgun then Color3.fromRGB(142, 74, 48) else Color3.fromRGB(48, 56, 72)
	local accentColor = if isShotgun
		then Color3.fromRGB(255, 168, 72)
		else Color3.fromRGB(88, 206, 255)

	local body =
		makePart("Body", bodySize, bodyColor, Enum.Material.SmoothPlastic, false, false, model)
	body.CFrame = CFrame.new(0, 0, 0)
	model.PrimaryPart = body

	local function addPiece(
		name: string,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		material: Enum.Material
	): Part
		local p = makePart(name, size, color, material, false, false, model)
		p.CFrame = body.CFrame * offset
		weldPart(body, p)
		return p
	end

	-- Barrel & neon accent strip
	addPiece(
		"Barrel",
		Vector3.new(bodySize.X * 0.62, bodySize.Y * 0.52, if isShotgun then 1.05 else 1.2),
		CFrame.new(0, 0.08, -bodySize.Z * 0.5 - 0.35),
		Color3.fromRGB(32, 36, 46),
		Enum.Material.Metal
	)
	addPiece(
		"Accent",
		Vector3.new(bodySize.X + 0.06, 0.16, bodySize.Z * 0.58),
		CFrame.new(0, 0.14, -0.15),
		accentColor,
		Enum.Material.Neon
	)
	addPiece(
		"Stock",
		Vector3.new(bodySize.X * 0.72, bodySize.Y * 0.72, 0.72),
		CFrame.new(0, -0.05, bodySize.Z * 0.5 + 0.25),
		Color3.fromRGB(72, 52, 38),
		Enum.Material.Wood
	)
	if not isShotgun then
		addPiece(
			"Magazine",
			Vector3.new(0.24, 0.58, 0.38),
			CFrame.new(0, -0.45, -0.25),
			Color3.fromRGB(28, 32, 42),
			Enum.Material.Metal
		)
	end

	-- Standard muzzle point (artist models should include a part named "Muzzle")
	local muzzle = addPiece(
		"Muzzle",
		Vector3.new(0.2, 0.2, 0.2),
		CFrame.new(0, 0.08, -bodySize.Z * 0.5 - 0.98),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic
	)
	muzzle.Transparency = 1
	muzzle.CastShadow = false

	return model
end

local function buildEnemyFallback(assetId: string): Model
	local enemyKey = "Walker"
	for k, v in pairs(ENEMY_ASSET_IDS) do
		if v == assetId then
			enemyKey = k
			break
		end
	end

	local def = EnemiesConfig[enemyKey] or EnemiesConfig.Walker
	local s = def.Scale

	local model = Instance.new("Model")
	model.Name = assetId

	local root = makePart(
		"Root",
		Vector3.new(2.2 * s, 2.4 * s, 1.3 * s),
		def.AccentColor,
		Enum.Material.SmoothPlastic,
		true,
		true,
		model
	)
	root.CFrame = CFrame.new(0, 0, 0)
	root:SetAttribute("IsEye", false)
	model.PrimaryPart = root

	local function addPiece(
		name: string,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		material: Enum.Material,
		isEye: boolean
	)
		local p = makePart(name, size, color, material, true, true, model)
		p.CFrame = root.CFrame * offset
		p.CastShadow = not isEye
		p:SetAttribute("IsEye", isEye)
		p:SetAttribute("BaseOffset", offset)
	end

	addPiece(
		"Head",
		Vector3.new(1.9 * s, 1.9 * s, 1.9 * s),
		CFrame.new(0, 2.1 * s, 0),
		def.BodyColor,
		Enum.Material.SmoothPlastic,
		false
	)
	addPiece(
		"EyeL",
		Vector3.new(0.42 * s, 0.28 * s, 0.14 * s),
		CFrame.new(-0.42 * s, 2.2 * s, -0.95 * s),
		def.EyeColor,
		Enum.Material.Neon,
		true
	)
	addPiece(
		"EyeR",
		Vector3.new(0.42 * s, 0.28 * s, 0.14 * s),
		CFrame.new(0.42 * s, 2.2 * s, -0.95 * s),
		def.EyeColor,
		Enum.Material.Neon,
		true
	)
	addPiece(
		"ArmL",
		Vector3.new(0.75 * s, 0.75 * s, 2.0 * s),
		CFrame.new(-1.45 * s, 0.65 * s, -0.95 * s),
		def.BodyColor,
		Enum.Material.SmoothPlastic,
		false
	)
	addPiece(
		"ArmR",
		Vector3.new(0.75 * s, 0.75 * s, 2.0 * s),
		CFrame.new(1.45 * s, 0.65 * s, -0.95 * s),
		def.BodyColor,
		Enum.Material.SmoothPlastic,
		false
	)
	addPiece(
		"LegL",
		Vector3.new(0.82 * s, 1.45 * s, 0.9 * s),
		CFrame.new(-0.55 * s, -1.9 * s, 0),
		def.AccentColor,
		Enum.Material.SmoothPlastic,
		false
	)
	addPiece(
		"LegR",
		Vector3.new(0.82 * s, 1.45 * s, 0.9 * s),
		CFrame.new(0.55 * s, -1.9 * s, 0),
		def.AccentColor,
		Enum.Material.SmoothPlastic,
		false
	)

	return model
end

local function buildTurretFallback(): Model
	local model = Instance.new("Model")
	model.Name = "turret_sentry"

	local base = makePart(
		"Root",
		Vector3.new(2.2, 1.2, 2.2),
		Color3.fromRGB(52, 58, 72),
		Enum.Material.Metal,
		true,
		true,
		model
	)
	base.CFrame = CFrame.new(0, 0, 0)
	model.PrimaryPart = base

	local head = makePart(
		"Head",
		Vector3.new(1.5, 1.1, 1.8),
		Color3.fromRGB(76, 88, 112),
		Enum.Material.SmoothPlastic,
		true,
		false,
		model
	)
	head.CFrame = CFrame.new(0, 1.15, 0)
	local muzzle = makePart(
		"Muzzle",
		Vector3.new(0.25, 0.25, 0.25),
		Color3.fromRGB(92, 208, 255),
		Enum.Material.Neon,
		true,
		false,
		model
	)
	muzzle.CFrame = CFrame.new(0, 1.15, -1.3)
	return model
end

function VoxelAssetRegistry.EnsureFolders(): Folder
	local root = ReplicatedStorage:FindFirstChild(ROOT_FOLDER_NAME)
	if not root or not root:IsA("Folder") then
		root = Instance.new("Folder")
		root.Name = ROOT_FOLDER_NAME
		root.Parent = ReplicatedStorage
	end

	for _, category in ipairs(CATEGORIES) do
		local sub = root:FindFirstChild(category)
		if not sub or not sub:IsA("Folder") then
			sub = Instance.new("Folder")
			sub.Name = category
			sub.Parent = root
		end
	end

	-- Install bundled templates only in vacant slots. Studio imports retain priority.
	local kit = script.Parent:FindFirstChild("PlayerKit")
	if kit then
		for _, model in kit:GetChildren() do
			local category = ASSET_CATEGORIES[model.Name]
			local folder = category and root:FindFirstChild(category)
			if
				folder
				and model:IsA("Model")
				and model.PrimaryPart
				and not folder:FindFirstChild(model.Name)
			then
				model:Clone().Parent = folder
			end
		end
	end
	return root :: Folder
end

function VoxelAssetRegistry.GetAssetIdForClass(classId: string): string
	return CLASS_ASSET_IDS[classId] or "hero_marksman"
end

function VoxelAssetRegistry.GetAssetIdForWeapon(weaponId: string): string
	return WEAPON_ASSET_IDS[weaponId] or "wpn_voxel_rifle"
end

function VoxelAssetRegistry.GetAssetIdForEnemy(enemyId: string): string
	return ENEMY_ASSET_IDS[enemyId] or "mob_walker"
end

function VoxelAssetRegistry.CloneModel(assetId: string): Model
	local category = ASSET_CATEGORIES[assetId]
	local root = ReplicatedStorage:FindFirstChild(ROOT_FOLDER_NAME)
	if root and category then
		local folder = root:FindFirstChild(category)
		if folder then
			local artistAsset = folder:FindFirstChild(assetId)
			if artistAsset and artistAsset:IsA("Model") then
				local cloned = artistAsset:Clone()
				ensurePrimaryPart(cloned)
				return cloned
			end
		end
	end

	if category == "Heroes" then
		return buildHeroFallback(assetId)
	elseif category == "Weapons" then
		return buildWeaponFallback(assetId)
	elseif category == "Enemies" then
		return buildEnemyFallback(assetId)
	elseif category == "Turrets" then
		return buildTurretFallback()
	end

	-- Generic crate fallback
	local crate = Instance.new("Model")
	crate.Name = assetId
	local box = makePart(
		"Root",
		Vector3.new(4, 4, 4),
		Color3.fromRGB(118, 86, 56),
		Enum.Material.WoodPlanks,
		true,
		true,
		crate
	)
	crate.PrimaryPart = box
	return crate
end

return table.freeze(VoxelAssetRegistry)
