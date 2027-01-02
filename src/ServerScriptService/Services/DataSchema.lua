-- What is saved about a player and what his client is told of it. Loading, saving and the
-- lock are the forge core next to this module (DataService); only the shape is here.
-- STORE never changes after release. A new field only gets a default in defaults().
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.Shared.Balance)
local Rules = require(ReplicatedStorage.Shared.Rules)

local PassService = require(script.Parent.PassService)

local DataSchema = {}
DataSchema.usePasses = PassService.use

DataSchema.STORE = "PlayerData_v1"
-- an admin reset keeps what was paid for (so a receipt is never granted twice) and who got
-- help from the admin panel, to be left out of leaderboards
DataSchema.keep = { "helped", "purchases" }

function DataSchema.defaults()
	return {
		money = 0,
		upgrades = { Herd = 0, Horns = 0, Money = 0 },
		level = 1, -- the run he is on
		cleared = 0, -- the highest level won: gems are paid once
		best = 0, -- percent reached on this level
		stuck = 0, -- runs in a row without a new best
		tries = 0,
		gems = 0,
		garden = {}, -- [item id] = level
		boost = 0, -- seconds of double money left, they run only while in the game
		saved = {}, -- golden animals, [kind] = best star it was brought home on
		helped = false, -- the admin panel gave him something
		purchases = {}, -- [purchase id] = true, what was already granted
		passOverrides = {}, -- [pass key] = true | false, forced by an admin
	}
end

function DataSchema.migrate(stored, deps)
	local data = stored or DataSchema.defaults()
	local fresh = DataSchema.defaults()
	for key, value in fresh do
		if data[key] == nil then
			data[key] = value
		end
	end
	for key, value in fresh.upgrades do
		data.upgrades[key] = data.upgrades[key] or value
	end
	data.level = math.min(data.level, Rules.levels())
	deps.passUse(data.passOverrides)
	return data
end

function DataSchema.afterReset(data, deps)
	deps.passUse(data.passOverrides)
end

function DataSchema.publish(player, data)
	player:SetAttribute("Money", data.money)
	player:SetAttribute("Herd", data.upgrades.Herd)
	player:SetAttribute("Horns", data.upgrades.Horns)
	player:SetAttribute("MoneyLevel", data.upgrades.Money)
	player:SetAttribute("Best", data.best)
	player:SetAttribute("Stuck", data.stuck)
	player:SetAttribute("Gems", data.gems)
	player:SetAttribute("Garden", Rules.packGarden(data.garden))
	player:SetAttribute("Boost", data.boost)
	-- golden animals in the garden with their best star, e.g. "Goat:2,Cow:1"
	local saved = {}
	for _, track in Balance.Tracks do
		local kind = track.Special
		if data.saved[kind] then
			table.insert(saved, kind .. ":" .. data.saved[kind])
		end
	end
	player:SetAttribute("Saved", table.concat(saved, ","))
	-- last: the client starts when it sees the level
	player:SetAttribute("Level", data.level)
end

return DataSchema
