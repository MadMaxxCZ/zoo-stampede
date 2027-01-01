-- One garden of the lobby. At the start it is a lawn with a fence and the gate with the
-- owner's name; everything else is bought for gems (Balance.Garden) and built here, three
-- levels of each thing, every one bigger or richer than the one before. The animals in it are
-- drawn by the clients (Controllers/Lobby).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(ReplicatedStorage.Shared.Art)
local Layout = require(ReplicatedStorage.Shared.Layout)

local GardenBuilder = {}

local rgb = Color3.fromRGB
local GRASS = { rgb(146, 222, 92), rgb(160, 228, 100) }
local DIRT = rgb(236, 203, 140)
local WOOD = rgb(176, 112, 62)
local DARK = rgb(134, 84, 48)
local RED = rgb(224, 74, 62)
local YELLOW = rgb(255, 208, 60)
local PINK = rgb(247, 140, 190)
local PURPLE = rgb(170, 120, 230)
local WHITE = rgb(252, 250, 242)
local STONE = rgb(168, 176, 188)
local WATER = rgb(80, 180, 240)
local LEAF = rgb(76, 172, 70)
local HAY = rgb(238, 196, 84)
local FENCE_HIGH = 3.4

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

-- The brushes of one thing: everything is measured from its spot on the ground
local function brushes(model, origin)
	local b = {}
	function b.box(x, y, z, wide, high, deep, color, turn)
		return part(model, Vector3.new(wide, high, deep),
			origin * CFrame.new(x, y + high / 2, z) * (turn or CFrame.identity), color)
	end
	-- a round slab or a post standing on (x, y, z)
	function b.disc(x, y, z, across, high, color)
		local p = part(model, Vector3.new(high, across, across),
			origin * CFrame.new(x, y + high / 2, z) * CFrame.Angles(0, 0, math.pi / 2), color)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	function b.ball(x, y, z, across, color)
		local p = part(model, Vector3.new(across, across, across), origin * CFrame.new(x, y, z), color)
		p.Shape = Enum.PartType.Ball
		return p
	end
	-- a gable roof over the middle (x, z), its eaves at height y
	function b.roof(x, y, z, wide, high, deep, color)
		for _, half in { -1, 1 } do
			local p = Instance.new("WedgePart")
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Locked = true
			p.Material = Enum.Material.SmoothPlastic
			p.Color = color
			p.Size = Vector3.new(deep, high, wide / 2)
			p.CFrame = origin * CFrame.new(x + half * wide / 4, y + high / 2, z) * CFrame.Angles(0, -half * math.pi / 2, 0)
			p.Parent = model
		end
	end
	return b
end

local ITEMS = {}

function ITEMS.FlowerBed(b, level)
	local colors = { RED, YELLOW, PINK, PURPLE, WHITE }
	local wide = 5 + level * 2.5
	b.box(0, 0, 0, wide, 0.8, 5, DARK)
	for i = 1, level * 6 do
		local x = ((i - 1) % 6 - 2.5) * wide / 7
		local z = ((i - 1) // 6 - (level - 1) / 2) * 1.6
		b.box(x, 0.8, z, 0.25, 0.9, 0.25, LEAF)
		b.ball(x, 2, z, 1.1, colors[(i + (i - 1) // 6) % (2 + level) + 1])
	end
	if level == 3 then
		for _, side in { -1, 1 } do
			b.disc(side * (wide / 2 + 1), 0, 0, 1.8, 2, STONE)
			b.ball(side * (wide / 2 + 1), 2.8, 0, 2, PINK)
		end
	end
end

function ITEMS.AppleTree(b, level)
	local high = 3 + level * 2
	local crown = 3.5 + level * 2
	b.disc(0, 0, 0, 0.8 + level * 0.4, high, WOOD)
	b.ball(0, high + crown * 0.3, 0, crown, LEAF)
	b.ball(-crown * 0.35, high, 0.5, crown * 0.7, rgb(96, 192, 80))
	b.ball(crown * 0.35, high + 0.4, -0.5, crown * 0.7, rgb(62, 150, 60))
	for i = 1, level * level do
		local a = i * 2.4
		b.ball(math.cos(a) * crown * 0.45, high + crown * 0.3 + math.sin(i * 1.7) * crown * 0.25, -math.abs(math.sin(a)) * crown * 0.45,
			0.9, RED)
	end
end

function ITEMS.HayPile(b, level)
	local spots = { { -1.6, 0, 0 }, { 1.6, 0, 0 }, { 0, 2.2, 0 }, { -1.6, 0, 2.6 }, { 1.6, 0, 2.6 }, { 0, 4.4, 0 }, { 0, 2.2, 2.6 } }
	for i = 1, ({ 2, 3, 7 })[level] do
		local s = spots[i]
		b.box(s[1], s[2], s[3], 3, 2.2, 2.4, HAY)
		b.box(s[1] - 0.8, s[2], s[3], 0.25, 2.25, 2.45, DARK)
		b.box(s[1] + 0.8, s[2], s[3], 0.25, 2.25, 2.45, DARK)
	end
end

function ITEMS.Bench(b, level)
	local color = ({ WOOD, rgb(70, 140, 220), YELLOW })[level]
	local wide = 4.5 + level * 1.2
	b.box(0, 1.2, 0, wide, 0.4, 1.8, color)
	b.box(0, 2.2, 1, wide, 1.4, 0.35, color)
	for _, side in { -1, 1 } do
		b.box(side * (wide / 2 - 0.5), 0, 0, 0.5, 1.2, 1.6, Art.Ink)
	end
	if level >= 2 then
		b.disc(wide / 2 + 1.4, 0, 0, 1.8, 1.6, STONE)
		b.ball(wide / 2 + 1.4, 2.4, 0, 2, LEAF)
	end
	if level == 3 then
		for _, side in { -1, 1 } do
			b.box(side * wide / 2, 1.6, 1, 0.3, 5, 0.3, Art.Ink)
		end
		b.box(0, 6.6, 0.4, wide + 1, 0.4, 3, RED)
	end
end

function ITEMS.Lantern(b, level)
	local function lamp(x, z, high)
		b.disc(x, 0, z, 1.4, 0.5, Art.Ink)
		b.box(x, 0, z, 0.45, high, 0.45, Art.Ink)
		local light = b.ball(x, high + 0.7, z, 1.6, YELLOW)
		light.Material = Enum.Material.Neon
		b.box(x, high + 1.5, z, 1.8, 0.4, 1.8, Art.Ink)
	end
	lamp(0, 0, 4 + level)
	if level >= 2 then
		lamp(-4, 0, 4 + level)
	end
	if level == 3 then
		for i = 1, 5 do
			local flag = b.ball(-4 + i * 0.67, 6.6 - math.sin(i / 6 * math.pi) * 1.4, 0, 0.7, ({ RED, YELLOW, WATER, PINK, LEAF })[i])
			flag.Material = Enum.Material.Neon
		end
	end
end

function ITEMS.Swing(b, level)
	local wide = 5 + level * 2
	local high = 5 + level
	for _, side in { -1, 1 } do
		b.box(side * wide / 2, 0, -1.2, 0.6, high, 0.6, RED)
		b.box(side * wide / 2, 0, 1.2, 0.6, high, 0.6, RED)
		b.box(side * wide / 2, high - 0.3, 0, 0.7, 0.6, 3.4, RED)
	end
	b.box(0, high, 0, wide + 1, 0.6, 0.6, DARK)
	local seats = if level == 1 then { 0 } else { -wide / 5, wide / 5 }
	for _, x in seats do
		for _, dx in { -0.9, 0.9 } do
			b.box(x + dx, 2, 0, 0.2, high - 2, 0.2, Art.Ink)
		end
		b.box(x, 1.8, 0, 2.2, 0.35, 1.4, if level == 3 then YELLOW else WOOD)
	end
	if level == 3 then
		b.roof(0, high + 0.5, 0, wide + 2, 2.2, 4, rgb(70, 140, 220))
	end
end

function ITEMS.BirdHouse(b, level)
	local function house(x, high, color)
		b.box(x, 0, 0, 0.5, high, 0.5, DARK)
		b.box(x, high, 0, 2.6, 2.4, 2.2, color)
		b.disc(x, high + 0.9, -1.15, 0.9, 0.1, Art.Ink).CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		b.roof(x, high + 2.4, 0, 3.4, 1.4, 2.8, RED)
	end
	house(0, 4 + level, WHITE)
	if level >= 2 then
		house(-3.6, 3 + level, YELLOW)
	end
	if level == 3 then
		house(3.6, 5, WATER)
		for _, x in { -2.4, 1.6 } do
			b.ball(x, 11, 0, 0.9, RED)
			b.box(x, 10.8, 0, 2, 0.2, 0.6, Art.Ink)
		end
	end
end

function ITEMS.Barn(b, level)
	local wide, high, deep = 7 + level * 2.5, 4 + level * 1.5, 6 + level * 1.5
	local color = ({ WOOD, RED, RED })[level]
	b.box(0, 0, 0, wide, high, deep, color)
	b.box(0, 0, -deep / 2 - 0.1, wide * 0.36, high * 0.75, 0.2, DARK)
	b.box(0, high * 0.75, -deep / 2 - 0.15, wide * 0.4, 0.4, 0.2, WHITE)
	b.roof(0, high, 0, wide + 1.4, 2 + level, deep + 1, if level == 1 then DARK else Art.Ink)
	if level >= 2 then
		for _, side in { -1, 1 } do
			b.box(side * wide * 0.33, high * 0.45, -deep / 2 - 0.1, 1.8, 1.8, 0.2, WHITE)
		end
	end
	if level == 3 then
		b.disc(wide / 2 + 2.4, 0, 1, 4, high + 4, WHITE)
		b.ball(wide / 2 + 2.4, high + 4, 1, 4, RED)
		b.box(0, high + 2 + level, 0, 0.3, 3, 0.3, Art.Ink)
		b.box(1, high + 4 + level, 0, 2, 1.2, 0.2, YELLOW)
	end
end

function ITEMS.Pond(b, level)
	local across = 13 + level * 4
	b.disc(0, 0, 0, across + 2, 0.35, if level == 1 then DIRT else STONE)
	b.disc(0, 0, 0, across, 0.45, WATER)
	b.disc(-across * 0.12, 0, across * 0.1, across * 0.55, 0.5, rgb(106, 198, 250))
	if level >= 2 then
		for i = 1, 10 do
			local a = i / 10 * math.pi * 2
			b.ball(math.cos(a) * (across / 2 + 0.6), 0.5, math.sin(a) * (across / 2 + 0.6), 1.6, STONE)
		end
	end
	if level == 3 then
		for i = 1, 5 do
			local x, z = -across / 2 - 0.5 + i * 0.7, across / 2 - 2 + (i % 2)
			b.box(x, 0, z, 0.25, 3 + i % 3, 0.25, LEAF)
			b.box(x, 3 + i % 3, z, 0.6, 1.2, 0.6, DARK)
		end
	end
end

function ITEMS.Bridge(b, level)
	local color = ({ WOOD, RED, YELLOW })[level]
	for i = -5, 5 do
		local y = 0.7 + (1 - (i / 6) ^ 2) * (1 + level * 0.5)
		b.box(i * 1.9, y, 0, 2, 0.4, 2.4 + level * 0.6, color)
		if level >= 2 and i % 2 == 1 then
			for _, side in { -1, 1 } do
				b.box(i * 1.9, y, side * (1 + level * 0.3), 0.35, 2.4, 0.35, DARK)
				b.box(i * 1.9, y + 2.4, side * (1 + level * 0.3), 3.9, 0.35, 0.35, color)
			end
		end
	end
	if level == 3 then
		for _, x in { -10.4, 10.4 } do
			local light = b.ball(x, 3.4, 0, 1.4, YELLOW)
			light.Material = Enum.Material.Neon
			b.box(x, 0, 0, 0.5, 2.8, 0.5, Art.Ink)
		end
	end
end

function ITEMS.Boat(b, level)
	local color = ({ WOOD, RED, rgb(70, 140, 220) })[level]
	b.box(0, 0.5, 0, 4 + level, 1.2, 2.6, color)
	b.box(0, 1.7, 0, 4.4 + level, 0.3, 2.9, WHITE)
	if level >= 2 then
		b.box(0, 2, 0, 0.3, 3 + level, 0.3, DARK)
		b.box(1.2, 2.6, 0, 2, 2 + level * 0.5, 0.15, if level == 3 then YELLOW else WHITE)
	end
	if level == 3 then
		b.box(-1.8, 2, 0, 1.8, 1.6, 2, WHITE)
		b.box(-1.8, 3.6, 0, 2.2, 0.3, 2.4, RED)
	end
end

function ITEMS.Lilies(b, level)
	for i = 1, level * 3 do
		local x, z = math.cos(i * 2.4) * (1 + i * 0.4), math.sin(i * 2.4) * (1 + i * 0.4)
		b.disc(x, 0.45, z, 1.9, 0.2, LEAF)
		if i <= level * 2 - 1 then
			b.ball(x, 1, z, 0.9, if i % 2 == 0 then WHITE else PINK)
		end
	end
end

function ITEMS.FrogRock(b, level)
	local function frog(x, y, z, size)
		b.ball(x, y + size / 2, z, size, LEAF)
		for _, side in { -1, 1 } do
			b.ball(x + side * size * 0.28, y + size, z - size * 0.22, size * 0.36, WHITE)
			b.ball(x + side * size * 0.28, y + size, z - size * 0.4, size * 0.16, Art.Ink)
		end
	end
	b.ball(0, 0.4, 0, 3 + level, STONE)
	frog(0, 1.6 + level * 0.5, 0, 1.4 + level * 0.3)
	if level >= 2 then
		frog(-3, 0, -0.5, 1.4)
	end
	if level == 3 then
		frog(3, 0, -0.5, 1.4)
		b.disc(0, 4.9, 0, 1.4, 0.5, YELLOW)
	end
end

function ITEMS.DuckHouse(b, level)
	local function duck(x, z, color)
		b.ball(x, 0.9, z, 1.6, color)
		b.ball(x + 0.6, 1.9, z, 0.9, color)
		b.box(x + 1.2, 1.7, z, 0.6, 0.25, 0.5, rgb(255, 150, 40))
	end
	local size = 2.6 + level * 0.8
	b.box(0, 0.6, 0, size, size * 0.8, size, ({ WOOD, WHITE, YELLOW })[level])
	for _, side in { -1, 1 } do
		b.box(side * size * 0.35, 0, 0, 0.4, 0.6, size * 0.8, DARK)
	end
	b.box(0, 0.7, -size / 2 - 0.05, size * 0.36, size * 0.45, 0.1, Art.Ink)
	b.roof(0, 0.6 + size * 0.8, 0, size + 1, 1.2 + level * 0.3, size + 0.8, RED)
	for i = 1, level do
		duck(-size / 2 - 1.6 * i, -1.5, if i == 3 then WHITE else YELLOW)
	end
end

function ITEMS.Slide(b, level)
	local high = 3 + level * 1.6
	local color = ({ WATER, RED, PURPLE })[level]
	for _, x in { -1, 1 } do
		b.box(x, 0, 2, 0.4, high, 0.4, DARK)
	end
	for i = 1, 4 do
		b.box(0, i * high / 5, 2.4, 2.4, 0.3, 0.6, WOOD)
	end
	b.box(0, high, 1.4, 3, 0.4, 2.4, color)
	local long = high * 1.7
	local angle = math.asin((high - 0.4) / long)
	b.box(0, high / 2, -long * math.cos(angle) / 2 + 0.2, 2.4, 0.4, long, color, CFrame.Angles(-angle, 0, 0))
	if level == 3 then
		for _, x in { -1.5, 1.5 } do
			b.box(x, high, 1.4, 0.3, 2.6, 0.3, DARK)
		end
		b.roof(0, high + 2.6, 1.4, 4, 1.6, 3, YELLOW)
	end
end

function ITEMS.Fountain(b, level)
	b.disc(0, 0, 0, 8, 1.2, STONE)
	b.disc(0, 0, 0, 7, 1.35, WATER)
	local y = 1.2
	for i = 1, level do
		b.box(0, y, 0, 0.9, 2, 0.9, STONE)
		b.disc(0, y + 2, 0, 5.5 - i * 1.3, 0.5, STONE)
		b.disc(0, y + 2.4, 0, 4.7 - i * 1.3, 0.25, WATER)
		y += 2.4
	end
	for i = 1, 4 + level * 2 do
		local a = i / (4 + level * 2) * math.pi * 2
		b.ball(math.cos(a) * 1.4, y + 0.6, math.sin(a) * 1.4, 0.6, rgb(170, 225, 255))
	end
	b.ball(0, y + 1.6, 0, 1, rgb(170, 225, 255))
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
		ITEMS[id](brushes(one, home * CFrame.new(Layout.GardenSpots[id] + Vector3.new(0, 0.3, 0))), level)
		one.Parent = items
	end
	-- the ink line of the drawings around the things
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = Art.Ink
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = items
	items.Parent = plot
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

-- a drawing standing still, seen from both sides; `pieces` of it side by side
local function panel(model, cframe, wide, high, key, pieces)
	local p = part(model, Vector3.new(wide, high, 0.05), cframe)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = surface(p, face)
		gui.Name = if face == Enum.NormalId.Front then "Board" else "Rear"
		for i = 1, pieces or 1 do
			Art.garden(key, gui, { Position = UDim2.fromScale((i - 1) / (pieces or 1), 0),
				Size = UDim2.fromScale(1 / (pieces or 1), 1), ScaleType = Enum.ScaleType.Stretch })
		end
	end
	return p
end

local function fence(model, cframe, wide)
	local pieces = math.max(1, math.floor(wide / (FENCE_HIGH * 2) + 0.5))
	panel(model, cframe * CFrame.new(0, FENCE_HIGH * 0.42, 0), wide, FENCE_HIGH, "Fence", pieces)
end

function GardenBuilder.build(parent, n)
	local home = Layout.plot(n) -- the gate is on its -Z side, towards the middle of the yard
	local wide, deep = Layout.PlotWide, Layout.PlotDeep
	local hw, hd = wide / 2, deep / 2
	local model = Instance.new("Model")
	model.Name = "Plot" .. n

	part(model, Vector3.new(wide + 1, 0.2, deep + 1), home * CFrame.new(0, 0.1, 0), Art.Ink)
	local lawn = part(model, Vector3.new(wide, 0.3, deep), home * CFrame.new(0, 0.15, 0), GRASS[n % 2 + 1])
	lawn.CanCollide = true -- or the feet sink into it, the ground under it is lower
	local b = brushes(model, home)
	for i, step in { { 0, -hd + 1 }, { -1, -hd + 5 }, { -2, -hd + 9 }, { -2, -hd + 13 } } do
		b.disc(step[1], 0.3 + i * 0.01, step[2], 6 - i * 0.6, 0.06, DIRT)
	end

	fence(model, home * CFrame.new(0, 0, hd), wide)
	for _, side in { -1, 1 } do
		fence(model, home * CFrame.new(side * hw, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), deep)
		fence(model, home * CFrame.new(side * (hw + 6) / 2, 0, -hd), hw - 6)
	end

	-- the gate with the owner's name on its board
	local high = 14 * 320 / 512
	local gate = panel(model, home * CFrame.new(0, high * 0.475, -hd), 14, high, "Gate")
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
