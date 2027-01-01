-- What the admin window shows in this game: sections, their cards and buttons. Pure data, the
-- window (Controllers/AdminPanel) draws whatever is here and tools/tests/admin_test.lua checks
-- that buttons and commands fit.
--
-- A card: { Section, Title, State = key of AdminCommands.state, Note, Rows }.
-- A row: { { text, command, arg, arg, Color = } ... } or { Choice = key, Options = { { text, value } } }.
-- An arg "$key" is what is picked in the choice `key`. Confirm = this button takes something
-- away: second tap.
local Balance = require(script.Parent.Balance)

local AdminMenu = {}

-- SelfOnly = on a published server nobody may do it to another player; Confirm = second tap
AdminMenu.Commands = {
	road = {}, allRoads = {}, upgrade = {}, strength = {}, money = {}, gems = {},
	garden = {}, animals = {}, visit = {},
	reset = { SelfOnly = true, Confirm = true },
}

AdminMenu.Sections = {
	{ Key = "Roads", Color = "Blue" },
	{ Key = "Herd", Color = "Green" },
	{ Key = "Money", Color = "Yellow" },
	{ Key = "Garden", Color = "Teal" },
	{ Key = "Player", Color = "Red" },
}

local stars = {}
for star = 1, Balance.Stars.Most do
	table.insert(stars, { "★" .. star, star })
end

local roads = { { Choice = "star", Options = stars } }
for number, track in Balance.Tracks do
	if number % 3 == 1 then
		table.insert(roads, {})
	end
	table.insert(roads[#roads], { track.Name, "road", number, "$star" })
end

local function upgrade(kind)
	return { { kind .. " -10", "upgrade", kind, -10 }, { kind .. " +1", "upgrade", kind, 1 },
		{ kind .. " +10", "upgrade", kind, 10 }, { kind .. " 0", "upgrade", kind, 0, Confirm = true } }
end

AdminMenu.Cards = {
	{ Section = "Roads", Title = "Go to a road", State = "road",
		Note = "Pick the stars, then the road. Everything before it is open.", Rows = roads },
	{ Section = "Roads", Title = "The whole game", Rows = { { { "Open every road", "allRoads" } } } },
	{ Section = "Herd", Title = "Strength for this road", State = "road",
		Note = "Measured with the best gates and cages. Then press RUN.",
		Rows = { { { "Just win", "strength", "win" }, { "SO CLOSE", "strength", "close" } } } },
	{ Section = "Herd", Title = "Upgrades", State = "strength",
		Rows = { upgrade("Herd"), upgrade("Horns"), upgrade("Money") } },
	{ Section = "Money", Title = "Money", State = "purse",
		Rows = { { { "+$1K", "money", 1e3 }, { "+$1M", "money", 1e6 }, { "+$1B", "money", 1e9 }, { "+$1T", "money", 1e12 },
			{ "$0", "money", 0, Confirm = true } } } },
	{ Section = "Money", Title = "Gems", State = "purse",
		Rows = { { { "+10", "gems", 10 }, { "+100", "gems", 100 }, { "+1000", "gems", 1000 }, { "0 gems", "gems", 0, Confirm = true } } } },
	{ Section = "Garden", Title = "Garden", State = "garden",
		Rows = { { { "Go there", "visit" } }, { { "Open all parts", "garden", "open" }, { "Build all", "garden", "full" },
			{ "Empty it", "garden", "empty", Confirm = true } } } },
	{ Section = "Garden", Title = "Golden animals", State = "garden",
		Rows = { { { "All home", "animals", "all" }, { "None", "animals", "none", Confirm = true } } } },
	{ Section = "Player", Title = "Reset", State = "who",
		Note = "Money, upgrades, roads, gems and the garden are gone for good.",
		Rows = { { { "Start over", "reset", Color = "Red" } } } },
}

return AdminMenu
