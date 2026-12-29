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
		PassiveDescription = "Sát thương vũ khí cá nhân, tốc độ nạp đạn và tỉ lệ chí mạng cao nhất.",
		ActiveSkillName = "Focused Volley",
		ActiveSkillDescription = "Tăng mạnh tốc độ bắn và tỉ lệ chí mạng trong thời gian ngắn.",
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
		PassiveDescription = "Số lượng và sát thương Turret cao nhất, giảm hồi chiêu phòng thủ.",
		ActiveSkillName = "Overclock Turret",
		ActiveSkillDescription = "Triệu hồi hoặc ép xung toàn bộ Sentry Turret bắn nhanh hơn.",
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
		PassiveDescription = "Chỉ số nền cân bằng; đạn trúng đánh dấu mục tiêu giúp Turret gây thêm 35% sát thương.",
		ActiveSkillName = "Synced Barrage",
		ActiveSkillDescription = "Cả người chơi và Turret cùng tăng tốc bắn dồn vào mục tiêu bị đánh dấu.",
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
