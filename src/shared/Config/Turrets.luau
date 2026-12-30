--!strict
-- B3 playtest values. The server never reads prices or stats from a request.
return table.freeze({
	Cost = 80,
	BuildCooldown = 6,
	BuildReach = 18,
	Footprint = 4,
	Range = 24,
	Damage = 18,
	ShotInterval = 0.5,
	ScanInterval = 0.1,
})
