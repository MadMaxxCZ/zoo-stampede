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
Layout.LobbyBack = 370 -- how far the lobby reaches behind the start line
Layout.LobbyHalf = 215 -- and to each side
-- the three upgrade signs in a row left of the road, narrow so that all are seen
Layout.Signs = { Herd = Vector3.new(-23, 0, 6), Horns = Vector3.new(-31, 0, 6), Money = Vector3.new(-39, 0, 6) }
Layout.AnimalBoard = Vector3.new(29, 0, 6) -- the table of the animals, right of the road
-- the gardens stand in a ring around the yard, open towards the road
Layout.Yard = Vector3.new(0, 0, 150)
Layout.YardRadius = 125 -- to the middle of a garden
Layout.PlotWide = 60
Layout.PlotDeep = 60
Layout.PlotBack = 36 -- the lawn goes on behind, that far, for the wonders

-- Where each thing of Balance.Garden stands in a garden: x to the side, z from the gate
-- (-30) to +30, behind that the wonders up to +30 + PlotBack. The lawn lies along the left side and the front, the water on
-- the right; the middle stays free for the animals.
local function at(x, z)
	return Vector3.new(x, 0, z)
end
Layout.GardenSpots = {
	FlowerBed = at(-21, -22), AppleTree = at(-23, -8), HayPile = at(-23, 7), Barn = at(-17, 21),
	Bench = at(-11, -22), Lantern = at(11, -24), BirdHouse = at(23, -22), Swing = at(0, 23),
	Pond = at(15, 2), Bridge = at(15, 2), Boat = at(11, -5), Lilies = at(20, 8),
	FrogRock = at(4, -9), DuckHouse = at(25, -11), Slide = at(23, 20), Fountain = at(11, 21),
	-- the wonders are big and stand at the back, inside the fence, the rainbow the farthest
	Rainbow = at(0, 60), Castle = at(-16, 49), Wheel = at(16, 49), Train = at(0, 40), Statue = at(23, 35),
}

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
