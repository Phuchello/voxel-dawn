local sin, cos, abs, min, max, floor = math.sin, math.cos, math.abs, math.min, math.max, math.floor
local function scene(Game, s, tiles, draw, text, button)
	local t = s.t
	local camp = s.page ~= "trial" and s.page ~= "result"
	local ox, oy = 0, 0
	if camp then
		ox = floor(max(0, min(540, s.x - 450)))
		oy = floor(max(54, min(412, s.y - 426)))
	end
	s.ox, s.oy = ox, oy
	local frame = 1 + floor(t * 8) % 8
	local function art(id, k, x, y, z, alpha, fr, w, h, rot)
		local a = tiles[k][fr or 1]
		w, h = w or a[3], h or a[4]
		x, y = x - ox, y - oy
		if x + w * 0.5 < 0 or x - w * 0.5 > 900 or y < 0 or y - h > 540 then
			return
		end
		draw(id, k, fr or 1, x, y, w, h, alpha or 1, z, rot or 0)
	end
	local function glow(id, x, y, z, size, intensity, cold)
		art(id, cold and "blue" or "warm", x, y + size / 2, z, intensity, 1, size, size)
	end
	local function flecks(id, x, y, z, n, spread, high, cold)
		for i = 1, n do
			local u = (t * (0.42 + 0.09 * (i % 3)) + i * 0.618) % 1
			local a = x + spread * (sin(i * 31) * 0.55 + sin(u * 5 + i) * 0.36)
			local b = y - u * high
			art(id .. i, cold and "blue" or "ember_spark", a, b, z, 1 - u, 1, cold and 10 or 5, cold and 10 or 7)
		end
	end
	local function fire(id, x, y, z)
		local pulse = sin(7 * t + x) * 0.055 + sin(11 * t) * 0.026
		glow(id .. "pool", x, y - 27, z, 161, 0.5 + pulse)
		art(id .. "fire", "fire", x, y, z + 1, 1, 1 + floor((t * 9 + x) % 8))
		flecks(id, x, y - 26, z + 2, 7, 22, 73)
	end
	local function model(id, x, y, z, scale, walking)
		local stride = walking and floor(s.walk * 10) % 4 or 0
		local bounce = walking and stride % 2 or floor(0.6 + 0.58 * sin(3 * t))
		local function part(n, f, dy)
			art(id .. n, "doll", x, y + dy * scale, z + n, 1, f, 48 * scale, 48 * scale)
		end
		part(1, 8, stride == 1 and -2 or 0)
		part(2, 9, stride == 3 and -2 or 0)
		part(3, 3 + s.coat, 0)
		part(4, 10, -bounce)
		part(5, 5 + s.scarf, 0)
		part(6, s.hair, -bounce)
	end
	local function player()
		local f = s.moving and floor(s.walk * 11) % 4 or 0
		local bob = s.moving and (f % 2) * 2 or floor(1.3 + 1.25 * sin(t * 3))
		local z = 500 + floor(s.y) * 2
		local facing = s.dir
		if not camp and s.mode == 1 and s.shot and t - s.shot.t < 0.24 then
			local dx, dy = s.shot.x - s.x, s.shot.y - s.y
			facing = dy < -abs(dx) * 0.6 and (abs(dx) < 20 and 1 or (dx < 0 and 2 or 3)) or (dx < 0 and 4 or 0)
			if t - s.shot.t < 0.1 then
				bob = bob + 2
			end
		end
		art("foot", "shade", s.x, s.y + 6, z, 0.75, 1, 44, 15)
		if s.moving then
			for i = 1, 3 do
				local u = (t * 3 + i / 3) % 1
				art("dust" .. i, "ember_spark", s.x + sin(i * 22) * 9, s.y - 9 * u, z + 1, 0.5 * (1 - u), 1, 4, 5)
			end
		end
		if camp then
			model("chibi", s.x, s.y + 2, z + 1, 1, s.moving)
		else
			art("hero", facing == 4 and "west" or "hero", s.x, s.y + 1 - bob, z + 2, 1, 1 + f + 4 * (facing % 4))
		end
	end
	local stage = Game.stages[s.stage]
	local mode = Game.modes[s.mode]
	local near = Game.near(s)
	local heat = max(0, 1 - (t - (s.fireAt or -99)) / 18)
	local echo = t - (s.bellAt or -99)
	local cache = t - (s.cache or -99)

	if camp then
		for i = 0, 5 do
			art("mount" .. i, "r_ridge", i * 318 + 80 + ox * 0.14, 180 + oy * 0.15, 2, 0.85)
			art("ruin" .. i, "r_skyline", i * 348 + 65 + ox * 0.08, 213 + oy * 0.12, 3, 0.8)
		end
		for i = 0, 9 do
			art("high" .. i, "r_pine", i * 166 + 50, 266, 4, 0.62)
			art("low" .. i, "r_pine", i * 166 + 50, oy + 565 + sin(i * 21) * 13, 5, 0.65)
		end
		for i = 0, 13 do
			local x = (i * 131 + t * (7 + i % 3)) % 1750 - 150
			art("mist" .. i, "cloud_bank", x, 230 + (i % 4) * 38 + sin(i + t * 0.4) * 8, 6, 0.21, 1, 318, 81)
		end
		for i = 1, 26 do
			local x = (i * 117 + sin(i + t * 0.4) * 16) % 1450
			art("star" .. i, "white", x, 70 + (i * 37) % 115, 7, 0.4 + 0.3 * sin(i + 2 * t), 1, 2, 2)
		end

		-- Distant falls and the lower canal run behind both bridges.
		for i = 0, 8 do
			local x = i * 190 + 25 + ox * 0.05
			art("mistFir" .. i, "r_pine", x, 312 + sin(i * 6) * 19, 5, 0.46, 1, 212, 108)
			art("lake" .. i, "r_water", x, 508, 6, 0.93, 1, 194, 202)
		end
		for i, x in ipairs({ 472, 968 }) do
			local a = i == 1 and -1 or 1
			art("watch" .. i, "r_spire", x + 13 * a, 334, 7, 0.85)
			glow("watchLight" .. i, x + 13 * a, 216, 8, 70, 0.46 + 0.09 * sin(t * 2 + i))
			art("rock" .. i, "r_cliff", x + a * 21, 371, 7, 1, 1, 145, 59)
			art("river" .. i, "r_water", x, 802, 6, 0.95, 1, 120, 338)
			for j = 1, 3 do
				local dx = x + a * (15 * j - 38)
				art("falls" .. i .. j, "r_trickle", dx, 467, 8, 0.76 + 0.16 * sin(t * 5 + j), 1, 22, 142)
				art("fallfoam" .. i .. j, "blue", dx, 451 + (t * 98 + 32 * j) % 32, 9, 0.25, 1, 52, 16)
				local u = (t * 0.55 + j * 0.333) % 1
				art("eddies" .. i .. j, "ready_ring", dx, 466 + 9 * u, 9, 0.38 * (1 - u), 1, 14 + u * 59, 6 + u * 14)
			end
			for j = 1, 12 do
				local u = (j * 0.618 + t * 0.65) % 1
				art(
					"fallTrail" .. i .. j,
					"white",
					x - 29 + (j * 13) % 46,
					341 + u * 121,
					9,
					0.21 * sin(u * 3.14),
					1,
					2,
					6 + j % 9
				)
			end
			art("haze" .. i, "cloud_bank", x + sin(t * 0.5 + i) * 18, 486, 9, 0.59, 1, 190, 48)
			for j = 1, 6 do
				art(
					"reflect" .. i .. j,
					"warm",
					x + sin(j + t * 3) * 6,
					583 + j * 11,
					9,
					0.42 + 0.2 * sin(j + t * 4),
					1,
					30 + sin(j + t * 3) * 15,
					9
				)
			end
			art("support" .. i, "r_pier", x, 656, 9, 1, 1, 49, 88)
		end
		for j, r in ipairs({ { 528, 240, 4, 5 }, { 144, 384, 3, 3 }, { 1008, 384, 3, 3 } }) do
			local a, b, w, h = r[1], r[2], r[3], r[4]
			for i = 0, w - 1 do
				for v = 0, h - 1 do
					art("tile" .. j .. i .. v, "r_slate", a + i * 96 + 48, b + v * 96 + 96, 10, 0.93)
				end
				art("wall" .. j .. i, "r_wall", a + i * 96 + 48, b + 8, 11)
				art("cliff" .. j .. i, "r_drop", a + i * 96 + 48, b + h * 96 + 65, 12, 1, 1, 96, 66)
				art("vine" .. j .. i, "ivy", a + 14 + i * 96, b + h * 96 + 37, 13, 0.89)
			end
		end
		for _, x in ipairs({ 480, 960 }) do
			art("bridge" .. x, "r_bridge", x, 573, 15, 1, 1, 98, 92)
			for _, y in ipairs({ 493, 579 }) do
				art("side" .. x .. y, "r_wall", x, y, 17)
			end
		end
		for i, x in ipairs({ 543, 897 }) do
			art("edge" .. i, "r_drop", x, 401, 12, 1, 1, 31, 142)
			art("mossedge" .. i, "ivy", x, 371, 25, 0.95)
		end
		art("steps", "r_steps", 720, 390, 20)
		art("base", "r_base", 720, 339, 21)
		art("dial", "r_dial", 720, 607, 22)
		art("inlay", "r_threshold", 720, 413, 22)
		for i = 1, 4 do
			local x = ({ 475, 965, 430, 1007 })[i]
			local y = ({ 455, 450, 641, 638 })[i]
			art("fog" .. i, "cloud_bank", x + sin(t * 0.31 + i) * 32, y + cos(t * 0.46 + i) * 8, 8, 0.22, 1, 210, 61)
		end
		local function prop(id, k, x, y, fr)
			local a = tiles[k][1]
			local fade = (abs(s.x - x) < a[3] * 0.5 + 8 and s.y < y and s.y > y - a[4] - 7) and 0.4 or 1
			local z = 500 + 2 * y
			art("shadow" .. id, "shade", x, y + 9, 36, 0.68, 1, a[3] * 0.9, 21)
			local sway = (k == "camp_banner" and 2.2 or k == "pine" and 0.66 or 0) * sin(t * 2 + x * 0.03)
			if k == "r_bell" then
				sway = 8 * sin(echo * 12) * max(0, 1 - echo / 2)
			end
			art(id, k, x, y, z, fade, fr, nil, nil, sway)
		end
		for i, p in ipairs({
			{ 153, 451 },
			{ 205, 420 },
			{ 286, 414 },
			{ 1278, 451 },
			{ 1220, 415 },
			{ 543, 310 },
			{ 883, 297 },
			{ 565, 268 },
			{ 901, 341 },
			{ 544, 711 },
			{ 885, 711 },
			{ 1248, 647 },
			{ 1281, 634 },
			{ 158, 644 },
		}) do
			prop("fir" .. i, "pine", p[1], p[2])
		end
		for i = 1, 14 do
			local x = ({ 171, 403, 547, 885, 1036, 1267 })[1 + i % 6]
			art("grass" .. i, "grass", x, 420 + (i * 73) % 239, 34, 0.92)
		end
		prop("west", "r_pavilion", 230, 457)
		prop("east", "r_hall", 1197, 455)
		prop("tools", "tool_rack", 276, 612)
		prop("bench", "camp_bench", 222, 614)
		prop("crate", "supply_crate", 293, 465)
		prop("books", "books", 319, 478)
		prop("bell", "r_bell", 1182, 632)
		prop("rubble", "r_post", 1252, 643)
		for _, x in ipairs({ 428, 529, 911, 1012, 1143, 1254 }) do
			local y = x > 1100 and 461 or 492
			prop("lamp" .. x, "lamp_light", x, y, 1 + (frame + x) % 8)
			glow("light" .. x, x, y - 28, 501 + y * 2, 94, 0.53 + heat * 0.45 + 0.08 * sin(x + t * 5))
		end
		for _, x in ipairs({ 598, 842 }) do
			prop("col" .. x, "sun_pillar", x, 324)
			prop("cloth" .. x, "camp_banner", x, 342)
			prop("bowl" .. x, "burning_bowl", x, 420, 1 + (frame + x) % 8)
			glow("brazier" .. x, x, 355, 1342, 150, 0.47 + 0.06 * sin(t * 6 + x))
			flecks("spark" .. x, x, 345, 1343, 7, 18, 54)
			prop("seat" .. x, "camp_bench", x, 701)
		end
		for i = 1, 12 do
			local a = i * math.pi / 6 + t * 0.12
			local strength = max(0, sin(t * 1.5 - i * 0.52))
			glow("sunmark" .. i, 720 + sin(a) * 79, 515 + cos(a) * 79, 44, 29, strength * 0.32)
		end
		-- The cache only grants a local trail, never currency.
		prop("cache", "chest", 835, 577, s.cache and min(6, 1 + floor(cache * 14)) or 1)
		glow("cacheHalo", 835, 539, 1658, 80, s.cache and 0.35 or 0.14 + 0.07 * sin(t * 3))
		if s.cache and cache < 1.6 then
			flecks("gift", 835, 540, 1702, 13, 64, 100, true)
		end
		if s.guide then
			local dx, dy = 720 - s.x, 331 - s.y
			local d = max(1, math.sqrt(dx * dx + dy * dy))
			local wx = s.x + dx / d * 36 + sin(t * 2) * 5
			local wy = s.y - 33 + dy / d * 21 + sin(t * 4) * 5
			glow("wisp", wx, wy, 2100, 44, 0.8, true)
			art("seed", "ready_lit", wx, wy + 7, 2101, 1, 1, 14, 14, t * 90)
			for j = 1, 7 do
				local u = (j + t * 1.4) % 8 / 8
				glow("path" .. j, s.x + dx * u, s.y + dy * u, 54, 26, 0.68 * sin(u * 3.14), true)
			end
		end
		if echo < 4 then
			for j = 1, 3 do
				local u = (echo - (j - 1) * 0.24) / 2.4
				if u > 0 and u < 1 then
					art("echo" .. j, "ready_ring", 1182, 619 + u * 236, 1990, 0.74 * (1 - u), 1, 1000 * u, 472 * u)
				end
			end
			for j = 1, 3 do
				local p = Game.sites[j]
				glow("signal" .. j, p.x, p.y - 37, 1986, 195, 0.56 + 0.25 * sin(t * 4), true)
				flecks("chime" .. j, p.x, p.y, 1987, 10, 66, 110, true)
			end
		end
		if heat > 0 then
			glow("fireWave", 720, 618, 1812, 350, 0.7 * heat)
			flecks("fireBurst", 720, 610, 1830, 18, 100, 166)
		end
		prop("pit", "hearth_base", 720, 661)
		fire("pit", 720, 645, 1825)
		local opening = s.page == "portal" and min(1, (t - s.fx) / 0.7) or 0
		local bright = heat * 0.18 + (near == 2 and 0.25 or 0) + opening * 0.28
		glow("door", 720, 241, 1040, 190 + opening * 100, 0.66 + bright)
		art("veil", "gate_light", 720, 299, 1041, 0.95, frame, 90, 105)
		prop("arch", "r_gate", 720, 300)
		art("iris", "r_shutter", 720, 202, 1102, 1, 1, 68, 68, t * 8 + opening * 135)
		glow("sun", 720, 169, 1103, 112, 0.4 + 0.13 * sin(t * 2.3) + bright)
		flecks("portal", 720, 294, 1104, 14, 45, 90)
		for i = 1, 7 do
			local a = i * math.pi * 2 / 7 + t * 0.65 + opening * 2
			art("ray" .. i, "ember_spark", 720 + cos(a) * 39, 170 + sin(a) * 39, 1107, 0.94, 1, 5, 7)
		end
		if opening > 0 then
			local size = 84 + opening * 218
			art("warp", "ready_ring", 720, 238 + size / 2, 2080, 1 - opening, 1, size, size)
			glow("warpLight", 720, 240, 2081, 350, opening * 0.7)
		end
		prop("desk", "r_desk", 384, 470)
		prop("stele", "r_records", 1056, 470)
		glow("deskLight", 380, 428, 1442, 88, 0.28 + 0.08 * sin(t * 3))
		flecks("rank", 1056, 410, 1444, 6, 29, 73, true)
		for i, p in ipairs(Game.sites) do
			local x, y = p.x, p.y
			if near == i then
				glow("active", x, y + 15, 40, 146, 0.52 + 0.12 * sin(t * 4), i ~= 2)
				art("activeRing", "ready_ring", x, y + 57, 41, 0.7, 1, 87, 51)
			end
			local sy = ({ 378, 112, 315, 503, 554, 498 })[i] - oy
			if s.page == "camp" and i <= 3 and x - ox >= 68 and x - ox <= 832 and sy > 44 and sy < 461 then
				text("site" .. i, p.name, x - ox, sy, 136, 26, 14, near == i or i == 2)
			end
		end
		if s.marker and t - s.marker.t < 0.6 then
			local u = (t - s.marker.t) / 0.6
			art("ping", "ready_ring", s.marker.x, s.marker.y + 12, 42, 1 - u, 1, 32 + u * 40, 20 + u * 20)
		end
		if s.page ~= "style" then
			player()
		end
		for i, x in ipairs({ 155, 404, 518, 920, 1044, 1288 }) do
			local y = (i == 3 or i == 4) and 826 or 778
			art("foreground" .. i, "pine", x + (ox - 270) * 0.06, y, 2010, 0.93, 1, 106, 166, 0.9 * sin(t + i))
		end
		for i = 1, 18 do
			local x = ox + ((i * 79 + t * 14) % 900)
			local y = oy + ((i * 49 - t * 12) % 540)
			art("firefly" .. i, "ember_spark", x, y + sin(t + i) * 7, 2040, 0.45 + 0.23 * sin(t * 2 + i), 1, 4, 6)
		end
	else
		for i = 0, 9 do
			for j = 0, 5 do
				art("tile" .. i .. j, s.stage == 2 and "r_brick" or "r_slate", 48 + i * 96, 96 + j * 96, 10, 0.73)
			end
		end
		art("court", s.stage == 1 and "r_dial" or "r_drain", 450, 350, 13, 0.6)
		for i = 0, 9 do
			art("top" .. i, "r_wall", 48 + i * 96, 71, 15)
			art("bottom" .. i, "r_wall", 48 + i * 96, 506, 15)
		end
		for _, x in ipairs({ 36, 864 }) do
			for j = 1, 3 do
				local y = 39 + j * 147
				art("rim" .. x .. j, s.stage == 1 and "r_pier" or (j == 2 and "r_hoist" or "r_furnace"), x, y, 30)
				if s.stage == 1 then
					glow("rimlight" .. x .. j, x, y - 65, 35, 105, 0.42 + 0.12 * sin(t * 3 + j), true)
					flecks("rimfx" .. x .. j, x, y - 60, 36, 4, 14, 40, true)
				end
				if s.stage == 2 and j ~= 2 then
					fire("kiln" .. x .. j, x, y - 12, 31)
				end
			end
		end
		if s.mode == 2 then
			for i, m in ipairs(s.marks) do
				art("pad" .. i, "ready_ring", m.x, m.y + 44, 42, 0.75, 1, 90, 70)
				art(
					"lamp" .. i,
					m.at and "beacon_pulse" or "beacon_dark",
					m.x,
					m.y,
					500 + 2 * m.y,
					0.94,
					m.at and frame or 1
				)
				glow("active" .. i, m.x, m.y - 43, 1600, 114, m.at and 0.85 or 0.3 + 0.12 * sin(t * 4), not m.at)
				if m.at then
					flecks("fleck" .. i, m.x, m.y - 42, 1602, 6, 24, 66)
				else
					text("touch" .. i, "TOUCH", m.x, m.y + 30, 79, 22, 13, true)
				end
			end
		else
			for i, f in ipairs(s.foes) do
				art("paw" .. i, "shade", f.x, f.y + 5, 45, 0.82)
				art(
					"wolf" .. i,
					f.x > s.x and "wolfW" or "wolf",
					f.x,
					f.y + 5,
					500 + floor(f.y) * 2,
					1,
					1 + floor(t * 11 + i) % 6
				)
			end
			if s.shot and t - s.shot.t < 0.15 then
				local v = (t - s.shot.t) / 0.15
				for j = 1, 7 do
					local k = min(1, v * 1.8) * (0.42 + j * 0.08)
					art(
						"bullet" .. j,
						"ember_spark",
						s.x + (s.shot.x - s.x) * k,
						s.y - 17 + (s.shot.y - s.y) * k,
						1840,
						1 - v,
						1,
						7,
						7
					)
				end
				glow("hit", s.shot.x, s.shot.y - 15, 1842, 78, sin(v * 3.14))
				for j = 1, 6 do
					local a = j * math.pi / 3
					art(
						"impact" .. j,
						"ember_spark",
						s.shot.x + cos(a) * v * 28,
						s.shot.y - 14 + sin(a) * v * 22,
						1843,
						1 - v,
						1,
						6,
						8
					)
				end
			end
			if s.hurt - s.time > 0.55 then
				glow("ouch", s.x, s.y - 24, 1830, 110, 0.65)
			end
		end
		player()
	end
	local page = s.page
	local note = stage .. "  /  " .. mode
	if page == "camp" then
		button(8, "V  OUTFIT", 822, 28, 120, 32, false)
		if s.y < 540 and not s.cache and near ~= 4 then
			text("hint", "CACHE", 835 - ox, 493 - oy, 70, 21, 13, true)
		end
		if s.eventAt and t - s.eventAt < 2.5 then
			text("message", s.eventName, 450, 462, 335, 29, 15, true)
		elseif near and near > 3 then
			button(
				4,
				"E  " .. (near == 4 and s.cache and (s.guide and "REST WISP" or "CALL WISP") or Game.sites[near].name),
				450,
				462,
				194,
				34,
				true
			)
		end
		button(1, "1  STAGE + MODE", 278, 511, 174, 34, near == 1)
		button(2, "2  PLAY", 450, 511, 146, 34, true)
		button(3, "3  RANKINGS", 622, 511, 174, 34, near == 3)
	elseif page == "trial" then
		text(
			"trial",
			s.mode == 2 and "BEACONS  " .. s.count .. " / 4" or "PACK  " .. s.round .. " / 3    HP  " .. s.hp .. " / 5",
			450,
			31,
			264,
			32,
			16,
			true
		)
		text("clock", string.format("%.1f s   +%ds", s.time, s.hits * 2), 766, 31, 190, 32, 16, false)
		button(4, "LEAVE", 790, 507, 146, 38, false)
	elseif page == "style" then
		text("panel", "", 450, 270, 528, 348, 16, false)
		text("heading", "CAMP OUTFIT", 450, 133, 473, 38, 21, true)
		art("studioBase", "shade", 310 + ox, oy + 363, 3003, 1, 1, 168, 35)
		model("preview", 310 + ox, oy + 361, 3004, 4, false)
		button(1, "1  Hair   / " .. ({ "Copper", "Silver", "Indigo" })[s.hair], 546, 204, 251, 43, false)
		button(2, "2  Coat   / " .. ({ "Cream", "Navy" })[s.coat], 546, 263, 251, 43, false)
		button(3, "3  Scarf  / " .. ({ "Teal", "Amber" })[s.scarf], 546, 322, 251, 43, false)
		button(4, "R  WEAR IN CAMP", 450, 398, 451, 43, true)
	elseif page ~= "portal" then
		text("panel", "", 450, 270, 430, 360, 16, false)
		text(
			"heading",
			({
				select = "CHOOSE YOUR RUN",
				gate = "SUN GATE",
				rank = "SESSION RECORDS",
				result = s.won and "TRIAL CLEARED" or "TRY AGAIN",
			})[page],
			450,
			122,
			390,
			34,
			21,
			true
		)
		text("choice", note, 450, 162, 390, 26, 16, false)
		if page == "select" or page == "rank" then
			local top = s.scores[Game.key(s)]
			local line = "No clears this session"
			if #top > 0 then
				line = ""
				for i = 1, min(3, #top) do
					line = line .. string.format("%d. %.2fs   ", i, top[i])
				end
			end
			text("help", page == "rank" and line or "Choose the stage and trial below", 450, 199, 399, 31, 15, false)
			button(1, "1  Stage    < " .. stage .. " >", 450, 243, 365, 39, false)
			button(2, "2  Mode     < " .. mode .. " >", 450, 292, 365, 39, false)
			button(3, "3  GO TO GATE", 450, 346, 365, 43, true)
		elseif page == "gate" then
			text(
				"help",
				s.mode == 1 and "Dodge 3 packs. Auto-fire. +2s per hit." or "Touch all 4 beacons in any order.",
				450,
				215,
				396,
				38,
				15,
				false
			)
			button(1, "1  START SOLO", 450, 286, 365, 48, true)
			button(2, "2  CHANGE RUN", 450, 348, 365, 40, false)
		else
			text(
				"help",
				string.format("Time %.2fs   /   Penalty +%ds", s.time, s.hits * 2),
				450,
				216,
				390,
				36,
				16,
				false
			)
			button(1, "1  PLAY AGAIN", 450, 286, 365, 48, true)
			button(2, "2  RANKINGS", 450, 348, 365, 40, false)
		end
		button(4, page == "result" and "R  RETURN TO CAMP" or "R  BACK", 450, 407, 365, 39, false)
	end
end
return scene
