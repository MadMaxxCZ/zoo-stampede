-- Gates, cages and walls of the player's own lane, built on this client so that every player
-- breaks his own walls. Numbers come from Shared/Balance through Rules.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.Layout)
local Rules = require(ReplicatedStorage.Shared.Rules)

local Herd = require(script.Parent.Herd)

local Course = {}

local WHITE = Color3.new(1, 1, 1)
local GREEN = Color3.fromRGB(120, 235, 80)
local RED = Color3.fromRGB(255, 110, 90)
local GOLD = Color3.fromRGB(255, 201, 40)
local NAMES = { Hen = "HENS", Goat = "GOATS", Cow = "COWS", Rhino = "RHINOS", Elephant = "ELEPHANTS" }

local folder
local things = {} -- [event index] = { model, number, hard }
local laneX = 0

local function part(parent, size, at, color, material)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Position = at
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

local function text(parent, value, color, scale)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, scale or 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = value
	label.TextColor3 = color
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(29, 36, 51)
	stroke.Thickness = 3
	stroke.Parent = label
	label.Parent = parent
	return label
end

-- A floating label that is read from far away
local function sign(adornee, value, color, studs, up)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromScale(studs.X, studs.Y)
	board.StudsOffsetWorldSpace = Vector3.new(0, up or 0, 0)
	board.AlwaysOnTop = false
	board.MaxDistance = 400
	board.Parent = adornee
	return text(board, value, color)
end

local function gateText(what)
	if what.Times then
		return "x" .. what.Times
	end
	return `+{what.Count}\n{NAMES[what.Animal]}`
end

local function gate(model, event, z)
	for side, what in event.Gate do
		local x = laneX + (if side == 1 then -1 else 1) * Layout.LaneWidth / 4
		local color = if what.Times then Color3.fromRGB(255, 150, 30) else Color3.fromRGB(45, 130, 255)
		local panel = part(model, Vector3.new(Layout.LaneWidth / 2 - 1, 11, 0.4), Vector3.new(x, 5.9, z), color)
		panel.Transparency = 0.45
		for _, edge in { -1, 1 } do
			part(model, Vector3.new(0.8, 12, 0.8), Vector3.new(x + edge * panel.Size.X / 2, 6.4, z), color)
		end
		sign(panel, gateText(what), WHITE, Vector2.new(11, 8))
	end
end

local function cage(model, event, z, track)
	local x = laneX + event.Side * Layout.LaneWidth / 4
	local golden = event.Special == true
	local frame = if golden then GOLD else Color3.fromRGB(197, 206, 222)
	local width, height, deep = 14, 8, 6
	local back = z - deep / 2
	part(model, Vector3.new(width, 0.5, deep), Vector3.new(x, 0.65, back), Color3.fromRGB(74, 90, 122))
	part(model, Vector3.new(width + 1, 0.8, deep + 0.6), Vector3.new(x, height + 0.6, back), frame)
	for i = 0, 6 do
		part(model, Vector3.new(0.35, height, 0.35), Vector3.new(x - width / 2 + i * width / 6, height / 2 + 0.6, z), frame)
	end
	local kind = if golden then track.Special else event.Inside.Animal
	local shown = if golden then 1 else math.min(3, event.Inside.Count)
	for i = 1, shown do
		local animal = Herd.model(kind, golden)
		animal.CFrame = CFrame.new(x - width / 2 + width * (i - 0.5) / shown, Herd.ground(kind) + 0.9, back)
			* CFrame.Angles(0, math.pi, 0)
		animal.Parent = model
	end
	local top = part(model, Vector3.new(1, 1, 1), Vector3.new(x, height + 2, z), frame)
	top.Transparency = 1
	sign(top, if golden then "SAVE ME!" else `+{event.Inside.Count} {NAMES[kind]}`,
		if golden then GOLD else GREEN, Vector2.new(13, 3), 2.5)
	local plate = part(model, Vector3.new(1, 1, 1), Vector3.new(x, height / 2, z + 0.8), frame)
	plate.Transparency = 1
	return sign(plate, "", WHITE, Vector2.new(10, 5))
end

local function wall(model, event, z, last)
	local height = if last then 14 else 9
	local pieces = 9
	local width = Layout.LaneWidth / pieces
	for i = 1, pieces do
		local shade = if i % 2 == 0 then Color3.fromRGB(196, 124, 62) else Color3.fromRGB(176, 108, 52)
		local plank = part(model, Vector3.new(width - 0.15, height - (i % 3) * 0.4, 2),
			Vector3.new(laneX - Layout.LaneWidth / 2 + width * (i - 0.5), (height - (i % 3) * 0.4) / 2 + 0.4, z - 1),
			shade, Enum.Material.Wood)
		plank.Name = "Plank"
	end
	local plate = part(model, Vector3.new(1, 1, 1), Vector3.new(laneX, height * 0.55, z + 0.6), GOLD)
	plate.Transparency = 1
	if last then
		sign(plate, "WAY OUT", GOLD, Vector2.new(14, 3), height * 0.6)
	end
	return sign(plate, "", WHITE, Vector2.new(16, 7))
end

function Course.clear()
	for _, thing in things do
		thing.model:Destroy()
	end
	table.clear(things)
end

function Course.build(track, lane)
	Course.clear()
	laneX = Layout.laneX(lane)
	for i, event in track.Events do
		local model = Instance.new("Model")
		model.Name = "Event" .. i
		local z = Layout.frontZ(event.At) - 1
		local thing = { model = model }
		if event.Gate then
			gate(model, event, z)
		else
			thing.hard = Rules.hardness(track, event)
			thing.number = if event.Wall then wall(model, event, z, event.At == 100) else cage(model, event, z, track)
			thing.number.Text = Rules.format(thing.hard)
		end
		model.Parent = folder
		things[i] = thing
	end
end

-- Green numbers are within reach of this power
function Course.colour(power)
	for _, thing in things do
		if thing.number then
			thing.number.TextColor3 = if power + 1e-6 >= thing.hard then GREEN else RED
		end
	end
end

-- What is left of the wall or cage that is being rammed
function Course.hit(index, left)
	local thing = things[index]
	if not thing then
		return
	end
	thing.hard = left
	thing.number.Text = Rules.format(left)
	local brick = part(folder, Vector3.new(1.2, 0.8, 0.8),
		thing.number.Parent.Parent.Position + Vector3.new(math.random(-12, 12), math.random(-3, 3), 0),
		Color3.fromRGB(184, 115, 58))
	brick.Anchored = false
	brick.AssemblyLinearVelocity = Vector3.new(math.random(-20, 20), math.random(20, 40), math.random(10, 30))
	Debris:AddItem(brick, 1.2)
end

-- Flies apart (a broken wall, an opened cage)
function Course.shatter(index)
	local thing = things[index]
	if not thing then
		return
	end
	things[index] = nil
	for _, child in thing.model:GetChildren() do
		if child:IsA("BasePart") and child.Transparency < 1 then
			if #child:GetChildren() == 0 then
				child.Anchored = false
				child.AssemblyLinearVelocity = Vector3.new(math.random(-35, 35), math.random(30, 70), math.random(-60, -10))
				child.AssemblyAngularVelocity = Vector3.new(math.random(-8, 8), math.random(-8, 8), math.random(-8, 8))
			else
				child:Destroy() -- an animal that was inside: it has joined the herd
			end
		else
			child:Destroy()
		end
	end
	Debris:AddItem(thing.model, 1.6)
end

-- A passed gate or a cage that was left behind
function Course.remove(index)
	local thing = things[index]
	if thing then
		things[index] = nil
		thing.model:Destroy()
	end
end

function Course.init()
	folder = Instance.new("Folder")
	folder.Name = "MyCourse"
	folder.Parent = workspace
end

return Course
