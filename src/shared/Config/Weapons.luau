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
}

local Weapons: { [string]: WeaponDef } = {
	VoxelRifle = table.freeze({
		Id = "VoxelRifle",
		DisplayName = "Voxel Rifle",
		Damage = 22,
		FireRate = 8,
		MagazineSize = 30,
		ReloadTime = 1.4,
		Pellets = 1,
		SpreadDeg = 1.5,
		Range = 180,
	}),
	PixelShotgun = table.freeze({
		Id = "PixelShotgun",
		DisplayName = "Pixel Shotgun",
		Damage = 14,
		FireRate = 1.6,
		MagazineSize = 6,
		ReloadTime = 1.9,
		Pellets = 6,
		SpreadDeg = 7.5,
		Range = 65,
	}),
}

return table.freeze(Weapons)
