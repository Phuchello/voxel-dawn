-- lune run tests/animationMotion.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local r = require("@lune/roblox")
local motion = require("../src/shared/AnimationMotion")
local rigging = luau.load(fs.readFile("src/server/HeroMotionRig.luau"), {
	environment = { Instance = r.Instance, Vector3 = r.Vector3, CFrame = r.CFrame, Enum = r.Enum },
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
local path = require("@lune/process").args[1]
local kit = if path
	then r.deserializePlace(fs.readFile(path)).ReplicatedStorage.Shared.Assets.PlayerKit
	else r.deserializeModel(fs.readFile("src/shared/Assets/PlayerKit.rbxm"))[1]
for _, name in { "hero_marksman", "hero_engineer", "hero_mech_gunner" } do
	local rig = kit[name]:Clone()
	local root = rig.PrimaryPart
	close(rigging.GroundOffset(rig, 3), -0.5)
	local mount = rig.WeaponMount
	local mountWeld = assert(mount:FindFirstChildWhichIsA("Weld"))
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
			assert(not inst.Part1:FindFirstChildWhichIsA("Weld"))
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
local fixed = r.Instance.new("Weld")
fixed.Part0, fixed.Part1, fixed.Parent = root, leg, leg
rigging.Configure(custom)
assert(fixed.Parent == leg)
fixed:Destroy()
local boot = r.Instance.new("Part")
boot.Name, boot.Parent = "BootL", custom
local weld = r.Instance.new("WeldConstraint")
weld.Part0, weld.Part1, weld.Parent = root, leg, leg
local childWeld = r.Instance.new("WeldConstraint")
childWeld.Part0, childWeld.Part1, childWeld.Parent = leg, boot, boot
rigging.Configure(custom)
assert(weld.Parent == leg and childWeld.Parent == boot)
print("PASS: imported animation joints retain ownership")

childWeld:Destroy()
rigging.Configure(custom)
assert(leg:FindFirstChildWhichIsA("Motor6D"), "fallback constraint should animate")

local character = r.Instance.new("Model")
local hrp = r.Instance.new("Part")
hrp.Size = r.Vector3.new(2, 2, 1)
hrp.Parent = character
assert(rigging.RootHeight(character, hrp) == nil)
local humanoid = r.Instance.new("Humanoid")
humanoid.RigType = r.Enum.HumanoidRigType.R6
humanoid.HipHeight = 0.25
humanoid.Parent = character
assert(rigging.RootHeight(character, hrp) == nil, "R6 must wait for Left Leg")
local late = r.Instance.new("Part")
late.Name = "Left Leg"
late.Size = r.Vector3.new(1, 2.5, 1)
late.Parent = character
close(rigging.RootHeight(character, hrp), 3.75)
humanoid.RigType = r.Enum.HumanoidRigType.R15
close(rigging.RootHeight(character, hrp), 1.25)
late:Destroy()
close(rigging.RootHeight(character, hrp), 1.25)
close(rigging.GroundOffset(character, 3), 0.2)
character.PrimaryPart = hrp
close(rigging.GroundOffset(character, 3), 0.2)
print("PASS: late Humanoid, late R6 leg, R15, no Boot and no primary part")
