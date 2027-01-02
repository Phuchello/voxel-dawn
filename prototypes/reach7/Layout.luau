-- Local coordinates relative to Ember Reach. North is negative Z.
local L = { Origin = Vector3.new(0, 0, 260), Sites = {}, Pads = {} }
function L.pos(x, y, z)
	return L.Origin + Vector3.new(x, y, z)
end
local function site(id, label, x, y, z, reach)
	L.Sites[id] = { Name = label, Pos = L.pos(x, y, z), Radius = reach }
end
site("Gate", "Sun Gate", 0, 4, -23, 8)
site("Fire", "Stoke hearth", 0, 0, 11, 5.5)
site("Wardrobe", "Change hat", 38, 0, 9, 6)
site("Range", "Training", -38, 0, 8, 7)
site("Guild", "Session records", 36, 0, -7, 6.5)
site("Workshop", "Forge lantern", -35, 0, -8, 6)
site("Dock", "Ring dock bell", 0, -2, 33, 6)
for i, p in ipairs({ { -13, -10 }, { 13, -10 }, { 13, 10 }, { -13, 10 } }) do
	L.Pads[i] = L.pos(p[1], 0, p[2] - 110)
end
function L.closest(pos)
	local best, dist = nil, math.huge
	for id, s in pairs(L.Sites) do
		local d = (pos - s.Pos).Magnitude
		if d <= s.Radius and d < dist then
			best, dist = id, d
		end
	end
	return best
end
return L
