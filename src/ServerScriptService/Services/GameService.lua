-- Money, upgrades and runs. The client only draws: it sends which gate and cage it chose, the
-- server plays the run again with Shared/Rules and pays its own result.
-- Nothing is saved yet (prototype).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.Shared.Balance)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Layout = require(ReplicatedStorage.Shared.Layout)

local GameService = {}

local EARLIEST = 0.9 -- a run may not end sooner than this part of its own length
local BUY_PAUSE = 0.1

local sessions = {}

local function publish(player, session)
	player:SetAttribute("Money", session.money)
	player:SetAttribute("Herd", session.upgrades.Herd)
	player:SetAttribute("Horns", session.upgrades.Horns)
	player:SetAttribute("MoneyLevel", session.upgrades.Money)
	player:SetAttribute("Best", session.best)
	player:SetAttribute("Track", session.track)
	player:SetAttribute("Round", session.round)
	player:SetAttribute("Stuck", session.stuck)
	player:SetAttribute("Saved", table.concat(session.saved, ",")) -- golden animals in the garden
end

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

local function join(player)
	local session = {
		lane = freeLane(),
		plot = freePlot(),
		saved = {},
		money = 0,
		upgrades = { Herd = 0, Horns = 0, Money = 0 },
		best = 0,
		stuck = 0,
		track = 1,
		round = 0,
		run = nil,
		bought = 0,
		tries = 0,
	}
	sessions[player] = session
	player:SetAttribute("Lane", session.lane)
	player:SetAttribute("Plot", session.plot)
	nameGarden(session.plot, player.DisplayName)
	publish(player, session)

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
end

local function startRun(player)
	local session = sessions[player]
	if not session then
		return nil
	end
	session.run = {
		started = os.clock(),
		upgrades = table.clone(session.upgrades),
		stuck = session.stuck,
		track = session.track,
		round = session.round,
	}
	return {
		Upgrades = session.run.upgrades,
		Stuck = session.run.stuck,
		Track = session.run.track,
		Round = session.run.round,
	}
end

local function finishRun(player, sent)
	local session = sessions[player]
	local run = session and session.run
	if not run then
		return nil
	end
	local track = Rules.trackFor(run.track, run.round)
	local result = Rules.play(track, run.upgrades, Rules.decode(track, sent), run.stuck)
	if os.clock() - run.started < EARLIEST * result.Seconds then
		warn(`{player.Name}: run ended too soon, not paid`)
		session.run = nil
		return nil
	end
	session.run = nil
	session.tries += 1

	local record = result.Percent > session.best + 0.05
	local pay = Rules.pay(track, result.Percent, run.upgrades.Money, result.Win)
	session.money += pay
	session.stuck = if record then 0 else session.stuck + 1
	session.best = math.max(session.best, result.Percent)
	if result.Win then
		if result.Special and #session.saved < 6 then
			table.insert(session.saved, track.Special)
		end
		session.track, session.round = Rules.advance(session.track, session.round)
		session.best = 0
		session.stuck = 0
	end
	publish(player, session)
	print(`[run] {player.Name} try {session.tries}: {math.floor(result.Percent)} %, win {result.Win}, +{pay}`)

	return {
		Pay = pay,
		Rows = Rules.receipt(track, result.Percent, run.upgrades.Money, result.Win),
		Percent = result.Percent,
		Record = record,
		Win = result.Win,
		Special = result.Win and result.Special,
		Next = if session.track ~= run.track then Balance.Tracks[session.track].Name else nil,
		Close = Rules.close(result),
		Left = result.Left,
	}
end

local function buy(player, kind)
	local session = sessions[player]
	if not session or session.run or not Balance.Upgrades[kind] then
		return false
	end
	if os.clock() - session.bought < BUY_PAUSE then
		return false
	end
	local price = Rules.price(kind, session.upgrades[kind])
	if session.money < price then
		return false
	end
	session.bought = os.clock()
	session.money -= price
	session.upgrades[kind] += 1
	publish(player, session)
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
	remotes.Parent = ReplicatedStorage

	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(function(player)
		local session = sessions[player]
		if session then
			nameGarden(session.plot, "FREE GARDEN")
		end
		sessions[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		join(player)
	end
end

return GameService
