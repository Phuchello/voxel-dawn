local Game = require("./Game")
local Scene = require("./Scene")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local tiles = serde.decode("json", fs.readFile("out/tiles.json"))
local function check(s)
	local ids = {}
	local function draw(id, key, index)
		assert(not ids[id], id)
		ids[id] = true
		assert(tiles[key] and tiles[key][index], key)
	end
	local function ignore() end
	Scene(Game, s, tiles, draw, ignore, ignore)
end
local function wait(s, seconds)
	for _ = 1, math.floor(seconds * 60) do
		Game.step(s, 1 / 60, 0, 0)
	end
	check(s)
end
for stage = 1, 2 do
	for mode = 1, 2 do
		local s = Game.new()
		check(s)
		for _, i in ipairs({ 3, 1 }) do
			Game.action(s, i)
			wait(s, 5)
			assert(s.page == (i == 3 and "rank" or "select"))
			if i == 3 then
				Game.action(s, 4)
			end
		end
		if stage == 2 then
			Game.action(s, 1)
		end
		if mode == 2 then
			Game.action(s, 2)
		end
		Game.action(s, 3)
		wait(s, 5)
		assert(s.page == "gate")
		Game.action(s, 1)
		wait(s, 0.35)
		assert(s.page == "portal")
		wait(s, 0.5)
		assert(s.page == "trial")
		if mode == 2 then
			for _, m in ipairs(s.marks) do
				Game.tap(s, m.x, m.y)
				wait(s, 4)
			end
			assert(s.won and s.count == 4)
		else
			wait(s, 18)
			print("stationary", stage, s.hp, s.hits)
			assert(not s.won, "idle win")
			Game.action(s, 1)
			for k = 1, 1150 do
				local a = k * 0.019
				Game.step(s, 1 / 60, math.cos(a), math.sin(a))
				if k % 60 == 0 then
					check(s)
				end
				if s.page == "result" then
					break
				end
			end
			print("moving", stage, s.hp, s.hits)
			assert(s.won)
		end
		assert(s.page == "result" and #s.scores[Game.key(s)] == 1)
		Game.action(s, 2)
		assert(s.page == "rank")
		Game.action(s, 4)
		assert(s.page == "camp")
	end
end
print("PASS: both stages, both trials, portal, routes, renders, replay, records, return")
local camp = Game.new()
Game.action(camp, 8)
assert(camp.page == "style")
local outfits = {}
for i = 1, 3 do
	for j = 1, 2 do
		for k = 1, 2 do
			check(camp)
			outfits[camp.hair * 100 + camp.coat * 10 + camp.scarf] = true
			Game.action(camp, 3)
		end
		Game.action(camp, 2)
	end
	Game.action(camp, 1)
end
local count = 0
for _ in pairs(outfits) do
	count += 1
end
assert(count == 12)
Game.action(camp, 1)
Game.action(camp, 4)
for i = 4, 6 do
	local p = Game.sites[i]
	Game.tap(camp, p.x, p.y - 30)
	wait(camp, 4)
	assert(Game.near(camp) == i, "site " .. i)
	assert(camp[({ "guide", "fireAt", "bellAt" })[i - 3]])
end
assert(camp.hair == 2)
print("PASS: 12 outfits, cache, fire and bell")
