-- The robot of tools/sim/robot.luau and of tools/tests/rules_test.lua. Gets the modules in MODULES.
local Balance, Rules = MODULES.Balance, MODULES.Rules
local Robot = {}
local CARD = 5 -- seconds for the card and the shopping after a run

Robot.choose = Rules.best

-- The game up to `levels` (the four tracks of the first star when not said): list of runs and
-- the minutes it took
function Robot.game(skill, seed, levels)
	local state = seed
	local function roll()
		state = state * 16807 % 2147483647
		return state / 2147483647
	end
	local upgrades, money, runs, seconds = { Herd = 0, Horns = 0, Money = 0 }, 0, {}, 0
	for level = 1, levels or #Balance.Tracks do
		local track = Rules.trackFor(level)
		local best, stuck, try = 0, 0, 0
		repeat
			try += 1
			local choices = Robot.choose(track, upgrades, stuck, function() return roll() > skill end)
			local result = Rules.play(track, upgrades, choices, stuck)
			local pay = Rules.pay(track, result.Percent, upgrades.Money, result.Win, 0, result.Treasures)
			stuck = if result.Percent > best + 0.05 then 0 else stuck + 1
			best = math.max(best, result.Percent)
			money += pay
			seconds += result.Seconds + CARD
			local bought = { Herd = 0, Horns = 0, Money = 0 }
			while true do -- the cheapest sign; money only as far as the horns
				local kind
				for _, name in { "Horns", "Herd", "Money" } do
					if (name ~= "Money" or upgrades.Money < upgrades.Horns)
						and (not kind or Rules.price(name, upgrades[name]) < Rules.price(kind, upgrades[kind])) then
						kind = name
					end
				end
				if Rules.price(kind, upgrades[kind]) > money then
					break
				end
				money -= Rules.price(kind, upgrades[kind])
				upgrades[kind] += 1
				bought[kind] += 1
			end
			table.insert(runs, { Track = track.Id, Level = level, Try = try, Win = result.Win, Percent = result.Percent,
				Close = Rules.close(result), Special = result.Special, Seconds = result.Seconds, Pay = pay, Bought = bought })
		until result.Win or try >= 60
	end
	return runs, seconds / 60
end

return Robot
