-- Single source of truth for Emberfall V9.3 river geometry (shared by Python art pipeline,
-- Camp.server curved segmented collision, and World.client water flow / reeds / pool VFX).
-- Control points match prototypes/reach8/river_shape.json exactly: { z, xCenter, westHw, eastHw }.

local RiverShape = {}

RiverShape.BridgeZMin = 2.2
RiverShape.BridgeZMax = 6.8
RiverShape.BridgeCenterX = 30.8
RiverShape.BridgeCenterZ = 4.5
RiverShape.PlungePool = { x = 33.0, z = -14.8, rx = 6.6, rz = 4.2 }
RiverShape.UpperBasin = { x = 33.2, z = -20.5, rx = 3.4, rz = 2.0 }

RiverShape.ControlPoints = {
	{ -22.0, 33.2, 2.4, 2.2 },
	{ -18.5, 33.2, 4.4, 4.2 },
	{ -14.8, 32.8, 6.4, 5.4 },
	{ -11.0, 30.8, 3.6, 2.6 },
	{ -7.2, 28.6, 1.9, 2.0 },
	{ -3.2, 28.4, 1.8, 1.9 },
	{ 0.6, 29.8, 3.4, 2.8 },
	{ 4.5, 30.8, 4.0, 4.0 },
	{ 9.2, 32.0, 3.1, 2.8 },
	{ 13.8, 32.6, 2.2, 2.8 },
	{ 18.0, 33.8, 3.4, 3.8 },
	{ 22.0, 34.4, 3.6, 3.8 },
	{ 28.0, 33.4, 3.1, 3.3 },
	{ 34.0, 31.8, 3.4, 3.6 },
	{ 41.0, 31.2, 3.8, 4.0 },
	{ 50.0, 32.0, 4.2, 4.4 },
}

local function catmull(a, b, c, d, t)
	local t2 = t * t
	local t3 = t2 * t
	return 0.5
		* (
			(2 * b)
			+ (-a + c) * t
			+ (2 * a - 5 * b + 4 * c - d) * t2
			+ (-a + 3 * b - 3 * c + d) * t3
		)
end

-- Returns (xCenter, westHalfWidth, eastHalfWidth, xWestBank, xEastBank) at local world Z.
function RiverShape.sample(z)
	local pts = RiverShape.ControlPoints
	local n = #pts
	if z <= pts[1][1] then
		local p = pts[1]
		return p[2], p[3], p[4], p[2] - p[3], p[2] + p[4]
	end
	if z >= pts[n][1] then
		local p = pts[n]
		return p[2], p[3], p[4], p[2] - p[3], p[2] + p[4]
	end
	local idx = 1
	for i = 1, n - 1 do
		if z >= pts[i][1] and z <= pts[i + 1][1] then
			idx = i
			break
		end
	end
	local p0 = pts[math.max(1, idx - 1)]
	local p1 = pts[idx]
	local p2 = pts[idx + 1]
	local p3 = pts[math.min(n, idx + 2)]
	local t = (z - p1[1]) / math.max(1e-6, p2[1] - p1[1])
	local xc = catmull(p0[2], p1[2], p2[2], p3[2], t)
	local whw = math.clamp(catmull(p0[3], p1[3], p2[3], p3[3], t), 1.6, 7.2)
	local ehw = math.clamp(catmull(p0[4], p1[4], p2[4], p3[4], t), 1.6, 6.4)
	return xc, whw, ehw, xc - whw, xc + ehw
end

-- Pre-baked LUT for zero per-frame spline math in RenderStepped water flow!
RiverShape.LutZMin = -18.0
RiverShape.LutZMax = 48.0
RiverShape.LutStep = 0.25
RiverShape.Lut = {}
do
	local z = RiverShape.LutZMin
	while z <= RiverShape.LutZMax + 0.001 do
		local xc, whw, ehw, xw, xe = RiverShape.sample(z)
		table.insert(RiverShape.Lut, { z = z, xc = xc, whw = whw, ehw = ehw, xw = xw, xe = xe })
		z += RiverShape.LutStep
	end
end

function RiverShape.sampleFast(z)
	local lut = RiverShape.Lut
	local idx = math.clamp(math.floor((z - RiverShape.LutZMin) / RiverShape.LutStep) + 1, 1, #lut)
	local entry = lut[idx]
	return entry.xc, entry.whw, entry.ehw, entry.xw, entry.xe
end

return RiverShape
