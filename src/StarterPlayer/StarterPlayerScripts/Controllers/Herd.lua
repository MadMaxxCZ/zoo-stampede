-- The animals the player sees. Only drawn on this client: no Humanoid, one anchored part per
-- animal with the rest welded to it, all moved at once with BulkMoveTo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.Shared.Balance)
local Layout = require(ReplicatedStorage.Shared.Layout)

local Herd = {}

local SITTING_MOST = 60
local CHARGE = 0.14 -- seconds from the herd into the wall
local BOUNCE = 0.45 -- seconds from the wall to the place where it sits down
local INK = Color3.fromRGB(29, 36, 51)
local GOLD = Color3.fromRGB(255, 201, 40)

local folder
local templates = {}
local running = {} -- animals of the herd that follow it
local flying = {} -- ramming right now
local sitting = {} -- done, stars over the head
local front = Vector3.new(0, 0, 0)

-- Models --------------------------------------------------------------------------
-- A piece: { shape, size, offset from the middle of the body, colour }. -Z is the front.
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local function block(size, at, color)
	return { "Block", size, at, color }
end
local function ball(size, at, color)
	return { "Ball", Vector3.new(size, size, size), at, color }
end
local V = Vector3.new

local function eyes(list, y, z, apart, size)
	table.insert(list, ball(size, V(-apart, y, z), INK))
	table.insert(list, ball(size, V(apart, y, z), INK))
end
local function legs(list, x, z, height, thick, bodyHalf, color)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			table.insert(list, block(V(thick, height, thick), V(sx * x, -bodyHalf - height / 2 + 0.15, sz * z), color))
		end
	end
end

local KINDS = {}

do
	local body, white = V(1.3, 1.1, 1.4), rgb(245, 247, 252)
	local pieces = {
		ball(0.85, V(0, 0.75, -0.6), white),
		block(V(0.18, 0.4, 0.5), V(0, 1.3, -0.6), rgb(255, 68, 56)),
		block(V(0.3, 0.18, 0.4), V(0, 0.7, -1.1), rgb(255, 157, 46)),
		block(V(0.2, 0.7, 0.5), V(0, 0.45, 0.8), rgb(226, 231, 242)),
		block(V(0.18, 0.55, 0.18), V(-0.3, -0.75, 0), rgb(255, 157, 46)),
		block(V(0.18, 0.55, 0.18), V(0.3, -0.75, 0), rgb(255, 157, 46)),
	}
	eyes(pieces, 0.9, -0.95, 0.24, 0.2)
	KINDS.Hen = { body = body, color = white, ground = 1.0, pieces = pieces }
end
do
	local body, tan = V(1.6, 1.4, 2.4), rgb(222, 196, 156)
	local pieces = {
		block(V(1.1, 1.1, 1.1), V(0, 0.95, -1.25), tan),
		block(V(0.22, 0.9, 0.22), V(-0.4, 1.8, -1.1), rgb(120, 96, 72)),
		block(V(0.22, 0.9, 0.22), V(0.4, 1.8, -1.1), rgb(120, 96, 72)),
		block(V(0.3, 0.5, 0.25), V(0, 0.2, -1.75), rgb(255, 246, 228)),
		block(V(0.3, 0.6, 0.3), V(0, 0.8, 1.25), tan),
	}
	legs(pieces, 0.55, 0.8, 1.1, 0.4, 0.7, rgb(139, 107, 74))
	eyes(pieces, 1.15, -1.82, 0.3, 0.24)
	KINDS.Goat = { body = body, color = tan, ground = 1.65, pieces = pieces }
end
do
	local body, white, dark = V(2.5, 2.1, 3.5), rgb(248, 248, 250), rgb(56, 50, 63)
	local pieces = {
		block(V(1.6, 1.5, 1.4), V(0, 1.2, -2.1), white),
		block(V(1.3, 0.7, 0.5), V(0, 0.75, -2.9), rgb(255, 179, 189)),
		block(V(0.25, 0.8, 0.25), V(-0.65, 2.2, -2), rgb(255, 240, 201)),
		block(V(0.25, 0.8, 0.25), V(0.65, 2.2, -2), rgb(255, 240, 201)),
		block(V(2.55, 1.1, 1.2), V(0, 0.55, 0.5), dark),
		block(V(0.25, 1.6, 0.25), V(0, 0.1, 1.85), dark),
	}
	legs(pieces, 0.85, 1.2, 1.3, 0.65, 1.05, dark)
	eyes(pieces, 1.55, -2.83, 0.45, 0.32)
	KINDS.Cow = { body = body, color = white, ground = 2.2, pieces = pieces }
end
do
	local body, grey, darker = V(3.4, 2.7, 4.3), rgb(154, 163, 181), rgb(122, 130, 148)
	local pieces = {
		block(V(2.3, 2, 2), V(0, 0.5, -2.9), grey),
		block(V(0.6, 1.5, 0.6), V(0, 1.9, -3.6), rgb(239, 230, 210)),
		block(V(0.35, 0.8, 0.35), V(0, 1.75, -2.7), rgb(239, 230, 210)),
		block(V(0.55, 0.8, 0.3), V(-0.85, 1.8, -2.2), darker),
		block(V(0.55, 0.8, 0.3), V(0.85, 1.8, -2.2), darker),
		block(V(0.3, 1.5, 0.3), V(0, 0.3, 2.3), darker),
	}
	legs(pieces, 1.15, 1.5, 1.4, 0.95, 1.35, darker)
	eyes(pieces, 0.95, -3.95, 0.75, 0.34)
	KINDS.Rhino = { body = body, color = grey, ground = 2.6, pieces = pieces }
end
do
	local body, blue, ear, darker = V(4.2, 3.6, 4.8), rgb(127, 156, 204), rgb(147, 174, 222), rgb(104, 128, 170)
	local pieces = {
		block(V(2.8, 2.7, 2.2), V(0, 1.3, -3.2), blue),
		block(V(1.9, 2.5, 0.4), V(-2.25, 1.6, -2.9), ear),
		block(V(1.9, 2.5, 0.4), V(2.25, 1.6, -2.9), ear),
		block(V(0.85, 3, 0.85), V(0, -0.2, -4.6), blue),
		block(V(0.3, 0.3, 1.2), V(-0.75, 0.2, -4.6), rgb(255, 250, 236)),
		block(V(0.3, 0.3, 1.2), V(0.75, 0.2, -4.6), rgb(255, 250, 236)),
		block(V(0.3, 1.8, 0.3), V(0, 0.3, 2.55), darker),
	}
	legs(pieces, 1.35, 1.7, 1.8, 1.25, 1.8, darker)
	eyes(pieces, 1.85, -4.33, 0.8, 0.42)
	KINDS.Elephant = { body = body, color = blue, ground = 3.45, pieces = pieces }
end

-- The pieces above are drawn at 1; on screen the small ones need the most help to be seen
local SCALE = { Hen = 2.1, Goat = 1.8, Cow = 1.45, Rhino = 1.35, Elephant = 1.1 }
for kind, look in KINDS do
	local scale = SCALE[kind]
	look.body *= scale
	look.ground *= scale
	for _, piece in look.pieces do
		piece[2] *= scale
		piece[3] *= scale
	end
end

local function newPart(shape, size, color)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType[shape]
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	return p
end

local function build(kind, golden)
	local look = KINDS[kind]
	local root = newPart("Block", look.body, if golden then GOLD else look.color)
	root.Name = kind
	root.Anchored = true
	for _, piece in look.pieces do
		local shape, size, at, color = piece[1], piece[2], piece[3], piece[4]
		if golden and color ~= INK then
			color = GOLD:Lerp(color, 0.25)
		end
		local p = newPart(shape, size, color)
		p.CFrame = root.CFrame + at
		-- a Weld keeps the offset also while the animal is moved outside the world
		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = p
		weld.C0 = CFrame.new(at)
		weld.Parent = p
		p.Parent = root
	end
	return root
end

-- A fresh animal, also for the ones standing in cages and on the island
function Herd.model(kind, golden)
	local key = kind .. (if golden then "Gold" else "")
	templates[key] = templates[key] or build(kind, golden)
	return templates[key]:Clone()
end

function Herd.ground(kind)
	return KINDS[kind].ground
end

-- The herd -------------------------------------------------------------------------
local function animal(kind, golden, at)
	local part = Herd.model(kind, golden)
	part.CFrame = CFrame.new(at.X, KINDS[kind].ground, at.Z)
	part.Parent = folder
	return { kind = kind, golden = golden, part = part, pos = Vector3.new(at.X, 0, at.Z), phase = math.random() * 6 }
end

local function strength(a)
	return if a.golden then 1e9 else Balance.Power[a.kind]
end

-- The big ones run in front, the small ones just ahead of the player
local function arrange()
	table.sort(running, function(a, b)
		return strength(a) > strength(b)
	end)
	local count = #running
	local spread = math.min(1, 0.34 + count / 60)
	for i, a in running do
		local r = math.sqrt((i - 0.4) / count)
		local angle = i * 2.4
		a.x = math.cos(angle) * r * 13 * spread
		a.back = (i - 1) / count * 20 * spread + math.sin(angle) * 1.2
	end
end

-- counts = { Hen = n, ... }; golden = the kind of the special animal when it runs along
function Herd.sync(counts, golden)
	local test = workspace:GetAttribute("HerdTest")
	if test and test > 0 then
		counts = { Hen = 0, Goat = 0, Cow = 0, Rhino = 0, Elephant = test }
	end
	local room = Balance.ShownAnimals
	local want = {}
	for i = #Balance.Order, 1, -1 do
		local kind = Balance.Order[i]
		want[kind] = math.min(counts[kind] or 0, room)
		room -= want[kind]
	end

	local have = {}
	local goldenHere = false
	for i = #running, 1, -1 do
		local a = running[i]
		if a.golden then
			if golden and not goldenHere then
				goldenHere = true
			else
				a.part:Destroy()
				table.remove(running, i)
			end
		else
			have[a.kind] = (have[a.kind] or 0) + 1
			if have[a.kind] > want[a.kind] then
				a.part:Destroy()
				table.remove(running, i)
				have[a.kind] -= 1
			end
		end
	end
	local behind = front + Vector3.new(0, 0, 14)
	for _, kind in Balance.Order do
		for _ = (have[kind] or 0) + 1, want[kind] do
			table.insert(running, animal(kind, false, behind + Vector3.new(math.random(-8, 8), 0, math.random(0, 4))))
		end
	end
	if golden and not goldenHere then
		table.insert(running, animal(golden, true, behind))
	end
	arrange()
end

local function stars(part)
	local board = Instance.new("BillboardGui")
	board.Name = "Stars"
	board.Size = UDim2.fromScale(3, 3)
	board.StudsOffsetWorldSpace = Vector3.new(0, part.Size.Y / 2 + 1.6, 0)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "★  ★\n  ★"
	label.TextScaled = true
	label.TextColor3 = GOLD
	label.TextStrokeTransparency = 0
	label.Parent = board
	board.Parent = part
	return label
end

-- One animal of `kind` runs into the wall at `hit` and then sits down beside the road
function Herd.ram(kind, golden, hit, laneX)
	local found
	for i, a in running do
		if a.kind == kind and a.golden == golden then
			found = table.remove(running, i)
			break
		end
	end
	found = found or animal(kind, golden, front)
	local side = if math.random() < 0.5 then -1 else 1
	found.from = found.pos
	found.hit = hit + Vector3.new(math.random(-12, 12), 0, 0)
	found.to = Vector3.new(laneX + side * (Layout.LaneWidth / 2 - math.random() * 3), 0, hit.Z + 5 + math.random() * 22)
	found.t = 0
	table.insert(flying, found)
end

-- Everybody is put around one spot at once
function Herd.gather(at, spread)
	for _, a in running do
		a.pos = at + Vector3.new(math.random() * spread - spread / 2, 0, math.random() * spread - spread / 2)
	end
end

-- Everybody runs to their own place, e.g. over the bridge to the island
function Herd.walkTo(at, spread)
	for _, a in running do
		a.goal = at + Vector3.new(math.random() * spread - spread / 2, 0, math.random() * spread - spread / 2)
	end
end

function Herd.reset()
	for _, list in { running, flying, sitting } do
		for _, a in list do
			a.part:Destroy()
		end
		table.clear(list)
	end
end

function Herd.init()
	folder = Instance.new("Folder")
	folder.Name = "MyHerd"
	folder.Parent = workspace
end

local parts, frames = {}, {}

-- `at` = the front middle of the herd, `moving` = hopping high or just shifting
function Herd.update(dt, now, at, moving)
	front = at
	table.clear(parts)
	table.clear(frames)
	local follow = math.min(1, dt * 9)
	local function place(a, y, tilt, turn)
		table.insert(parts, a.part)
		table.insert(frames, CFrame.new(a.pos.X, y, a.pos.Z) * CFrame.Angles(0, turn or 0, 0) * CFrame.Angles(tilt, 0, 0))
	end

	for _, a in running do
		local target = a.goal or (at + Vector3.new(a.x, 0, a.back))
		local step = target - a.pos
		a.pos += step * (if a.goal then math.min(1, dt * 2.2) else follow)
		local hop = math.abs(math.sin(now * 9 + a.phase)) * (if moving then 0.8 else 0.15)
		place(a, KINDS[a.kind].ground + hop, math.sin(now * 9 + a.phase) * 0.06)
	end

	for i = #flying, 1, -1 do
		local a = flying[i]
		a.t += dt
		local ground = KINDS[a.kind].ground
		if a.t < CHARGE then
			a.pos = a.from:Lerp(a.hit, a.t / CHARGE)
			place(a, ground + 1, -0.2)
		elseif a.t < CHARGE + BOUNCE then
			local k = (a.t - CHARGE) / BOUNCE
			a.pos = a.hit:Lerp(a.to, k)
			place(a, ground + math.sin(k * math.pi) * 7, k * math.pi * 2)
		else
			a.pos = a.to
			table.remove(flying, i)
			a.stars = stars(a.part)
			a.turn = math.rad(180 + math.random(-40, 40))
			table.insert(sitting, a)
			if #sitting > SITTING_MOST then
				table.remove(sitting, 1).part:Destroy()
			end
			place(a, ground - 0.4, 0.3, a.turn)
		end
	end

	for _, a in sitting do
		a.stars.Rotation = math.sin(now * 3 + a.phase) * 25
	end

	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- The sitting ones were placed once; they stay until the next run
function Herd.removeGolden()
	for i = #running, 1, -1 do
		if running[i].golden then
			running[i].part:Destroy()
			table.remove(running, i)
		end
	end
end

return Herd
