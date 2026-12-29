--!strict

export type EnemyDef = {
	Id: string,
	DisplayName: string,
	MaxHealth: number,
	WalkSpeed: number, -- studs per second
	Damage: number,
	RewardCurrency: number,
	IsBoss: boolean,
}

local Enemies: { [string]: EnemyDef } = {
	Walker = table.freeze({
		Id = "Walker",
		DisplayName = "Walker",
		MaxHealth = 80,
		WalkSpeed = 10,
		Damage = 10,
		RewardCurrency = 10,
		IsBoss = false,
	}),
	Runner = table.freeze({
		Id = "Runner",
		DisplayName = "Runner",
		MaxHealth = 45,
		WalkSpeed = 17,
		Damage = 8,
		RewardCurrency = 14,
		IsBoss = false,
	}),
	Brute = table.freeze({
		Id = "Brute",
		DisplayName = "Brute",
		MaxHealth = 320,
		WalkSpeed = 7.5,
		Damage = 24,
		RewardCurrency = 35,
		IsBoss = false,
	}),
	CrimsonWarden = table.freeze({
		Id = "CrimsonWarden",
		DisplayName = "Crimson Warden",
		MaxHealth = 3500,
		WalkSpeed = 9,
		Damage = 40,
		RewardCurrency = 250,
		IsBoss = true,
	}),
}

return table.freeze(Enemies)
