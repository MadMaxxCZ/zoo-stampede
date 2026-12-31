-- One garden of the lobby, made of the drawings in assets/ui/garden.png: a fence, the gate
-- with the owner's name, a barn, a pond, hay, bushes and flowers. The animals in it are
-- drawn by the clients (Controllers/Lobby).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(ReplicatedStorage.Shared.Art)
local Layout = require(ReplicatedStorage.Shared.Layout)

local GardenBuilder = {}

local rgb = Color3.fromRGB
local GRASS = { rgb(146, 222, 92), rgb(160, 228, 100) }
local DIRT = rgb(236, 203, 140)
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

local function disc(parent, across, high, at, color)
	local p = part(parent, Vector3.new(high, across, across), CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2), color)
	p.Shape = Enum.PartType.Cylinder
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

-- a drawing that always faces the camera; `feet` = how far down it the ground is (0..1)
local function stand(model, at, wide, high, key, feet)
	local p = part(model, Vector3.new(1, 1, 1), CFrame.new(at + Vector3.new(0, high * (feet - 0.5), 0)))
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromScale(wide, high)
	board.LightInfluence = 0
	board.MaxDistance = 600
	board.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	Art.garden(key, board)
	board.Parent = p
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
	local function spot(x, y, z)
		return home * Vector3.new(x, y, z)
	end

	part(model, Vector3.new(wide + 1, 0.2, deep + 1), home * CFrame.new(0, 0.1, 0), Art.Ink)
	local lawn = part(model, Vector3.new(wide, 0.3, deep), home * CFrame.new(0, 0.15, 0), GRASS[n % 2 + 1])
	lawn.CanCollide = true -- or the feet sink into it, the ground under it is lower
	for i, step in { { 0, -hd }, { -1, -hd + 4 }, { -2.5, -hd + 7.5 } } do
		disc(model, 6 - i, 0.34 + i * 0.01, spot(step[1], 0.18, step[2]), DIRT)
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

	stand(model, spot(-4, 0.2, hd - 3), 14, 14, "Barn", 0.93)
	stand(model, spot(5.5, 0.2, hd - 3), 5.5, 5.5, "Hay", 0.91)
	stand(model, spot(-hw + 2.5, 0.2, -hd + 3), 5, 5, "Bush", 0.9)
	stand(model, spot(hw - 2.5, 0.2, -hd + 3), 4, 3, "Flowers", 0.92)
	stand(model, spot(-hw + 3, 0.2, 1), 3.6, 2.7, "Flowers", 0.92)

	local pond = part(model, Vector3.new(10.5, 0.05, 10.5), home * CFrame.new(6, 0.42, -1))
	Art.garden("Pond", surface(pond, Enum.NormalId.Top))

	local size = 10 + n % 3
	local tree = Art.sprite("Tree", size, true)
	tree.Position = spot(hw - 1, size * Art.Feet, hd - 1)
	tree.Parent = model

	model.Parent = parent
end

return GardenBuilder
