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

-- One run -------------------------------------------------------------------------

-- What a wall, or a cage, starts with
function Rules.hardness(track, event)
	return if event.Wall then event.Wall * track.WallScale else event.Cage
end

-- upgrades = { Herd, Horns, Money } levels. choices[i] belongs to track.Events[i]:
-- a gate 1 (left) or 2 (right), a cage true (ram it) or false (run past).
-- Returns { Win, Percent, Left, Hard, Special, Seconds }: how far, what was left of the wall
-- that stopped him, whether the special animal is still in the herd, how long it took.
function Rules.play(track, upgrades, choices, stuck)
	local herd = Rules.startHerd(upgrades.Herd)
	local strength = Rules.strength(upgrades.Horns, stuck)
	local special, seconds, at = false, 0, 0

	-- the weakest ram first, the special one only when nobody else is left
	local function ram(hard)
		local rams, before = 0, Rules.count(herd)
		for _, animal in Balance.Order do
			while herd[animal] > 0 and hard > 1e-9 do
				herd[animal] -= 1
				hard -= Balance.Power[animal] * strength
				rams += 1
			end
		end
		if hard > 1e-9 and special then
			special = false
			hard -= Balance.Power[track.Special] * strength
			rams += 1
		end
		seconds += rams / math.max(Balance.RamsPerSecond, before / Balance.RamSeconds)
		return math.max(0, hard)
	end
	local function lost(event, left, hard)
		local percent = event.At
		if event.Wall then
			percent += Balance.WallDepth * ((1 - left / hard) - 1)
		end
		return { Win = false, Percent = percent, Left = left, Hard = hard, Special = special, Seconds = seconds }
	end

	for i, event in track.Events do
		seconds += (event.At - at) / Balance.Speed
		at = event.At
		local choice = choices[i]
		if event.Gate then
			Rules.join(herd, event.Gate[if choice == 2 then 2 else 1])
		elseif event.Wall or choice == true then
			local hard = Rules.hardness(track, event)
			local left = ram(hard)
			if left > 1e-9 then
				return lost(event, left, hard)
			end
			if event.Special then
				special = true
			elseif event.Inside then
				Rules.join(herd, event.Inside)
			end
		end
	end
	return { Win = true, Percent = 100, Left = 0, Hard = 0, Special = special, Seconds = seconds }
end

-- Money ---------------------------------------------------------------------------

function Rules.pay(track, percent, moneyLevel, win)
	local pay = Balance.Pay
	local share = pay.Base + pay.Far * (percent / 100) ^ pay.Curve
	return math.round(track.Pay * share * Rules.effect("Money", moneyLevel) * (if win then pay.Win else 1))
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

return Rules
