local M = require("./Marksman")
local data = require("./Sprites")
local fs = require("@lune/fs")
local frames = {}
local report = {}
for frame = 0, 287 do
	local s = M.sample(frame / 24)
	local old, a = M.draw(data, s, false)
	local new, b = M.draw(data, s, true)
	local dy = if s.rear then 1 else 0
	assert(b.hy - a.hy == dy and b.hx == a.hx)
	assert(math.abs(b.my - a.my - dy) < 1e-5 and b.mx == a.mx)
	local function bottom(buf)
		for y = 103, 0, -1 do
			for x = 60, 88 do
				if buffer.readu8(buf, 4 * (y * 176 + x) + 3) > 127 then
					return y - 11
				end
			end
		end
		return -1
	end
	local l, r = bottom(old), bottom(new)
	assert(r == 76 and l == 76 - dy, `frame {frame}: {l}/{r}`)
	assert(
		buffer.readstring(old, 0, 176 * 4 * (104 - dy)) == buffer.readstring(new, dy * 176 * 4, 176 * 4 * (104 - dy))
	)
	table.insert(frames, buffer.tostring(old) .. buffer.tostring(new))
	table.insert(
		report,
		{ key = b.key, run = s.run, old = l, new = r, fire = s.fire, hx = b.hx, hy = b.hy, mx = b.mx, my = b.my }
	)
end
fs.writeFile("frames.rgba", table.concat(frames))
fs.writeFile("frames.json", require("@lune/serde").encode("json", report))
print("PASS 288 paired frames, sole, grip, muzzle, all layers")
