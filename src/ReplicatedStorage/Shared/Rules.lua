-- Pure rules of a run: numbers in, numbers out. No services, no players, no random, so
-- tools/tests/rules_test.lua can check them and tools/sim/robot.luau can play them.
-- The client runs them to draw the run, the server runs them again from the choices the
-- client sends (left or right at a gate, cage yes or no) and pays only its own result.
local Balance = require(script.Parent.Balance)

local Rules = {}

-- Upgrades ------------------------------------------------------------------------

function Rules.price(kind, level)
	local upgrade = Balance.Upgrades[kind]
	return math.round(upgrade.Price * upgrade.Grow ^ level)
end

function Rules.effect(kind, level)
	return Balance.Upgrades[kind].Effect ^ level
end

-- The herd ------------------------------------------------------------------------

-- The animals a run starts with: the power of the level, made of the best animals it can buy
function Rules.startHerd(level)
	-- counted in hens: StartPower and TradeUp say how many hens an animal is worth
	local herd, left = {}, math.round(Balance.StartPower * Rules.effect("Herd", level))
	for i = #Balance.Order, 2, -1 do
		local animal = Balance.Order[i]
		local power = Balance.Power[animal] // Balance.Power[Balance.Order[1]]
		herd[animal] = 0
		local keep = power * Balance.TradeUp.Times + Balance.TradeUp.Plus
		if left >= keep then -- counted at once: a late herd is millions of animals
			herd[animal] = math.floor((left - keep) / power) + 1
			left -= herd[animal] * power
		end
	end
	herd[Balance.Order[1]] = left
	return herd
end

-- The power of one animal; `strength` = what it is multiplied by (horns, cake, quiet help).
-- Always a whole number, so that the numbers on the screen add up
function Rules.unit(animal, strength)
	return math.floor(Balance.Power[animal] * strength + 1e-6)
end

function Rules.power(herd, strength)
	local sum = 0
	for _, animal in Balance.Order do
		sum += herd[animal] * Rules.unit(animal, strength)
	end
	return sum
end

function Rules.count(herd)
	local sum = 0
	for _, animal in Balance.Order do
		sum += herd[animal]
	end
	return sum
end

-- A gate or an opened cage: { Animal, Count } joins, { Times } multiplies all
function Rules.join(herd, what)
	if what.Evolve then
		Rules.evolve(herd)
	elseif what.Times then
		for _, animal in Balance.Order do
			herd[animal] *= what.Times
		end
	else
		herd[what.Animal] += what.Count
	end
end

-- The power { Animal, Count } adds to a herd: what its gate or cage shows
function Rules.joinPower(what, strength)
	return what.Count * Rules.unit(what.Animal, strength)
end

-- One animal with the horns of `level`, as the table of animals writes it
function Rules.animalPower(animal, level)
	return Rules.formatPower(Rules.unit(animal, Rules.effect("Horns", level)))
end

-- Monkey magic: everybody one kind up, strongest first so that nobody moves twice
function Rules.evolve(herd)
	local order = Balance.Order
	herd[order[#order]] = math.floor(herd[order[#order]] * Balance.Evolve.Elephants)
	for i = #order - 1, 1, -1 do
		herd[order[i + 1]] += herd[order[i]]
		herd[order[i]] = 0
	end
end

-- The crane: a part more of every kind that is there
function Rules.reinforce(herd)
	for _, animal in Balance.Order do
		if herd[animal] >= 1 then
			herd[animal] += math.max(1, math.floor(herd[animal] * Balance.Crane.Share))
		end
	end
end

-- A mummy or a T-Rex caught the herd: Balance.Hazard.Share of every kind sits down, at least
-- one animal, never the last one. Returns { [kind] = how many }.
function Rules.catch(herd)
	local lost = {}
	for _, animal in Balance.Order do
		local count = math.floor(herd[animal] * Balance.Hazard.Share)
		if count > 0 then
			herd[animal] -= count
			lost[animal] = count
		end
	end
	if not next(lost) and Rules.count(herd) > 1 then
		for _, animal in Balance.Order do
			if herd[animal] >= 1 then
				herd[animal] -= 1
				lost[animal] = 1
				break
			end
		end
	end
	return lost
end

-- The part of extra power for who has had `stuck` runs in a row without a new best
function Rules.help(stuck)
	local help = Balance.Help
	return math.clamp((stuck - help.After + 1) * help.Step, 0, help.Max)
end

function Rules.strength(hornsLevel, stuck)
	return Rules.effect("Horns", hornsLevel) * (1 + Rules.help(stuck or 0))
end

-- The run step by step --------------------------------------------------------------
-- What a run carries from event to event. The client draws with it, Rules.play plays with it.
function Rules.begin(upgrades, stuck)
	return {
		Herd = Rules.startHerd(upgrades.Herd),
		Strength = Rules.strength(upgrades.Horns, stuck),
		Special = false,
	}
end

-- The magic cake: stronger until the next wall or cage is done with; two cakes are one
function Rules.feed(run)
	if not run.Fed then
		run.Fed = true
		run.Strength *= Balance.Cake.Strength
	end
end

function Rules.digest(run)
	if run.Fed then
		run.Fed = false
		run.Strength /= Balance.Cake.Strength
	end
end

-- Up to `most` animals of one kind hit a wall that has `hard` left: the weakest first, the
-- special one only when nobody else is left. Animals of a kind go together, because a late
-- herd is too big to be counted one by one. Returns the kind, how many and what is left,
-- or nil when nobody is left.
function Rules.ram(run, track, hard, most)
	for _, animal in Balance.Order do
		if run.Herd[animal] >= 1 then
			local one = Rules.unit(animal, run.Strength)
			local count = math.max(1, math.min(math.floor(most), math.floor(run.Herd[animal]), math.ceil(hard / one - 1e-9)))
			run.Herd[animal] -= count
			local left = hard - count * one
			return animal, count, if left <= hard * 1e-9 then 0 else left
		end
	end
	if run.Special then
		run.Special = false
		local left = hard - Rules.unit(track.Special, run.Strength)
		return track.Special, 1, if left <= hard * 1e-9 then 0 else left
	end
	return nil, 0, hard
end

-- Animals that hit a wall per second when `count` of them arrive at it
function Rules.ramRate(count)
	return math.max(Balance.RamsPerSecond, count / Balance.RamSeconds)
end

-- The choices as the client sends them (a dense list: gate 1 or 2, cage 1 = ram, 0 = nothing)
-- read into what Rules.play takes. Anything else counts as left gate and run past.
function Rules.decode(track, sent)
	local choices = {}
	for i, event in track.Events do
		local value = if type(sent) == "table" then sent[i] else nil
		if event.Gate or event.Split then
			choices[i] = if value == 2 then 2 else 1
		elseif event.Cage or event.Hazard or event.Crane or event.Cake then
			choices[i] = value == 1
		end
	end
	return choices
end

-- Stars --------------------------------------------------------------------------------
-- A "level" counts up through all tracks and stars: 1 = The Zoo *1, 5 = The Zoo *2.
function Rules.levels()
	return #Balance.Tracks * Balance.Stars.Most
end

function Rules.split(level)
	return (level - 1) % #Balance.Tracks + 1, (level - 1) // #Balance.Tracks + 1
end

-- Where a win leads: one level on; the very last one comes again
function Rules.advance(level)
	return math.min(level + 1, Rules.levels())
end

-- two leading digits, so that scaled walls and gates read well
local function nice(x)
	if x < 100 then
		return math.max(1, math.round(x))
	end
	local k = 10 ^ (math.floor(math.log10(x)) - 1)
	return math.round(x / k) * k
end

-- The track of a level. The first Stars.From levels are the tables in Balance as they are;
-- every later level has its walls, cages, gates and pay grown.
function Rules.trackFor(level)
	local number, star = Rules.split(level)
	local base = Balance.Tracks[number]
	local track = table.clone(base)
	track.Level, track.Star = level, star
	local stars = Balance.Stars
	if level <= stars.From then
		return track
	end
	local beach = Balance.Tracks[stars.From]
	local function lastWall(t)
		return t.Events[#t.Events].Wall * t.WallScale
	end
	local further = level - stars.From
	local times = lastWall(beach) * stars.Wall ^ further / lastWall(base)
	local counts = times ^ stars.Gate
	local function grown(what)
		return if what.Times or what.Evolve then what else { Animal = what.Animal, Count = nice(what.Count * counts) }
	end
	track.WallScale = base.WallScale * times * stars.Ease[number]
	track.Pay = math.round(beach.Pay * stars.Pay ^ further)
	track.Events = {}
	for i, event in base.Events do
		local new = table.clone(event)
		if event.Gate then
			new.Gate = { grown(event.Gate[1]), grown(event.Gate[2]) }
		elseif event.Cage then
			new.Cage = nice(event.Cage * times)
			if event.Inside then
				new.Inside = grown(event.Inside)
			end
		end
		track.Events[i] = new
	end
	return track
end

function Rules.trackName(level)
	local number, star = Rules.split(level)
	return Balance.Tracks[number].Name .. (if star > 1 then " ★" .. star else "")
end

-- The garden ---------------------------------------------------------------------------
-- What a new win is worth in gems; `special` = the golden animal came along
function Rules.gems(special, doubled)
	local gems = Balance.Stars.Gems + (if special then Balance.Stars.SpecialGems else 0)
	return gems * (if doubled then Balance.DoubleGems.Times else 1)
end

-- { [item id] = level } from and to the text the server publishes
function Rules.packGarden(owned)
	local list = {}
	for _, part in Balance.Garden.Parts do
		for _, item in part.Items do
			if owned[item.Id] then
				table.insert(list, item.Id .. ":" .. owned[item.Id])
			end
		end
	end
	for _, wonder in Balance.Wonders do
		if owned[wonder.Id] then
			table.insert(list, wonder.Id .. ":" .. owned[wonder.Id])
		end
	end
	return table.concat(list, ",")
end

function Rules.readGarden(text)
	local owned = {}
	for id, level in string.gmatch(text or "", "(%a+):(%d+)") do
		owned[id] = tonumber(level)
	end
	return owned
end

-- things bought in a part, every level counts
local function bought(owned, part)
	local sum = 0
	for _, item in part.Items do
		sum += owned[item.Id] or 0
	end
	return sum
end

-- A part opens when enough was bought in the one before it
function Rules.gardenOpen(owned, number)
	return number == 1 or bought(owned, Balance.Garden.Parts[number - 1]) >= Balance.Garden.OpenAfter
end

-- What the next level of an item costs; nil = it cannot be bought (unknown, closed, done,
-- or something it stands on is missing)
function Rules.gardenPrice(owned, id)
	for _, wonder in Balance.Wonders do
		if wonder.Id == id then
			return if owned[id] then nil else wonder.Price
		end
	end
	for number, part in Balance.Garden.Parts do
		for _, item in part.Items do
			if item.Id == id then
				if not Rules.gardenOpen(owned, number) or (item.Needs and not owned[item.Needs]) then
					return nil
				end
				return part.Prices[(owned[id] or 0) + 1]
			end
		end
	end
	return nil
end

-- One run -------------------------------------------------------------------------

-- Which road can be chosen. `frontier` = the level he has reached; returns the level of road
-- `number` he may ride again (its highest discovered star), nil = not discovered
function Rules.road(frontier, number)
	local roads = #Balance.Tracks
	if type(number) ~= "number" or number % 1 ~= 0 or number < 1 or number > roads then
		return nil
	end
	local reached, star = Rules.split(frontier)
	if number > reached then
		star -= 1
	end
	return if star >= 1 then (star - 1) * roads + number else nil
end

-- The level of the next run: the picked road, or on where he has got to
function Rules.chosen(frontier, road)
	return Rules.road(frontier, road) or frontier
end

-- What a wall, or a cage, starts with; `side` = the half of a split wall
function Rules.hardness(track, event, side)
	if not event.Wall then
		return event.Cage
	end
	return event.Wall * track.WallScale * (if event.Split and side then event.Split[side] else 1)
end

-- How far a run got that ended at `event` with `left` of `hard`
function Rules.percentAt(event, left, hard)
	if not event.Wall then
		return event.At
	end
	return event.At + Balance.WallDepth * ((1 - left / hard) - 1)
end

-- upgrades = { Herd, Horns, Money } levels. choices[i] belongs to track.Events[i]:
-- a gate or a split wall 1 (left) or 2 (right), a cage true (ram it) or false (run past), a
-- danger true (it caught the herd), a crane or a cake true (the herd got it).
-- Returns { Win, Percent, Left, Hard, Special, Seconds, Treasures }: how far, what was left of
-- the wall that stopped him, whether the special animal is still in the herd, how long it took,
-- how many sand castles fell.
function Rules.play(track, upgrades, choices, stuck)
	local run = Rules.begin(upgrades, stuck)
	local seconds, at, treasures = 0, 0, 0

	local function ram(hard)
		local rams, before = 0, Rules.count(run.Herd)
		while hard > 1e-9 do
			local animal, count, left = Rules.ram(run, track, hard, math.huge)
			if not animal then
				break
			end
			hard = left
			rams += count
		end
		seconds += rams / Rules.ramRate(before)
		return math.max(0, hard)
	end
	local function lost(event, left, hard)
		local percent = Rules.percentAt(event, left, hard)
		return { Win = false, Percent = percent, Left = left, Hard = hard, Special = run.Special, Seconds = seconds,
			Treasures = treasures }
	end

	for i, event in track.Events do
		seconds += (event.At - at) / Balance.Speed
		at = event.At
		local choice = choices[i]
		if event.Gate then
			Rules.join(run.Herd, event.Gate[if choice == 2 then 2 else 1])
		elseif event.Hazard then
			if choice == true then
				Rules.catch(run.Herd)
			end
		elseif event.Crane then
			if choice == true then
				Rules.reinforce(run.Herd)
			end
		elseif event.Cake then
			if choice == true then
				Rules.feed(run)
			end
		elseif event.Wall or choice == true then
			local hard = Rules.hardness(track, event, if choice == 2 then 2 else 1)
			local left = ram(hard)
			Rules.digest(run)
			if left > 1e-9 then
				return lost(event, left, hard)
			end
			if event.Treasure then
				treasures += 1
			elseif event.Special then
				run.Special = true
			elseif event.Inside then
				Rules.join(run.Herd, event.Inside)
			end
		end
	end
	return { Win = true, Percent = 100, Left = 0, Hard = 0, Special = run.Special, Seconds = seconds, Treasures = treasures }
end

-- What a careful player would choose at every event: the robot plays with it, the admin
-- panel measures with it. `wrong` = function that says when he slips
function Rules.best(track, upgrades, stuck, wrong)
	wrong = wrong or function() return false end
	local choices, herd = {}, Rules.startHerd(upgrades.Herd)
	local strength = Rules.strength(upgrades.Horns, stuck)
	local plain = strength -- without the cake
	local function lose(hard) -- the weakest first
		for _, animal in Balance.Order do
			if herd[animal] >= 1 and hard > 1e-9 then
				local count = math.min(math.floor(herd[animal]), math.ceil(hard / Rules.unit(animal, strength) - 1e-9))
				herd[animal] -= count
				hard -= count * Rules.unit(animal, strength)
			end
		end
		return hard <= 1e-9
	end
	for i, event in track.Events do
		if event.Gate then
			local best, power = 1, -1
			for side, what in event.Gate do
				local try = table.clone(herd)
				Rules.join(try, what)
				if Rules.power(try, strength) > power then
					best, power = side, Rules.power(try, strength)
				end
			end
			choices[i] = if wrong() then 3 - best else best
			Rules.join(herd, event.Gate[choices[i]])
		elseif event.Hazard then
			choices[i] = wrong()
			if choices[i] then
				Rules.catch(herd)
			end
		elseif event.Crane then
			choices[i] = not wrong()
			if choices[i] then
				Rules.reinforce(herd)
			end
		elseif event.Cake then
			choices[i] = not wrong()
			if choices[i] then
				strength = plain * Balance.Cake.Strength
			end
		elseif event.Cage then
			local power = Rules.power(herd, strength)
			if event.Special then
				choices[i] = power > event.Cage * 2.2
			elseif event.Treasure then
				choices[i] = power > event.Cage * 3
			else
				choices[i] = power > event.Cage * 1.05
					and Rules.joinPower(event.Inside, strength) > event.Cage
			end
			if choices[i] then
				lose(event.Cage)
				strength = plain
				if event.Inside then
					Rules.join(herd, event.Inside)
				end
			end
		else
			if event.Split then
				local best = if event.Split[1] <= event.Split[2] then 1 else 2
				choices[i] = if wrong() then 3 - best else best
			end
			local held = lose(Rules.hardness(track, event, choices[i]))
			strength = plain
			if not held then
				break
			end
		end
	end
	return choices
end

-- The smallest Herd and Horns (both alike) that win a level with the best choices, and the
-- strongest below it that ends "SO CLOSE!" (nil when no step does). For the admin panel
function Rules.needed(level)
	local track = Rules.trackFor(level)
	local function play(herd, horns)
		local upgrades = { Herd = herd, Horns = horns, Money = 0 }
		return Rules.play(track, upgrades, Rules.best(track, upgrades, 0), 0)
	end
	local win = 0
	while win < 600 and not play(win, win).Win do
		win += 1
	end
	local close, most = nil, -1
	for herd = math.max(0, win - 12), win do
		for horns = math.max(0, win - 12), win do
			local result = play(herd, horns)
			if Rules.close(result) and herd + horns > most then
				close, most = { Herd = herd, Horns = horns }, herd + horns
			end
		end
	end
	return { Herd = win, Horns = win }, close
end

-- Money ---------------------------------------------------------------------------

function Rules.pay(track, percent, moneyLevel, win, treasures)
	local pay = Balance.Pay
	local share = pay.Base + pay.Far * (percent / 100) ^ pay.Curve
	local times = Rules.effect("Money", moneyLevel) * (if win then pay.Win else 1)
	local found = (treasures or 0)
		* math.round(track.Pay * Balance.Treasure.Pay * Rules.effect("Money", moneyLevel))
	return math.round(track.Pay * share * times) + found
end

-- The "+$" that jumps when the wall track.Events[index] gives way: what the way since the
-- wall before it is worth, without the MONEY sign and the win. The first one has the try in it.
function Rules.wallPay(track, index)
	local before
	for i = index - 1, 1, -1 do
		if track.Events[i].Wall then
			before = track.Events[i].At
			break
		end
	end
	local value = Rules.pay(track, track.Events[index].At, 0, false)
	return value - (if before then Rules.pay(track, before, 0, false) else 0)
end

-- What the money of a run is for: a list of { Kind, Amount, Walls } that adds up to Rules.pay.
-- Kinds: "Walls" (the way up to the last wall smashed) or "Try" (no wall yet), "Distance"
-- (the rest of the way), "Money" (the sign), "Win", "Treasure". Empty rows are left out.
function Rules.receipt(track, percent, moneyLevel, win, treasures)
	local walls, last = 0, 0
	for _, event in track.Events do
		if event.Wall and (win or event.At < percent) then
			walls += 1
			last = event.At
		end
	end
	local first = Rules.pay(track, last, 0, false)
	local way = Rules.pay(track, percent, 0, false)
	local signed = Rules.pay(track, percent, moneyLevel, false)
	local rows = { { Kind = if walls > 0 then "Walls" else "Try", Amount = first, Walls = walls } }
	for _, row in {
		{ Kind = "Distance", Amount = way - first },
		{ Kind = "Money", Amount = signed - way },
		{ Kind = "Win", Amount = Rules.pay(track, percent, moneyLevel, win) - signed },
		{ Kind = "Treasure", Amount = Rules.pay(track, percent, moneyLevel, win, treasures)
			- Rules.pay(track, percent, moneyLevel, win) },
	} do
		if row.Amount > 0 then
			table.insert(rows, row)
		end
	end
	return rows
end

-- What the money of a run is multiplied by when it starts with `seconds` of boost left
function Rules.boost(seconds)
	return if (seconds or 0) > 0 then Balance.Boost.Money else 1
end

-- The time left as the screen writes it: "14:59", "23:59:59"
function Rules.clock(seconds)
	local h, m, s = seconds // 3600, seconds // 60 % 60, seconds % 60
	return if h > 0 then string.format("%d:%02d:%02d", h, m, s) else string.format("%d:%02d", m, s)
end

-- "SO CLOSE!" may be said only when this is true: strength decided, nothing was drawn
function Rules.close(result)
	return not result.Win and result.Left / result.Hard <= Balance.Close
end

-- What the animals on the island earn per second. `home` = list of track numbers
function Rules.income(home)
	local sum = 0
	for _, number in home do
		sum += Balance.Tracks[number].Pay * Balance.Island.PerMinute / 60
	end
	return sum
end

-- Numbers on walls and cards: 7.2 -> "8", 1940 -> "2K"
function Rules.format(number)
	local value = math.ceil(number - 1e-6) + 0 -- no "-0"
	local units = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd", "Td" }
	local unit = 1
	while unit < #units and value >= 999.5 * 1000 ^ (unit - 1) do
		unit += 1
	end
	if unit == 1 then
		return tostring(value)
	end
	local short = value / 1000 ^ (unit - 1)
	local text = if short < 9.95 then string.format("%.1f", short) else string.format("%.0f", short)
	return (text:gsub("%.0$", "")) .. units[unit]
end

-- The power of the herd: rounded down (walls round up), so that a herd that shows the number
-- of a wall gets through it
function Rules.formatPower(number)
	return Rules.format(math.floor(number + 1e-6))
end

return Rules
