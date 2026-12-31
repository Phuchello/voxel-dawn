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
return table.freeze(Motion)
