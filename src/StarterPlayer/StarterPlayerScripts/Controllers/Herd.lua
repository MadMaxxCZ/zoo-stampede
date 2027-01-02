-- The animals the player sees and the zookeeper behind them: flat drawings from the web trial.
-- Only drawn on this client: no Humanoid, one invisible anchored part per animal, all moved at
-- once with BulkMoveTo; hops and spins move the drawing inside its billboard.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(ReplicatedStorage.Shared.Art)
local Balance = require(ReplicatedStorage.Shared.Balance)
local Layout = require(ReplicatedStorage.Shared.Layout)

local Herd = {}

local SITTING_MOST = 60
local CHARGE = 0.14 -- seconds from the herd into the wall
local BOUNCE = 0.45 -- seconds from the wall to the place where it sits down
local GOLD = Color3.fromRGB(255, 201, 40)
local TOWARD = 3 -- see Art.sprite

local folder
local running = {} -- animals of the herd that follow it
local flying = {} -- ramming right now
local sitting = {} -- done, stars over the head
local front = Vector3.new(0, 0, 0)
local big = 1 -- after the magic cake the drawings are bigger
local leap = 0 -- seconds left of a jump over a crater
local LEAP = 0.9

-- A fresh drawing of an animal, also for the ones standing in cages and on the island
function Herd.model(kind, golden, size, toward)
	return Art.sprite(kind .. (if golden then "Gold" else ""), size or Art.Size[kind], true, toward or TOWARD)
end

-- height of the middle of the animal when it stands on the road
function Herd.ground(kind)
	return Art.Size[kind] * Art.Feet
end

-- The herd -------------------------------------------------------------------------
-- in the running herd the big kinds are drawn smaller than in cages and in the garden
local function running_size(kind)
	return Art.Size.Hen + (Art.Size[kind] - Art.Size.Hen) * Balance.HerdLook.Grow
end

local function animal(kind, golden, at)
	local size = running_size(kind)
	local part = Herd.model(kind, golden, size)
	part.CFrame = CFrame.new(at.X, size * Art.Feet, at.Z)
	part.Parent = folder
	return { kind = kind, golden = golden, part = part, picture = part.Art.Picture, size = size,
		pos = Vector3.new(at.X, 0, at.Z), phase = math.random() * 6 }
end

local function strength(a)
	return if a.golden then 1e9 else Balance.Power[a.kind]
end

-- The big ones run in front, the small ones just ahead of the zookeeper
local function arrange()
	table.sort(running, function(a, b)
		return strength(a) > strength(b)
	end)
	local count = #running
	local wide = 0
	for _, one in running do
		wide += one.part.Size.X / count
	end
	-- big animals need more room, or the herd is one lump
	local spread = math.min(1, (0.34 + count / 60) * math.max(1, wide / 4))
	for i, a in running do
		-- the farther ahead, the smaller; the golden one stays big, it is what is saved
		local far = if a.golden then 1 else 1 - (1 - Balance.HerdLook.Far) * (1 - i / count)
		a.size = running_size(a.kind) * far * big
		a.part.Art.Size = UDim2.fromScale(a.size, a.size)
		local r = math.sqrt((i - 0.4) / count)
		local angle = i * 2.4
		a.x = math.cos(angle) * r * 9 * spread
		a.back = (i - 1) / count * Balance.HerdLook.Depth * spread + math.sin(angle) * 1.2
	end
end

-- counts = { Hen = n, ... }; golden = the kind of the special animal when it runs along
function Herd.sync(counts, golden)
	local test = workspace:GetAttribute("HerdTest")
	if test and test > 0 then
		counts = { Hen = 0, Goat = 0, Cow = 0, Lion = 0, Tiger = 0, Rhino = 0, Elephant = test }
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
	local behind = front + Vector3.new(0, 0, 9)
	for _, kind in Balance.Order do
		for _ = (have[kind] or 0) + 1, want[kind] do
			table.insert(running, animal(kind, false, behind + Vector3.new(math.random(-8, 8), 0, math.random(0, 3))))
		end
	end
	if golden and not goldenHere then
		table.insert(running, animal(golden, true, behind))
	end
	arrange()
end

local function stars(part, size)
	local board = Instance.new("BillboardGui")
	board.Name = "Stars"
	board.Size = UDim2.fromScale(3.4, 3.4)
	board.StudsOffsetWorldSpace = Vector3.new(0, size * 0.55, 0)
	board.StudsOffset = Vector3.new(0, 0, TOWARD)
	board.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "★  ★\n  ★"
	label.TextScaled = true
	label.TextColor3 = GOLD
	label.TextStrokeColor3 = Art.Ink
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
	found.to = Vector3.new(laneX + side * (Layout.LaneWidth / 2 - math.random() * 3), 0, hit.Z + 4 + math.random() * 18)
	found.side = side
	found.t = 0
	table.insert(flying, found)
	return found
end

-- Some sit down where a mummy or a T-Rex got them: { [kind] = how many }, at most three of a
-- kind are seen. `tint` colours them (wrapped by the mummy).
function Herd.caught(lost, at, laneX, tint)
	for kind, count in lost do
		for _ = 1, math.min(count, 3) do
			local one = Herd.ram(kind, false, at, laneX)
			if tint then
				one.picture.ImageColor3 = tint
			end
		end
	end
end

-- Everybody grows (the magic cake) or goes back to normal
function Herd.grow(factor)
	big = factor
	arrange()
end

-- Everybody hops high over something
function Herd.jump()
	leap = LEAP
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
	big, leap = 1, 0
	for _, list in { running, flying, sitting } do
		for _, a in list do
			a.part:Destroy()
		end
		table.clear(list)
	end
end

-- walking: two drawings taking turns, and a little squash when the feet land.
-- `away` = seen from behind: whoever runs from the player must not face them
local function walk(kind, picture, step, squash, away)
	local atlas = Art.atlas(kind, step, away)
	if picture.Image ~= atlas then
		picture.Image = atlas
	end
	picture.Size = UDim2.fromScale(1 + squash, 1 - squash)
end

function Herd.init()
	-- every drawing must be there before the first run, or the animals blink
	task.spawn(function()
		ContentProvider:PreloadAsync(Art.animalSheets())
	end)
	folder = Instance.new("Folder")
	folder.Name = "MyHerd"
	folder.Parent = workspace
	-- not drawn: the player's own avatar runs there, this only carries the power number
	Herd.kid = Art.sprite("Kid", Art.Size.Kid, false, TOWARD)
	Herd.kid.Art.Enabled = false
	Herd.kid.Parent = folder
end

local parts, frames = {}, {}

-- `at` = the front middle of the herd, `moving` = hopping high or just shifting,
-- `away` = the herd is on a run, also while it stands at a wall
function Herd.update(dt, now, at, moving, away)
	front = at
	table.clear(parts)
	table.clear(frames)
	local follow = math.min(1, dt * 9)
	leap = math.max(0, leap - dt)
	local lifted = math.sin((1 - leap / LEAP) * math.pi) * (if leap > 0 then 9 else 0)
	-- hop is in studs, turn in degrees; both move only the drawing, the shadow stays down
	local function place(a, y, hop, turn, step, squash, away)
		walk(a.kind, a.picture, step, squash or 0, away)
		table.insert(parts, a.part)
		table.insert(frames, CFrame.new(a.pos.X, y, a.pos.Z))
		a.picture.Position = UDim2.fromScale(0.5, 0.5 - hop / a.size)
		a.picture.Rotation = turn
	end

	for _, a in running do
		local target = a.goal or (at + Vector3.new(a.x, 0, a.back))
		local step = target - a.pos
		a.pos += step * (if a.goal then math.min(1, dt * 2.2) else follow)
		local wave = math.sin(now * 9 + a.phase)
		local up = math.abs(wave)
		place(a, a.size * Art.Feet, up * a.size * (if moving then 0.11 else 0.02) + lifted, wave * (if moving then 3 else 1),
			moving and wave > 0, if moving then (1 - up) * 0.06 else wave * 0.012,
			away or (a.goal ~= nil and step.Magnitude > 1))
	end

	for i = #flying, 1, -1 do
		local a = flying[i]
		a.t += dt
		local ground = a.size * Art.Feet
		if a.t < CHARGE then
			a.pos = a.from:Lerp(a.hit, a.t / CHARGE)
			place(a, ground + 1, 0, 0, false, 0, true)
		elseif a.t < CHARGE + BOUNCE then
			local k = (a.t - CHARGE) / BOUNCE
			a.pos = a.hit:Lerp(a.to, k)
			place(a, ground + math.sin(k * math.pi) * 8, 0, a.side * k * 360, false, 0, true)
		else
			a.pos = a.to
			table.remove(flying, i)
			a.stars = stars(a.part, a.size)
			table.insert(sitting, a)
			if #sitting > SITTING_MOST then
				table.remove(sitting, 1).part:Destroy()
			end
			place(a, ground - a.size * 0.06, 0, a.side * math.random(8, 16))
		end
	end

	for _, a in sitting do
		a.stars.Rotation = math.sin(now * 3 + a.phase) * 25
	end

	-- the zookeeper
	table.insert(parts, Herd.kid)
	table.insert(frames, CFrame.new(at.X, Art.Size.Kid * Art.Feet, at.Z + Layout.KeeperBehind))

	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Herd
