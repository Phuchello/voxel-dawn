--!strict

export type FateboundTier = {
	RequiredPieces: number,
	Description: string,
	-- Data-driven effect fields (nil when not applicable to a specific Fatebound)
	ExtraProjectiles: number?,
	DamageMultiplier: number?,
	PierceCount: number?,
	EchoChance: number?,
	Radius: number?,
	Knockback: number?,
	LifestealRatio: number?,
	OverhealShieldCap: number?,
}

export type FateboundDef = {
	Id: string,
	DisplayName: string,
	Summary: string,
	EnabledInDemo: boolean,
	Tier2: FateboundTier,
	Tier3: FateboundTier,
}

local Fatebounds: { [string]: FateboundDef } = {
	Split = table.freeze({
		Id = "Split",
		DisplayName = "Split Shot",
		Summary = "Tách tia đạn khi trúng mục tiêu (tia phụ không tự tách lại).",
		EnabledInDemo = true,
		Tier2 = table.freeze({
			RequiredPieces = 2,
			Description = "Đạn trúng tách thành 2 tia phụ gây 45% sát thương.",
			ExtraProjectiles = 2,
			DamageMultiplier = 0.45,
			PierceCount = 0,
		}),
		Tier3 = table.freeze({
			RequiredPieces = 3,
			Description = "Đạn trúng tách thành 2 tia phụ gây 75% sát thương và xuyên 1 mục tiêu.",
			ExtraProjectiles = 2,
			DamageMultiplier = 0.75,
			PierceCount = 1,
		}),
	}),
	Blast = table.freeze({
		Id = "Blast",
		DisplayName = "Blast",
		Summary = "Tạo vụ nổ lan khi kết liễu quái hoặc trúng chí mạng.",
		EnabledInDemo = true,
		Tier2 = table.freeze({
			RequiredPieces = 2,
			Description = "Nổ bán kính 8 studs gây 60% sát thương đòn đánh.",
			Radius = 8,
			DamageMultiplier = 0.6,
			Knockback = 0,
		}),
		Tier3 = table.freeze({
			RequiredPieces = 3,
			Description = "Nổ bán kính 12 studs gây 95% sát thương và đẩy lùi nhẹ.",
			Radius = 12,
			DamageMultiplier = 0.95,
			Knockback = 10,
		}),
	}),
	Twinfire = table.freeze({
		Id = "Twinfire",
		DisplayName = "Twinfire",
		Summary = "Cơ hội bắn thêm một phát miễn phí ngay sau phát bắn gốc.",
		EnabledInDemo = false,
		Tier2 = table.freeze({
			RequiredPieces = 2,
			Description = "25% cơ hội bắn thêm 1 phát echo (80% sát thương).",
			EchoChance = 0.25,
			DamageMultiplier = 0.8,
		}),
		Tier3 = table.freeze({
			RequiredPieces = 3,
			Description = "50% cơ hội bắn thêm 1 phát echo (100% sát thương).",
			EchoChance = 0.5,
			DamageMultiplier = 1.0,
		}),
	}),
	Vampiric = table.freeze({
		Id = "Vampiric",
		DisplayName = "Vampiric",
		Summary = "Hồi phục máu dựa trên sát thương gây ra.",
		EnabledInDemo = false,
		Tier2 = table.freeze({
			RequiredPieces = 2,
			Description = "Hút 4% sát thương gây ra thành máu.",
			LifestealRatio = 0.04,
			OverhealShieldCap = 0,
		}),
		Tier3 = table.freeze({
			RequiredPieces = 3,
			Description = "Hút 8% sát thương và chuyển phần dư thành khiên tạm tối đa 30.",
			LifestealRatio = 0.08,
			OverhealShieldCap = 30,
		}),
	}),
}

return table.freeze(Fatebounds)
