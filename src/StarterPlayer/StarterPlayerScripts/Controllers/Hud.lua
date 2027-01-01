-- Money, the bar of the way, the big number beside the player, the card with what the last
-- run paid and the RUN button of the lobby. The upgrades are signs in the lobby (Lobby).
-- Everything is clicked or tapped; 1 2 3 buy on a keyboard. Space stays for jumping.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Art = require(ReplicatedStorage.Shared.Art)
local Balance = require(ReplicatedStorage.Shared.Balance)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Herd = require(script.Parent.Herd)

local Hud = {}

-- two soft pictures behind the cards (uploaded for Elevator Heist)
local GLOW = "rbxassetid://138706139914568"
local RAYS = "rbxassetid://128297489846041"
local INK = Color3.fromRGB(29, 36, 51)
local SUN = Color3.fromRGB(255, 201, 40)
local GO = Color3.fromRGB(53, 183, 41)
local WHITE = Color3.new(1, 1, 1)

local player = Players.LocalPlayer
local gui, money, gemCount, hint, bar, fill, best, percent, goldMark, power, powerBoard
local menu, body, title, pay, say, list, powerLine, runButton, runLabel, menuKeys, bottom
local popGui
local scales = {}
local won = false -- the button says NEXT after a win
local again = false -- it says RUN AGAIN after a run
local shownCard = 0
local pick -- (road) asks for a road, 0 = on
local roadsPanel, roadButtons, cardChoice
local frontier, picked, lastRoad = 1, 0, 0

local function make(class, props, parent)
	local instance = Instance.new(class)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function label(props, parent, stroke)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = Enum.Font.FredokaOne
	props.TextColor3 = props.TextColor3 or WHITE
	props.TextScaled = true
	local l = make("TextLabel", props, parent)
	make("UIStroke", { Color = INK, Thickness = stroke or 2.5 }, l)
	return l
end

local function round(parent, radius, stroke)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
	if stroke then
		make("UIStroke", { Color = INK, Thickness = stroke, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
	end
end

function Hud.money(value)
	money.Text = "$" .. Rules.format(value)
end

function Hud.gems(value)
	gemCount.Text = "💎 " .. Rules.format(value)
end

function Hud.hint(value)
	hint.Text = value or ""
	hint.Visible = value ~= nil
end

function Hud.progress(value, record, special)
	local share = math.clamp(value / 100, 0, 1)
	fill.Size = UDim2.fromScale(1, share)
	percent.Position = UDim2.new(0, -8, 1 - share, 0)
	percent.Text = math.floor(value) .. "%"
	best.Visible = record > 0
	best.TextLabel.Visible = math.abs(value - record) > 6 -- or it covers the percent
	best.Position = UDim2.fromScale(0.5, 1 - record / 100)
	goldMark.Position = UDim2.fromScale(0.5, 1 - special / 100)
end

-- The big number beside the player
-- the number beside the zookeeper, on the side where there is room
function Hud.power(kid, value, left)
	if powerBoard.Adornee ~= kid then
		powerBoard.Adornee = kid
	end
	powerBoard.Enabled = kid ~= nil
	powerBoard.StudsOffset = Vector3.new(if left then -6.5 else 6.5, 0, 3)
	power.Text = Rules.formatPower(value)
end

-- "+4" jumping up where it happened; it stays on the screen while the road runs on
function Hud.pop(at, value, color)
	local view = workspace.CurrentCamera
	local spot = view:WorldToViewportPoint(at)
	local size = view.ViewportSize
	local px = math.min(size.X * 0.44, size.Y * 0.5) * 0.3
	local shown = make("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(spot.X, spot.Y), Size = UDim2.fromOffset(px * 6, px), Font = Enum.Font.FredokaOne,
		TextSize = px, Text = value, TextColor3 = color }, popGui)
	local stroke = make("UIStroke", { Color = Art.Ink, Thickness = px * 0.11 }, shown)
	local grow = make("UIScale", { Scale = 0.6 }, shown)
	TweenService:Create(grow, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(shown, TweenInfo.new(0.9), { Position = UDim2.fromOffset(spot.X, spot.Y - 70) }):Play()
	local fade = TweenInfo.new(0.25, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.65)
	TweenService:Create(shown, fade, { TextTransparency = 1 }):Play()
	TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
	task.delay(0.95, shown.Destroy, shown)
end

local function herdPower(herdLevel, hornsLevel, stuck)
	return Rules.formatPower(Rules.power(Rules.startHerd(herdLevel), Rules.strength(hornsLevel, stuck)))
end

local hex = Color3.fromHex
-- light on top, strong in the middle, dark at the bottom
local PAINT = {
	Green = { hex("#8CF25A"), hex("#3DC93A"), hex("#1E8A2A") },
	Window = { hex("#63D7FF"), hex("#2D7BF5"), hex("#2142B8") },
	Win = { hex("#FFF07A"), hex("#FFB21C"), hex("#F06A00") },
	Locked = { hex("#B8C0D0"), hex("#8A93A6"), hex("#5C6478") },
}

local function colours(name)
	local c = PAINT[name]
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, c[1]),
		ColorSequenceKeypoint.new(0.45, c[2]),
		ColorSequenceKeypoint.new(1, c[3]),
	})
end

-- a card like in the best shops: gradient, thick dark outline, a pale line just inside
local function card(class, props, parent, colour, radius)
	props.BackgroundColor3 = WHITE
	if class == "TextButton" then
		props.Text = ""
		props.AutoButtonColor = false
	end
	local frame = make(class, props, parent)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, frame)
	make("UIStroke", { Color = INK, Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
	make("UIGradient", { Name = "Paint", Rotation = 90, Color = colours(colour) }, frame)
	local rim = make("Frame", { Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10),
		BackgroundTransparency = 1 }, frame)
	make("UICorner", { CornerRadius = UDim.new(0, radius - 4) }, rim)
	make("UIStroke", { Color = WHITE, Thickness = 2.5, Transparency = 0.4 }, rim)
	return frame
end

-- the rays coming out of the point (x, y) of a card, `size` pixels across
local function rays(parent, x, y, size, through)
	local clip = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true }, parent)
	local picture = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Image = RAYS, ImageTransparency = through }, clip)
	make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size * 0.36, size * 0.36), BackgroundTransparency = 1, Image = GLOW,
		ImageTransparency = 0.3 }, clip)
	return picture
end

local function keyboard()
	return UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
end

local function buttonText()
	runLabel.Text = (if won then "NEXT ▶" elseif again then "▶ RUN AGAIN" else "▶ RUN!")
end

function Hud.shop(levels, stuck, wall)
	powerLine.Text = `Your power {herdPower(levels.Herd, levels.Horns, stuck)}   ⚔   First wall {Rules.format(wall)}`
end

local ROW = 24 -- height of one line of what the money is for

local function rowName(row)
	if row.Kind == "Walls" then
		return if row.Walls == 1 then "1 wall smashed" else `{row.Walls} walls smashed`
	end
	return ({ Try = "Trying", Distance = "Extra distance", Money = "MONEY sign", Garden = "Your garden",
		Win = "WIN x2", Treasure = "Sand castle treasure" })[row.Kind]
end

-- the lines under the sum; returns how high they are
local function receipt(rows)
	list:ClearAllChildren()
	for i, row in rows do
		local line = make("Frame", { Position = UDim2.fromOffset(0, (i - 1) * ROW), Size = UDim2.new(1, 0, 0, ROW - 2),
			BackgroundTransparency = 1 }, list)
		label({ Size = UDim2.fromScale(0.68, 1), TextXAlignment = Enum.TextXAlignment.Left, Text = rowName(row) }, line, 2)
		label({ Position = UDim2.fromScale(0.68, 0), Size = UDim2.fromScale(0.32, 1), TextXAlignment = Enum.TextXAlignment.Right,
			Text = "$" .. Rules.format(row.Amount) }, line, 2)
	end
	return #rows * ROW
end

local function closeRoads()
	roadsPanel.Visible = false
end

local function drawRoads()
	local reached = (Rules.split(frontier))
	for number, button in roadButtons do
		local level = Rules.road(frontier, number)
		local chosen = if picked == 0 then number == reached else number == picked
		button.Paint.Color = colours(if not level then "Locked" elseif chosen then "Win" else "Window")
		button.Caption.Text = if level then Rules.trackName(level) else "🔒 ? ? ?"
	end
end

-- which roads he knows and which one is next
function Hud.roads(level, road)
	frontier, picked = level, road
	drawRoads()
end

-- info = { title, pay, rows, say, win, replay, road } of the run that just ended, nil before
-- the first one
function Hud.showMenu(info)
	won = info ~= nil and info.win == true and not info.replay
	again = info ~= nil
	shownCard += 1
	menu.Visible = info ~= nil
	if info then
		body.Color = colours(if won then "Win" else "Window")
		title.Text = info.title or "RUN AGAIN!"
		pay.Text = info.pay
		say.Text = info.say or ""
		local high = receipt(info.rows)
		say.Position = UDim2.fromOffset(14, 114 + high)
		local choose = info.win == true
		local words = if info.say then 32 else 0
		cardChoice.Visible = choose
		cardChoice.Position = UDim2.fromOffset(14, 118 + high + words)
		lastRoad = info.road or 0
		menu.Size = UDim2.fromOffset(420, 120 + high + words + (if choose then 62 else 0))
		-- the card goes away by itself, the button stays
		local this = shownCard
		task.delay(if choose then 12 else 7, function()
			if this == shownCard then
				menu.Visible = false
			end
		end)
	end
	buttonText()
	bottom.Visible = true
	menuKeys.Enabled = true
end

function Hud.hideMenu()
	shownCard += 1
	closeRoads()
	menu.Visible = false
	bottom.Visible = false
	menuKeys.Enabled = false
end

function Hud.steerHint()
	local input = UserInputService.PreferredInput
	Hud.hint(if input == Enum.PreferredInput.Touch then "Drag to steer!"
		elseif input == Enum.PreferredInput.KeyboardAndMouse then "Move the mouse to steer!"
		else "Steer the herd!")
end

local function scaled(frame)
	table.insert(scales, make("UIScale", {}, frame))
end

local function rescale()
	local size = workspace.CurrentCamera.ViewportSize
	local scale = math.clamp(math.min((size.X - 24) / 520, size.Y / 720), 0.45, 1.3)
	for _, one in scales do
		one.Scale = scale
	end
end

local function key(name, code, callback)
	local action = make("InputAction", { Name = name, Type = Enum.InputActionType.Bool }, menuKeys)
	make("InputBinding", { KeyCode = code }, action)
	action.Pressed:Connect(callback)
end

local function buildMenu(onRun, onBuy)
	menu = card("Frame", { Name = "Result", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(420, 150), Visible = false }, gui, "Window", 24)
	body = menu.Paint
	scaled(menu)
	rays(menu, 210, 60, 700, 0.55)
	title = label({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 48),
		TextColor3 = Color3.fromRGB(255, 232, 70) }, menu, 4)
	pay = label({ Position = UDim2.fromOffset(14, 58), Size = UDim2.new(1, -28, 0, 50),
		TextColor3 = Color3.fromRGB(150, 255, 90) }, menu, 3.5)
	list = make("Frame", { Position = UDim2.fromOffset(70, 110), Size = UDim2.new(1, -140, 0, 0),
		BackgroundTransparency = 1 }, menu)
	say = label({ Position = UDim2.fromOffset(14, 114), Size = UDim2.new(1, -28, 0, 24) }, menu)

	bottom = make("Frame", { Name = "Bottom", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(440, 104), BackgroundTransparency = 1, Visible = false }, gui)
	scaled(bottom)
	local pill = make("Frame", { Position = UDim2.fromOffset(20, 0), Size = UDim2.fromOffset(400, 28),
		BackgroundColor3 = INK, BackgroundTransparency = 0.25 }, bottom)
	round(pill, 14)
	powerLine = label({ Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -16, 1, -4) }, pill)

	runButton = card("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(170, 70),
		Size = UDim2.fromOffset(290, 60) }, bottom, "Green", 20)
	rays(runButton, 145, 30, 420, 0.7)
	local roads = card("TextButton", { Name = "RoadsButton", AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(386, 70), Size = UDim2.fromOffset(108, 60) }, bottom, "Window", 20)
	label({ Position = UDim2.fromOffset(8, 10), Size = UDim2.new(1, -16, 1, -20), Text = "ROADS" }, roads, 2.5)
	roads.Activated:Connect(function()
		menu.Visible = false
		roadsPanel.Visible = not roadsPanel.Visible
	end)
	runLabel = label({ Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 1, -10) }, runButton, 3.5)
	runButton.Activated:Connect(onRun)
	-- the one thing to press breathes a little
	TweenService:Create(make("UIScale", {}, runButton),
		TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.05 }):Play()

	menuKeys = make("InputContext", { Name = "Menu", Priority = 3000, Sink = true, Enabled = false }, player.PlayerGui)
	for kind, code in { Herd = Enum.KeyCode.One, Horns = Enum.KeyCode.Two, Money = Enum.KeyCode.Three } do
		key("Buy" .. kind, code, function()
			onBuy(kind)
		end)
	end

	rescale()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(buttonText)
end

local function button(props, parent, colour, caption, activated)
	local one = card("TextButton", props, parent, colour, 14)
	local written = label({ Name = "Caption", Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -12),
		Text = caption }, one, 2.5)
	one.Activated:Connect(activated)
	return one, written
end

local function choose(road)
	menu.Visible = false
	closeRoads()
	pick(road)
end

-- The list of the roads, and after a win the two ways on in the card
local function buildRoads()
	cardChoice = make("Frame", { Size = UDim2.new(1, -28, 0, 48), BackgroundTransparency = 1, Visible = false }, menu)
	button({ Size = UDim2.new(0.5, -6, 1, 0) }, cardChoice, "Green", "NEXT ROAD ▶", function()
		choose(0)
	end)
	button({ Position = UDim2.new(0.5, 6, 0, 0), Size = UDim2.new(0.5, -6, 1, 0) }, cardChoice, "Window", "PLAY AGAIN",
		function()
			choose(lastRoad)
		end)

	local rows = math.ceil(#Balance.Tracks / 2)
	roadsPanel = card("Frame", { Name = "Roads", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(440, 70 + rows * 52), Visible = false, ZIndex = 5 }, gui, "Window", 24)
	scaled(roadsPanel)
	label({ Position = UDim2.fromOffset(60, 8), Size = UDim2.new(1, -120, 0, 44), Text = "CHOOSE A ROAD" }, roadsPanel, 3.5)
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(44, 40) },
		roadsPanel, "Win", "X", closeRoads)
	roadButtons = {}
	for number in Balance.Tracks do
		local column, row = (number - 1) % 2, (number - 1) // 2
		roadButtons[number] = button({ Position = UDim2.fromOffset(16 + column * 208, 62 + row * 52),
			Size = UDim2.fromOffset(200, 46) }, roadsPanel, "Window", "", function()
			if Rules.road(frontier, number) then
				choose(number)
			end
		end)
	end
end

-- onRun(), onBuy(kind) and onPick(road) are what the start screen does
function Hud.init(onRun, onBuy, onPick)
	pick = onPick
	gui = make("ScreenGui", { Name = "Hud", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	money = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), Size = UDim2.new(0, 220, 0, 40),
		TextColor3 = SUN, TextXAlignment = Enum.TextXAlignment.Right, Text = "$0" }, gui)
	gemCount = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 50), Size = UDim2.new(0, 220, 0, 30),
		TextColor3 = Color3.fromRGB(120, 225, 255), TextXAlignment = Enum.TextXAlignment.Right, Text = "💎 0" }, gui)
	hint = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.14), Size = UDim2.fromScale(0.7, 0.07),
		Visible = false }, gui)

	bar = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.new(0, 18, 0.55, 0),
		BackgroundColor3 = INK, BackgroundTransparency = 0.35 }, gui)
	round(bar, 10, 3)
	fill = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = GO, BorderSizePixel = 0 }, bar)
	round(fill, 8)
	best = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, 10, 0, 4), BackgroundColor3 = SUN,
		BorderSizePixel = 0, ZIndex = 2 }, bar)
	label({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0, -4, 0.5, 0), Size = UDim2.fromOffset(46, 16),
		TextColor3 = SUN, Text = "BEST" }, best)
	percent = label({ AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(52, 22), Text = "0%" }, bar)
	goldMark = label({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(26, 26), TextColor3 = SUN, Text = "★",
		ZIndex = 3 }, bar)
	label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -4), Size = UDim2.fromOffset(34, 34), Text = "🏁" }, bar)

	popGui = make("ScreenGui", { Name = "Pops", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 5 }, player.PlayerGui)
	powerBoard = make("BillboardGui", { Name = "Power", Size = UDim2.fromScale(10, 5.2), LightInfluence = 0,
		AlwaysOnTop = true, ResetOnSpawn = false, Enabled = false }, player.PlayerGui)
	power = label({ Size = UDim2.fromScale(1, 1) }, powerBoard, 3)

	buildMenu(onRun, onBuy)
	buildRoads()
end

return Hud
