-- Gates, cages and walls of the player's own lane, built on this client so that every player
-- breaks his own walls. Numbers come from Shared/Balance through Rules.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Art = require(ReplicatedStorage.Shared.Art)
local Balance = require(ReplicatedStorage.Shared.Balance)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Looks = require(ReplicatedStorage.Shared.Looks)
local Rules = require(ReplicatedStorage.Shared.Rules)

local Fx = require(script.Parent.Fx)
local Herd = require(script.Parent.Herd)
local Scenery = require(script.Parent.Scenery)
local Sfx = require(script.Parent.Sfx)

local Course = {}

local WHITE = Color3.new(1, 1, 1)
local GREEN = Color3.fromRGB(156, 240, 79)
local RED = Color3.fromRGB(255, 138, 120)
local GOLD = Color3.fromRGB(255, 201, 40)
local NAMES = { Hen = "HENS", Goat = "GOATS", Cow = "COWS", Lion = "LIONS", Tiger = "TIGERS", Rhino = "RHINOS", Elephant = "ELEPHANTS" }

local folder
local things = {} -- [event index] = { model, number, hard }
local laneX = 0
local thingSize = setmetatable({}, { __mode = "k" }) -- resting size of the numbers
local INK = Color3.fromRGB(29, 36, 51)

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
	stroke.Thickness = 4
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

-- numbers of gates and cages show the power they add: { label, what }
local gains = {}

local function gain(label, what)
	table.insert(gains, { label = label, what = what })
end

local function gate(model, event, z)
	for side, what in event.Gate do
		local x = laneX + (if side == 1 then -1 else 1) * Layout.LaneWidth / 4
		local wide = Layout.LaneWidth / 2 - 1
		local color = if what.Evolve then Color3.fromRGB(122, 79, 208)
			elseif what.Times then Color3.fromRGB(255, 138, 0) else Color3.fromRGB(31, 111, 224)
		local panel = part(model, Vector3.new(wide, 13, 0.2), Vector3.new(x, 6.9, z), color)
		panel.Transparency = 0.45
		for _, edge in { -1, 1 } do
			part(model, Vector3.new(1.2, 13.4, 0.8), Vector3.new(x + edge * (wide / 2 - 0.6), 7.1, z), color)
		end
		part(model, Vector3.new(wide, 2, 1), Vector3.new(x, 14.2, z), color)
		local board = Instance.new("BillboardGui")
		board.Size = UDim2.fromScale(18, 13)
		board.StudsOffset = Vector3.new(0, 0, 1)
		board.LightInfluence = 0
		board.MaxDistance = 400
		board.Parent = panel
		if what.Evolve then
			text(board, "EVOLVE", WHITE, 0.34).Position = UDim2.fromScale(0, 0.06)
			Art.picture("MonkeyGold", board, { Position = UDim2.fromScale(0.15, 0.4), Size = UDim2.fromScale(0.7, 0.58) })
		elseif what.Times then
			text(board, "x" .. what.Times, WHITE, 0.8).Position = UDim2.fromScale(0, 0.1)
		else
			local number = text(board, "", WHITE, 0.62)
			gain(number, what)
			number.Size = UDim2.fromScale(0.5, 0.62)
			number.Position = UDim2.fromScale(0, 0.2)
			Art.picture(what.Animal, board, { Position = UDim2.fromScale(0.47, 0.12), Size = UDim2.fromScale(0.53, 0.78) })
		end
	end
end

-- A cage with a treasure is a sand castle: break it for money
local function castle(model, event, z)
	local x = laneX + event.Side * Layout.LaneWidth / 4
	local body = Art.standing("Castle", 13)
	body.Position += Vector3.new(x, 0, z - 2)
	body.Parent = model
	local top = part(model, Vector3.new(1, 1, 1), Vector3.new(x, 15, z), GOLD)
	top.Transparency = 1
	sign(top, "TREASURE!", GOLD, Vector2.new(14, 3.6))
	local plate = part(model, Vector3.new(1, 1, 1), Vector3.new(x, 6, z + 1), GOLD)
	plate.Transparency = 1
	return sign(plate, "", WHITE, Vector2.new(13, 6))
end

local function cage(model, event, z, track)
	if event.Treasure then
		return castle(model, event, z)
	end
	local x = laneX + event.Side * Layout.LaneWidth / 4
	local golden = event.Special == true
	local frame = if golden then GOLD else Color3.fromRGB(197, 206, 222)
	local width, height, deep = 15, 10, 4
	local back = z - deep / 2
	part(model, Vector3.new(width, 0.5, deep), Vector3.new(x, 0.65, back), Color3.fromRGB(74, 90, 122))
	part(model, Vector3.new(width, height, 0.4), Vector3.new(x, height / 2 + 0.6, z - deep),
		if golden then Color3.fromRGB(122, 79, 208) else Color3.fromRGB(74, 90, 122))
	part(model, Vector3.new(width + 1, 1.2, deep + 0.6), Vector3.new(x, height + 0.8, back), frame)
	for i = 0, 6 do
		part(model, Vector3.new(0.35, height, 0.35), Vector3.new(x - width / 2 + i * width / 6, height / 2 + 0.6, z), frame)
	end
	local kind = if golden then track.Special else event.Inside.Animal
	local shown = if golden then 1 else math.min(3, event.Inside.Count)
	local size = math.min(height * 0.95, width / shown * 1.35)
	for i = 1, shown do
		local animal = Herd.model(kind, golden, size, 0)
		animal.Position = Vector3.new(x - width / 2 + width * (i - 0.5) / shown, size * Art.Feet + 0.9, back)
		animal.Parent = model
	end
	local top = part(model, Vector3.new(1, 1, 1), Vector3.new(x, height + 2, z), frame)
	top.Transparency = 1
	local above = sign(top, "SAVE ME!", if golden then GOLD else GREEN, Vector2.new(14, 3.6), 2.5)
	if not golden then
		gain(above, event.Inside)
	end
	local plate = part(model, Vector3.new(1, 1, 1), Vector3.new(x, height * 0.6, z + 1), frame)
	plate.Transparency = 1
	return sign(plate, "", WHITE, Vector2.new(13, 6))
end

local wood = Looks.Zoo.Wall -- the walls of the track being built

local function shade(color, k)
	return Color3.new(math.min(1, color.R * k), math.min(1, color.G * k), math.min(1, color.B * k))
end

-- A wall of boards with dark gaps between them and two rails across, as in the trial. Every
-- piece is called "Chunk" and can be knocked out while the herd rams it.
local function wall(model, z, middle, wide, columns)
	local height = 11
	local rows = 3
	local width = wide / columns
	local left = middle - wide / 2
	for i = 1, columns do
		local tall = height * (0.94 + (i % 3) * 0.04)
		local x = left + width * (i - 0.5)
		local color = shade(wood, 0.9 + (i % 2) * 0.16)
		for row = 1, rows do
			local each = tall / rows
			part(model, Vector3.new(width - 0.35, each, 1.6), Vector3.new(x, each * (row - 0.5), z - 1), color).Name = "Chunk"
		end
		part(model, Vector3.new(width - 0.35, 0.7, 1.9), Vector3.new(x, tall + 0.35, z - 1), shade(wood, 1.45)).Name = "Chunk"
	end
	-- the ink line between the boards; no dark sheet behind, a fallen board leaves a real hole
	for i = 0, columns do
		part(model, Vector3.new(0.5, height * 0.93, 0.3), Vector3.new(left + width * i, height * 0.465, z - 1.5), INK).Name = "Back"
	end
	for _, share in { 0.3, 0.72 } do
		for i = 1, 4 do
			local long = wide / 4
			part(model, Vector3.new(long - 0.2, height * 0.1, 0.5), Vector3.new(left + long * (i - 0.5), height * share, z + 0.05),
				shade(wood, 1.2)).Name = "Chunk"
		end
	end
	local plate = part(model, Vector3.new(1, 1, 1), Vector3.new(middle, height * 0.58, z + 1), GOLD)
	plate.Transparency = 1
	plate.Name = "Plate"
	return sign(plate, "", WHITE, Vector2.new(math.min(20, wide * 0.8), 8.5))
end

local BOSS_SIZE = 24 -- the running camera sees up to about 25 studs high

-- The last wall of a track is a boss: a big drawing with the same number in front of it
local function boss(model, z, track)
	local body = Art.standing("Boss" .. track.Id, BOSS_SIZE)
	body.Position += Vector3.new(laneX, 0, z - 4)
	body.Parent = model
	local plate = part(model, Vector3.new(1, 1, 1), Vector3.new(laneX, BOSS_SIZE - 2.5, z + 1), GOLD)
	plate.Transparency = 1
	sign(plate, "BOSS", GOLD, Vector2.new(10, 3.4), 4.8)
	return sign(plate, "", WHITE, Vector2.new(15, 6.4)), body
end

-- A hit boss jumps and blushes
local function flinch(body)
	local rest = body:GetAttribute("Rest") or body.Position
	body:SetAttribute("Rest", rest)
	body.Position = rest + Vector3.new((math.random() - 0.5) * 2.4, math.random() * 1.2, 0)
	local image = body.Art.Picture
	image.ImageColor3 = Color3.fromRGB(255, 160, 160)
	TweenService:Create(image, TweenInfo.new(0.2), { ImageColor3 = WHITE }):Play()
	TweenService:Create(body, TweenInfo.new(0.2), { Position = rest }):Play()
end

-- Nobody gets hurt: a beaten boss spins away into the sky and gets small
local function flyAway(body)
	body.Parent = folder
	body.Art.Shadow:Destroy()
	local info = TweenInfo.new(1.1, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	TweenService:Create(body, info, { Position = body.Position + Vector3.new(22, 55, -30) }):Play()
	TweenService:Create(body.Art, info, { Size = UDim2.fromScale(2, 2) }):Play()
	TweenService:Create(body.Art.Picture, info, { Rotation = 720 }):Play()
	task.delay(1.15, body.Destroy, body)
end

-- one half of the road marked from afar
local function mat(model, side, z, long, color)
	local x = laneX + side * Layout.LaneWidth / 4
	local flat = part(model, Vector3.new(Layout.LaneWidth / 2 - 1, 0.1, long), Vector3.new(x, 0.6, z), color)
	flat.Transparency = 0.55
	return x
end

local function overhead(model, x, height, z, words, color)
	local post = part(model, Vector3.new(1, 1, 1), Vector3.new(x, height, z), color)
	post.Transparency = 1
	sign(post, words, color, Vector2.new(13, 3.6))
end

-- The crater on one half, and on the other the ramp that flies over it
local function crater(model, event, z)
	local x = mat(model, event.Side, z + 10, 34, RED)
	for _, ring in { { 15, Color3.fromRGB(150, 156, 172) }, { 11, Color3.fromRGB(58, 64, 82) } } do
		local disc = part(model, Vector3.new(0.3, ring[1], ring[1]), Vector3.new(x, 0.7 + (15 - ring[1]) * 0.03, z), ring[2])
		disc.Shape = Enum.PartType.Cylinder
		disc.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end
	overhead(model, x, 10, z, "! CRATER !", RED)
	local other = laneX - event.Side * Layout.LaneWidth / 4
	local ramp = Instance.new("WedgePart")
	ramp.Anchored, ramp.CanCollide, ramp.CanTouch, ramp.CanQuery, ramp.CastShadow = true, false, false, false, false
	ramp.Size = Vector3.new(12, 3.5, 12)
	ramp.CFrame = CFrame.new(other, 2.3, z + 8) * CFrame.Angles(0, math.pi, 0)
	ramp.Color = Color3.fromRGB(255, 201, 40)
	ramp.Material = Enum.Material.SmoothPlastic
	ramp.Parent = model
	overhead(model, other, 10, z + 8, "JUMP! ▲", GREEN)
end

-- The crane with its crate, and the magic cake: arrows lead to it and the words in front
-- of it say what it gives
local function gift(model, event, z)
	local cake = event.Cake == true
	local color = if cake then Color3.fromRGB(255, 130, 200) else GREEN
	local x = laneX + event.Side * Layout.LaneWidth / 4
	for arrow = 1, 3 do
		local tip = Vector3.new(x, 0.6, z + arrow * 7)
		for _, side in { -1, 1 } do
			local tail = tip + Vector3.new(side * 4.5, 0, 3.5)
			local bar = part(model, Vector3.new(1.6, 0.1, (tail - tip).Magnitude), (tip + tail) / 2, color)
			bar.CFrame = CFrame.lookAt(bar.Position, tip)
		end
	end
	local body = Art.standing(if cake then "Cupcake" else "Crane", if cake then 10 else 17)
	body.Position += Vector3.new(x, 0, z - 1)
	body.Parent = model
	local post = part(model, Vector3.new(1, 1, 1), Vector3.new(x, 7, z + 3), color)
	post.Transparency = 1
	sign(post, if cake then `x{Balance.Cake.Strength} POWER`
		else `+{math.floor(Balance.Crane.Share * 100 + 0.5)}% HERD`, color, Vector2.new(17, 4.8))
	return body
end

-- A mummy or a T-Rex on one half of the road: the half is marked from the start
local function hazard(model, event, z)
	if event.Hazard == "Crater" then
		crater(model, event, z)
		return nil
	end
	local x = mat(model, event.Side, z + 10, 34, RED)
	-- the sign hangs above whatever jumps in, so the word is not hidden behind it
	local height = if event.Hazard == "TRex" then 20 else 11
	overhead(model, x, height, z, if event.Hazard == "TRex" then "! T-REX !" else "! MUMMY !", RED)
	if event.Hazard == "Mummy" then
		local body = Art.standing("Mummy", 11)
		body.Position += Vector3.new(x, 0, z)
		body.Parent = model
		return body
	end
	return nil -- the T-Rex is not there yet
end

-- The herd is close: the T-Rex leaps in from its side of the road
function Course.leap(index)
	local thing = things[index]
	if not thing or thing.event.Hazard ~= "TRex" or thing.body then
		return
	end
	local side = thing.event.Side
	local body = Art.standing("BossDino", 17)
	local to = body.Position + Vector3.new(laneX + side * Layout.LaneWidth / 4, 0, thing.z)
	body.Position = to + Vector3.new(side * 30, 6, 0)
	local image = body.Art.Picture
	if side < 0 then -- drawn looking left: from the left side it looks right
		image.ImageRectOffset += Vector2.new(image.ImageRectSize.X, 0)
		image.ImageRectSize *= Vector2.new(-1, 1)
	end
	body.Parent = thing.model
	thing.body = body
	TweenService:Create(body, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = to }):Play()
	Sfx.play("Elephant", 0.6)
end

-- The half of a split wall the herd has taken on: its number counts from now on
function Course.choose(index, side)
	local thing = things[index]
	if thing and thing.halves then
		local half = thing.halves[side]
		thing.number, thing.hard, thing.whole, thing.model = half.number, half.hard, half.hard, half.model
		thing.halves = nil
	end
end

-- The herd has reached it: `caught` = it got some of them, or got the gift
function Course.passed(index, caught)
	local thing = things[index]
	if not thing then
		return
	end
	if caught and thing.body and thing.event.Hazard then
		flinch(thing.body)
		Fx.dust(Vector3.new(thing.body.Position.X, 2, thing.z + 2), true)
	end
	if caught and thing.event.Cake and thing.body then
		thing.body:Destroy() -- eaten up
	end
	task.delay(0.7, Course.remove, index)
end

-- a split wall is two halves in one model
local function destroy(thing)
	local model = thing.all or thing.model
	model:Destroy()
end

function Course.clear()
	table.clear(gains)
	for _, thing in things do
		destroy(thing)
	end
	table.clear(things)
end

local horizon

local daySky -- the server's sky, put away while it is night

local function sky(look)
	local night = look.Night == true
	daySky = daySky or Lighting:FindFirstChildOfClass("Sky")
	if daySky then
		-- without it Roblox draws its own sky, at midnight one full of stars
		daySky.Parent = if night then nil else Lighting
	end
	Lighting.ClockTime = if night then 0 else 12
	for _, thing in horizon:GetChildren() do
		if thing.Name == "Sun" then
			thing.Transparency = if look.NoClouds then 1 else thing:GetAttribute("Seen")
		elseif thing.Name == "Cloud" then
			thing.Art.Enabled = not look.NoClouds
		end
	end
end

-- the way and the far hills in the colours of the track
local function paint(look)
	for _, list in { workspace:WaitForChild("Map"):WaitForChild("Way"):GetChildren(), horizon:GetChildren() } do
		for _, child in list do
			local color = look[child.Name]
			if color then
				child.Color = color
			end
		end
	end
end

-- a turning swirl on the half it drags to; it never counts as an event, only as steering
local function whirlpool(i, whirl)
	local model = Instance.new("Model")
	model.Name = "Whirl" .. i
	local x = laneX + whirl.Side * Layout.LaneWidth / 4
	local water = part(model, Vector3.new(14, 0.1, 14), Vector3.new(x, 0.65, Layout.frontZ(whirl.At - 3)),
		Color3.fromRGB(40, 140, 220))
	water.Transparency = 0.999 -- only carries the swirl
	local pool = part(model, Vector3.new(0.1, 16, 16), water.Position - Vector3.new(0, 0.06, 0), Color3.fromRGB(40, 140, 220))
	pool.Shape = Enum.PartType.Cylinder
	pool.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	pool.Transparency = 0.35
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Top
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 6 -- text is 100 px at most: this way the swirl fills the pool
	surface.LightInfluence = 0
	surface.Parent = water
	text(surface, "🌀", WHITE)
	model.Parent = folder
	TweenService:Create(water, TweenInfo.new(2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
		{ Orientation = Vector3.new(0, 360 * whirl.Side, 0) }):Play()
	things["whirl" .. i] = { model = model }
end

function Course.build(track, lane)
	Course.clear()
	local look = Looks[track.Id]
	wood = look.Wall
	paint(look)
	sky(look)
	Scenery.build(track)
	laneX = Layout.laneX(lane)
	for i, event in track.Events do
		local model = Instance.new("Model")
		model.Name = "Event" .. i
		local z = Layout.frontZ(event.At) - 1
		local thing = { model = model }
		if event.Gate then
			gate(model, event, z)
		elseif event.Hazard then
			thing.event, thing.z = event, z
			thing.body = hazard(model, event, z)
		elseif event.Crane or event.Cake then
			thing.event, thing.z = event, z
			thing.body = gift(model, event, z)
		elseif event.Split then
			thing.halves = {}
			thing.all = model
			for side = 1, 2 do
				local half = Instance.new("Model")
				half.Name = "Half" .. side
				half.Parent = model
				local middle = laneX + (if side == 1 then -1 else 1) * Layout.LaneWidth / 4
				local number = wall(half, z, middle, Layout.LaneWidth / 2 - 0.6, 5)
				local hard = Rules.hardness(track, event, side)
				number.Text = Rules.format(hard)
				thing.halves[side] = { model = half, number = number, hard = hard }
			end
		else
			thing.hard = Rules.hardness(track, event)
			if not event.Wall then
				thing.number = cage(model, event, z, track)
			elseif event.At == 100 then
				thing.number, thing.boss = boss(model, z, track)
			else
				thing.number = wall(model, z, laneX, Layout.LaneWidth, 9)
			end
			thing.whole = thing.hard
			thing.number.Text = Rules.format(thing.hard)
		end
		model.Parent = folder
		things[i] = thing
	end
	for i, whirl in track.Whirls or {} do
		whirlpool(i, whirl)
	end
end

-- Green numbers are within reach of this power; gates and cages are counted with this strength
function Course.colour(power, strength)
	for _, one in gains do
		one.label.Text = "+" .. Rules.format(Rules.joinPower(one.what, strength))
	end
	for _, thing in things do
		for _, one in thing.halves or { thing } do
			if one.number then
				one.number.TextColor3 = if power + 1e-6 >= one.hard then WHITE else RED
			end
		end
	end
end

-- One piece of a wall comes loose; `force` = how hard it is thrown
local function loose(chunk, force)
	local out = chunk.Position.X - laneX
	Fx.throw(chunk, Vector3.new(out * (0.8 + math.random()) + math.random(-10, 10),
		math.random(15, 35) * force, -math.random(15, 55) * force))
end

local function chunks(model)
	local list = {}
	for _, child in model:GetChildren() do
		if child.Name == "Chunk" then
			table.insert(list, child)
		end
	end
	return list
end

-- The number jumps at every hit
local function punch(label)
	local board = label.Parent
	local rest = thingSize[board] or board.Size
	thingSize[board] = rest
	board.Size = UDim2.fromScale(rest.X.Scale * 1.35, rest.Y.Scale * 1.35)
	TweenService:Create(board, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Size = rest }):Play()
end

-- What is left of the wall or cage that is being rammed: the more it has taken, the more
-- boards are gone
function Course.hit(index, left)
	local thing = things[index]
	if not thing then
		return
	end
	local whole = thing.whole
	thing.hard = left
	thing.number.Text = Rules.format(left)
	punch(thing.number)
	local at = thing.number.Parent.Parent.Position
	local spot = at + Vector3.new(math.random(-11, 11), math.random(-3, 1), 0)
	if thing.boss then
		flinch(thing.boss)
		Fx.sparks(spot, 4)
	else
		Fx.splinters(spot, 2, wood)
	end
	Fx.dust(spot, false)
	Sfx.play("Hit", 1.3 - 0.4 * left / whole)

	local list = chunks(thing.model)
	thing.count = thing.count or #list
	local gone = math.floor((1 - left / whole) * thing.count * 0.45)
	local fell = false
	for _ = thing.count - #list + 1, gone do
		if #list == 0 then
			break
		end
		loose(table.remove(list, math.random(#list)), 0.6)
		fell = true
	end
	if fell then
		Sfx.play("Crack")
	end
	-- what still stands shakes
	for _, chunk in list do
		local rest = chunk:GetAttribute("Rest") or chunk.Position
		chunk:SetAttribute("Rest", rest)
		chunk.Position = rest + Vector3.new(math.random() - 0.5, math.random() * 0.3, math.random() - 0.5) * 0.45
	end
end

-- Flies apart (a broken wall, an opened cage)
function Course.shatter(index)
	local thing = things[index]
	if not thing then
		return
	end
	things[index] = nil
	local plate = thing.number and thing.number.Parent.Parent
	local at = if plate then plate.Position else thing.model:GetPivot().Position
	local model = thing.all or thing.model
	for _, child in model:GetDescendants() do
		if child:IsA("BasePart") and child.Transparency < 1 and child.ClassName == "Part" and child.Color ~= INK then
			loose(child, 1.2)
		end
	end
	if thing.boss then
		flyAway(thing.boss)
	end
	model:Destroy() -- with it the animals that were inside: they have joined the herd
	Fx.dust(Vector3.new(at.X, 2, at.Z), true)
	Fx.ring(at)
	Fx.sparks(at, 25)
	Fx.confetti(at, 24)
	Fx.flash()
end

-- A passed gate or a cage that was left behind
function Course.remove(index)
	local thing = things[index]
	if thing then
		things[index] = nil
		destroy(thing)
	end
end

-- The far hills and the clouds keep their distance, like on the web
local FAR = 620

local function buildHorizon()
	horizon = Instance.new("Model")
	horizon.Name = "MyHorizon"
	local wide = 140
	-- round hills: discs facing the player, most of each under the ground
	local function hills(name, heights, color, z, shift, round)
		local start = -(#heights - 1) * wide / 2 + shift
		for i, height in heights do
			local hill = part(horizon, Vector3.new(1, round, round), Vector3.zero, color)
			hill.Shape = Enum.PartType.Cylinder
			hill.CFrame = CFrame.new(start + (i - 1) * wide, height - round / 2, z) * CFrame.Angles(0, math.pi / 2, 0)
			hill.Name = name
		end
	end
	hills("FarHill", { 70, 96, 62, 104, 74, 112, 68, 90, 60, 108, 72, 98, 66, 100, 70 }, Color3.fromRGB(122, 196, 196), -FAR - 30, 60, 250)
	hills("Hill", { 34, 52, 30, 46, 26, 40, 34, 56, 28, 48, 32, 60, 30, 50, 36 }, Color3.fromRGB(78, 180, 98), -FAR, 0, 200)
	for _, disc in { { 100, 0.75, Color3.fromRGB(255, 240, 150) }, { 66, 0, Color3.fromRGB(255, 214, 66) } } do
		local sun = part(horizon, Vector3.new(1, disc[1], disc[1]), Vector3.new(-330, 225, -FAR - 40), disc[3], Enum.Material.Neon)
		sun.Shape = Enum.PartType.Cylinder
		sun.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		sun.Transparency = disc[2]
		sun.Name = "Sun"
		sun:SetAttribute("Seen", disc[2])
	end
	for _, cloud in { { -270, 205, 120 }, { 130, 235, 170 }, { 340, 150, 100 }, { -80, 290, 90 } } do
		local puff = Art.sprite("Cloud", cloud[3])
		puff.Art.MaxDistance = 2000
		puff.Position = Vector3.new(cloud[1], cloud[2], -FAR + 10)
		puff.Parent = horizon
	end
	horizon.WorldPivot = CFrame.new()
	horizon.Parent = workspace
end

function Course.horizon(x, z)
	horizon:PivotTo(CFrame.new(x, 0, z))
end

function Course.init()
	buildHorizon()
	folder = Instance.new("Folder")
	folder.Name = "MyCourse"
	-- the ink line around the gates, walls and cages
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = INK
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = folder
	folder.Parent = workspace
end

return Course
