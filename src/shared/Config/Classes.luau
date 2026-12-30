--!strict

export type ClassStatModifiers = {
	DamageMult: number,
	FireRateMult: number,
	ReloadSpeedMult: number,
	CritChanceBonus: number,
	TurretDamageMult: number,
	MaxTurrets: number,
	CooldownMult: number,
	MaxHealthBonus: number,
	MarkedTargetTurretBonus: number,
}

export type ClassDef = {
	Id: string,
	DisplayName: string,
	Kind: "Base" | "Hybrid",
	Components: { string }?,
	PassiveDescription: string,
	ActiveSkillName: string,
	ActiveSkillDescription: string,
	Stats: ClassStatModifiers,
}

local Classes: { [string]: ClassDef } = {
	Marksman = table.freeze({
		Id = "Marksman",
		DisplayName = "Marksman",
		Kind = "Base",
		Components = nil,
		PassiveDescription = "Higher weapon damage, faster reloads and increased critical chance.",
		ActiveSkillName = "Focused Volley",
		ActiveSkillDescription = "Temporarily boost fire rate and critical chance.",
		Stats = table.freeze({
			DamageMult = 1.22,
			FireRateMult = 1.08,
			ReloadSpeedMult = 1.25,
			CritChanceBonus = 0.12,
			TurretDamageMult = 1.0,
			MaxTurrets = 1,
			CooldownMult = 1.0,
			MaxHealthBonus = 0,
			MarkedTargetTurretBonus = 0,
		}),
	}),
	Engineer = table.freeze({
		Id = "Engineer",
		DisplayName = "Engineer",
		Kind = "Base",
		Components = nil,
		PassiveDescription = "Deploy more turrets with higher damage and shorter cooldowns.",
		ActiveSkillName = "Overclock Turret",
		ActiveSkillDescription = "Deploy a sentry or temporarily increase the fire rate of all your sentries.",
		Stats = table.freeze({
			DamageMult = 1.0,
			FireRateMult = 1.0,
			ReloadSpeedMult = 1.0,
			CritChanceBonus = 0,
			TurretDamageMult = 1.4,
			MaxTurrets = 3,
			CooldownMult = 0.85,
			MaxHealthBonus = 20,
			MarkedTargetTurretBonus = 0,
		}),
	}),
	MechGunner = table.freeze({
		Id = "MechGunner",
		DisplayName = "Mech Gunner",
		Kind = "Hybrid",
		Components = table.freeze({ "Marksman", "Engineer" }),
		PassiveDescription = "Mark enemies with gunfire. Your turrets deal 35% more damage to marked targets.",
		ActiveSkillName = "Synced Barrage",
		ActiveSkillDescription = "Increase fire rate for you and your turrets against marked targets.",
		Stats = table.freeze({
			DamageMult = 1.08,
			FireRateMult = 1.04,
			ReloadSpeedMult = 1.12,
			CritChanceBonus = 0.05,
			TurretDamageMult = 1.18,
			MaxTurrets = 2,
			CooldownMult = 0.92,
			MaxHealthBonus = 10,
			MarkedTargetTurretBonus = 0.35,
		}),
	}),
}

return table.freeze(Classes)
