-- lune run tests/animationMotion.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local r = require("@lune/roblox")
local motion = require("../src/shared/AnimationMotion")
local rigging = luau.load(fs.readFile("src/server/HeroMotionRig.luau"), {
	environment = { Instance = r.Instance, Vector3 = r.Vector3, CFrame = r.CFrame },
})()

local function close(a, b, epsilon)
	assert(math.abs(a - b) < (epsilon or 1e-6), `{a} differs from {b}`)
end

-- A one-second transition ends at the same value at 30/60/144 Hz.
for _, hz in { 30, 60, 144 } do
	local value = 0
	for _ = 1, hz do
		value = motion.Damp(value, 1, 14, 1 / hz)
	end
	close(value, motion.Damp(0, 1, 14, 1))
end
assert(motion.Pulse(-1, 0.22) == 0 and motion.Pulse(0.22, 0.22) == 0)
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
for _, duration in { 0.9, 1.1 } do
	assert(motion.BossFrame("Slam", duration - 0.0001, duration, 0, true) == 18)
	assert(
		motion.BossFrame("Slam", duration, duration, 0, true) == boss.Markers.CleaveImpactFrame + 1
	)
	for tick = 0, 100 do
		local frame = motion.BossFrame("Slam", duration + tick / 100, duration, 0, true)
		if frame and frame >= 28 and frame <= 37 then
			assert(table.find(boss.Markers.ReduceFlashesSafePillarFrames, frame - 1))
		end
	end
end
assert(motion.BossFrame("Charge", 1.2, 0.9, 0.42, true) == 20)
assert(motion.BossFrame("Charge", 1.6, 0.9, 0.42, true) == nil)
assert(motion.BossFrame("Rain", 3, 1.05, 0, true) == nil)
assert(motion.BossFrame("Slam", -0.1, 1.1, 0, true) == 1)
for _, action in { "Slam", "Charge", "Rain" } do
	for tick = -10, 400 do
		local frame = motion.BossFrame(action, tick / 100, 0.9, 0.42, false)
		assert(frame == nil or (frame >= 1 and frame <= #boss.Clips.attack.Frames))
	end
end
print(
	"PASS: frame-rate independent easing, bounded poses, fixed Beacon, Boss contact/travel/recovery/safe frames"
)

local kit = r.deserializeModel(fs.readFile("src/shared/Assets/PlayerKit.rbxm"))[1]
for _, name in { "hero_marksman", "hero_engineer", "hero_mech_gunner" } do
	local rig = kit[name]:Clone()
	local root = rig.PrimaryPart
	local mount = rig.WeaponMount
	local mountWeld = mount:FindFirstChildWhichIsA("WeldConstraint")
	local before = {}
	for _, part in rig:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(before, { Part = part, Frame = part.CFrame })
		end
	end
	local function rest(part)
		for _, saved in before do
			if saved.Part == part then
				return saved.Frame
			end
		end
		error("Missing rest pose")
	end
	rigging.Configure(rig)
	local count = 0
	local legs = { [-1] = 0, [1] = 0 }
	for _, inst in rig:GetDescendants() do
		if inst:IsA("Motor6D") then
			count += 1
			local neutral = inst.Part0.CFrame * inst.C0 * inst.C1:Inverse()
			assert((neutral.Position - rest(inst.Part1).Position).Magnitude < 1e-5)
			close(neutral.LookVector:Dot(rest(inst.Part1).LookVector), 1)
			assert(not inst.Part1:FindFirstChildWhichIsA("WeldConstraint"))
			if inst:GetAttribute("MotionGroup") == "Leg" then
				legs[inst:GetAttribute("MotionSide")] += 1
			end
		end
	end
	assert(
		count >= 20 and legs[-1] == 5 and legs[1] == 5,
		`count {count}, legs {legs[-1]}/{legs[1]}`
	)
	assert(mountWeld.Parent == mount and mountWeld.Part0 == root and mountWeld.Part1 == mount)
	assert(mount.CFrame == rest(mount) and root.CFrame == rest(root))
	rigging.Configure(rig)
	local after = 0
	for _, inst in rig:GetDescendants() do
		if inst:IsA("Motor6D") then
			after += 1
		end
	end
	assert(after == count, "Rigging must be idempotent")
	print(
		`PASS: {name}, {count} pose joints, intact rest pose/root/muzzle mount, repeat configuration`
	)
end

-- An artist-authored motor and a multiply-connected part must be left alone.
local custom = r.Instance.new("Model")
local root = r.Instance.new("Part")
root.Parent = custom
custom.PrimaryPart = root
local leg = r.Instance.new("Part")
leg.Name = "LegL"
leg.Parent = custom
local authored = r.Instance.new("Motor6D")
authored.Part0, authored.Part1, authored.Parent = root, leg, leg
rigging.Configure(custom)
assert(authored.Parent == leg and authored:GetAttribute("MotionGroup") == nil)
authored:Destroy()
local boot = r.Instance.new("Part")
boot.Name, boot.Parent = "BootL", custom
local weld = r.Instance.new("WeldConstraint")
weld.Part0, weld.Part1, weld.Parent = root, leg, leg
local childWeld = r.Instance.new("WeldConstraint")
childWeld.Part0, childWeld.Part1, childWeld.Parent = leg, boot, boot
rigging.Configure(custom)
assert(weld.Parent == leg and childWeld.Parent == boot)
print("PASS: imported animation joints retain ownership")
