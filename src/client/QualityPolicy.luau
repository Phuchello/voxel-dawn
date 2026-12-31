--!strict
local Policy = {}
Policy.levels = {
	{ name = "Low", particles = 0.2, environment = 4, ambient = 10, mob = 6 },
	{ name = "Medium", particles = 0.55, environment = 6, ambient = 18, mob = 10 },
	{ name = "High", particles = 1, environment = 8, ambient = 60, mob = 60 },
}
function Policy.new()
	return { level = 2, elapsed = 0, frames = 0, slow = 0, fast = 0, warmup = 3 }
end
function Policy.sample(s: typeof(Policy.new()), dt: number)
	if dt <= 0 or dt > 0.5 then
		s.elapsed, s.frames, s.slow, s.fast = 0, 0, 0, 0
		return
	end
	if s.warmup > 0 then
		s.warmup -= dt
		return
	end
	s.elapsed += dt
	s.frames += 1
	if s.elapsed < 1 then
		return
	end
	local fps = s.frames / s.elapsed
	s.elapsed, s.frames = 0, 0
	local down = if s.level == 3 then 43 else 28
	local up = if s.level == 1 then 38 else 55
	s.slow = if fps < down then s.slow + 1 else 0
	s.fast = if fps >= up then s.fast + 1 else 0
	if s.slow >= 3 or s.fast >= 10 then
		s.level = math.clamp(s.level + (if s.slow >= 3 then -1 else 1), 1, 3)
		s.slow, s.fast = 0, 0
	end
end
function Policy.summary(samples: { number })
	assert(#samples > 0, "empty benchmark")
	local total = 0
	for _, dt in ipairs(samples) do
		total += dt
	end
	table.sort(samples)
	return #samples / total, 1000 * total / #samples, 1000 * samples[math.ceil(#samples * 0.95)]
end
return Policy
