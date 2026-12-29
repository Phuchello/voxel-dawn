--!strict

export type EnemyDef = {
	Id: string,
	DisplayName: string,
	MaxHealth: number,
	WalkSpeed: number, -- studs per second
	Damage: number,
	RewardCurrency: number,
	IsBoss: boolean,
	Scale: number,
	BodyColor: Color3,
	AccentColor: Color3,
	EyeColor: Color3,
}

local Enemies: { [string]: EnemyDef } = {
	Walker = table.freeze({
		Id = "Walker",
		DisplayName = "Walker",
		MaxHealth = 80,
		WalkSpeed = 7.5,
		Damage = 10,
		RewardCurrency = 12,
		IsBoss = false,
		Scale = 1.0,
		BodyColor = Color3.fromRGB(92, 128, 86),
		AccentColor = Color3.fromRGB(64, 72, 84),
		EyeColor = Color3.fromRGB(255, 64, 64),
	}),
	Runner = table.freeze({
		Id = "Runner",
		DisplayName = "Runner",
		MaxHealth = 48,
		WalkSpeed = 12.5,
		Damage = 8,
		RewardCurrency = 18,
		IsBoss = false,
		Scale = 0.88,
		BodyColor = Color3.fromRGB(130, 82, 92),
		AccentColor = Color3.fromRGB(58, 48, 60),
		EyeColor = Color3.fromRGB(255, 196, 60),
	}),
	Brute = table.freeze({
		Id = "Brute",
		DisplayName = "Brute",
		MaxHealth = 320,
		WalkSpeed = 6.0,
		Damage = 24,
		RewardCurrency = 40,
		IsBoss = false,
		Scale = 1.45,
		BodyColor = Color3.fromRGB(72, 90, 74),
		AccentColor = Color3.fromRGB(45, 50, 58),
		EyeColor = Color3.fromRGB(255, 70, 50),
	}),
	CrimsonWarden = table.freeze({
		Id = "CrimsonWarden",
		DisplayName = "Crimson Warden",
		MaxHealth = 3500,
		WalkSpeed = 8.0,
		Damage = 40,
		RewardCurrency = 250,
		IsBoss = true,
		Scale = 2.2,
		BodyColor = Color3.fromRGB(128, 28, 42),
		AccentColor = Color3.fromRGB(36, 20, 28),
		EyeColor = Color3.fromRGB(255, 225, 110),
	}),
}

return table.freeze(Enemies)
