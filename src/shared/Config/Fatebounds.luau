--!strict

export type FateboundTier = {
	RequiredPieces: number,
	Description: string,
	-- Data-driven effect fields (nil when not applicable to a specific Fatebound)
	ExtraProjectiles: number?,
	SplitAngle: number?,
	SplitRange: number?,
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
		Summary = "Hits split into secondary shots that cannot split again.",
		EnabledInDemo = true,
		Tier2 = table.freeze({
			RequiredPieces = 2,
			Description = "Split into two shots that each deal 45% damage.",
			ExtraProjectiles = 2,
			SplitAngle = 25,
			SplitRange = 32,
			DamageMultiplier = 0.45,
			PierceCount = 0,
		}),
		Tier3 = table.freeze({
			RequiredPieces = 3,
			Description = "Split into two shots that each deal 75% damage and pierce one target.",
			ExtraProjectiles = 2,
			SplitAngle = 25,
			SplitRange = 32,
			DamageMultiplier = 0.75,
			PierceCount = 1,
		}),
	}),
	Blast = table.freeze({
		Id = "Blast",
		DisplayName = "Blast",
		Summary = "Kills and critical hits trigger an explosion.",
		EnabledInDemo = true,
		Tier2 = table.freeze({
			RequiredPieces = 2,
			Description = "Blast enemies within 8 studs for 60% of the original hit.",
			Radius = 8,
			DamageMultiplier = 0.6,
			Knockback = 0,
		}),
		Tier3 = table.freeze({
			RequiredPieces = 3,
			Description = "Blast enemies within 12 studs for 95% damage and knock them back slightly.",
			Radius = 12,
			DamageMultiplier = 0.95,
			Knockback = 10,
		}),
	}),
	Twinfire = table.freeze({
		Id = "Twinfire",
		DisplayName = "Twinfire",
		Summary = "Shots can trigger a free follow-up shot.",
		EnabledInDemo = false,
		Tier2 = table.freeze({
			RequiredPieces = 2,
			Description = "25% chance to fire an extra shot for 80% damage.",
			EchoChance = 0.25,
			DamageMultiplier = 0.8,
		}),
		Tier3 = table.freeze({
			RequiredPieces = 3,
			Description = "50% chance to fire an extra shot for full damage.",
			EchoChance = 0.5,
			DamageMultiplier = 1.0,
		}),
	}),
	Vampiric = table.freeze({
		Id = "Vampiric",
		DisplayName = "Vampiric",
		Summary = "Heal for a portion of the damage you deal.",
		EnabledInDemo = false,
		Tier2 = table.freeze({
			RequiredPieces = 2,
			Description = "Recover 4% of damage dealt as health.",
			LifestealRatio = 0.04,
			OverhealShieldCap = 0,
		}),
		Tier3 = table.freeze({
			RequiredPieces = 3,
			Description = "Recover 8% of damage dealt as health. Excess healing grants up to 30 temporary shield points.",
			LifestealRatio = 0.08,
			OverhealShieldCap = 30,
		}),
	}),
}

return table.freeze(Fatebounds)
