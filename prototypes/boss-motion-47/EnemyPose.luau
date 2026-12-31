--!strict
-- Extracted from PR #47 (250bffa). Offline preview only.
local Motion = { Pulse = require("../../src/shared/AnimationMotion").Pulse }
function Motion.EnemyPose(
	entityId: string,
	gait: number,
	clock: number,
	phase: number,
	hitAge: number,
	attackAge: number
): (number, number, number, number)
	if entityId == "dawn_beacon" then
		return 1, 1, 0, 0
	end
	local boss = entityId == "mob_boss_crimson_warden"
	local runner = entityId == "mob_runner"
	local speed = if boss then 5.2 elseif runner then 11.5 else 7.8
	local stride = math.sin(clock * speed + phase)
	local hop = math.abs(stride)
	local breath = math.sin(clock * 2.6 + phase) * (1 - gait)
	local weight = if boss then 0.4 else 1
	local sx = 1 - breath * 0.012 + (0.5 - hop) * 0.06 * gait * weight
	local sy = 1 + breath * 0.018 + (hop - 0.5) * 0.07 * gait * weight
	local lift = -hop * gait * (if runner then 0.028 else 0.012) * weight
	local rotation = stride * gait * (if runner then 1.7 else 1.0) * weight
	local hit = Motion.Pulse(hitAge, 0.22) * weight
	sx += hit * 0.09
	sy -= hit * 0.07
	rotation -= hit * (if boss then 0 else 2.2)
	if not boss and attackAge >= 0 and attackAge < 0.46 then
		-- MeleeAt is the server's contact time: strike first, then recoil/settle.
		local strike = math.exp(-attackAge * 12)
		sx += strike * 0.08
		sy -= strike * 0.045
		rotation += strike * 2
	end
	return sx, sy, lift, rotation
end

return table.freeze(Motion)
