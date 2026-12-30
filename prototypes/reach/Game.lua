local Game = {}
local abs, min, max, sqrt = math.abs, math.min, math.max, math.sqrt
local function clamp(n, a, b)
	return max(a, min(n, b))
end
local function dist(a, b)
	return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
end
Game.sites = {
	{ x = 384, y = 470, name = "STAGE + MODE" },
	{ x = 720, y = 300, name = "PLAY" },
	{
		x = 1056,
		y = 470,
		name = "RANKINGS",
	},
	{ x = 835, y = 571, name = "OPEN CACHE" },
	{ x = 720, y = 653, name = "STOKE FIRE" },
	{ x = 1182, y = 619, name = "RING BELL" },
}
Game.stages = { "Outer Sundial", "Ash Foundry" }
Game.modes = { "Wolf Hunt", "Beacon Sprint" }
function Game.new()
	return {
		x = 720,
		y = 511,
		t = 0,
		walk = 0,
		hair = 1,
		coat = 1,
		scarf = 1,
		dir = 0,
		stage = 1,
		mode = 1,
		page = "camp",
		scores = { {}, {}, {}, {} },
		fx = 0,
	}
end
function Game.key(s)
	return s.stage * 2 + s.mode - 2
end
function Game.near(s)
	for i, p in ipairs(Game.sites) do
		if dist(p, s) < (i > 3 and 73 or 84) then
			return i
		end
	end
end
local blocks = {
	{ 720, 276, 95, 28 },
	{ 720, 653, 43, 22 },
	{ 835, 568, 32, 15 },
	{ 384, 460, 53, 22 },
	{ 1056, 462, 34, 22 },
	{ 233, 439, 83, 28 },
	{ 1201, 429, 78, 36 },
	{ 1172, 619, 43, 15 },
	{ 258, 616, 70, 16 },
}
local function clear(x, y)
	if
		not (
			(x >= 545 and x <= 895 and y >= 271 and y <= 710)
			or (x >= 162 and x <= 416 and y >= 398 and y <= 646)
			or (x >= 1024 and x <= 1278 and y >= 398 and y <= 646)
			or (x >= 360 and x <= 1080 and y >= 498 and y <= 557)
		)
	then
		return false
	end
	for _, b in ipairs(blocks) do
		if abs(x - b[1]) < b[3] and abs(y - b[2]) < b[4] then
			return false
		end
	end
	for _, a in ipairs({ 600, 840 }) do
		if abs(x - a) < 24 and (abs(y - 416) < 16 or abs(y - 323) < 15 or abs(y - 697) < 13) then
			return false
		end
	end
	return true
end
Game.clear = clear
local dirs = { { 0, 12 }, { 0, -12 }, { 12, 0 }, { -12, 0 }, { 12, 12 }, { 12, -12 }, { -12, 12 }, { -12, -12 } }
function Game.go(s, x, y, station)
	if s.page == "trial" then
		s.target = { x = clamp(x, 65, 835), y = clamp(y, 108, 454) }
		return
	end
	if s.page ~= "camp" then
		return
	end
	local start = { x = s.x, y = s.y }
	local q = { start }
	local seen = {}
	local closest, score = start, math.huge
	for _, n in ipairs(q) do
		local d = (n.x - x) ^ 2 + (n.y - y) ^ 2
		if d < score then
			closest, score = n, d
		end
		if d < 75 then
			break
		end
		for _, v in ipairs(dirs) do
			local u, w = n.x + v[1], n.y + v[2]
			local id = math.floor(w) * 2000 + math.floor(u)
			if not seen[id] and clear(u, w) and clear(u, n.y) and clear(n.x, w) then
				seen[id] = true
				q[#q + 1] = { x = u, y = w, prev = n }
			end
		end
	end
	local route = nil
	while closest ~= start do
		route = { x = closest.x, y = closest.y, next = route }
		closest = closest.prev
	end
	s.target = route or { x = s.x, y = s.y }
	s.auto = station
	s.marker = { x = x, y = y, t = s.t }
end
function Game.tap(s, x, y)
	if s.page == "camp" then
		for i, p in ipairs(Game.sites) do
			if
				abs(x - p.x) < (i == 2 and 89 or 58)
				and y >= p.y - (i >= 4 and (i == 6 and 105 or 91) or i == 1 and 106 or 188)
				and y <= p.y + 20
			then
				Game.action(s, i == 4 and 7 or i)
				return
			end
		end
	end
	Game.go(s, x, y)
end
local function pack(s)
	s.round = s.round + 1
	for i = 1, s.round + 2 do
		local a = i * math.pi * 2 / (s.round + 2) + s.round
		s.foes[i] = { x = 450 + 345 * math.cos(a), y = 273 + 165 * math.sin(a), hp = 2 }
	end
end
local function enter(s)
	s.x, s.y = 450, 280
	s.page = "trial"
	s.target = nil
	s.foes = {}
	s.marks = { { x = 146, y = 160 }, { x = 754, y = 160 }, { x = 146, y = 408 }, { x = 754, y = 408 } }
	if s.stage == 2 then
		s.marks = { { x = 148, y = 262 }, { x = 450, y = 163 }, { x = 753, y = 262 }, { x = 450, y = 405 } }
	end
	s.count, s.round, s.hp, s.hits, s.time, s.nextShot, s.hurt = 0, 0, 5, 0, 0, 0, -1
	s.shot = nil
	if s.mode == 1 then
		pack(s)
	end
end
local function finish(s, won)
	s.page = "result"
	s.target = nil
	s.won = won
	s.result = s.time + s.hits * 2
	if won then
		local a = s.scores[Game.key(s)]
		a[#a + 1] = s.result
		table.sort(a)
		a[11] = nil
	end
end
local function home(s)
	s.page = "camp"
	s.x, s.y = 720, 511
	s.auto, s.target, s.marker = nil, nil, nil
	s.fx = s.t
end
function Game.action(s, i)
	local p = s.page
	if p == "camp" then
		if i == 8 then
			s.page = "style"
			s.target, s.auto = nil, nil
			return
		end
		if i == 4 then
			i = Game.near(s)
		elseif i == 7 then
			i = 4
		end
		if not i then
			return
		end
		local a = Game.sites[i]
		if Game.near(s) ~= i then
			Game.go(s, a.x, a.y + (i == 6 and 21 or i == 5 and -43 or 43), i)
			return
		end
		s.auto, s.target = nil, nil
		if i >= 4 then
			if i == 4 then
				s.cache = s.cache or s.t
				s.guide = not s.guide
			elseif i == 5 then
				s.fireAt = s.t
			else
				s.bellAt = s.t
			end
			s.eventAt = s.t
			s.eventName = i == 4 and (s.guide and "Wisp awake  /  Follow the trail" or "Wisp resting")
				or i == 5 and "Embers rise  /  Lanterns lit"
				or "Echo  /  Camp stations revealed"
			return
		end
		s.page = ({ "select", "gate", "rank" })[i]
	elseif p == "style" then
		if i == 1 then
			s.hair = s.hair % 3 + 1
		elseif i == 2 then
			s.coat = 3 - s.coat
		elseif i == 3 then
			s.scarf = 3 - s.scarf
		else
			s.page = "camp"
		end
	elseif p == "select" or p == "rank" then
		if i == 1 then
			s.stage = 3 - s.stage
		elseif i == 2 then
			s.mode = 3 - s.mode
		elseif i == 3 then
			s.page = "camp"
			Game.action(s, 2)
		else
			s.page = "camp"
		end
	elseif p == "gate" then
		if i == 1 then
			s.page = "portal"
			s.fx = s.t
		elseif i == 2 then
			s.page = "select"
		else
			s.page = "camp"
		end
	elseif p == "trial" and i == 4 then
		home(s)
	elseif p == "result" then
		if i == 1 then
			enter(s)
		elseif i == 2 then
			home(s)
			s.page = "rank"
		else
			home(s)
		end
	end
end
local function trial(s, dt)
	s.time = s.time + dt
	if s.mode == 2 then
		for _, m in ipairs(s.marks) do
			if not m.at and dist(m, s) < 37 then
				m.at = s.t
				s.count = s.count + 1
			end
		end
		if s.count == 4 then
			finish(s, true)
		end
		return
	end
	local closest, index = math.huge, 0
	for i, f in ipairs(s.foes) do
		local d = dist(s, f)
		if d < closest then
			index, closest = i, d
		end
		local step = min(1, dt * (52 + s.round * 10 + s.stage * 6) / max(1, d))
		f.x, f.y = f.x + (s.x - f.x) * step, f.y + (s.y - f.y) * step
		if d < 25 and s.time > s.hurt then
			s.hurt = s.time + 0.63
			s.hp = s.hp - 1
			s.hits = s.hits + 1
		end
	end
	if s.hp <= 0 then
		finish(s, false)
		return
	end
	if s.time >= s.nextShot and index > 0 then
		local f = s.foes[index]
		s.shot = { x = f.x, y = f.y, t = s.t }
		s.nextShot = s.time + 0.59
		f.hp = f.hp - 1
		if f.hp == 0 then
			table.remove(s.foes, index)
		end
		if #s.foes == 0 then
			if s.round == 3 then
				finish(s, true)
			else
				pack(s)
			end
		end
	end
end
function Game.step(s, dt, x, y)
	s.t = s.t + dt
	s.moving = false
	if s.page == "portal" then
		if s.t - s.fx >= 0.7 then
			enter(s)
		end
		return
	end
	if s.page ~= "camp" and s.page ~= "trial" then
		return
	end
	if x ~= 0 or y ~= 0 then
		s.target, s.auto = nil, nil
	end
	if s.target then
		x, y = s.target.x - s.x, s.target.y - s.y
	end
	local d = sqrt(x * x + y * y)
	local speed = 205 * dt
	if s.target and d <= speed then
		s.x, s.y = s.target.x, s.target.y
		s.target = s.target.next
		if not s.target and s.auto then
			local n = s.auto
			s.auto = nil
			if Game.near(s) == n then
				Game.action(s, n == 4 and 7 or n)
			end
		end
	elseif d > 0 then
		local nx, ny = s.x + speed * x / d, s.y + speed * y / d
		if s.page == "trial" then
			s.x, s.y = clamp(nx, 65, 835), clamp(ny, 108, 454)
		else
			if clear(nx, s.y) then
				s.x = nx
			end
			if clear(s.x, ny) then
				s.y = ny
			end
		end
	end
	if d > 0 then
		s.moving = true
		s.walk = s.walk + dt
		s.dir = y < -0.3 * d and (abs(x) < 0.15 * d and 1 or (x < 0 and 2 or 3)) or (x < 0 and 4 or 0)
	end
	if s.page == "trial" then
		trial(s, dt)
	end
end
return Game
