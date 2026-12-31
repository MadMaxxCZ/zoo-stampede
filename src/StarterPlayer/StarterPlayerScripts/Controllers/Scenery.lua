-- What stands beside the way, one kind for every track, taken from the web trial: trees and
-- cages (The Zoo), houses (The Town), containers and boats (The Harbor), palms and sun
-- umbrellas (The Beach). Only decoration, built by each client for its own track.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(ReplicatedStorage.Shared.Art)
local Balance = require(ReplicatedStorage.Shared.Balance)
local Layout = require(ReplicatedStorage.Shared.Layout)

local Scenery = {}

local rgb = Color3.fromRGB
local INK = Art.Ink
local WHITE = rgb(255, 255, 255)
local GLASS = rgb(205, 239, 255)

local HOUSES = {
	rgb(255, 209, 102), rgb(239, 111, 108), rgb(95, 176, 229), rgb(154, 208, 107),
	rgb(247, 168, 196), rgb(255, 240, 216), rgb(183, 148, 224),
}
local BOXES = { rgb(224, 103, 47), rgb(47, 158, 143), rgb(229, 179, 44), rgb(201, 76, 92) }

local folder
local built -- Id of the track the folder holds

local function shade(color, k)
	return Color3.new(math.min(1, color.R * k), math.min(1, color.G * k), math.min(1, color.B * k))
end

local function part(parent, size, at, color, class)
	local p = Instance.new(class or "Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.CFrame = if typeof(at) == "CFrame" then at else CFrame.new(at)
	p.Color = color
	p.Parent = parent
	return p
end

-- a round bar from `a` to `b`
local function rod(parent, a, b, thick, color)
	local p = part(parent, Vector3.new((b - a).Magnitude, thick, thick),
		CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0), color)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function tree(parent, x, z, height)
	local size = 10 + height
	local drawing = Art.sprite("Tree", size, true)
	drawing.Position = Vector3.new(x, size * Art.Feet, z)
	drawing.Parent = parent
end

-- a little cage of the zoo
local function crate(parent, x, z)
	part(parent, Vector3.new(9, 0.8, 7), Vector3.new(x, 0.4, z), rgb(216, 222, 232))
	part(parent, Vector3.new(9.6, 1, 7.6), Vector3.new(x, 6.4, z), rgb(216, 222, 232))
	for i = -2, 2 do
		for side = -1, 1, 2 do
			part(parent, Vector3.new(0.45, 5.4, 0.45), Vector3.new(x + i * 2, 3.4, z + side * 3.2), INK)
		end
	end
end

local function zoo(parent, x, z, n)
	if n % 9 == 4 then
		crate(parent, x, z)
	else
		tree(parent, x, z, 5 + n % 4)
	end
end

local function town(parent, x, z, n)
	local color = HOUSES[n % #HOUSES + 1]
	local wide, high, deep = 11, 11 + n * 3 % 7 * 1.6, 9
	local front = z + deep / 2
	part(parent, Vector3.new(wide, high, deep), Vector3.new(x, high / 2, z), color)
	part(parent, Vector3.new(wide * 0.3, high, 0.2), Vector3.new(x + wide * 0.35, high / 2, front), shade(color, 0.85))
	-- windows towards the player and towards the road
	local road = if x > 0 then -1 else 1
	for floor = 1, math.floor((high - 4) / 4.5) do
		local y = 2 + floor * 4.5
		for _, dx in { -2.6, 2.6 } do
			part(parent, Vector3.new(2.6, 2.6, 0.3), Vector3.new(x + dx, y, front + 0.1), GLASS)
		end
		for _, dz in { -2.2, 2.2 } do
			part(parent, Vector3.new(0.3, 2.6, 2.4), Vector3.new(x + road * (wide / 2 + 0.1), y, z + dz), GLASS)
		end
	end
	part(parent, Vector3.new(2.6, 4, 0.3), Vector3.new(x, 2, front + 0.1), rgb(140, 74, 58))
	-- the roof: two wedges make a gable
	for _, half in { -1, 1 } do
		part(parent, Vector3.new(deep + 1, 5, wide / 2 + 0.8),
			CFrame.new(x + half * (wide / 4 + 0.4), high + 2.5, z) * CFrame.Angles(0, -half * math.pi / 2, 0),
			rgb(140, 74, 58), "WedgePart")
	end
end

-- a box of ribbed steel
local function container(parent, x, y, z, color)
	part(parent, Vector3.new(13, 5, 7), Vector3.new(x, y + 2.5, z), color)
	for i = -2, 2 do
		part(parent, Vector3.new(0.6, 4.2, 0.3), Vector3.new(x + i * 2.4, y + 2.5, z + 3.55), shade(color, 0.8))
	end
	part(parent, Vector3.new(13.2, 0.4, 7.2), Vector3.new(x, y + 5.1, z), shade(color, 1.15))
end

local function boat(parent, x, z)
	local red = rgb(216, 74, 58)
	part(parent, Vector3.new(9, 3, 6), Vector3.new(x, 1.5, z), red)
	-- bow and stern slope up from the water
	for _, way in { -1, 1 } do
		part(parent, Vector3.new(6, 3, 3.5),
			CFrame.new(x + way * 6.25, 1.5, z) * CFrame.Angles(0, -way * math.pi / 2, 0) * CFrame.Angles(0, 0, math.pi),
			red, "WedgePart")
	end
	part(parent, Vector3.new(17, 0.5, 6.4), Vector3.new(x, 3.1, z), WHITE)
	part(parent, Vector3.new(5, 3.6, 4), Vector3.new(x - 1, 5.1, z), WHITE)
	part(parent, Vector3.new(3.4, 1.2, 0.2), Vector3.new(x - 1, 5.6, z + 2.05), GLASS)
	part(parent, Vector3.new(1.4, 2.6, 1.4), Vector3.new(x - 2, 8.2, z), INK)
end

local function harbor(parent, x, z, n)
	if n % 7 >= 4 then
		boat(parent, x, z)
		return
	end
	local color = BOXES[n % 7 + 1]
	part(parent, Vector3.new(16, 1, 10), Vector3.new(x, 0.5, z), rgb(154, 160, 172)) -- the quay
	container(parent, x, 1, z, color)
	if n % 2 == 1 then
		container(parent, x + 0.8, 6.3, z, shade(color, 1.12))
	end
end

local function palm(parent, x, z, n)
	local lean = if n % 2 == 0 then 1 else -1
	local foot = Vector3.new(x, 0, z)
	local middle = foot + Vector3.new(lean * 1.8, 7, 0)
	local top = foot + Vector3.new(lean * 1.4, 13 + n % 3, 0)
	local trunk = rgb(169, 113, 63)
	rod(parent, foot, middle, 1.6, trunk)
	rod(parent, middle, top, 1.3, trunk)
	local leaf = rgb(47, 160, 74)
	for i = 0, 5 do
		local turn = math.rad(i * 60 + n * 17)
		local out = Vector3.new(math.cos(turn), 0, math.sin(turn))
		local bend = top + out * 3.5 + Vector3.new(0, 1.2, 0)
		rod(parent, top, bend, 1.2, leaf)
		rod(parent, bend, top + out * 7 + Vector3.new(0, -1.6, 0), 0.8, shade(leaf, 1.12))
	end
	local nut = part(parent, Vector3.new(1.8, 1.8, 1.8), top + Vector3.new(0, -0.8, 0.8), rgb(120, 80, 48))
	nut.Shape = Enum.PartType.Ball
end

local function umbrella(parent, x, z, n)
	local color = if n % 7 == 5 then rgb(255, 90, 106) else rgb(255, 201, 40)
	rod(parent, Vector3.new(x, 0, z), Vector3.new(x, 8.5, z), 0.5, WHITE)
	for i, wide in { 11, 8, 4.5 } do
		rod(parent, Vector3.new(x, 6.2 + i, z), Vector3.new(x, 7.2 + i, z), wide, if i == 2 then WHITE else color)
	end
	part(parent, Vector3.new(7, 0.3, 3.5), Vector3.new(x + (if x > 0 then -1 else 1) * 2, 0.2, z + 4), shade(color, 1.1))
end

local function beach(parent, x, z, n)
	if n % 7 < 5 then
		palm(parent, x, z, n)
	else
		umbrella(parent, x, z, n)
	end
end

local KINDS = { Zoo = zoo, Town = town, Harbor = harbor, Beach = beach }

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
	-- the same ink line as around the walls
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = INK
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = folder

	local put = KINDS[track.Id]
	-- the same places every time; the lobby behind the start line has its own trees
	local edge = Layout.laneX(Layout.Lanes) + Layout.LaneWidth / 2
	for i = 0, math.floor((Balance.Length + 270) / 64) do
		local z = -30 - i * 64
		for side = -1, 1, 2 do
			local n = i * 2 + (side + 1) / 2
			local x = side * (edge + 14 + n * 37 % 23)
			put(folder, x, z, n)
			if n % 5 == 0 then
				put(folder, x + side * 24, z - 8, n + 3)
			end
		end
	end
	folder.Parent = workspace
end

return Scenery
