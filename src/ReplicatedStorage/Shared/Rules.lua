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
	local herd, left = {}, math.round(Balance.StartPower * Rules.effect("Herd", level))
	for i = #Balance.Order, 2, -1 do
		local animal = Balance.Order[i]
		local power = Balance.Power[animal]
		herd[animal] = 0
		while left >= power * Balance.TradeUp.Times + Balance.TradeUp.Plus do
			herd[animal] += 1
			left -= power
		end
	end
	herd[Balance.Order[1]] = left
	return herd
end

-- `strength` = what every animal's power is multiplied by (horns, quiet help)
function Rules.power(herd, strength)
	local sum = 0
	for _, animal in Balance.Order do
		sum += herd[animal] * Balance.Power[animal]
	end
	return sum * strength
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
	if what.Times then
		for _, animal in Balance.Order do
			herd[animal] *= what.Times
		end
	else
		herd[what.Animal] += what.Count
	end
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

-- One animal hits a wall that has `hard` left: the weakest first, the special one only when
-- nobody else is left. Returns the animal and what is left, or nil when nobody is left.
function Rules.ramOne(run, track, hard)
	for _, animal in Balance.Order do
		if run.Herd[animal] > 0 then
			run.Herd[animal] -= 1
			return animal, math.max(0, hard - Balance.Power[animal] * run.Strength)
		end
	end
	if run.Special then
		run.Special = false
		return track.Special, math.max(0, hard - Balance.Power[track.Special] * run.Strength)
	end
	return nil, hard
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
		if event.Gate then
			choices[i] = if value == 2 then 2 else 1
		elseif event.Cage then
			choices[i] = value == 1
		end
	end
	return choices
end

-- Track `number` after `round` wins on it: the walls twice as hard every time
function Rules.trackFor(number, round)
	local track = table.clone(Balance.Tracks[number])
	track.WallScale *= 2 ^ round
	return track
end

-- Where a win on track `number` leads: the next one; the last one comes again, walls harder
function Rules.advance(number, round)
	if number < #Balance.Tracks then
		return number + 1, 0
	end
	return number, round + 1
end

-- One run -------------------------------------------------------------------------

-- What a wall, or a cage, starts with
function Rules.hardness(track, event)
	return if event.Wall then event.Wall * track.WallScale else event.Cage
end

-- How far a run got that ended at `event` with `left` of `hard`
function Rules.percentAt(event, left, hard)
	if not event.Wall then
		return event.At
	end
	return event.At + Balance.WallDepth * ((1 - left / hard) - 1)
end

-- upgrades = { Herd, Horns, Money } levels. choices[i] belongs to track.Events[i]:
-- a gate 1 (left) or 2 (right), a cage true (ram it) or false (run past).
-- Returns { Win, Percent, Left, Hard, Special, Seconds }: how far, what was left of the wall
-- that stopped him, whether the special animal is still in the herd, how long it took.
function Rules.play(track, upgrades, choices, stuck)
	local run = Rules.begin(upgrades, stuck)
	local seconds, at = 0, 0

	local function ram(hard)
		local rams, before = 0, Rules.count(run.Herd)
		while hard > 1e-9 do
			local animal, left = Rules.ramOne(run, track, hard)
			if not animal then
				break
			end
			hard = left
			rams += 1
		end
		seconds += rams / Rules.ramRate(before)
		return math.max(0, hard)
	end
	local function lost(event, left, hard)
		local percent = Rules.percentAt(event, left, hard)
		return { Win = false, Percent = percent, Left = left, Hard = hard, Special = run.Special, Seconds = seconds }
	end

	for i, event in track.Events do
		seconds += (event.At - at) / Balance.Speed
		at = event.At
		local choice = choices[i]
		if event.Gate then
			Rules.join(run.Herd, event.Gate[if choice == 2 then 2 else 1])
		elseif event.Wall or choice == true then
			local hard = Rules.hardness(track, event)
			local left = ram(hard)
			if left > 1e-9 then
				return lost(event, left, hard)
			end
			if event.Special then
				run.Special = true
			elseif event.Inside then
				Rules.join(run.Herd, event.Inside)
			end
		end
	end
	return { Win = true, Percent = 100, Left = 0, Hard = 0, Special = run.Special, Seconds = seconds }
end

-- Money ---------------------------------------------------------------------------

function Rules.pay(track, percent, moneyLevel, win)
	local pay = Balance.Pay
	local share = pay.Base + pay.Far * (percent / 100) ^ pay.Curve
	return math.round(track.Pay * share * Rules.effect("Money", moneyLevel) * (if win then pay.Win else 1))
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
-- (the rest of the way), "Money" (the sign), "Win". Empty rows are left out.
function Rules.receipt(track, percent, moneyLevel, win)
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
	} do
		if row.Amount > 0 then
			table.insert(rows, row)
		end
	end
	return rows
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
	local units = { "", "K", "M", "B", "T" }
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

return Rules
