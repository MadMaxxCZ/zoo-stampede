-- forge: PassService 0.4.1
-- Which gamepasses a player owns. Ownership is checked by Roblox on the server
-- and kept as player attributes ("Pass_<Key>"), so the client can read it too.
-- An admin can force a pass on or off; that is saved with the player's data.
-- A game may also give a pass as a gift of another player (useGifts, gift); the
-- table of the gifts lives in the player's data.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)

local PassService = {}

local bought = {} -- [player] = { [key] = true } what Roblox says the player owns
local forced = {} -- [player] = data.passOverrides, { [key] = true | false }
local gifted = {} -- [player] = the game's saved table of gifted passes, { [key] = true }
local checking = {} -- [player] = ownership checks still waiting for Roblox
local failed = {} -- [player] = { [key] = true } Roblox did not answer: unknown, not "no"

local CHECK_TIMEOUT = 10 -- PassService.await waits for the checks at most this long
local CHECK_TRIES = 3 -- a failed ownership check is repeated (a short Roblox outage must not hide a paid pass)

-- Paid for or got as a gift; an admin's switch does not count.
local function real(player, key)
	return (bought[player] ~= nil and bought[player][key] == true)
		or (gifted[player] ~= nil and gifted[player][key] == true)
end

local function apply(player, key)
	player:SetAttribute("Own_" .. key, real(player, key))
	local value = forced[player] and forced[player][key]
	if value == nil then
		value = real(player, key)
	end
	player:SetAttribute("Pass_" .. key, value)
end

function PassService.owns(player, key)
	return player:GetAttribute("Pass_" .. key) == true
end

-- Does the player really have the pass (paid or gifted)? Nil = not known yet or Roblox
-- did not answer; do not sell it to anybody then.
function PassService.ownsForReal(player, key)
	if real(player, key) then
		return true
	end
	if (checking[player] or 0) > 0 or (failed[player] and failed[player][key]) then
		return nil
	end
	return false
end

-- Did the player pay for any pass, or get one as a gift? A pass switched on by an
-- admin is not one.
function PassService.paid(player)
	return (bought[player] ~= nil and next(bought[player]) ~= nil)
		or (gifted[player] ~= nil and next(gifted[player]) ~= nil)
end

-- The multiplier for money earned while away: the pass, the index and the
-- rebirths. Friends only count while they are in the server.
function PassService.offlineMultiplier(player)
	local pass = PassService.owns(player, "DoubleMoney") and Theme.MoneyMultiplier or 1
	return pass * (player:GetAttribute("IndexBonus") or 1) * (player:GetAttribute("RebirthBoost") or 1)
end

-- What everything the player earns in the game is multiplied by.
-- GameBoost: the game's own boost while playing (Laundry Loot: the home)
function PassService.multiplier(player)
	return PassService.offlineMultiplier(player) * (player:GetAttribute("FriendBoost") or 1)
		* (player:GetAttribute("HighFiveBoost") or 1) * (player:GetAttribute("GameBoost") or 1)
end

-- Yields until Roblox has said which passes the player owns.
function PassService.await(player)
	local deadline = os.clock() + CHECK_TIMEOUT
	while (checking[player] or 0) > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end

-- Applies the admin's overrides to all passes.
function PassService.refresh(player)
	for _, product in Theme.Products do
		if product.Kind == "pass" then
			apply(player, product.Key)
		end
	end
end

-- Call with the saved table of overrides, it is read (and cleared) in place.
function PassService.use(player, overrides)
	forced[player] = overrides
	PassService.refresh(player)
end

-- Call with the saved table of gifted passes once the data is loaded; it is written
-- in place by gift.
function PassService.useGifts(player, gifts)
	gifted[player] = gifts
	PassService.refresh(player)
end

-- Gives a pass as a gift. False before useGifts.
function PassService.gift(player, key)
	if not gifted[player] then
		return false
	end
	gifted[player][key] = true
	-- what was just paid for wins over an admin's switch
	if forced[player] then
		forced[player][key] = nil
	end
	apply(player, key)
	return true
end

function PassService.leave(player)
	gifted[player] = nil
	bought[player] = nil
	forced[player] = nil
	checking[player] = nil
	failed[player] = nil
end

-- Call when the player joins.
function PassService.join(player)
	bought[player] = bought[player] or {}
	for _, product in Theme.Products do
		if product.Kind == "pass" and product.Id ~= 0 then
			checking[player] = (checking[player] or 0) + 1
			task.spawn(function()
				local ok, owned
				for attempt = 1, CHECK_TRIES do
					ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, product.Id)
					if ok or attempt == CHECK_TRIES or not bought[player] then
						break
					end
					warn(`Pass check {product.Key} failed (attempt {attempt}/{CHECK_TRIES}): {owned}`)
					task.wait(attempt)
				end
				if ok and owned and bought[player] then
					bought[player][product.Key] = true
					apply(player, product.Key)
				elseif not ok then
					if bought[player] then
						failed[player] = failed[player] or {}
						failed[player][product.Key] = true
					end
					warn(`Pass check {product.Key} failed: {owned}`)
				end
				if checking[player] then
					checking[player] -= 1
				end
			end)
		end
	end
end

function PassService.start()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		-- required late: TelemetryService needs DataService, which needs this module
		local TelemetryService = require(script.Parent.TelemetryService)
		for _, product in Theme.Products do
			if product.Kind == "pass" and product.Id == passId then
				TelemetryService.custom(player, "ProductPrompt", 1, { key = product.Key, bought = purchased })
			end
		end
		if not purchased then
			return
		end
		for _, product in Theme.Products do
			if product.Kind == "pass" and product.Id == passId then
				bought[player] = bought[player] or {}
				bought[player][product.Key] = true
				-- what was just paid for wins over an admin's switch
				if forced[player] then
					forced[player][product.Key] = nil
				end
				apply(player, product.Key)
			end
		end
	end)
end

return PassService
