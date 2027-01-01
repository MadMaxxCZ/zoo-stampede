-- The admin panel: roles, who may what, every button has a command on the server, and the
-- measured strength does what it says on every level. Gets the modules in MODULES;
-- MODULES.Commands = the source of AdminCommands.
local Rules, Menu, Admin, Config = MODULES.Rules, MODULES.AdminMenu, MODULES.AdminRules, MODULES.AdminConfig

local checks = 0
local function check(ok, what)
	checks += 1
	assert(ok, what)
end

-- roles
local function role(who)
	return Admin.role(who, { FullNames = { "Max" }, MiniIds = { 7 }, GroupRank = 254 })
end
check(role({ studio = true, name = "x" }) == "full", "everybody in Studio")
check(role({ studio = true, limit = true, name = "x" }) == "mini", "the limit switch")
check(role({ owner = true, id = 7 }) == "full", "the owner always")
check(role({ id = 7, name = "x", rank = 254 }) == "mini", "a mini id beats the group role")
check(role({ name = "Max" }) == "full", "a full name")
check(role({ name = "x", rank = 254 }) == "full", "the group role Admin")
check(role({ name = "x", rank = 100 }) == nil, "a lower rank is nothing")
check(table.find(Config.MiniIds, 5183239769) ~= nil, "Adam is mini")

-- who may what
check(Admin.allowed("mini", Menu.Commands.money, true, true), "mini on himself")
check(not Admin.allowed("mini", Menu.Commands.money, false, true), "mini not on others")
check(not Admin.allowed("mini", Menu.Commands.money, false, false), "mini not on others in Studio either")
check(Admin.allowed("full", Menu.Commands.money, false, true), "full on others")
check(not Admin.allowed("full", Menu.Commands.reset, false, true), "nobody resets another live")
check(Admin.allowed("full", Menu.Commands.reset, false, false), "but in Studio")
check(not Admin.allowed(nil, Menu.Commands.money, true, true), "no role, nothing")
check(not Admin.allowed("full", Menu.Commands.nonsense, true, true), "unknown command")

-- the menu and the server fit
local used = {}
for _, card in Menu.Cards do
	local section = false
	for _, one in Menu.Sections do
		section = section or one.Key == card.Section
	end
	check(section, card.Title .. ": no such section")
	for _, row in card.Rows do
		if not row.Choice then
			for _, entry in row do
				check(Menu.Commands[entry[2]] ~= nil, "unknown command " .. tostring(entry[2]))
				used[entry[2]] = true
			end
		end
	end
end
for command in Menu.Commands do
	check(used[command], "no button for " .. command)
	check(string.find(MODULES.Commands, "run." .. command .. "[%s(=]") ~= nil, "no server command " .. command)
end

-- the measured strength, on every level
local without = {}
for level = 1, Rules.levels() do
	local track = Rules.trackFor(level)
	local win, close = Rules.needed(level)
	local function play(found)
		local upgrades = { Herd = found.Herd, Horns = found.Horns, Money = 0 }
		return Rules.play(track, upgrades, Rules.best(track, upgrades, 0), 0)
	end
	check(play(win).Win, "level " .. level .. " is not won with the measured strength")
	if close then
		check(Rules.close(play(close)), "level " .. level .. " does not end close")
	else
		table.insert(without, level)
	end
end

return `admin_test: {checks} checks passed, levels with no SO CLOSE: {table.concat(without, " ")}`
