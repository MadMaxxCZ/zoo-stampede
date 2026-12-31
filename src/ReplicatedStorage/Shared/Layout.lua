-- Where things stand in the world, in studs. Game numbers (power, prices, walls) are in
-- Balance; this is only the map that the server builds and the client draws the run on.
-- A run goes towards -Z, so right on the screen is +X.
local Balance = require(script.Parent.Balance)

local Layout = {}

Layout.Lanes = 2
Layout.LaneWidth = 36
Layout.LaneGap = 16 -- grass between the lanes
Layout.StudsPerPercent = Balance.Length / 100

Layout.StartZ = 0 -- the start line: crossing it starts the run
Layout.SpawnZ = 46 -- where a player stands before a run
Layout.SignZ = 24
Layout.SignSpread = 11 -- HERD left, HORNS middle, MONEY right
Layout.HerdAhead = 18 -- the first animal runs this far in front of the player
Layout.SteerHalf = 15 -- how far from the middle of the lane the herd can be steered
Layout.CageReach = 2 -- the herd centre has to be this far on the cage side to hit the cage

Layout.IslandX = -92 -- left of lane 1, the other lane gets it mirrored
Layout.IslandZ = 20
Layout.IslandSize = 46

-- Lane 1 left of the middle, lane 2 right of it
function Layout.laneX(lane)
	return (lane - (Layout.Lanes + 1) / 2) * (Layout.LaneWidth + Layout.LaneGap)
end

-- Where the front of the herd is at `percent` of the track
function Layout.frontZ(percent)
	return Layout.StartZ - Layout.HerdAhead - percent * Layout.StudsPerPercent
end

function Layout.islandX(lane)
	return if lane == 1 then Layout.IslandX else -Layout.IslandX
end

return Layout
