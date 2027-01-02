local palette = {
	k = "100f21",
	s = "282440",
	m = "454569",
	l = "777fa2",
	w = "fff5cb",
	c = "52ede4",
	b = "2489ac",
	n = "1a456d",
	r = "d63754",
	p = "ff7054",
	y = "ffc64d",
	o = "b46030",
	d = "683548",
	a = "463044",
	t = "ec9a47",
	g = "70be80",
	h = "bce985",
	f = "37816d",
	v = "80519b",
	u = "bf79cc",
}
for key, hex in pairs(palette) do
	palette[key] = Color3.fromHex(hex)
end
local hero = [[
.....kkkkkk.....
...kkccwwcckk...
..kcbcccccccbk..
..kbbbbbbbbbck..
.kbbnnkkkkkknbk.
.kbnkskkssskknk.
.kbnkkcwkkcwkkk.
.kbnkkkkkkkkknk.
..knnbbbbbbbnk..
kkkrrrrppprrrk..
krppkrrrrrrrkkk.
krrknkkmmkkknbck
kkkbcnbccbnknbbk
..knnkmnnmkkknk.
...kkkyyykkk.k..
...knnkkknnk....
..kmmnk.knmmk...
..kkkkk.kkkkk...]]
local walker = [[
....kkkkkk....
..kkhhggghkk..
.khhgggggfggk.
.kgggfgggggfk.
.kgfkkkggkkfk.
.kffkprggrpfk.
..kfgffkkffk..
...kffkwwkk...
..kkvkkkkvkk..
.kggkvvuvkggk.
.kffkmvvvkffk.
..kkknmmnkkk..
...kmnkkmnk...
..kssk..kssk..
..kkkk..kkkk..]]
local boss = [[
.kk...............kk.
.kyk....kkkkk....kyk.
.kotk.kkrrrrrkk.ktok.
..koykrrppppprrkyok..
...kdrrdrprprdrrdk...
...krddkkrrrkkddrk...
.kkkrrkkkkrkkkkrrkkk.
kpykrkwwwkkkwwwkrkypk
kyrkkdkyykkkyykdkkryk
krdrkkdkkrrrkkdkkrdrk
kdddrkkkrdrdrkkkrdddk
.kkkkrrkkrrrkkrrkkkk.
.krrkdrrokykorrdkrrk.
.kddkkdrkywykrdkkddk.
krrrdkddrkykrddkdrrrk
kdddk.kddrrrddk.kdddk
ksssk.kkkyyykkk.ksssk
.kkk.krrdkkkdrrk.kkk.
.....kdddk.kdddk.....
....ksssdk.kdsssk....
....kkkkkk.kkkkkk....]]
local crate = [[
kkkkkkkkkkkkkkkk
kllmmmmmmmmmmmlk
kmttoottooootomk
kmootoootooootmk
kmtttooottoootmk
kllmmmmmmmmmmmlk
kskkkkkkkkkkkksk
kmttoooooooottmk
kmotttddddtttomk
kmddottttttoddmk
kmdddottttodddmk
kmddtttootttddmk
kmtttoddddotttmk
kllmmmmmmmmmmllk
kssaaaaaaaaaassk
kkkkkkkkkkkkkkkk]]
local gun = [[
...kkk..........
..kcckkkkkkkkkk.
kkkllllllcccllkk
kmmmsssssbbbswwk
kkkskkkkkkkkkkkk
...kk...........]]
local beacon = [[
.....kk.....
....kyyk....
...ktyytk...
..kllllllk..
..kssssssk..
...ktyytk...
...kywwyk...
...kywwyk...
...ktyytk...
..kmmmmmmk..
..kskllksk..
.kmmkttkmmk.
.kssssssssk.
kkkkkkkkkkkk]]

-- Facing variants share the torso and boots. Mirror the profile for west.
local function poses(front, east, north)
	local function head(rows)
		local cut = 1
		for _ in rows:gmatch("[^\n]+") do
			cut = assert(front:find("\n", cut, true)) + 1
		end
		return rows .. "\n" .. front:sub(cut)
	end
	local right = head(east)
	local left = right:gsub("[^\n]+", string.reverse)
	return { south = front, east = right, north = head(north), west = left }
end
local player = poses(
	hero,
	[[
.....kkkkkk.....
...kkccwwcckk...
..kcbcccccccbk..
..kbbbbbbbbbbck.
.kbbnbbnkkkkkkk.
.kbnnnnkkssskkk.
.kbnmbnkkkcwkkk.
.knnnnnkkkkkkkk.
..knnnbbbbbbbk..
kkkrrrrppprrrk..
krppkrrrrrrrkkk.]],
	[[
.....kkkkkk.....
...kkccwwcckk...
..kcbcccccccbk..
..kbbbbbbbbbck..
.kbbbnnnnnnbbbk.
.kbnnnmbbmnnnbk.
.knnnnkccknnnnk.
.knnnnnnnnnnnnk.
..knnbbbbbbbnk..
..krrrrppprrrkkk
..kkrrrrrrrrpprk
.kbnkkmmmmkknrrk
.kbnkknbbnkknkkk
..knnkmnnmkkknk.]]
)
local zombie = poses(
	walker,
	[[
....kkkkkk....
..kkhhggghkk..
.khhgggggfggk.
.kgggggfgggfk.
.kgfggggkkkfk.
.kffgfggkprfk.
..kfffgggfkkk.
...kfffkkwwk..
..kkvkkkkvkk..
..kvkvvuvkgggk
..kfkmvvvkfffk]],
	[[
....kkkkkk....
..kkhhggghkk..
.khhgggggfggk.
.kgggggfgggfk.
.kggffgggfggk.
.kffgfffffgfk.
..kffffffffk..
...kffffffk...
..kkvkkkkvkk..
.kggkvvuvkggk.
.kffkmvvvkffk.]]
)
local warden = poses(
	boss,
	[[
.kk...............kk.
.kyk....kkkkk....kyk.
.kotk.kkrrrrrkk.ktok.
..koykrrppppprrkyok..
...kdrrdrprprdrrdk...
...krddkkrrrkkddrk...
.kkkrrkkkkrkkkkrrkkk.
kpykrkrrrdkkkwwwrkypk
kyrkkdddrdkkkkyydkryk
krdrkkdkkrrrkkdkkrdrk]],
	[[
.kk...............kk.
.kyk....kkkkk....kyk.
.kotk.kkrrrrrkk.ktok.
..koykrrppppprrkyok..
...kdrrdrprprdrrdk...
...krddkkrrrkkddrk...
.kkkrrkkkkrkkkkrrkkk.
kpykrkdrddrddrdkrkypk
kyrkkddddrrrddddkkryk
krdrkkdddrprdddkkrdrk
kdddrkkkrdrdrkkkrdddk
.kkkkrrkkrrrkkrrkkkk.
.krrkddrrrprrrddkrrk.
.kddkkddrrrrrddkkddk.
krrrdkddddrddddkdrrrk]]
)
return {
	palette = palette,
	Hero = player,
	Walker = zombie,
	Runner = zombie,
	CrimsonWarden = warden,
	Crate = { south = crate },
	Beacon = { south = beacon },
	Gun = { south = gun },
}
