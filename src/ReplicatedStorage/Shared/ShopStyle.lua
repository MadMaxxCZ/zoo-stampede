-- forge: ShopStyle 0.1.0
-- The bright colours of every big window (Shop, Upgrades, Index, Awards and any new one): one palette, one place.
-- Game-specific colour maps (a colour per laundromat, per kind of upgrade) go in a separate Shared/ShopMaps module, not here: this file is core.
-- A new window adds its Header here only with a forge change (/forge:poucit); until then give it a colour in ShopMaps.
-- Data and pure functions only; the pieces that draw are in Controllers/ShopKit. Client and tests.
local ShopStyle = {}

local function hex(value)
	return Color3.fromHex(value)
end

-- [key] = { light, base, dark }: a card is light on top, base in the middle, dark at the bottom
ShopStyle.Palette = {
	Green = { hex("#8CF25A"), hex("#3DC93A"), hex("#1E8A2A") },
	Yellow = { hex("#FFE45C"), hex("#FFB81C"), hex("#E07A00") },
	Orange = { hex("#FFB347"), hex("#FF7A1A"), hex("#C9430A") },
	Purple = { hex("#C77DFF"), hex("#8A3FFC"), hex("#4B1BA8") },
	Blue = { hex("#6FD0FF"), hex("#2F8CFF"), hex("#1747C9") },
	Pink = { hex("#FF8AD8"), hex("#F23DB5"), hex("#A4157A") },
	Teal = { hex("#5CF2D6"), hex("#14C4B0"), hex("#0A7F86") },
	Red = { hex("#FF7A7A"), hex("#F03C3C"), hex("#A81B2B") },
	Silver = { hex("#E6ECFF"), hex("#9FB2E0"), hex("#56679A") },
	Far = { hex("#9AA3C7"), hex("#6B74A0"), hex("#3D4470") }, -- locked things and silhouettes
}

ShopStyle.Body = hex("#1B1F3A") -- the body of the window
ShopStyle.Well = hex("#12152B") -- the dark well the pages lie in

-- the bar at the top of each window: { top, bottom }
ShopStyle.Header = {
	Shop = { hex("#FFD23F"), hex("#FF8A00") },
	Upgrades = { hex("#55D6FF"), hex("#2563FF") },
	Index = { hex("#5CF2D6"), hex("#0E9FB0") },
	Awards = { hex("#D98BFF"), hex("#7A2BD6") },
}

ShopStyle.Cycle = { "Green", "Yellow", "Purple", "Orange", "Blue" }
ShopStyle.Owned = Color3.fromRGB(64, 70, 118)

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()

-- light, base, dark of a palette key, or of any colour (a key that does not exist is Far)
function ShopStyle.stops(keyOrColor)
	if typeof(keyOrColor) == "Color3" then
		return keyOrColor:Lerp(WHITE, 0.15), keyOrColor, keyOrColor:Lerp(BLACK, 0.3)
	end
	local stops = ShopStyle.Palette[keyOrColor] or ShopStyle.Palette.Far
	return stops[1], stops[2], stops[3]
end

return ShopStyle
