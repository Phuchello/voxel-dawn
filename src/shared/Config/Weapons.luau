--!strict

export type WeaponDef = {
	Id: string,
	DisplayName: string,
	Damage: number,
	FireRate: number, -- shots per second
	MagazineSize: number,
	ReloadTime: number, -- seconds
	Pellets: number,
	SpreadDeg: number,
	Range: number, -- studs
	CritChance: number, -- 0..1
	CritMultiplier: number,
	CameraShake: number,
	TracerColor: Color3,
}

local Weapons: { [string]: WeaponDef } = {
	VoxelRifle = table.freeze({
		Id = "VoxelRifle",
		DisplayName = "Voxel Rifle",
		Damage = 22,
		FireRate = 8, -- 176 DPS theoretical
		MagazineSize = 30,
		ReloadTime = 1.35,
		Pellets = 1,
		SpreadDeg = 1.8,
		Range = 120,
		CritChance = 0.18,
		CritMultiplier = 1.75,
		CameraShake = 0.35,
		TracerColor = Color3.fromRGB(255, 224, 90),
	}),
	PixelShotgun = table.freeze({
		Id = "PixelShotgun",
		DisplayName = "Pixel Shotgun",
		Damage = 19, -- 19 * 6 = 114/shot, 182.4 DPS close range
		FireRate = 1.6,
		MagazineSize = 6,
		ReloadTime = 1.8,
		Pellets = 6,
		SpreadDeg = 9.0,
		Range = 55,
		CritChance = 0.15,
		CritMultiplier = 1.6,
		CameraShake = 0.85,
		TracerColor = Color3.fromRGB(255, 175, 70),
	}),
}

return table.freeze(Weapons)
