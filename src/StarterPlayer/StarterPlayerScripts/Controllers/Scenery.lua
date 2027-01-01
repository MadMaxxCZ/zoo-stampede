-- What stands beside the way, one kind for every track: drawings in the style of the
-- animals (Art.Scenery, tools/scenery.html) and flat strips under them (pavement, quay,
-- sea). Only decoration, built by each client for its own track.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(ReplicatedStorage.Shared.Art)
local Balance = require(ReplicatedStorage.Shared.Balance)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Looks = require(ReplicatedStorage.Shared.Looks)

local Scenery = {}

local STEP = 27 -- studs between two things in a row
local EDGE = Layout.laneX(Layout.Lanes) + Layout.LaneWidth / 2 -- where the road ends

-- `big` stand in a row along the road, `x` studs from its middle and `size` studs high.
-- `small` come between every other pair. `back` is a second, farther row of the big ones.
-- `strips` lie on the ground: from and to in studs from the middle, colour by its name in
-- Looks. `left` replaces what the left side has no room for.
local PLACES = {
	Zoo = {
		big = { { "Giraffe" }, { "AppleTree" }, { "Kiosk" }, { "AppleTree" } }, x = 31, spread = 9, size = 22,
		small = { "Shrub", x = 23, size = 6 }, back = true,
		strips = { { 18, 23, "Verge" } },
	},
	Town = {
		big = { { "Shop" }, { "House" }, { "Cottage" }, { "AppleTree" } }, x = 35, spread = 0, size = 20,
		small = { "Lamp", x = 22.5, size = 11, other = "Shrub" }, back = true,
		strips = { { 18, 24, "Verge" } },
	},
	Harbor = {
		big = { { "Containers", 25, 19 }, { "Ship", 47, 30 }, { "Crane", 27, 24 }, { "Ship", 47, 30 } },
		x = 25, spread = 0, size = 19,
		small = { "Lighthouse", x = 66, size = 18 },
		strips = { { 18, 31, "Verge" }, { 31, 32.8, "VergeEdge" } },
	},
	Beach = {
		big = { { "Palm" }, { "Umbrella" }, { "Palm" }, { "Tower" } }, x = 31, spread = 9, size = 22,
		small = { "Castle", x = 22.5, size = 6 }, back = "right",
		strips = { { -600, -62, "Sea" }, { -62, -55, "Foam" } },
		left = { Tower = "Umbrella" },
	},
	Jungle = {
		big = { { "Vines" }, { "Temple" }, { "Vines" }, { "Monkey" } }, x = 31, spread = 9, size = 22,
		small = { "Leaves", x = 23.5, size = 11 }, back = true,
		strips = { { 18, 24, "Verge" } },
	},
	Egypt = {
		big = { { "Pyramid" }, { "Camel" }, { "Sphinx" }, { "Obelisk" } }, x = 33, spread = 9, size = 22,
		small = { "Obelisk", x = 23, size = 9 }, back = true,
		strips = { { 18, 22, "Verge" } },
	},
	Dino = {
		big = { { "Rex" }, { "Volcano" }, { "Bronto" }, { "Nest" } }, x = 33, spread = 9, size = 22,
		small = { "Nest", x = 23, size = 8 }, back = true,
		strips = { { 18, 23, "Verge" } },
	},
	Moon = {
		big = { { "Rocket" }, { "Dome" }, { "Alien" }, { "Crater" } }, x = 31, spread = 9, size = 20,
		small = { "Crater", x = 23, size = 7 }, back = true,
		strips = {},
	},
	Ocean = {
		big = { { "Coral" }, { "Octopus" }, { "Wreck" }, { "Seaweed" } }, x = 31, spread = 9, size = 20,
		small = { "Coral", x = 23, size = 7 }, back = true,
		strips = {},
	},
	Candy = {
		big = { { "Lolly" }, { "Gingerbread" }, { "Cupcake" }, { "Canes" } }, x = 31, spread = 9, size = 20,
		small = { "Cupcake", x = 23, size = 7 }, back = true,
		strips = { { 18, 22, "Verge" } },
	},
	Winter = {
		big = { { "Pine" }, { "Snowman" }, { "Igloo" }, { "Penguin" } }, x = 31, spread = 9, size = 20,
		small = { "Pine", x = 23, size = 8 }, back = true,
		strips = {},
	},
}

local folder
local built -- Id of the track the folder holds

-- a flat strip beside the way, from the start line to beyond the last wall
local function strip(from, to, color, mirrored)
	local far = Balance.Length + 900
	for z = 0, far - 1, 1024 do
		local long = math.min(1024, far - z)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = color
		p.Size = Vector3.new(to - from, 0.1, long)
		p.CFrame = CFrame.new((from + to) / 2, 0.12, Layout.StartZ - z - long / 2)
		p.Parent = folder
		if mirrored then
			local q = p:Clone()
			q.CFrame = CFrame.new(-(from + to) / 2, 0.12, p.Position.Z)
			q.Parent = folder
		end
	end
end

local function put(key, x, z, size)
	local drawing = Art.standing(key, size)
	drawing.Position += Vector3.new(x, 0, z)
	drawing.Parent = folder
end

function Scenery.build(track)
	if built == track.Id then
		return
	end
	built = track.Id
	if folder then
		folder:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "MyScenery"

	local place = PLACES[track.Id]
	local look = Looks[track.Id]
	-- a strip on the right of the road has its twin on the left; one on the left stays alone
	for _, s in place.strips do
		strip(s[1], s[2], look[s[3]], s[1] >= 0)
	end
	-- the same places every time; the lobby behind the start line has its own trees
	for i = 0, math.floor((Balance.Length + 270) / STEP) do
		for side = -1, 1, 2 do
			local right = side > 0
			local n = i * 2 + (if right then 1 else 0)
			local z = Layout.StartZ - 24 - i * STEP - (if right then 11 else 0)
			local k = (i + (if right then 2 else 0)) % #place.big + 1
			local thing = place.big[k]
			local key = if not right and place.left then place.left[thing[1]] or thing[1] else thing[1]
			local x = thing[2] or place.x + (if place.spread > 0 then n * 37 % place.spread else 0)
			put(key, side * x, z, thing[3] or place.size)

			local small = place.small
			if i % 2 == 0 then
				local which = if small.other and i % 4 == 2 then small.other else small[1]
				put(which, side * small.x, z - STEP / 2, small.size)
			elseif place.back == true or (place.back == "right" and right) then
				local next = place.big[k % #place.big + 1]
				put(next[1], side * (EDGE + 44 + n * 13 % 16), z - 8, place.size + 2)
			end
		end
	end
	folder.Parent = workspace
end

return Scenery
