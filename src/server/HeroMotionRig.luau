--!strict
-- Upgrade simple root-welded parts only. Artist-authored joints keep priority.
local HeroMotionRig = {}

local LEGS = {
	Leg = true,
	Boot = true,
	Toe = true,
	Knee = true,
	Strap = true,
	LegL = true,
	LegR = true,
	BootL = true,
	BootR = true,
}
local HEAD = {
	Head = true,
	Hood = true,
	Visor = true,
	Mask = true,
	Eye = true,
	Comms = true,
	Signal = true,
	HoodTrim = true,
	Cowl = true,
	Scope = true,
	Lens = true,
	Hardhat = true,
	HardHat = true,
	Brim = true,
	Ridge = true,
	Helmet = true,
	Stripe = true,
}
local CLOTH = { Cape = true, Tail = true, CapeTail = true }

-- R6's root height includes the leg. A partial height would sink the rig.
function HeroMotionRig.RootHeight(character: Model, root: BasePart): number?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end
	local height = humanoid.HipHeight + root.Size.Y / 2
	if humanoid.RigType == Enum.HumanoidRigType.R6 then
		local leg = character:FindFirstChild("Left Leg")
		if not leg or not leg:IsA("BasePart") then
			return nil
		end
		height += leg.Size.Y
	end
	return height
end

function HeroMotionRig.GroundOffset(rig: Model, rootToGround: number): number
	local root = rig.PrimaryPart
	if not root then
		return 0.2
	end
	local sole = math.huge
	for _, part in ipairs(rig:GetChildren()) do
		if
			part:IsA("BasePart")
			and (part.Name == "Boot" or part.Name == "BootL" or part.Name == "BootR")
		then
			local cf = root.CFrame:ToObjectSpace(part.CFrame)
			local half = part.Size / 2
			local extent = math.abs(cf.RightVector.Y) * half.X
				+ math.abs(cf.UpVector.Y) * half.Y
				+ math.abs(cf.LookVector.Y) * half.Z
			sole = math.min(sole, cf.Y - extent)
		end
	end
	return if sole < math.huge then -rootToGround - sole else 0.2
end

function HeroMotionRig.Configure(rig: Model)
	local root = rig.PrimaryPart
	if not root then
		return
	end
	local descendants = rig:GetDescendants()
	local id = rig:GetAttribute("PlayerKitId")
	local bundled = id == "hero_marksman" or id == "hero_engineer" or id == "hero_mech_gunner"
	local links: { { A: BasePart?, B: BasePart?, Weld: (WeldConstraint | Weld)? } } = {}
	for _, inst in ipairs(descendants) do
		if inst:IsA("WeldConstraint") or inst:IsA("JointInstance") then
			table.insert(links, {
				A = inst.Part0,
				B = inst.Part1,
				-- Only the bundled kit exports ordinary Weld joints. Keep custom joints intact.
				Weld = if inst:IsA("WeldConstraint")
					then inst
					elseif
						bundled
						and inst:IsA("Weld")
						and inst.Part0 == root
						and inst.Parent == inst.Part1
					then inst
					else nil,
			})
		end
	end
	for _, part in ipairs(rig:GetChildren()) do
		if not part:IsA("BasePart") or part == root then
			continue
		end
		local group = if LEGS[part.Name]
			then "Leg"
			elseif HEAD[part.Name] then "Head"
			elseif CLOTH[part.Name] then "Cloth"
			else nil
		if not group then
			continue
		end
		local count = 0
		local weld: (WeldConstraint | Weld)? = nil
		-- Snapshot endpoints before replacing any welds, so repeat conversion is safe.
		for _, link in ipairs(links) do
			if link.A == part or link.B == part then
				count += 1
				if link.A == root or link.B == root then
					weld = link.Weld
				end
			end
		end
		if count ~= 1 or not weld then
			continue
		end
		local offset = if weld:IsA("Weld")
			then weld.C0 * weld.C1:Inverse()
			else root.CFrame:ToObjectSpace(part.CFrame)
		local side = if offset.X < 0 then -1 else 1
		local pivot = if group == "Leg"
			then Vector3.new(side * 0.5, -root.Size.Y * 0.5, 0)
			elseif group == "Cloth" then Vector3.new(0, root.Size.Y * 0.5, offset.Z)
			else Vector3.new(0, root.Size.Y * 0.5, 0)
		local joint = Instance.new("Motor6D")
		joint.Name = "Motion_" .. part.Name
		joint.Part0 = root
		joint.Part1 = part
		joint.C0 = CFrame.new(pivot)
		joint.C1 = offset:Inverse() * joint.C0
		joint:SetAttribute("MotionGroup", group)
		joint:SetAttribute("MotionSide", side)
		weld:Destroy()
		joint.Parent = part
	end
end

return table.freeze(HeroMotionRig)
