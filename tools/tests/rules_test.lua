-- Checks Shared/Balance and Shared/Rules. Two ways to run it:
--   Without Studio: lune run tools/tests/run.luau   (also lets the robot play the whole game)
--   Studio, Edit mode: the whole file through execute_luau (the modules are cloned, so a
--   changed source is read again; the robot is skipped).
local Balance, Rules, Robot, Schema
if game then
	local fresh = game.ReplicatedStorage.Shared:Clone()
	fresh.Name = "SharedFresh"
	fresh.Parent = game.ReplicatedStorage
	local loaded, result = pcall(function()
		return { require(fresh.Balance), require(fresh.Rules) }
	end)
	fresh:Destroy()
	assert(loaded, result)
	Balance, Rules = result[1], result[2]
else
	Balance, Rules, Robot, Schema = MODULES.Balance, MODULES.Rules, MODULES.Robot, MODULES.Schema
end

local checks, failed = 0, {}
local function ok(value, message)
	checks += 1
	if not value then
		table.insert(failed, message)
	end
end
local function near(a, b)
	return math.abs(a - b) < 1e-6
end

-- Tracks: events in order, everything a builder needs is there
for number, track in Balance.Tracks do
	local at, specials = 0, 0
	ok(Balance.Power[track.Special] ~= nil, track.Id .. " special animal exists")
	for _, other in Balance.Tracks do
		ok(other == track or other.Special ~= track.Special, track.Id .. " has a golden animal of its own")
	end
	for i, event in track.Events do
		local name = `{track.Id} {event.At} %`
		ok(event.At > at, name .. " comes after the one before")
		at = event.At
		local kinds = (if event.Gate then 1 else 0) + (if event.Wall then 1 else 0) + (if event.Cage then 1 else 0)
			+ (if event.Hazard then 1 else 0) + (if event.Crane then 1 else 0) + (if event.Cake then 1 else 0)
		ok(not (event.Hazard or event.Crane or event.Cake) or event.Side == 1 or event.Side == -1,
			name .. " stands at a side")
		ok(not event.Split or (event.Wall and event.At < 100 and #event.Split == 2), name .. " only a wall on the way splits")
		ok(kinds == 1, name .. " is one thing")
		if event.Gate then
			ok(#event.Gate == 2, name .. " has two sides")
			for _, side in event.Gate do
				ok(side.Times or side.Evolve or (Balance.Power[side.Animal] and side.Count > 0), name .. " side is known")
			end
		elseif event.Cage then
			ok(event.Side == 1 or event.Side == -1, name .. " cage stands at a side")
			ok((if event.Special then 1 else 0) + (if event.Inside then 1 else 0) + (if event.Treasure then 1 else 0) == 1,
				name .. " cage holds the special one, helpers or a treasure")
			specials += if event.Special then 1 else 0
		end
	end
	ok(at == 100 and track.Events[#track.Events].Wall, track.Id .. " ends with a wall")
	ok(specials == 1, track.Id .. " has one special animal")
	ok(number == 1 or track.Pay > Balance.Tracks[number - 1].Pay, track.Id .. " pays more than the track before")
end

-- The herd at the start: exactly the power of the level, never weaker after a purchase
for level = 0, 40 do
	local herd = Rules.startHerd(level)
	ok(Rules.power(herd, 1) == Balance.Power.Hen * math.round(Balance.StartPower * Rules.effect("Herd", level)), "power of herd level " .. level)
	ok(level == 0 or Rules.power(herd, 1) >= Rules.power(Rules.startHerd(level - 1), 1), "herd grows at level " .. level)
	ok(level > 26 or Rules.count(herd) <= Balance.ShownAnimals, "the herd at the start can be drawn whole at level " .. level)
end
ok(Rules.count(Rules.startHerd(0)) == 3 and Rules.startHerd(0).Hen == 3, "starts with three hens")
for kind in Balance.Upgrades do
	for level = 0, 40 do
		ok(Rules.price(kind, level + 1) > Rules.price(kind, level), kind .. " gets dearer")
	end
end

-- Gates and cages
local herd = { Hen = 3, Goat = 1, Cow = 0, Lion = 0, Tiger = 0, Rhino = 0, Elephant = 0 }
Rules.join(herd, { Times = 2 })
ok(herd.Hen == 6 and herd.Goat == 2 and Rules.power(herd, 1) == 120, "x2 doubles everybody")
Rules.join(herd, { Animal = "Cow", Count = 1 })
ok(herd.Cow == 1 and Rules.count(herd) == 9, "+1 cow")

-- A mummy or a T-Rex: a fifth of the herd sits down
local many = { Hen = 10, Goat = 5, Cow = 1, Lion = 0, Tiger = 0, Rhino = 0, Elephant = 0 }
local lost = Rules.catch(many)
ok(many.Hen == 8 and many.Goat == 4 and many.Cow == 1 and lost.Hen == 2 and lost.Goat == 1, "a fifth of every kind sits down")
local few = { Hen = 3, Goat = 0, Cow = 0, Lion = 0, Tiger = 0, Rhino = 0, Elephant = 0 }
ok(Rules.catch(few).Hen == 1 and few.Hen == 2, "a small herd loses one")
local alone = { Hen = 1, Goat = 0, Cow = 0, Lion = 0, Tiger = 0, Rhino = 0, Elephant = 0 }
ok(next(Rules.catch(alone)) == nil and alone.Hen == 1, "the last one is never taken")
local danger = { Id = "Test", Special = "Goat", WallScale = 1, Events = { { At = 10, Hazard = "Mummy", Side = 1 }, { At = 100, Wall = 30 } } }
local fresh = { Herd = 0, Horns = 0, Money = 0 }
ok(Rules.play(danger, fresh, {}, 0).Win, "dodged: all three hens are there")
ok(not Rules.play(danger, fresh, { true }, 0).Win, "caught: two hens are not enough")
ok(Rules.decode(danger, { 1, 0 })[1] == true and Rules.decode(danger, { 0, 0 })[1] == false, "the danger is read from the client")

-- The crane brings more of every kind, monkey magic moves everybody one kind up
local load = { Hen = 10, Goat = 0, Cow = 1, Lion = 0, Tiger = 0, Rhino = 0, Elephant = 4 }
Rules.reinforce(load)
ok(load.Hen == 13 and load.Goat == 0 and load.Cow == 2 and load.Elephant == 5, "the crane brings a part more, at least one")
local apes = { Hen = 2, Goat = 3, Cow = 1, Lion = 2, Tiger = 3, Rhino = 5, Elephant = 4 }
Rules.join(apes, { Evolve = true })
ok(apes.Hen == 0 and apes.Goat == 2 and apes.Cow == 3 and apes.Lion == 1 and apes.Tiger == 2
	and apes.Rhino == 3 and apes.Elephant == 11,
	"everybody one kind up, the elephants bring friends")
local plain = { Herd = 0, Horns = 0, Money = 0 }
local function on(events)
	return { Id = "Test", Special = "Goat", WallScale = 1, Pay = 100, Events = events }
end
-- the split wall: the chosen half alone counts
local split = on({ { At = 50, Wall = 30, Split = { 2, 1 } }, { At = 100, Wall = 10 } })
ok(Rules.hardness(split, split.Events[1], 1) == 60 and Rules.hardness(split, split.Events[1], 2) == 30, "two halves")
ok(not Rules.play(split, plain, { 1 }, 0).Win and Rules.play(split, plain, { 2 }, 0).Percent > 50, "the weaker half gives way")
ok(Rules.decode(split, { 2, 0 })[1] == 2 and Rules.decode(split, { 0, 0 })[1] == 1, "the half is read from the client")
-- the cake: twice as strong, for one wall only
local cake = on({ { At = 10, Cake = true, Side = 1 }, { At = 50, Wall = 60 }, { At = 100, Wall = 10 } })
ok(Rules.play(cake, plain, { true }, 0).Percent > 50, "fed hens break a wall twice their power")
ok(not Rules.play(cake, plain, {}, 0).Win, "not without the cake")
local twice = on({ { At = 10, Cake = true, Side = 1 }, { At = 50, Wall = 20 }, { At = 100, Wall = 30 } })
ok(not Rules.play(twice, plain, { true }, 0).Win, "after its wall the cake is eaten up")
ok(Rules.decode(cake, { 1 })[1] == true and Rules.decode(cake, {})[1] == false, "the cake is read from the client")
-- the crane in a run
local crane = on({ { At = 10, Crane = true, Side = -1 }, { At = 100, Wall = 40 } })
ok(Rules.play(crane, plain, { true }, 0).Win and not Rules.play(crane, plain, {}, 0).Win, "the fourth hen comes by crane")
ok(Rules.decode(crane, { 1 })[1] == true, "the crane is read from the client")
-- the sand castle: a treasure is money, not animals
local castle = on({ { At = 10, Cage = 20, Side = 1, Treasure = true }, { At = 100, Wall = 10 } })
local dug = Rules.play(castle, plain, { true }, 0)
ok(dug.Win and dug.Treasures == 1 and Rules.play(castle, plain, {}, 0).Treasures == 0, "a broken castle gives its treasure")
ok(Rules.pay(castle, 100, 0, true, 1) - Rules.pay(castle, 100, 0, true) == math.round(100 * Balance.Treasure.Pay),
	"the treasure pays once, a win does not double it")
local dugRows, dugSum = Rules.receipt(castle, 100, 2, true, 1), 0
for _, row in dugRows do
	dugSum += row.Amount
end
ok(dugSum == Rules.pay(castle, 100, 2, true, 1) and dugRows[#dugRows].Kind == "Treasure", "rows with a treasure add up")

-- Choosing a road: only the discovered ones, each on its highest discovered star
local roads = #Balance.Tracks
ok(Rules.road(1, 1) == 1 and Rules.road(1, 2) == nil, "a new player knows the zoo only")
ok(Rules.road(3, 1) == 1 and Rules.road(3, 3) == 3 and Rules.road(3, 4) == nil, "the roads reached so far")
ok(Rules.road(roads + 2, 1) == roads + 1 and Rules.road(roads + 2, 2) == roads + 2 and Rules.road(roads + 2, 3) == 3,
	"with stars: the newest star of each road")
ok(Rules.road(3, 0) == nil and Rules.road(3, 1.5) == nil and Rules.road(3, "1") == nil and Rules.road(3, roads + 1) == nil,
	"nonsense is no road")
ok(Rules.chosen(3, 0) == 3 and Rules.chosen(3, 1) == 1 and Rules.chosen(3, 9) == 3, "no pick or a bad one = go on")

-- One run
local zoo, none = Balance.Tracks[1], { Herd = 0, Horns = 0, Money = 0 }
local first = Rules.play(zoo, none, { 1 }, 0)
ok(not first.Win and near(first.Left, 10) and first.Hard == 80, "the first run ends one short at the first wall")
ok(Rules.close(first), "and that is honestly close")
ok(first.Seconds < 12, "the first run is short")
ok(not Rules.close({ Win = false, Left = 20, Hard = 80 }) and not Rules.close({ Win = true, Left = 0, Hard = 10 }), "not close")
local strong = { Herd = 30, Horns = 30, Money = 0 }
local all, noCage = {}, {}
for i, event in zoo.Events do
	all[i] = if event.Gate then 1 elseif event.Cage then true else nil
	noCage[i] = if event.Gate then 1 else nil
end
ok(Rules.play(zoo, strong, all, 0).Win and Rules.play(zoo, strong, all, 0).Special, "a strong herd brings the special animal home")
ok(Rules.play(zoo, strong, noCage, 0).Win and not Rules.play(zoo, strong, noCage, 0).Special, "past the cage = no special animal")
ok(Rules.play(zoo, none, {}, 0).Percent <= Rules.play(zoo, { Herd = 3, Horns = 0, Money = 0 }, {}, 0).Percent, "more herd = at least as far")
ok(not Rules.play(zoo, none, { 1, nil, 1, true, nil, 1, "x", nil, 9 }, 0).Win, "nonsense from a client does not win")

-- The run step by step: the client draws it with the same functions the server pays by
local run = Rules.begin(none, 0)
ok(Rules.count(run.Herd) == 3 and run.Strength == 1 and not run.Special, "a run starts with the herd of the level")
local animal, count, left = Rules.ram(run, zoo, 80, 1)
ok(animal == "Hen" and count == 1 and near(left, 70) and run.Herd.Hen == 2, "one ram: the weakest animal, one hit")
animal, count, left = Rules.ram(run, zoo, 70, math.huge)
ok(count == 2 and near(left, 50) and run.Herd.Hen == 0, "the rest of the hens together")
ok(Rules.ram(run, zoo, 50, 1) == nil, "nobody left to ram")
run.Special = true
animal, count, left = Rules.ram(run, zoo, 50, 1)
ok(animal == zoo.Special and near(left, 20) and not run.Special, "the special one rams last")
run.Herd.Hen = 1e15
animal, count, left = Rules.ram(run, zoo, 4e15, math.huge)
ok(count == 4e14 and left == 0, "a huge herd is counted at once")

-- Choices as the client sends them: a dense list, 0 = nothing was chosen there
local sent = {}
for i, event in zoo.Events do
	sent[i] = if event.Gate then 2 elseif event.Cage then 1 else 0
end
local read = Rules.decode(zoo, sent)
ok(read[1] == 2 and read[2] == nil and read[4] == true, "choices are read by the kind of the event")
ok(Rules.decode(zoo, "x")[1] == 1 and Rules.decode(zoo, { "a", {}, -5 })[1] == 1, "nonsense reads as left and past")
ok(next(Rules.decode(zoo, nil), nil) ~= nil, "nothing at all still gives gates")

-- Stars: after the four tracks they come again, harder and better paid
ok(Rules.levels() == #Balance.Tracks * Balance.Stars.Most, "levels")
local number, star = Rules.split(1)
ok(number == 1 and star == 1, "level 1 is the first track")
number, star = Rules.split(#Balance.Tracks + 2)
ok(number == 2 and star == 2, "the second time round has two stars")
ok(Rules.advance(1) == 2 and Rules.advance(Rules.levels()) == Rules.levels(), "a win leads on, the last level stays")
ok(Rules.trackFor(1).Events == zoo.Events and Rules.trackFor(1).WallScale == zoo.WallScale, "the first star is the table")
for level = 2, Rules.levels() do
	local before, here = Rules.trackFor(level - 1), Rules.trackFor(level)
	local function last(t)
		return t.Events[#t.Events].Wall * t.WallScale
	end
	ok(last(here) > last(before), "the last wall grows at level " .. level)
	ok(here.Pay > before.Pay, "pay grows at level " .. level)
end
ok(Rules.trackName(1) == "The Zoo" and Rules.trackName(5) == "The Jungle" and Rules.trackName(#Balance.Tracks + 1) == "The Zoo ★2", "names")
ok(zoo.Events[1].Gate[1].Count == 4, "scaling does not touch the table")
for _, track in Balance.Tracks do
	ok(type(track.Name) == "string", track.Id .. " has a name for the card")
end

-- The garden
ok(Rules.gems(false) == 10 and Rules.gems(true) == 15, "gems of a win")
ok(Rules.gems(false, true) == 20 and Rules.gems(true, true) == 30, "gems of a win with the pass")
local owned = {}
ok(Rules.gardenPrice(owned, "FlowerBed") == 10 and Rules.gardenPrice(owned, "Nothing") == nil, "first price")
ok(Rules.gardenPrice(owned, "Slide") == nil, "the pond is closed at the start")
owned = { FlowerBed = 3, AppleTree = 3, HayPile = 3, Bench = 3 }
ok(Rules.gardenPrice(owned, "Slide") == 20 and Rules.gardenPrice(owned, "Boat") == nil, "the pond opens, a boat needs water")
ok(Rules.gardenPrice(owned, "FlowerBed") == nil, "three levels and no more")
for _, item in Balance.Garden.Parts[1].Items do
	owned[item.Id] = 3
end
ok(Rules.readGarden(Rules.packGarden(owned)).Barn == 3 and next(Rules.readGarden("")) == nil, "the garden as text")
for _, wonder in Balance.Wonders do
	ok(Rules.gardenPrice({}, wonder.Id) == wonder.Price and Rules.gardenPrice({ [wonder.Id] = 1 }, wonder.Id) == nil,
		wonder.Id .. " is bought once")
	ok(Rules.readGarden(Rules.packGarden({ [wonder.Id] = 1 }))[wonder.Id] == 1, wonder.Id .. " as text")
end
ok(Rules.boost(0) == 1 and Rules.boost(nil) == 1 and Rules.boost(1) == Balance.Boost.Money, "the boost")
ok(Rules.clock(899) == "14:59" and Rules.clock(86400) == "24:00:00", "the time left")
-- Short numbers, rounded up, never 1000K
for value, text in { [0] = "0", [1] = "1", [7.2] = "8", [999] = "999", [1000] = "1K", [1940] = "1.9K", [104000] = "104K",
	[999500] = "1M", [10800000] = "11M" } do
	ok(Rules.format(value) == text, `format {value} = {Rules.format(value)}, not {text}`)
end
ok(Rules.format(1500) == "1.5K", "one decimal under ten")
-- a gate or a cage shows the power it adds: what the herd has after it minus what it had
do
	local herd = { Hen = 2, Goat = 0, Cow = 1, Lion = 0, Tiger = 0, Rhino = 0, Elephant = 0 }
	local what = { Animal = "Rhino", Count = 16 }
	local before = Rules.power(herd, 2.5)
	Rules.join(herd, what)
	ok(near(Rules.joinPower(what, 2.5), Rules.power(herd, 2.5) - before), "power a gate adds")
end
-- every animal has a whole power with any horns, so a sign shows exactly what the herd grows by
for horns = 0, 30 do
	local strength = Rules.strength(horns, 0)
	local herd = { Hen = 7, Goat = 1, Cow = 1, Lion = 0, Tiger = 0, Rhino = 0, Elephant = 0 }
	local what = { Animal = "Lion", Count = 3 }
	local before = Rules.power(herd, strength)
	Rules.join(herd, what)
	ok(before == math.floor(before) and Rules.power(herd, strength) - before == Rules.joinPower(what, strength),
		`horns {horns}: the sign adds up`)
end
-- the power of the herd is rounded down: never a number that looks enough and is not
for value, text in { [20.4] = "20", [20.999] = "20", [21] = "21", [20.99999999] = "21", [999.7] = "999" } do
	ok(Rules.formatPower(value) == text, `power {value} = {Rules.formatPower(value)}, not {text}`)
end

-- the table of animals: one animal with its horns
ok(Rules.animalPower("Hen", 0) == "10" and Rules.animalPower("Hen", 1) == "12", "a hen and her horns")
ok(Rules.animalPower("Rhino", 19) == "8K", "a rhino with many horns")
ok(Rules.animalPower("Elephant", 19) == "22K", "big numbers are short")

-- Quiet help for who is stuck
ok(Rules.help(0) == 0 and Rules.help(Balance.Help.After - 1) == 0 and Rules.help(Balance.Help.After) > 0, "help starts late")
ok(Rules.help(99) == Balance.Help.Max, "help has a ceiling")

-- Money: farther and richer pays more, a win pays the most, crashing on purpose does not pay
for _, track in Balance.Tracks do
	local before, perSecond = 0, 0
	for _, event in track.Events do
		if event.Wall then
			local pay = Rules.pay(track, event.At, 0, false)
			local rate = pay / (event.At / Balance.Speed + 5)
			ok(pay > before and rate > perSecond, `{track.Id} {event.At} %: farther pays more, also per second`)
			before, perSecond = pay, rate
		end
	end
	ok(Rules.pay(track, 50, 3, false) > Rules.pay(track, 50, 2, false), track.Id .. ": same distance pays more after a purchase")
	ok(Rules.pay(track, 100, 0, true) > before, track.Id .. ": a win pays the most")
end
ok(Rules.income({}) == 0 and Rules.income({ 1, 2 }) > Rules.income({ 1 }), "island income")

-- What the card says the money is for: the rows add up to what is paid, and the "+$" that
-- jumps at every wall adds up to the row of the walls
for number, track in Balance.Tracks do
	for _, level in { 0, 3, 12 } do
		for _, case in { { 0, false }, { 12, false }, { 46, false }, { 99, false }, { 100, true } } do
			local percent, win = case[1], case[2]
			local rows = Rules.receipt(track, percent, level, win)
			local sum = 0
			for _, row in rows do
				ok(row.Amount > 0, `receipt {number} {percent}%: row {row.Kind} is not empty`)
				sum += row.Amount
			end
			ok(sum == Rules.pay(track, percent, level, win), `receipt {number} {percent}% level {level}: rows add up`)
			local pops, walls = 0, 0
			for i, event in track.Events do
				if event.Wall and (win or event.At < percent) then
					pops += Rules.wallPay(track, i)
					walls += 1
				end
			end
			ok(rows[1].Kind == (if walls > 0 then "Walls" else "Try"), `receipt {number} {percent}%: first row`)
			ok(walls == 0 or (rows[1].Walls == walls and rows[1].Amount == pops), `receipt {number} {percent}%: pops`)
		end
	end
end

-- The robot plays the whole game (only without Studio): the pace of docs/PLAN.md
if Robot then
	for _, skill in { 1, 0.7, 0.4 } do
		local wins = 0
		for _, run in Robot.game(skill, 97, Rules.levels()) do
			if run.Win then
				wins += 1
			end
			ok(run.Try <= 12, `robot {skill} stars: {run.Try} tries at level {run.Level}`)
		end
		ok(wins == Rules.levels(), `robot {skill}: every star of every track`)
	end
	for _, skill in { 1, 0.7, 0.4 } do
		for seed = 1, 20 do
			local runs = Robot.game(skill, seed * 97)
			local name = `robot {skill} seed {seed}`
			local wins, firstWin, longest = 0, nil, 0
			for i, run in runs do
				if i <= 3 then
					ok(run.Bought.Herd + run.Bought.Horns + run.Bought.Money > 0, `{name}: run {i} buys something`)
				end
				if run.Win then
					wins += 1
					firstWin = firstWin or run.Try
				end
				longest = math.max(longest, run.Try)
				ok(run.Seconds <= 45, `{name}: run {i} is not longer than 45 s`)
			end
			ok(wins == #Balance.Tracks, name .. ": wins every track")
			ok(firstWin and firstWin >= 3 and firstWin <= 6, `{name}: first win in try {firstWin}`)
			ok(longest <= 15, `{name}: {longest} tries at one track`)
		end
	end
end

-- What is saved (ServerScriptService/Services/DataSchema), only without Studio
if Schema then
	local function same(a, b)
		if type(a) ~= "table" or type(b) ~= "table" then
			return a == b
		end
		for key, value in a do
			if not same(value, b[key]) then
				return false
			end
		end
		for key in b do
			if a[key] == nil then
				return false
			end
		end
		return true
	end
	local deps = { passUse = function() end }
	ok(same(Schema.migrate(nil, deps), Schema.migrate(Schema.defaults(), deps)), "data: a new player is the same both ways")
	local new = Schema.migrate(nil, deps)
	ok(new.level == 1 and new.money == 0 and new.gems == 0 and new.upgrades.Herd == 0, "data: a new player starts at zero")
	ok(Schema.defaults().garden ~= Schema.defaults().garden, "data: every player gets his own tables")
	local old = Schema.migrate({ money = 50, upgrades = { Herd = 2 }, level = 999 }, deps)
	ok(old.money == 50 and old.upgrades.Herd == 2, "data: what was saved stays")
	ok(old.upgrades.Horns == 0 and old.gems == 0 and next(old.garden) == nil, "data: what was missing is filled in")
	ok(old.level == Rules.levels(), "data: a level that is no more becomes the last one")

	local shown = {}
	local player = { SetAttribute = function(_, name, value) shown[name] = value end }
	local data = Schema.defaults()
	data.money, data.gems, data.level, data.best, data.stuck = 70, 25, 6, 31.5, 2
	data.upgrades.Money = 3
	data.garden.HayPile = 2
	data.saved.Cow, data.saved.Goat = 1, 2
	Schema.publish(player, data)
	ok(shown.Money == 70 and shown.Gems == 25 and shown.Level == 6 and shown.Best == 31.5 and shown.Stuck == 2,
		"data: the numbers reach the client")
	ok(shown.Herd == 0 and shown.Horns == 0 and shown.MoneyLevel == 3, "data: the upgrades reach the client")
	ok(shown.Garden == "HayPile:2" and shown.Saved == "Goat:2,Cow:1", "data: the garden reaches the client")
end

assert(#failed == 0, `{#failed} of {checks} failed:\n` .. table.concat(failed, "\n", 1, math.min(#failed, 20)))
return `rules_test: {checks} checks passed`
