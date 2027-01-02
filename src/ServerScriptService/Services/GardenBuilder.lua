-- One garden of the lobby. At the start it is a lawn with a fence and the gate with the
-- owner's name; everything else is bought for gems (Balance.Garden) and built here, three
-- levels of each thing, every one bigger or richer than the one before. The animals in it are
-- drawn by the clients (Controllers/Lobby).
-- The things are drawings too (Art.item).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(ReplicatedStorage.Shared.Art)
local Layout = require(ReplicatedStorage.Shared.Layout)

local GardenBuilder = {}

local rgb = Color3.fromRGB
local GRASS = { rgb(146, 222, 92), rgb(160, 228, 100) }
local DIRT = rgb(236, 203, 140)
local FENCE_HIGH = 3.4
local LAWN_TOP = 0.3 -- what stands on the lawn is drawn from this height up

-- side of the square drawing of every thing, in studs; the levels differ in the drawing
local SIZE = {
	FlowerBed = 11, AppleTree = 17, HayPile = 12, Bench = 11, Lantern = 11, Swing = 14, BirdHouse = 12, Barn = 18,
	Pond = 24, DuckHouse = 12, Bridge = 13, Boat = 9, Lilies = 11, FrogRock = 9, Slide = 13, Fountain = 13,
	Rainbow = 44, Train = 15, Wheel = 22, Castle = 22, Statue = 13,
}
-- the wonders are too big to turn after the camera (they cut through the fence): they stand
-- still like a stage set, facing the gate
local STILL = { Rainbow = true, Train = true, Wheel = true, Castle = true, Statue = true }
-- these lie on the ground, seen from above, the rest stands and faces the camera
local FLAT = { Pond = 0.4, Lilies = 0.55 } -- [id] = height above the lawn

local function part(parent, size, cframe, color)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color or Art.Ink
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = if color then 0 else 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Locked = true
	p.Parent = parent
	return p
end

local function surface(on, face)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 32
	gui.LightInfluence = 0
	gui.MaxDistance = 600
	gui.Parent = on
	return gui
end

-- A thing of the garden standing at `cframe` on the lawn
local function thing(model, cframe, id, level)
	local size = SIZE[id]
	if FLAT[id] then
		local p = part(model, Vector3.new(size, 0.05, size), cframe * CFrame.new(0, FLAT[id], 0))
		Art.item(id, level, surface(p, Enum.NormalId.Top))
		return
	end
	if STILL[id] then
		local p = part(model, Vector3.new(size, size, 0.05), cframe * CFrame.new(0, size * (245 / 256 - 0.5), 0))
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			Art.item(id, level, surface(p, face))
		end
		return
	end
	-- the feet of the drawing are 11 px above the bottom of its 256 px square
	local p = part(model, Vector3.one, cframe * CFrame.new(0, size * (245 / 256 - 0.5), 0))
	local board = Instance.new("BillboardGui")
	board.Name = "Art"
	board.Size = UDim2.fromScale(size, size)
	board.StudsOffset = Vector3.new(0, 0, 2.5) -- or the ground cuts the feet
	board.LightInfluence = 0
	board.MaxDistance = 600
	board.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	Art.item(id, level, board)
	board.Parent = p
end

-- Builds what the owner of garden `n` has, { [id] = level }; replaces what stood there
function GardenBuilder.items(gardens, n, owned)
	local plot = gardens:FindFirstChild("Plot" .. n)
	if not plot then
		return
	end
	local old = plot:FindFirstChild("Items")
	if old then
		old:Destroy()
	end
	local items = Instance.new("Model")
	items.Name = "Items"
	local home = Layout.plot(n)
	for id, level in owned do
		local one = Instance.new("Model")
		one.Name = id
		thing(one, home * CFrame.new(Layout.GardenSpots[id] + Vector3.new(0, 0.3, 0)), id, level)
		one.Parent = items
	end
	items.Parent = plot
end

-- a drawing standing still, seen from both sides
local function panel(model, cframe, wide, high, key)
	local p = part(model, Vector3.new(wide, high, 0.05), cframe)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = surface(p, face)
		gui.Name = if face == Enum.NormalId.Front then "Board" else "Rear"
		Art.garden(key, gui, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Stretch })
	end
	return p
end

-- the feet of the fence are 16 px above the bottom of its drawing. Every piece is its own
-- part: Roblox draws one see-through picture over another by how far their middles are, and
-- one long fence would jump over things standing in front of it
local function fence(model, cframe, wide)
	local pieces = math.max(1, math.floor(wide / (FENCE_HIGH * 2) + 0.5))
	local each, up = wide / pieces, LAWN_TOP + FENCE_HIGH * (240 / 256 - 0.5)
	for i = 1, pieces do
		panel(model, cframe * CFrame.new((i - 0.5) * each - wide / 2, up, 0), each, FENCE_HIGH, "Fence")
	end
end

function GardenBuilder.build(parent, n)
	local home = Layout.plot(n) -- the gate is on its -Z side, towards the middle of the yard
	local wide, deep = Layout.PlotWide, Layout.PlotDeep
	local hw, hd = wide / 2, deep / 2
	local model = Instance.new("Model")
	model.Name = "Plot" .. n

	-- the gate stays at -hd, the lawn goes on PlotBack behind +hd
	local back = Layout.PlotBack
	local whole, middle = deep + back, home * CFrame.new(0, 0, back / 2)
	part(model, Vector3.new(wide + 1, 0.2, whole + 1), middle * CFrame.new(0, 0.1, 0), Art.Ink)
	local lawn = part(model, Vector3.new(wide, 0.3, whole), middle * CFrame.new(0, 0.15, 0), GRASS[n % 2 + 1])
	lawn.CanCollide = true -- or the feet sink into it, the ground under it is lower
	for i, step in { { 0, -hd + 1 }, { -1, -hd + 5 }, { -2, -hd + 9 }, { -2, -hd + 13 } } do
		local across = 6 - i * 0.6
		part(model, Vector3.new(0.06, across, across),
			home * CFrame.new(step[1], 0.33 + i * 0.01, step[2]) * CFrame.Angles(0, 0, math.pi / 2), DIRT).Shape = Enum.PartType.Cylinder
	end

	fence(model, home * CFrame.new(0, 0, hd + back), wide)
	for _, side in { -1, 1 } do
		fence(model, middle * CFrame.new(side * hw, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), whole)
		fence(model, home * CFrame.new(side * (hw + 6) / 2, 0, -hd), hw - 6)
	end

	-- the gate with the owner's name on its board
	local high = 14 * 320 / 512
	local gate = panel(model, home * CFrame.new(0, LAWN_TOP + high * 0.48, -hd), 14, high, "Gate")
	gate.Name = "Sign"
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0.13, 0.12)
	label.Size = UDim2.fromScale(0.74, 0.29)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = "FREE GARDEN"
	label.ZIndex = 2
	local stroke = Instance.new("UIStroke")
	stroke.Color = Art.Ink
	stroke.Thickness = 4
	stroke.Parent = label
	label.Parent = gate.Board

	model.Parent = parent
end

return GardenBuilder
