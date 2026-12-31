local fs = require("@lune/fs")
local luau = require("@lune/luau")
local motion = require("./EnemyPose")
for _, entity in { "mob_walker", "mob_runner", "mob_boss_crimson_warden", "dawn_beacon" } do
	for tick = 0, 600 do
		local sx, sy, lift, rotation =
			motion.EnemyPose(entity, tick % 11 / 10, tick / 60, 1.7, tick / 600, tick / 600)
		assert(sx > 0.8 and sx < 1.22 and sy > 0.8 and sy < 1.22)
		assert(lift <= 0 and lift > -0.04 and math.abs(rotation) < 6)
		if entity == "dawn_beacon" then
			assert(sx == 1 and sy == 1 and lift == 0 and rotation == 0)
		end
	end
end

-- Use real manifest markers: strike cannot appear before server contact time.
local atlas = luau.load(fs.readFile("src/shared/Config/PixelAtlasData.luau"), {
	environment = {
		script = { Parent = { PixelAssetIds = {} } },
		require = function()
			return {}
		end,
	},
})()
local boss = atlas.Entities.mob_boss_crimson_warden
local source = fs.readFile("src/client/PixelSpriteRenderer.luau")
local curves = assert(
	source:match("(local function evalTimedCurve.-)local function getBossIdleClip"),
	"renderer timing section missing"
)
local evaluate, sequences = luau.load(curves .. [[
return evalTimedCurve, {
 {SLAM_WINDUP_CURVE,"slam",1,6}, {SLAM_RECOVERY_CURVE,"slam",7,14},
 {CHARGE_WINDUP_CURVE,"charge_windup",1,4}, {CHARGE_RECOVER_CURVE,"charge_windup",9,12},
 {RAIN_WINDUP_CURVE,"rain_windup",1,5}
}
]])()
for _, seq in sequences do
	local stops, name, first, last = table.unpack(seq)
	local frames = boss.Clips[name].Frames
	assert(evaluate(0, stops) == first and evaluate(1, stops) == last, name)
	for i = 0, 1000 do
		local frame = evaluate(i / 1000, stops)
		assert(frame >= first and frame <= last and frames[frame], name)
	end
end
print(
	"PASS: #47 pose bounds, stationary beacon and current Boss curves against the live atlas manifest"
)
