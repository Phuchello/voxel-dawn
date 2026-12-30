--!strict
-- Presentation only: seconds in, bounded offsets out. No simulation or damage timing.
local Motion = {}

function Motion.Damp(current: number, target: number, rate: number, dt: number): number
	return target + (current - target) * math.exp(-rate * math.max(0, dt))
end

function Motion.Pulse(age: number, duration: number): number
	if age < 0 or age >= duration then
		return 0
	end
	local t = age / duration
	-- Fast compression, a small overshoot, then a soft landing at rest.
	return math.sin(t * math.pi * 2) * (1 - t) ^ 2 * 2.4
end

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

-- Preserve the windup until the authoritative impact, including late-join samples.
function Motion.BossFrame(
	action: string,
	elapsed: number,
	windup: number,
	travel: number,
	reduceFlashes: boolean
): number?
	if elapsed < 0 then
		return 1
	end
	local duration = math.max(0.01, windup)
	if elapsed < duration then
		local count = if action == "Slam" then 18 elseif action == "Charge" then 11 else 10
		local start = if action == "Rain" then 7 else 1
		return start + math.clamp(math.floor(elapsed / duration * count), 0, count - 1)
	end
	local after = elapsed - duration
	if action == "Charge" then
		if after < travel then
			return 20 -- Hold the cleave silhouette throughout the actual dash.
		end
		after -= travel
	elseif action == "Slam" then
		-- Frame 20 is the cleave impact marker in PixelAtlasData (zero-based 19).
		if after < 0.10 then
			return 20
		end
		if after < 0.55 then
			if reduceFlashes then
				local safe = { 30, 33, 36, 37 }
				return safe[math.clamp(math.floor((after - 0.10) / 0.45 * #safe) + 1, 1, #safe)]
			end
			return 28 + math.clamp(math.floor((after - 0.10) / 0.45 * 10), 0, 9)
		end
		after -= 0.55
	end
	if after < 0.24 then
		return if after < 0.12 then 38 else 39
	end
	return nil
end

return table.freeze(Motion)
