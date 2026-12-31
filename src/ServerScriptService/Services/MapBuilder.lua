-- Builds the whole prototype map from basic parts when the server starts, so a new place
-- needs nothing but the scripts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.Shared.Balance)
local Layout = require(ReplicatedStorage.Shared.Layout)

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

local function tree(parent, x, z, height)
	decoration(parent, "Trunk", Vector3.new(2, height, 2), CFrame.new(x, height / 2, z), Color3.fromRGB(138, 90, 52))
	local crown = decoration(parent, "Crown", Vector3.new(9, 9, 9), CFrame.new(x, height + 2.5, z), Color3.fromRGB(70, 160, 62))
	crown.Shape = Enum.PartType.Ball
end

local function fence(parent, x, fromZ, toZ)
	local length = math.abs(toZ - fromZ)
	local middle = (fromZ + toZ) / 2
	for _, height in { 1.6, 3.4 } do
		decoration(parent, "Rail", Vector3.new(0.5, 0.5, length), CFrame.new(x, height, middle), Color3.fromRGB(184, 115, 58))
	end
	for z = fromZ, toZ, -12 do
		decoration(parent, "Post", Vector3.new(1, 4.4, 1), CFrame.new(x, 2.2, z), Color3.fromRGB(150, 92, 46))
	end
end

-- The sign keeps only its board and an empty SurfaceGui: every client writes its own prices
local function sign(parent, lane, kind, x, color)
	local model = Instance.new("Model")
	model.Name = kind
	model:SetAttribute("Lane", lane)
	decoration(model, "Pole", Vector3.new(0.8, 3, 0.8), CFrame.new(x, 1.5, Layout.SignZ), Color3.fromRGB(90, 70, 60))
	local board = decoration(model, "Board", Vector3.new(9, 7, 0.6), CFrame.new(x, 6.5, Layout.SignZ), color)
	decoration(model, "Pad", Vector3.new(8, 0.2, 5), CFrame.new(x, 0.6, Layout.SignZ + 2), color)
	model.PrimaryPart = board
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- clients write on the boards
	model.Parent = parent
end

local function island(parent, lane)
	local x = Layout.islandX(lane)
	local z = Layout.IslandZ
	local size = Layout.IslandSize
	part(parent, "Water", Vector3.new(size + 24, 0.6, size + 24), CFrame.new(x, 0.1, z), Color3.fromRGB(31, 169, 216))
	part(parent, "Sand", Vector3.new(size, 1.2, size), CFrame.new(x, 0.3, z), Color3.fromRGB(255, 226, 160))
	part(parent, "Grass", Vector3.new(size - 10, 1.4, size - 10), CFrame.new(x, 0.35, z), Color3.fromRGB(108, 198, 68))
	tree(parent, x - size / 3, z - size / 3, 7)
	tree(parent, x + size / 3, z + size / 3, 6)
	local edge = Layout.laneX(lane) + (if lane == 1 then -1 else 1) * Layout.LaneWidth / 2
	local shore = x + (if lane == 1 then 1 else -1) * size / 2
	decoration(parent, "Bridge", Vector3.new(math.abs(edge - shore) + 4, 0.4, 12),
		CFrame.new((edge + shore) / 2, 1, z), Color3.fromRGB(184, 115, 58), Enum.Material.WoodPlanks)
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

	local farZ = -Balance.Length - 90
	local nearZ = 90
	part(map, "Ground", Vector3.new(420, 4, nearZ - farZ), CFrame.new(0, -2, (nearZ + farZ) / 2),
		Color3.fromRGB(108, 198, 68), Enum.Material.Grass)

	for lane = 1, Layout.Lanes do
		local x = Layout.laneX(lane)
		part(map, "Road" .. lane, Vector3.new(Layout.LaneWidth, 0.4, Balance.Length + 110),
			CFrame.new(x, 0.2, 60 - (Balance.Length + 110) / 2), Color3.fromRGB(236, 203, 140), Enum.Material.Sand)
		decoration(map, "StartLine", Vector3.new(Layout.LaneWidth, 0.1, 2), CFrame.new(x, 0.45, Layout.StartZ),
			Color3.fromRGB(255, 255, 255))
		for side = -1, 1, 2 do
			fence(map, x + side * (Layout.LaneWidth / 2 + 1), -Layout.IslandSize, -Balance.Length - 30)
		end

		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "Spawn" .. lane
		spawn.Anchored = true
		spawn.Size = Vector3.new(8, 0.4, 8)
		spawn.CFrame = CFrame.new(x, 0.4, Layout.SpawnZ)
		spawn.Transparency = 1
		spawn.CanCollide = false
		spawn.Locked = true
		spawn.Parent = map

		local signs = Instance.new("Folder")
		signs.Name = "Signs" .. lane
		signs.Parent = map
		sign(signs, lane, "Herd", x - Layout.SignSpread, Color3.fromRGB(47, 125, 224))
		sign(signs, lane, "Horns", x, Color3.fromRGB(224, 69, 47))
		sign(signs, lane, "Money", x + Layout.SignSpread, Color3.fromRGB(232, 148, 12))

		island(map, lane)
	end

	-- trees along the whole way, the same every time
	for i = 1, 60 do
		local side = if i % 2 == 0 then 1 else -1
		local x = side * (Layout.LaneWidth + Layout.LaneGap / 2 + 14 + i * 37 % 41)
		local z = -60 - i * 20
		tree(map, x, z, 6 + i % 4)
	end

	map.Parent = workspace
end

return MapBuilder
