--!strict

export type ClassStatModifiers = {
	DamageMult: number,
	FireRateMult: number,
	ReloadSpeedMult: number,
	TurretDamageMult: number,
	CooldownMult: number,
	MaxHealthBonus: number,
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
		PassiveDescription = "Tăng độ chính xác, tốc độ nạp đạn và sát thương vũ khí tầm xa.",
		ActiveSkillName = "Focused Volley",
		ActiveSkillDescription = "Tăng mạnh tốc độ bắn và tỉ lệ chí mạng trong thời gian ngắn.",
		Stats = table.freeze({
			DamageMult = 1.15,
			FireRateMult = 1.05,
			ReloadSpeedMult = 1.2,
			TurretDamageMult = 1.0,
			CooldownMult = 1.0,
			MaxHealthBonus = 0,
		}),
	}),
	Engineer = table.freeze({
		Id = "Engineer",
		DisplayName = "Engineer",
		Kind = "Base",
		Components = nil,
		PassiveDescription = "Cường hóa sát thương Turret và giảm thời gian hồi chiêu kỹ năng.",
		ActiveSkillName = "Overclock Turret",
		ActiveSkillDescription = "Triệu hồi hoặc ép xung Sentry Turret bắn nhanh hơn.",
		Stats = table.freeze({
			DamageMult = 1.0,
			FireRateMult = 1.0,
			ReloadSpeedMult = 1.0,
			TurretDamageMult = 1.35,
			CooldownMult = 0.85,
			MaxHealthBonus = 20,
		}),
	}),
	MechGunner = table.freeze({
		Id = "MechGunner",
		DisplayName = "Mech Gunner",
		Kind = "Hybrid",
		Components = table.freeze({ "Marksman", "Engineer" }),
		PassiveDescription = "Đạn bắn trúng đánh dấu mục tiêu để Sentry Turret ưu tiên xả hỏa lực.",
		ActiveSkillName = "Synced Barrage",
		ActiveSkillDescription = "Cả người chơi và Turret cùng tăng tốc bắn và dồn vào mục tiêu bị đánh dấu.",
		Stats = table.freeze({
			DamageMult = 1.18,
			FireRateMult = 1.1,
			ReloadSpeedMult = 1.15,
			TurretDamageMult = 1.3,
			CooldownMult = 0.9,
			MaxHealthBonus = 15,
		}),
	}),
}

return table.freeze(Classes)
