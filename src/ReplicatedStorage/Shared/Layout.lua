-- Where things stand in the world, in studs. Game numbers (power, prices, walls) are in
-- Balance; this is only the map that the server builds and the client draws the run on.
-- A run goes towards -Z, so right on the screen is +X.
local Balance = require(script.Parent.Balance)

local Layout = {}

Layout.Lanes = 1 -- one road for everybody, each sees only his own run
Layout.LaneWidth = 36
Layout.LaneGap = 16 -- grass between the lanes
Layout.StudsPerPercent = Balance.Length / 100

Layout.StartZ = 0 -- the start line: walking over it starts a run
Layout.SpawnZ = 40 -- where a new player appears in the lobby
Layout.ReturnZ = 40 -- where he comes back after a run; nearer the line the last sign is cut off
Layout.HerdAhead = 18 -- the front of the herd is this far beyond the start line
Layout.KeeperBehind = 13 -- the player runs this far behind the front of the herd
Layout.SteerHalf = 15 -- how far from the middle of the lane the herd can be steered
Layout.CageReach = 2 -- the herd centre has to be this far on the cage side to hit the cage

-- The lobby is behind the start line (+Z)
Layout.LobbySpeed = 32 -- walking there, studs per second
Layout.LobbyBack = 240 -- how far the lobby reaches behind the start line
Layout.LobbyHalf = 130 -- and to each side
-- the three upgrade signs in a row left of the road, narrow so that all are seen
Layout.Signs = { Herd = Vector3.new(-23, 0, 6), Horns = Vector3.new(-31, 0, 6), Money = Vector3.new(-39, 0, 6) }
-- the gardens stand in a ring around the yard, open towards the road
Layout.Yard = Vector3.new(0, 0, 108)
Layout.YardRadius = 116 -- to the middle of a garden
Layout.PlotWide = 26
Layout.PlotDeep = 32

-- Where garden `n` (1 .. Balance.PlayersPerServer) is, looking at the middle of the yard.
-- Odd ones go left, even ones right, the first ones are the closest to the start.
function Layout.plot(n)
	local side = if n % 2 == 1 then -1 else 1
	local each = (Balance.PlayersPerServer + 1) // 2
	local angle = side * math.rad(138 - (n - 1) // 2 * 138 / (each - 0.5))
	local at = Layout.Yard + Vector3.new(math.sin(angle), 0, math.cos(angle)) * Layout.YardRadius
	return CFrame.lookAt(at, Layout.Yard)
end

-- Lane 1 left of the middle, lane 2 right of it
function Layout.laneX(lane)
	return (lane - (Layout.Lanes + 1) / 2) * (Layout.LaneWidth + Layout.LaneGap)
end

-- Where the front of the herd is at `percent` of the track
function Layout.frontZ(percent)
	return Layout.StartZ - Layout.HerdAhead - percent * Layout.StudsPerPercent
end

return Layout
