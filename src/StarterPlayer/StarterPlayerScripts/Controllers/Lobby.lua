-- What this client draws in the lobby: the three upgrade signs, the herd walking behind every
-- player and the animals in the gardens. The static parts of the lobby are built by MapBuilder.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(ReplicatedStorage.Shared.Art)
local Balance = require(ReplicatedStorage.Shared.Balance)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Herd = require(script.Parent.Herd)
local Paper = require(script.Parent.Paper)
local Signs = require(script.Parent.Signs)

local Lobby = {}

-- smaller than on a run, or a herd of elephants covers the whole screen from the walking camera
local SIZE = { Hen = 2.3, Goat = 2.9, Cow = 3.9, Lion = 4.2, Tiger = 4.4, Rhino = 4.8, Elephant = 5.6,
	Monkey = 3.2, BabyRex = 4.2, Camel = 4.4, Octopus = 4, Penguin = 3.6, Puppy = 3.2, Alien = 3.2 }
local OWN, OTHERS, GARDEN = 6, 3, 10 -- animals shown behind me, behind others, in a garden

local player = Players.LocalPlayer
local folder
local packs = {} -- [player] = { key, animals }
local gardens = {} -- [player] = { key, animals }

-- Animals ---------------------------------------------------------------------------
-- up to `most` kinds of the herd of a level, the best ones first
local function shown(herdLevel, most)
	local herd, list = Rules.startHerd(herdLevel), {}
	for i = #Balance.Order, 1, -1 do
		local kind = Balance.Order[i]
		for _ = 1, math.min(herd[kind], most - #list) do
			table.insert(list, { kind = kind, golden = false })
		end
	end
	return list
end

-- Who of the herd runs in through the gate after a win: those who will live in the garden,
-- as many as are drawn there. `golden` = the golden animal of this run when it made it;
-- the ones brought home earlier stay standing in the garden. Returns counts by kind.
function Lobby.arrivals(golden)
	local taken, new = 0, golden ~= nil
	for kind in string.gmatch(player:GetAttribute("Saved") or "", "(%a+):%d+") do
		taken += 1
		if kind == golden then
			new = false
		end
	end
	if new then
		taken += 1 -- the server has not written it down yet
	end
	local counts = {}
	for _, what in shown(player:GetAttribute("Herd") or 0, GARDEN - taken) do
		counts[what.kind] = (counts[what.kind] or 0) + 1
	end
	return counts
end

-- the stars a golden animal was brought home with
local function stars(part, many)
	local board = Instance.new("BillboardGui")
	board.Name = "Stars"
	board.Size = UDim2.fromScale(5, 1.4)
	board.StudsOffsetWorldSpace = Vector3.new(0, part.Art.Size.Y.Scale * 0.6, 0)
	board.LightInfluence = 0
	board.MaxDistance = 120
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(255, 220, 50)
	text.Text = string.rep("★", many)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Art.Ink
	stroke.Thickness = 2
	stroke.Parent = text
	text.Parent = board
	board.Parent = part
end

local function animal(what, at)
	local size = SIZE[what.kind]
	local part = Herd.model(what.kind, what.golden, size, 0.5)
	local height = size * Art.Feet + 0.4
	part.CFrame = CFrame.new(at.X, height, at.Z)
	part.Parent = folder
	if what.stars then
		stars(part, what.stars)
	end
	local picture = part.Art.Picture
	return { kind = what.kind, golden = what.golden, part = part, picture = picture,cellX = picture.ImageRectOffset.X, height = height, pos = at, goal = at,
		wait = math.random() * 3, phase = math.random() * 6, mirrored = false }
end

local function destroy(group)
	for _, a in group.animals do
		a.part:Destroy()
	end
end

-- front drawing when it comes to the camera, back drawing when it goes away, mirrored by
-- the side it walks to
local function draw(a, move, now)
	local walking = move.Magnitude > 0.001
	local view = workspace.CurrentCamera.CFrame
	local away = false
	if walking then
		local forward = view.LookVector * Vector3.new(1, 0, 1)
		local direction = move.Unit
		away = forward.Magnitude > 0.1 and direction:Dot(forward.Unit) > 0.35
		local right = direction:Dot(view.RightVector)
		if math.abs(right) > 0.3 then
			a.mirrored = right < 0
		end
	end
	local wave = math.sin(now * 9 + a.phase)
	local step = walking and wave > 0
	a.picture.Image = Art.atlas(a.kind, step, away)
	a.picture.ImageRectOffset = Vector2.new(a.cellX + (if a.mirrored then Art.Crop else 0), a.picture.ImageRectOffset.Y)
	a.picture.ImageRectSize = Vector2.new(if a.mirrored then -Art.Crop else Art.Crop, Art.Crop)
	a.picture.Position = UDim2.fromScale(0.5, 0.5 - (if walking then math.abs(wave) * 0.08 else 0))
	a.picture.Rotation = if walking then wave * 3 else 0
end

local function step(a, dt, speed, near)
	local gap = (a.goal - a.pos) * Vector3.new(1, 0, 1)
	if gap.Magnitude <= near then
		return Vector3.zero
	end
	local move = gap.Unit * math.min(gap.Magnitude, speed * dt * math.clamp(gap.Magnitude / 8, 0.4, 1.4))
	a.pos += move
	return move
end

-- between the camera and my own avatar on the screen
local function covers(at, me)
	local view = workspace.CurrentCamera
	local mine = view:WorldToViewportPoint(me)
	local its = view:WorldToViewportPoint(Vector3.new(at.X, me.Y, at.Z))
	return its.Z > 0 and its.Z < mine.Z - 1 and math.abs(its.X - mine.X) < view.ViewportSize.X * 0.12
end

local function root(who)
	local character = who.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

-- keeps the group of a player in step with what he owns; `key` says when to draw it anew
local function group(list, who, key, make)
	local old = list[who]
	if old and old.key == key then
		return old
	end
	if old then
		destroy(old)
	end
	local new = { key = key, animals = make() }
	list[who] = new
	return new
end

local parts, frames = {}, {}

local function move(a)
	table.insert(parts, a.part)
	table.insert(frames, CFrame.new(a.pos.X, a.height, a.pos.Z))
end

-- `walking` = I am in the lobby; on a run the herds following players are hidden.
-- `coming` = { golden = kind or nil } while my herd runs home: those are not in my garden yet
function Lobby.update(dt, walking, coming)
	Paper.show(not walking)
	local now = os.clock()
	local mine = root(player)
	table.clear(parts)
	table.clear(frames)

	for _, who in Players:GetPlayers() do
		local level = who:GetAttribute("Herd")
		if not level then
			continue
		end

		local at = root(who)
		if at then
			local pack = group(packs, who, level, function()
				local animals = {}
				for _, what in shown(level, if who == player then OWN else OTHERS) do
					table.insert(animals, animal(what, at.Position))
				end
				return animals
			end)
			local look = at.CFrame.LookVector * Vector3.new(1, 0, 1)
			local right = at.CFrame.RightVector * Vector3.new(1, 0, 1)
			for i, a in pack.animals do
				a.part.Art.Enabled = walking
				if not walking then
					continue
				end
				-- two wings, the middle stays free so that the player is seen
				local row = (i - 1) // 4
				local column = ({ -1, 1, -1.8, 1.8 })[(i - 1) % 4 + 1]
				a.goal = at.Position - look * (0.5 + row * 3.5) + right * (column * 5)
				a.goal = Vector3.new(a.goal.X, 0, math.max(a.goal.Z, Layout.StartZ + 2))
				if ((a.goal - a.pos) * Vector3.new(1, 0, 1)).Magnitude > 80 then
					a.pos = a.goal -- the player was moved at once, e.g. back from a run
				end
				draw(a, step(a, dt, Layout.LobbySpeed * 1.2, 1.5), now)
				a.picture.ImageTransparency = if mine and covers(a.pos, mine.Position) then 0.35 else 0
				move(a)
			end
		end

		local plot = who:GetAttribute("Plot")
		if plot and plot > 0 then
			if who == player then
				local mineSign = workspace.Map.Gardens:FindFirstChild("Plot" .. plot)
				local text = mineSign and mineSign:FindFirstChild("Label", true)
				if text and text.Text ~= "YOUR GARDEN" then
					text.Text = "YOUR GARDEN"
					text.TextColor3 = Color3.fromRGB(255, 232, 70)
				end
			end
			local saved = who:GetAttribute("Saved") or ""
			local home = Layout.plot(plot)
			local function spot()
				-- the middle left: the things stand along the fence and the water is on the right
				return home * Vector3.new(math.random() * 14 - 14, 0, math.random() * 30 - 16)
			end
			local garden = group(gardens, who, level .. saved, function()
				local whats = {}
				for kind, many in string.gmatch(saved, "(%a+):(%d+)") do
					table.insert(whats, { kind = kind, golden = true, stars = tonumber(many) })
				end
				for _, what in shown(level, GARDEN - #whats) do
					table.insert(whats, what)
				end
				local animals = {}
				for _, what in whats do
					table.insert(animals, animal(what, spot()))
				end
				return animals
			end)
			for _, a in garden.animals do
				a.wait -= dt
				if a.wait <= 0 then
					a.wait = 3 + math.random() * 5
					a.goal = spot()
				end
				local away = who == player and coming ~= nil and (not a.golden or a.kind == coming.golden)
				a.part.Art.Enabled = not away
				local board = a.part:FindFirstChild("Stars")
				if board then
					board.Enabled = not away
				end
				draw(a, step(a, dt, 6, 0.5), now)
				move(a)
			end
		end
	end

	for _, list in { packs, gardens } do
		for who, one in list do
			if not who.Parent then
				destroy(one)
				list[who] = nil
			end
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- onBuy(kind) buys one level
function Lobby.init(onBuy)
	folder = Instance.new("Folder")
	folder.Name = "MyLobby"
	folder.Parent = workspace
	Signs.init(onBuy)
end

function Lobby.signs(levels, cash, stuck)
	Signs.update(levels, cash, stuck)
end

return Lobby
