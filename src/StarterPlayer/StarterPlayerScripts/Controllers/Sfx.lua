-- Every sound of the game, on this client only. Sounds are from the Roblox library
-- (Pro Sound Effects, APM) and go straight to the speakers (Audio API).
local SoundService = game:GetService("SoundService")

local Sfx = {}

local VOICES = 3 -- the same sound may overlap this many times
-- id, volume, speed (nil = as recorded), shortest gap between two plays
local LIST = {
	Click = { 9117834439, 0.5, 1.1 },
	Buy = { 9121189379, 0.7, 1.1 },
	Go = { 9126047777, 0.6, 0.8 },
	Gate = { 9119668978, 0.8, 1 },
	Times = { 9119668978, 0.9, 1.35 },
	Hit = { 9120876932, 0.55, 1.1, 0.08 },
	Crack = { 9120964951, 0.6, 1.1, 0.25 },
	Break = { 9120957493, 1, 1 },
	Boards = { 9120857329, 0.8, 1 },
	Goat = { 9113443288, 0.55, 1.15, 0.5 },
	Elephant = { 9114300941, 0.55, 1.1, 1 },
	Roar = { 9116302511, 0.55, 1.05, 1 },
	Coins = { 9121189379, 0.6, 0.95 },
	Win = { 9047103106, 0.7, 1 },
}

local pools = {}

local function voice(entry, output)
	local player = Instance.new("AudioPlayer")
	player.Asset = "rbxassetid://" .. entry[1]
	player.Volume = entry[2]
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = player
	player.Parent = output
	return player
end

function Sfx.init()
	local output = Instance.new("AudioDeviceOutput")
	output.Name = "StampedeSound"
	output.Parent = SoundService
	for name, entry in LIST do
		local pool = { next = 1, last = 0, speed = entry[3] or 1, gap = entry[4] or 0 }
		for i = 1, VOICES do
			pool[i] = voice(entry, output)
		end
		pools[name] = pool
	end
end

-- `pitch` multiplies the speed; a little chance keeps repeated hits from sounding the same
function Sfx.play(name, pitch)
	local pool = pools[name]
	if not pool then
		return
	end
	local now = os.clock()
	if now - pool.last < pool.gap then
		return
	end
	pool.last = now
	local player = pool[pool.next]
	pool.next = pool.next % VOICES + 1
	player.PlaybackSpeed = pool.speed * (pitch or 1) * (0.95 + math.random() * 0.1)
	player.TimePosition = 0
	player:Play()
end

return Sfx
