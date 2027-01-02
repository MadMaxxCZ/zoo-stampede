-- Money, upgrades and runs. The client only draws: it sends which gate and cage it chose, the
-- server plays the run again with Shared/Rules and pays its own result. What a player owns
-- is saved by DataService in the shape of DataSchema; here only what lasts one visit.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.Shared.Balance)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Layout = require(ReplicatedStorage.Shared.Layout)
local GardenBuilder = require(script.Parent.GardenBuilder)
local DataService = require(script.Parent.DataService)
local MonetizationService = require(script.Parent.MonetizationService)
local PassService = require(script.Parent.PassService)

local GameService = {}

local EARLIEST = 0.9 -- a run may not end sooner than this part of its own length
local BUY_PAUSE = 0.1

local sessions = {}

local function freePlot()
	local taken = {}
	for _, session in sessions do
		taken[session.plot] = true
	end
	for n = 1, Balance.PlayersPerServer do
		if not taken[n] then
			return n
		end
	end
	return 0 -- a full server: no garden
end

local function nameGarden(n, text)
	local plot = workspace.Map.Gardens:FindFirstChild("Plot" .. n)
	if plot then
		plot.Sign.Board.Label.Text = text
	end
end

local function freeLane()
	local counts = table.create(Layout.Lanes, 0)
	for _, session in sessions do
		counts[session.lane] += 1
	end
	local best = 1
	for lane = 2, Layout.Lanes do
		if counts[lane] < counts[best] then
			best = lane
		end
	end
	return best
end

local function toStart(character)
	character:PivotTo(CFrame.new(0, 4, Layout.SpawnZ))
end

-- what is saved, nil until it is loaded: nothing can be done or bought before that
local function playing(player)
	local session = sessions[player]
	return session, session and DataService.get(player)
end

local function join(player)
	local session = {
		lane = freeLane(),
		plot = freePlot(),
		run = nil,
		bought = 0,
		road = 0, -- the road he picked to ride again, 0 = on where he has got to; not saved
	}
	sessions[player] = session -- before the load, which waits: the garden is taken
	player:SetAttribute("Lane", session.lane)
	player:SetAttribute("Plot", session.plot)
	player:SetAttribute("Pick", 0)
	nameGarden(session.plot, player.DisplayName)

	local function spawned(character)
		session.run = nil
		-- the spawn may put him at the other lane's pad
		task.defer(function()
			if character.Parent then
				toStart(character)
			end
		end)
	end
	player.CharacterAdded:Connect(spawned)
	if player.Character then
		spawned(player.Character)
	end

	PassService.join(player)
	local data = DataService.load(player)
	if data and sessions[player] == session then
		GardenBuilder.items(workspace.Map.Gardens, session.plot, data.garden)
		DataService.publish(player)
		MonetizationService.ready(player) -- only now may a receipt be handled
	end
end

local function startRun(player)
	local session, data = playing(player)
	if not data then
		return nil
	end
	local level = Rules.chosen(data.level, session.road)
	local replay = level ~= data.level
	session.run = {
		started = os.clock(),
		upgrades = table.clone(data.upgrades),
		stuck = if replay then 0 else data.stuck,
		level = level,
		replay = replay,
		boost = Rules.boost(data.boost), -- as it stood at the start, it may end on the way
	}
	return {
		Boost = session.run.boost,
		Upgrades = session.run.upgrades,
		Stuck = session.run.stuck,
		Level = session.run.level,
	}
end

local function finishRun(player, sent)
	local session, data = playing(player)
	local run = session and session.run
	if not run or not data then
		return nil
	end
	local track = Rules.trackFor(run.level)
	local result = Rules.play(track, run.upgrades, Rules.decode(track, sent), run.stuck)
	if os.clock() - run.started < EARLIEST * result.Seconds then
		warn(`{player.Name}: run ended too soon, not paid`)
		session.run = nil
		return nil
	end
	session.run = nil
	data.tries += 1

	-- a road ridden again pays, but not double for the win, or it would pay to go round and
	-- round; and it moves nothing on: best, stuck, gems and the level stay
	local double = result.Win and not run.replay
	local record = not run.replay and result.Percent > data.best + 0.05
	local pay = Rules.pay(track, result.Percent, run.upgrades.Money, double, result.Treasures)
	local rows = Rules.receipt(track, result.Percent, run.upgrades.Money, double, result.Treasures)
	if run.boost > 1 then
		table.insert(rows, { Kind = "Boost", Amount = pay * (run.boost - 1) })
		pay *= run.boost
	end
	local gems = 0
	data.money += pay
	if not run.replay then
		data.stuck = if record then 0 else data.stuck + 1
		data.best = math.max(data.best, result.Percent)
	end
	if result.Win then
		if result.Special then
			data.saved[track.Special] = math.max(data.saved[track.Special] or 0, track.Star)
		end
		if run.level > data.cleared then
			gems = Rules.gems(result.Special, PassService.owns(player, Balance.DoubleGems.Key))
			data.gems += gems
			data.cleared = run.level
		end
		if not run.replay then
			data.level = Rules.advance(run.level)
			data.best = 0
			data.stuck = 0
		end
	end
	DataService.publish(player)
	print(`[run] {player.Name} try {data.tries}: {math.floor(result.Percent)} %, win {result.Win}, +{pay}`)

	return {
		Pay = pay,
		Rows = rows,
		Gems = gems,
		Percent = result.Percent,
		Record = record,
		Win = result.Win,
		Special = result.Win and result.Special,
		Next = if not run.replay and data.level ~= run.level then Rules.trackName(data.level) else nil,
		Replay = run.replay,
		Road = (Rules.split(run.level)),
		Close = Rules.close(result),
		Left = result.Left,
	}
end

local function buy(player, kind)
	local session, data = playing(player)
	if not data or session.run or not Balance.Upgrades[kind] then
		return false
	end
	if os.clock() - session.bought < BUY_PAUSE then
		return false
	end
	local price = Rules.price(kind, data.upgrades[kind])
	if data.money < price then
		return false
	end
	session.bought = os.clock()
	data.money -= price
	data.upgrades[kind] += 1
	DataService.publish(player)
	return true
end

-- ride a discovered road again (its number), or 0 = on where he has got to
local function pickRoad(player, number)
	local session, data = playing(player)
	if not data or session.run then
		return false
	end
	local level = Rules.road(data.level, number)
	if number ~= 0 and not level then
		return false
	end
	session.road = if level and level ~= data.level then number else 0
	player:SetAttribute("Pick", session.road)
	return true
end

-- one level of a thing in the garden, paid in gems
local function buyGarden(player, id)
	local session, data = playing(player)
	if not data or session.run or type(id) ~= "string" then
		return false
	end
	if os.clock() - session.bought < BUY_PAUSE then
		return false
	end
	local price = Rules.gardenPrice(data.garden, id)
	if not price or data.gems < price then
		return false
	end
	session.bought = os.clock()
	data.gems -= price
	data.garden[id] = (data.garden[id] or 0) + 1
	GardenBuilder.items(workspace.Map.Gardens, session.plot, data.garden)
	DataService.publish(player)
	return true
end

local function addBoost(player, seconds)
	local data = DataService.get(player)
	data.boost += seconds
	DataService.publish(player)
end

-- double money for a time, paid in gems
local function buyBoost(player, key)
	local session, data = playing(player)
	if not data or session.run or os.clock() - session.bought < BUY_PAUSE then
		return false
	end
	for _, option in Balance.Boost.Options do
		if option.Key == key and data.gems >= option.Gems then
			session.bought = os.clock()
			data.gems -= option.Gems
			addBoost(player, option.Seconds)
			return true
		end
	end
	return false
end

-- the boost runs out second by second, only for who is in the game
local function tick()
	while true do
		local passed = math.floor(task.wait(1) + 0.5)
		for player in sessions do
			local data = DataService.get(player)
			if data and data.boost > 0 then
				data.boost = math.max(0, data.boost - math.max(1, passed))
				player:SetAttribute("Boost", data.boost)
			end
		end
	end
end

-- for the admin panel: is he on a run, what he owns was changed, take him to his garden
function GameService.running(player)
	local session = sessions[player]
	return session ~= nil and session.run ~= nil
end

function GameService.changed(player)
	local session, data = playing(player)
	if not data then
		return
	end
	session.road = 0
	player:SetAttribute("Pick", 0)
	GardenBuilder.items(workspace.Map.Gardens, session.plot, data.garden)
	DataService.publish(player)
end

function GameService.toGarden(player)
	local session = sessions[player]
	if not session or session.plot == 0 or not player.Character then
		return false
	end
	-- just inside the gate, looking in
	local home = Layout.plot(session.plot)
	player.Character:PivotTo(home * CFrame.new(0, 4, 6 - Layout.PlotDeep / 2) * CFrame.Angles(0, math.pi, 0))
	return true
end

function GameService.start()
	local remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	local function remote(name, handler)
		local r = Instance.new("RemoteFunction")
		r.Name = name
		r.OnServerInvoke = handler
		r.Parent = remotes
	end
	remote("StartRun", startRun)
	remote("FinishRun", finishRun)
	remote("Buy", buy)
	remote("BuyGarden", buyGarden)
	remote("BuyBoost", buyBoost)
	remote("PickRoad", pickRoad)
	local buyProduct = Instance.new("RemoteEvent")
	buyProduct.Name = "BuyProduct"
	buyProduct.Parent = remotes
	remotes.Parent = ReplicatedStorage

	for _, pack in Balance.GemPacks do
		MonetizationService.register(pack.Key, function(player)
			DataService.get(player).gems += pack.Gems
			DataService.publish(player)
		end)
	end
	for _, option in Balance.Boost.Options do
		MonetizationService.register(option.Key, function(player)
			addBoost(player, option.Seconds)
		end)
	end
	MonetizationService.start()
	PassService.start()
	task.spawn(tick)

	Players.PlayerAdded:Connect(join)
	-- nothing here may wait before the last save
	Players.PlayerRemoving:Connect(function(player)
		local session = sessions[player]
		if session then
			nameGarden(session.plot, "FREE GARDEN")
			GardenBuilder.items(workspace.Map.Gardens, session.plot, {})
		end
		sessions[player] = nil
		DataService.release(player)
		PassService.leave(player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player) -- a load waits, the others must not wait for it
	end
end

return GameService
