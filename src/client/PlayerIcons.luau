--!strict
-- Draw the same 7x7 glyphs as the PNG sheet without requiring a Roblox image ID.
local glyphs: { [string]: { string } } = {
	HP = { "ff8389", "0110110", "1111111", "1111111", "1111111", "0111110", "0011100", "0001000" },
	Damage = {
		"ffc165",
		"0000111",
		"0001111",
		"0011110",
		"1011100",
		"0111000",
		"0110100",
		"1000000",
	},
	Boost = {
		"6af7ff",
		"0011100",
		"0110110",
		"1101011",
		"1111111",
		"0111110",
		"0011100",
		"0001000",
	},
	Split = {
		"7aeaff",
		"1100011",
		"1100011",
		"1010101",
		"0100010",
		"0010100",
		"0001000",
		"0001000",
	},
	Blast = {
		"ffcb60",
		"1001001",
		"0101010",
		"0011100",
		"1110111",
		"0011100",
		"0101010",
		"1001001",
	},
	Marksman = {
		"72f4ff",
		"0001000",
		"0011100",
		"0100010",
		"1101011",
		"0100010",
		"0011100",
		"0001000",
	},
	Engineer = {
		"ffd05a",
		"0001000",
		"0111110",
		"1101011",
		"1101011",
		"1100011",
		"1111111",
		"0000000",
	},
	MechGunner = {
		"ebbaff",
		"1000001",
		"1111111",
		"1111111",
		"1001001",
		"1101011",
		"0111110",
		"0011100",
	},
}
return function(button: TextButton, id: string)
	local glyph = glyphs[id]
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 16)
	pad.Parent = button
	local icon = Instance.new("Frame")
	icon.Name = "Glyph"
	icon.Size = UDim2.fromOffset(14, 14)
	icon.Position = UDim2.new(0, -14, 0.5, -7)
	icon.BackgroundTransparency = 1
	icon.Parent = button
	for row = 2, 8 do
		for start, run in glyph[row]:gmatch("()(1+)") do
			local line = Instance.new("Frame")
			line.BackgroundColor3 = Color3.fromHex(glyph[1])
			line.BorderSizePixel = 0
			line.Position = UDim2.fromOffset((start - 1) * 2, (row - 2) * 2)
			line.Size = UDim2.fromOffset(#run * 2, 2)
			line.Parent = icon
		end
	end
	return function(show: boolean)
		icon.Visible = show
		pad.PaddingLeft = UDim.new(0, if show then 16 else 0)
	end
end
