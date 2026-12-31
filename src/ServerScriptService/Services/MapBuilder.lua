-- Builds the whole prototype map from basic parts when the server starts, so a new place
-- needs nothing but the scripts.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(ReplicatedStorage.Shared.Art)
local Balance = require(ReplicatedStorage.Shared.Balance)
local Layout = require(ReplicatedStorage.Shared.Layout)
local GardenBuilder = require(script.Parent.GardenBuilder)

local MapBuilder = {}

local function part(parent, name, size, cframe, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanTouch = false
	p.Locked = true
	p.Parent = parent
	return p
end

local function decoration(...)
	local p = part(...)
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	return p
end

local INK = Color3.fromRGB(29, 36, 51)
local rgb = Color3.fromRGB

local function tree(parent, x, z, height)
	local size = 10 + height
	local drawing = Art.sprite("Tree", size, true)
	drawing.Position = Vector3.new(x, size * Art.Feet, z)
	drawing.Parent = parent
end

-- a little cage of the zoo beside the way
local function crate(parent, x, z)
	decoration(parent, "Floor", Vector3.new(9, 0.8, 7), CFrame.new(x, 0.4, z), rgb(216, 222, 232))
	decoration(parent, "Roof", Vector3.new(9.6, 1, 7.6), CFrame.new(x, 6.4, z), rgb(216, 222, 232))
	for i = -2, 2 do
		for side = -1, 1, 2 do
			decoration(parent, "Bar", Vector3.new(0.45, 5.4, 0.45), CFrame.new(x + i * 2, 3.4, z + side * 3.2), INK)
		end
	end
end

-- flat like the trial: the colours look as they are written, no shadows, no haze
local function light()
	for _, child in Lighting:GetChildren() do
		if child:IsA("Atmosphere") or child:IsA("PostEffect") then
			child:Destroy()
		end
	end
	Lighting.ClockTime = 12
	Lighting.Brightness = 0.5
	Lighting.ExposureCompensation = 0
	Lighting.Ambient = rgb(222, 222, 226)
	Lighting.OutdoorAmbient = rgb(222, 222, 226)
	Lighting.EnvironmentDiffuseScale = 0
	Lighting.EnvironmentSpecularScale = 0
	Lighting.GlobalShadows = false
	local paint = Instance.new("ColorCorrectionEffect")
	paint.Saturation = 0.14
	paint.Parent = Lighting
end

local function sky()
	for _, child in Lighting:GetChildren() do
		if child:IsA("Sky") then
			child:Destroy()
		end
	end
	local s = Instance.new("Sky")
	for _, face in { "Ft", "Bk", "Lf", "Rt" } do
		s["Skybox" .. face] = "rbxassetid://98323249203625"
	end
	s.SkyboxUp = "rbxassetid://99128613148085"
	s.SkyboxDn = "rbxassetid://105932582312647"
	s.CelestialBodiesShown = false
	s.StarCount = 0
	s.Parent = Lighting
end

-- a floating text over a thin post; returns the label
local function signpost(parent, at, studs, text)
	local post = part(parent, "Post", Vector3.new(0.8, 5, 0.8), CFrame.new(at + Vector3.new(0, 2.5, 0)), INK)
	local board = Instance.new("BillboardGui")
	board.Name = "Board"
	board.Size = UDim2.fromScale(studs.X, studs.Y)
	board.StudsOffsetWorldSpace = Vector3.new(0, 4.5, 0)
	board.MaxDistance = 130
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeColor3 = INK
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = board
	board.Parent = post
	return label
end

local WOOD = rgb(184, 115, 58)

-- the square behind the start line: fences along the line, the start gate and the gardens
local function lobby(map)
	local half, road = Layout.LobbyHalf, Layout.LaneWidth / 2
	for _, side in { -1, 1 } do
		local long = half - road
		local x = side * (road + long / 2)
		part(map, "Fence", Vector3.new(long, 1, 1), CFrame.new(x, 2.5, Layout.StartZ - 1), WOOD)
		-- nobody walks down the grass: the road is the only way over the line
		local wall = part(map, "Wall", Vector3.new(long, 30, 1), CFrame.new(x, 15, Layout.StartZ - 1), WOOD)
		wall.Transparency = 1
		part(map, "GatePost", Vector3.new(2.5, 16, 2.5), CFrame.new(side * (road + 2), 8, Layout.StartZ), rgb(255, 201, 40))
		for z = 24, Layout.LobbyBack, 36 do
			tree(map, side * (half + 8), z, 6 + z % 4)
		end
	end
	local beam = part(map, "GateBeam", Vector3.new(Layout.LaneWidth + 7, 3, 2), CFrame.new(0, 17, Layout.StartZ), rgb(255, 201, 40))
	beam.CanCollide = false
	local start = signpost(map, Vector3.new(0, 17, Layout.StartZ), Vector2.new(20, 5), "START")
	start.Parent.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	start.Parent.Parent.Transparency = 1
	start.Parent.Parent.CanCollide = false
	-- the round square in the middle of the ring of gardens
	local yard = part(map, "Yard", Vector3.new(0.3, 130, 130), CFrame.new(Layout.Yard + Vector3.new(0, 0.12, 0))
		* CFrame.Angles(0, 0, math.pi / 2), rgb(236, 203, 140))
	yard.Shape = Enum.PartType.Cylinder
	yard.CanCollide = false
	for x = -half, half, 24 do
		tree(map, x, Layout.LobbyBack + 8, 8 + x % 3)
	end
	local gardens = Instance.new("Folder")
	gardens.Name = "Gardens"
	for n = 1, Balance.PlayersPerServer do
		GardenBuilder.build(gardens, n)
	end
	gardens.Parent = map
end

function MapBuilder.build()
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	local map = Instance.new("Folder")
	map.Name = "Map"

	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	-- a template spawn in the middle would sit between the lanes
	for _, child in workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end

	local farZ = -Balance.Length - 900
	local nearZ = Layout.LobbyBack + 40
	-- the way beyond the start line: every client paints it in the colours of its track, so
	-- it is never streamed out (it would come back in the server's colours)
	local way = Instance.new("Model")
	way.Name = "Way"
	way.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	way.Parent = map
	-- in pieces: a part longer than 2048 studs is silently cut short, and the lobby had no floor
	local function ground(parent, name, from, to)
		for z = from, to - 1, 1024 do
			local far = math.min(to, z + 1024)
			part(parent, name, Vector3.new(2000, 4, far - z), CFrame.new(0, -2, (z + far) / 2), rgb(108, 198, 68))
		end
	end
	ground(way, "Ground", farZ, Layout.StartZ)
	ground(map, "LobbyGround", Layout.StartZ, nearZ)
	-- stripes across the grass and the roads, so that the running is seen
	local BAND = 24
	for z = nearZ - BAND * 1.5, farZ + BAND, -BAND * 2 do
		local beyond = z + BAND / 2 <= Layout.StartZ
		decoration(if beyond then way else map, if beyond then "GrassStripe" else "LobbyStripe",
			Vector3.new(2000, 0.1, BAND), CFrame.new(0, 0.05, z), rgb(98, 186, 59))
	end

	for lane = 1, Layout.Lanes do
		local x = Layout.laneX(lane)
		local length = Balance.Length + 200
		local middle = 60 - length / 2
		part(way, "Road", Vector3.new(Layout.LaneWidth, 0.4, length), CFrame.new(x, 0.2, middle), rgb(236, 203, 140))
		for z = 60 - BAND / 2, 60 - length + BAND / 2, -BAND * 2 do
			decoration(way, "RoadStripe", Vector3.new(Layout.LaneWidth, 0.1, BAND), CFrame.new(x, 0.42, z), rgb(228, 192, 124))
		end
		for side = -1, 1, 2 do
			decoration(map, "Kerb", Vector3.new(1.4, 0.8, length),
				CFrame.new(x + side * (Layout.LaneWidth / 2 + 0.7), 0.4, middle), rgb(255, 246, 223))
			decoration(map, "KerbLine", Vector3.new(0.5, 0.9, length),
				CFrame.new(x + side * (Layout.LaneWidth / 2 + 1.65), 0.45, middle), INK)
		end

		decoration(map, "StartLine", Vector3.new(Layout.LaneWidth, 0.1, 2), CFrame.new(x, 0.45, Layout.StartZ),
			Color3.fromRGB(255, 255, 255))
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(14, 0.4, 8)
	spawn.CFrame = CFrame.new(0, 0.4, Layout.SpawnZ)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Locked = true
	spawn.Duration = 0 -- no force field bubble around the zookeeper
	spawn.Parent = map
	lobby(map)

	-- trees and cages along the whole way, the same every time
	local edge = Layout.laneX(Layout.Lanes) + Layout.LaneWidth / 2
	for i = 0, math.floor((Balance.Length + 300) / 64) do
		local z = nearZ - 10 - i * 64
		for side = -1, 1, 2 do
			local n = i * 2 + (side + 1) / 2
			local x = side * (edge + 14 + n * 37 % 23)
			if z < -20 then -- the lobby has its own trees
				if n % 9 == 4 then
					crate(map, x, z)
				else
					tree(map, x, z, 5 + n % 4)
				end
				if n % 5 == 0 then
					tree(map, x + side * 24, z - 8, 7 + n % 3)
				end
			end
		end
	end
	light()
	sky()

	map.Parent = workspace
end

return MapBuilder
