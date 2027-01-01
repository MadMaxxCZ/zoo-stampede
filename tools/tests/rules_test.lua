-- Checks Shared/Balance and Shared/Rules. Two ways to run it:
--   Without Studio: lune run tools/tests/run.luau   (also lets the robot play the whole game)
--   Studio, Edit mode: the whole file through execute_luau (the modules are cloned, so a
--   changed source is read again; the robot is skipped).
local Balance, Rules, Robot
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
	Balance, Rules, Robot = MODULES.Balance, MODULES.Rules, MODULES.Robot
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
	for i, event in track.Events do
		local name = `{track.Id} {event.At} %`
		ok(event.At > at, name .. " comes after the one before")
		at = event.At
		local kinds = (if event.Gate then 1 else 0) + (if event.Wall then 1 else 0) + (if event.Cage then 1 else 0)
		ok(kinds == 1, name .. " is one thing")
		if event.Gate then
			ok(#event.Gate == 2, name .. " has two sides")
			for _, side in event.Gate do
				ok(side.Times or (Balance.Power[side.Animal] and side.Count > 0), name .. " side is known")
			end
		elseif event.Cage then
			ok(event.Side == 1 or event.Side == -1, name .. " cage stands at a side")
			ok((event.Special == true) ~= (event.Inside ~= nil), name .. " cage holds the special one or helpers")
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
	ok(Rules.power(herd, 1) == math.round(Balance.StartPower * Rules.effect("Herd", level)), "power of herd level " .. level)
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
local herd = { Hen = 3, Goat = 1, Cow = 0, Rhino = 0, Elephant = 0 }
Rules.join(herd, { Times = 2 })
ok(herd.Hen == 6 and herd.Goat == 2 and Rules.power(herd, 1) == 12, "x2 doubles everybody")
Rules.join(herd, { Animal = "Cow", Count = 1 })
ok(herd.Cow == 1 and Rules.count(herd) == 9, "+1 cow")

-- One run
local zoo, none = Balance.Tracks[1], { Herd = 0, Horns = 0, Money = 0 }
local first = Rules.play(zoo, none, { 1 }, 0)
ok(not first.Win and near(first.Left, 1) and first.Hard == 8, "the first run ends one short at the first wall")
ok(Rules.close(first), "and that is honestly close")
ok(first.Seconds < 12, "the first run is short")
ok(not Rules.close({ Win = false, Left = 2, Hard = 8 }) and not Rules.close({ Win = true, Left = 0, Hard = 1 }), "not close")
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
local animal, left = Rules.ramOne(run, zoo, 8)
ok(animal == "Hen" and near(left, 7) and run.Herd.Hen == 2, "one ram: the weakest animal, one hit")
Rules.ramOne(run, zoo, 7)
Rules.ramOne(run, zoo, 6)
ok(Rules.ramOne(run, zoo, 5) == nil, "nobody left to ram")
run.Special = true
animal, left = Rules.ramOne(run, zoo, 5)
ok(animal == zoo.Special and near(left, 2) and not run.Special, "the special one rams last")

-- Choices as the client sends them: a dense list, 0 = nothing was chosen there
local sent = {}
for i, event in zoo.Events do
	sent[i] = if event.Gate then 2 elseif event.Cage then 1 else 0
end
local read = Rules.decode(zoo, sent)
ok(read[1] == 2 and read[2] == nil and read[4] == true, "choices are read by the kind of the event")
ok(Rules.decode(zoo, "x")[1] == 1 and Rules.decode(zoo, { "a", {}, -5 })[1] == 1, "nonsense reads as left and past")
ok(next(Rules.decode(zoo, nil), nil) ~= nil, "nothing at all still gives gates")

-- The same track after a win: walls twice as hard, the rest the same
local second = Rules.trackFor(1, 1)
ok(second.WallScale == zoo.WallScale * 2 and second.Events == zoo.Events and zoo.WallScale == 1, "round 1 doubles the walls only")
ok(Rules.trackFor(1, 0).WallScale == zoo.WallScale, "round 0 is the track itself")

-- A win leads to the next track; after the last one it is played again, walls harder
local nextTrack, nextRound = Rules.advance(1, 0)
ok(nextTrack == 2 and nextRound == 0, "a win on the first track leads to the second")
nextTrack, nextRound = Rules.advance(#Balance.Tracks, 0)
ok(nextTrack == #Balance.Tracks and nextRound == 1, "the last track comes again, harder")
for _, track in Balance.Tracks do
	ok(type(track.Name) == "string", track.Id .. " has a name for the card")
end

-- Short numbers, rounded up, never 1000K
for value, text in { [0] = "0", [1] = "1", [7.2] = "8", [999] = "999", [1000] = "1K", [1940] = "1.9K", [104000] = "104K",
	[999500] = "1M", [10800000] = "11M" } do
	ok(Rules.format(value) == text, `format {value} = {Rules.format(value)}, not {text}`)
end
ok(Rules.format(1500) == "1.5K", "one decimal under ten")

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

assert(#failed == 0, `{#failed} of {checks} failed:\n` .. table.concat(failed, "\n", 1, math.min(#failed, 20)))
return `rules_test: {checks} checks passed`
