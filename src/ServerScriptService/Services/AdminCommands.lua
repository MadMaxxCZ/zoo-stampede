-- What the admin panel does in this game. Who may is checked before (AdminService). A new
-- thing in the save gets a command here and a button in Shared/AdminMenu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.Shared.Balance)
local Rules = require(ReplicatedStorage.Shared.Rules)
local DataService = require(script.Parent.DataService)
local GameService = require(script.Parent.GameService)

local MOST_MONEY = 1e40
local LEVELS_MOST = 600 -- of an upgrade

-- The data to change, or nil and why not. `help` marks that the panel gave something, so a
-- command asks only after all its checks
local function open(player, help)
	local data = DataService.get(player)
	if not data then
		return nil, "His save is not loaded yet"
	end
	if GameService.running(player) then
		return nil, "He is on a run, wait for the end"
	end
	if help then
		data.helped = true
	end
	return data
end

local function done(player, message)
	GameService.changed(player)
	return message
end

local function whole(value, low, high)
	if type(value) ~= "number" or value % 1 ~= 0 or value < low or value > high then
		return nil
	end
	return value
end

-- he has got to `level`: everything before it is discovered and paid for
local function moveTo(data, level)
	data.level, data.cleared, data.best, data.stuck = level, level - 1, 0, 0
end

local run = {}

function run.road(player, number, star)
	number = whole(number, 1, #Balance.Tracks)
	star = whole(star, 1, Balance.Stars.Most)
	if not number or not star then
		return false, "No such road"
	end
	local data, why = open(player, true)
	if not data then
		return false, why
	end
	local level = (star - 1) * #Balance.Tracks + number
	moveTo(data, level)
	return done(player, "Next run: " .. Rules.trackName(level))
end

function run.allRoads(player)
	local data, why = open(player, true)
	if not data then
		return false, why
	end
	moveTo(data, Rules.levels())
	return done(player, "Every road is open")
end

function run.upgrade(player, kind, step)
	if type(kind) ~= "string" or not Balance.Upgrades[kind] or not whole(step, -LEVELS_MOST, LEVELS_MOST) then
		return false, "No such upgrade"
	end
	local data, why = open(player, true)
	if not data then
		return false, why
	end
	-- a step of 0 = back to nothing
	local level = if step == 0 then 0 else math.clamp(data.upgrades[kind] + step, 0, LEVELS_MOST)
	data.upgrades[kind] = level
	return done(player, `{kind} {level}`)
end

-- Herd and Horns for the road he is on: "win" = just enough, "close" = just not
function run.strength(player, want)
	if want ~= "win" and want ~= "close" then
		return false, "No such strength"
	end
	local data, why = open(player)
	if not data then
		return false, why
	end
	local win, close = Rules.needed(data.level)
	local found = if want == "win" then win else close
	if not found then
		return false, "No step ends so close on this road"
	end
	data.helped = true
	data.upgrades.Herd, data.upgrades.Horns, data.stuck = found.Herd, found.Horns, 0
	return done(player, `Herd {found.Herd}, Horns {found.Horns}`)
end

-- amount 0 = take it all
local function purse(field, word)
	return function(player, amount)
		if type(amount) ~= "number" or amount ~= amount or amount < 0 then
			return false, "No amount"
		end
		local data, why = open(player, true)
		if not data then
			return false, why
		end
		data[field] = if amount == 0 then 0 else math.min(MOST_MONEY, data[field] + amount)
		return done(player, `{word} {Rules.format(data[field])}`)
	end
end
run.money = purse("money", "Money $")
run.gems = purse("gems", "Gems")

-- every item of the first `parts` parts at least at `level`, nothing is taken; parts = 0
-- empties the garden
local function furnish(player, parts, level, message)
	local data, why = open(player, true)
	if not data then
		return false, why
	end
	if parts == 0 then
		data.garden = {}
	end
	for number, part in Balance.Garden.Parts do
		if number <= parts then
			for _, item in part.Items do
				data.garden[item.Id] = math.max(data.garden[item.Id] or 0, level)
			end
		end
	end
	if parts == #Balance.Garden.Parts then
		for _, wonder in Balance.Wonders do
			data.garden[wonder.Id] = 1
		end
	end
	return done(player, message)
end

function run.garden(player, what)
	local parts = #Balance.Garden.Parts
	if what == "empty" then
		return furnish(player, 0, 0, "The garden is empty")
	elseif what == "open" then
		-- enough in every part but the last for the next one to open
		return furnish(player, parts - 1, 2, "Every part of the garden is open")
	elseif what == "full" then
		return furnish(player, parts, #Balance.Garden.Parts[1].Prices, "Everything is built")
	end
	return false, "No such thing"
end

function run.animals(player, what)
	if what ~= "all" and what ~= "none" then
		return false, "No such thing"
	end
	local data, why = open(player, true)
	if not data then
		return false, why
	end
	data.saved = {}
	if what == "all" then
		for _, track in Balance.Tracks do
			data.saved[track.Special] = Balance.Stars.Most
		end
	end
	return done(player, if what == "all" then "All golden animals are home" else "No golden animals")
end

function run.visit(player)
	if not open(player) then
		return false, "Not now"
	end
	if not GameService.toGarden(player) then
		return false, "He has no garden"
	end
	return "In the garden"
end

function run.reset(player)
	local data, why = open(player, true) -- the mark stays over the reset
	if not data then
		return false, why
	end
	DataService.reset(player)
	return done(player, "Everything is as for a new player")
end

local function state(player)
	local data = DataService.get(player)
	if not data then
		return { who = player.DisplayName .. ": the save is not loaded yet" }
	end
	local things, animals = 0, 0
	for _, level in data.garden do
		things += level
	end
	for _ in data.saved do
		animals += 1
	end
	local upgrades = data.upgrades
	return {
		who = `{player.DisplayName}: {data.tries} runs{if data.helped then ", helped by the panel" else ""}`,
		road = `Next run: {Rules.trackName(data.level)}`,
		strength = `Herd {upgrades.Herd}, Horns {upgrades.Horns}, Money sign {upgrades.Money}`,
		purse = `${Rules.format(data.money)}, {Rules.format(data.gems)} gems`,
		garden = `{things} things bought, {animals} golden animals`,
	}
end

return { run = run, state = state }
