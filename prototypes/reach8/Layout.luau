-- Local coordinates relative to Emberfall Valley (Ember Reach). North is negative Z.
local L = { Origin = Vector3.new(0, 0, 260), Sites = {}, Pads = {} }
function L.pos(x, y, z)
	return L.Origin + Vector3.new(x, y, z)
end
local function site(id, label, x, y, z, reach)
	L.Sites[id] = { Name = label, Pos = L.pos(x, y, z), Radius = reach }
end
-- Six functional sites arranged asymmetrically in the continuous ancient valley (Dock removed in V9).
site("Gate", "Sun Gate", 1.5, 4, -31, 8.5)
site("Fire", "Stoke hearth", -10.5, 0, -4.5, 5.5)
site("Workshop", "Forge lantern", -28.5, 2, -13.5, 6.5)
site("Range", "Training", -30.5, 0, 6.0, 7.0)
site("Guild", "Session records", 18.0, 0, -11.5, 6.5)
site("Wardrobe", "Change hat", 13.5, 0, 6.5, 6.0)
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
