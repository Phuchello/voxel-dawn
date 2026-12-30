--!strict

-- First playtest values. Prices are indexed by the level being purchased.
local prices: { [string]: { number } } = {
	HP = table.freeze({ 40, 65, 90, 115, 140 }),
	Damage = table.freeze({ 50, 80, 110, 140, 170 }),
	Boost = table.freeze({ 30, 60, 90 }),
}
local Upgrades = {
	HealthPerLevel = 20,
	DamagePercent = 15,
	BoostPercent = 20,
	BuyInterval = 0.2,
}

function Upgrades.NextPrice(id: string, level: number): number?
	local costs = prices[id]
	return if costs then costs[level + 1] else nil
end

function Upgrades.Damage(base: number, level: number, critMultiplier: number): number
	return math.floor(base * (100 + level * Upgrades.DamagePercent) * critMultiplier / 100 + 0.5)
end

function Upgrades.KillReward(reward: number, level: number, combo: number): number
	-- Enemy reward already includes the current wave modifier. Keep combo flat.
	local boosted = math.floor(reward * (100 + level * Upgrades.BoostPercent) / 100 + 0.5)
	return boosted + math.clamp(combo - 1, 0, 10)
end

return table.freeze(Upgrades)
