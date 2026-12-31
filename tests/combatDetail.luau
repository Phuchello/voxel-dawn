-- lune run tests/combatDetail.luau
-- Exercise the real client modules with instrumented services, without a renderer.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local r = require("@lune/roblox")
local tier, refresh, render
local player = {
	GetAttribute = function(_, name)
		assert(name == "VDGraphicsTier")
		return tier
	end,
	GetAttributeChangedSignal = function(_, name)
		assert(name == "VDGraphicsTier")
		return {
			Connect = function(_, fn)
				refresh = fn
			end,
		}
	end,
}
local services = {
	Players = { LocalPlayer = player },
	ReplicatedStorage = { Shared = { Config = { Weapons = {} } } },
	Workspace = {
		FindFirstChild = function()
			return nil
		end,
	},
	RunService = {
		RenderStepped = {
			Connect = function(_, fn)
				assert(not render, "duplicate RenderStepped")
				render = fn
			end,
		},
	},
}
local objects, emissions = {}, {}
local parent = { QualityPolicy = require("../src/client/QualityPolicy") }
local env = {
	script = { Parent = parent },
	game = {
		GetService = function(_, name)
			return assert(services[name])
		end,
	},
	require = function(module)
		return assert(module)
	end,
	Random = {
		new = function()
			return {
				NextNumber = function(_, a, b)
					return (a + b) / 2
				end,
			}
		end,
	},
	Instance = {
		new = function(kind)
			local part = { Kind = kind }
			if kind == "ParticleEmitter" then
				function part:Clear()
					self.cleared = true
				end
				function part:Emit(n)
					assert(self.cleared)
					self.cleared = false
					table.insert(emissions, { em = self, count = n })
				end
			end
			table.insert(objects, part)
			return part
		end,
	},
}
for _, k in
	{
		"Color3",
		"ColorSequence",
		"NumberRange",
		"NumberSequence",
		"Vector2",
		"Vector3",
		"CFrame",
		"Enum",
		"UDim2",
	}
do
	env[k] = r[k]
end
local function loadClient(name)
	return luau.load(fs.readFile("src/client/" .. name .. ".luau"), { environment = env })()
end
local detail = loadClient("CombatDetail")
parent.CombatDetail = detail
local vfx = loadClient("CombatVFX")
local function change(name)
	tier = name
	refresh()
end
local function count(name, visible)
	local n = 0
	for _, obj in objects do
		if (obj.Name == name or obj.Kind == name) and (not visible or obj.Transparency < 1) then
			n += 1
		end
	end
	return n
end
local folder = {}
local point = r.Vector3.new(6, 2, 8)
assert(detail.current().name == "Medium")
change("Unknown")
assert(detail.current().name == "Medium")
detail.spark(folder, 1, point, false, false, true)
assert(emissions[1].count == 2 and emissions[1].em.LightEmission == 0.45)
detail.spark(folder, 1.01, point, true, true, false)
assert(#emissions == 1)
change("High")
for i = 1, 140 do
	local death = i % 2 == 1
	detail.spark(folder, 1 + i * 0.06, point, death, death, false)
	assert(emissions[i + 1].count == (if death then 7 else 4))
end
assert(count("MobSpark") == 14 and count("ParticleEmitter") == 14)
assert(emissions[2].em == emissions[16].em)
change("Low")
detail.spark(folder, 11, point, false, true, false)
assert(#emissions == 141)
print("PASS: tier fallback, 50 ms gate, reduced flashes, 141 bursts reuse 14 emitters")
vfx.Init()
vfx.Init()
local function fire(shots, weapon)
	return vfx.PlayShotEffect({
		WeaponId = weapon or "PixelShotgun",
		Origin = r.Vector3.zero,
		Shots = shots,
	})
end
local hit = { EndPos = point, Damage = 12, IsCrit = true, Killed = true }
local blast = { EndPos = point, Effect = "Blast", Radius = 5 }
for _, spec in { { "Low", 2, 5 }, { "High", 13, 17 }, { "Medium", 8, 10 } } do
	change(spec[1])
	local h, c, k = fire({ hit, blast })
	assert(h and c and k)
	assert(count("Debris", true) == spec[2] and count("Tracer", true) == spec[3])
	change("Low")
	render(1)
	assert(count("Tracer", true) == 0 and count("Debris", true) == 0)
end
change("High")
for _ = 1, 100 do
	local h, c, k = fire({ { EndPos = point }, blast })
	assert(not h and not c and not k)
end
assert(count("Tracer") == 44 and count("Debris") == 80)
assert(count("Tracer", true) == 44 and count("Debris", true) == 80)
render(1)
fire({
	{ Effect = "Split", Origin = point, EndPos = r.Vector3.zero },
	{ EndPos = point, Effect = "Splash" },
}, "Sentry")
assert(count("Tracer", true) == 1 and count("Debris", true) == 0)
print(
	"PASS: 100 simultaneous volleys bounded at 44 tracers/80 debris, cleanup and reuse, hit/crit/kill flags"
)
render(1)
assert(count("DmgAnchor") == 1)
local h, c, k = fire({ { EndPos = point, Damage = 9 } })
assert(h and not c and not k and count("DmgAnchor") == 1)
for _, obj in objects do
	if obj.Kind == "TextLabel" then
		assert(obj.Text == "9" and obj.TextTransparency == 0 and obj.TextStrokeTransparency == 0)
		assert(obj.Parent.Enabled)
	end
end
render(0.51)
for _, obj in objects do
	if obj.Kind == "BillboardGui" then
		assert(not obj.Enabled)
	end
end
print("PASS: critical label reused for regular hit, visibility and expiry reset")
