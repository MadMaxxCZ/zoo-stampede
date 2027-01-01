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
	}
	sessions[player] = session -- before the load, which waits: the garden is taken
	player:SetAttribute("Lane", session.lane)
	player:SetAttribute("Plot", session.plot)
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

	local data = DataService.load(player)
	if data and sessions[player] == session then
		GardenBuilder.items(workspace.Map.Gardens, session.plot, data.garden)
		DataService.publish(player)
	end
end

local function startRun(player)
	local session, data = playing(player)
	if not data then
		return nil
	end
	session.run = {
		started = os.clock(),
		upgrades = table.clone(data.upgrades),
		stuck = data.stuck,
		level = data.level,
		bonus = Rules.gardenBonus(data.garden),
	}
	return {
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

	local record = result.Percent > data.best + 0.05
	local pay = Rules.pay(track, result.Percent, run.upgrades.Money, result.Win, run.bonus)
	local gems = 0
	data.money += pay
	data.stuck = if record then 0 else data.stuck + 1
	data.best = math.max(data.best, result.Percent)
	if result.Win then
		if result.Special then
			data.saved[track.Special] = math.max(data.saved[track.Special] or 0, track.Star)
		end
		if run.level > data.cleared then
			gems = Rules.gems(result.Special)
			data.gems += gems
			data.cleared = run.level
		end
		data.level = Rules.advance(run.level)
		data.best = 0
		data.stuck = 0
	end
	DataService.publish(player)
	print(`[run] {player.Name} try {data.tries}: {math.floor(result.Percent)} %, win {result.Win}, +{pay}`)

	return {
		Pay = pay,
		Rows = Rules.receipt(track, result.Percent, run.upgrades.Money, result.Win, run.bonus),
		Gems = gems,
		Percent = result.Percent,
		Record = record,
		Win = result.Win,
		Special = result.Win and result.Special,
		Next = if data.level ~= run.level then Rules.trackName(data.level) else nil,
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
	remotes.Parent = ReplicatedStorage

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
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player) -- a load waits, the others must not wait for it
	end
end

return GameService
