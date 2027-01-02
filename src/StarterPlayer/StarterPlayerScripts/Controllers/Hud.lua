-- Money and gems, the bar of the way, the big number beside the player, what the run is
-- earning, the window with the upgrades and the RUN button of the lobby. The same
-- upgrades stand as signs in the lobby (Signs), for who walks away from the window.
-- Everything is clicked or tapped; 1 2 3 buy on a keyboard. Space stays for jumping.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Art = require(ReplicatedStorage.Shared.Art)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Balance = require(ReplicatedStorage.Shared.Balance)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Herd = require(script.Parent.Herd)
local Signs = require(script.Parent.Signs)
local Roads = require(script.Parent.Roads)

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
local menu, body, title, pay, say, banner, bannerScale, headline, powerLine, runButton, runLabel, menuKeys, bottom
local popGui
local scales = {}
local won = false -- the button says NEXT after a win
local again = false -- it says RUN AGAIN after a run
local shownCard = 0
local pick -- (road) asks for a road, 0 = on
local roads, roadsPanel, cardChoice
local lastRoad = 0
local offer, offerCards, offerScale, bottomScale, offerMoney, purse, pile, purseRow, gem, shopButton, animalsButton, sideRow, side
local admin -- the ADMIN button, moved beside Animals on a phone held sideways
local boosted
local jewels, safe, purseScale, jewelScale -- the gems in their own corner on an upright phone
local keyCaps = {} -- the letters on the side buttons, for a keyboard only
local wanted = false -- the window is due: he has not walked away from it or closed it
local wantedAt = 0
local prices = {} -- [kind] = can he pay it
local lostAt = -math.huge -- when the last run ended without a win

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

local function affordable()
	return prices.Herd == true or prices.Horns == true or prices.Money == true
end

-- the window waits for the card with the pay, and for the choice of the road. It opens only
-- when something can be bought, but once open it stays: RUN must not jump from under the finger
local function showOffer()
	offer.Visible = wanted and (offer.Visible or affordable()) and not menu.Visible and not roadsPanel.Visible
end

local function openOffer()
	wanted, wantedAt = true, os.clock()
	showOffer()
end

-- `walking` = he set off on foot: not in the first moment, the walk back from a run ends
function Hud.closeOffer(walking)
	if wanted and (not walking or os.clock() - wantedAt > 0.4) then
		wanted = false
		offer.Visible = false
	end
end

function Hud.money(value)
	money.Text = "$" .. Rules.format(value)
	offerMoney.Text = money.Text
end

-- what the run has earned so far, over the road
function Hud.earned(value)
	banner.Text = "+$" .. Rules.format(value)
	banner.Visible = true
end

function Hud.gems(value)
	gemCount.Text = Rules.format(value)
end

-- the time of double money left, at the top of the screen; nothing when there is none
function Hud.boost(seconds)
	boosted.Visible = seconds > 0
	boosted.Text = `x{Balance.Boost.Money} MONEY  {Rules.clock(seconds)}`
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

function Hud.shop(levels, cash, stuck, wall)
	for _, upgrade in Signs.Upgrades do
		local one = offerCards[upgrade.kind]
		local price = Rules.price(upgrade.kind, levels[upgrade.kind])
		local enough = cash >= price
		prices[upgrade.kind] = enough
		one.level.Text = "LEVEL " .. levels[upgrade.kind] + 1
		one.change.Text = upgrade.change(levels, stuck)
		one.price.Text = if enough then `BUY ${Rules.format(price)}` else `${Rules.format(price)}`
		one.button.BackgroundColor3 = if enough then GO else Color3.fromRGB(125, 135, 152)
	end
	showOffer()
	powerLine.Text = `Your power {herdPower(levels.Herd, levels.Horns, stuck)}   ⚔   First wall {Rules.format(wall)}`
end

local function closeRoads()
	roadsPanel.Visible = false
	showOffer()
end

-- which roads he knows and which one is next
function Hud.roads(level, road)
	roads.draw(level, road)
end

-- info = { title, pay, say, win, replay, road } of the run that just ended, nil before the
-- first one. Only a win has a card (the road is chosen on it); otherwise the window with the
-- upgrades comes at once and carries the line about the run
function Hud.showMenu(info)
	won = info ~= nil and info.win == true and not info.replay
	again = info ~= nil
	shownCard += 1
	local won_ = info ~= nil and info.win == true
	menu.Visible = won_
	roadsPanel.Visible = false
	local line = ""
	if info and not won_ then
		line = if info.title then `{info.title}   {info.pay}` else info.pay
		lostAt = os.clock()
	end
	headline.Text = line
	openOffer()
	banner.Text = line
	banner.Visible = line ~= "" and not offer.Visible
	local shownNow = shownCard
	task.delay(4, function()
		if shownNow == shownCard then
			banner.Visible = false
		end
	end)
	task.delay(7.1, function()
		shopButton.Visible = Hud.canShop()
	end)
	if won_ then
		body.Color = colours(if won then "Win" else "Window")
		title.Text = info.title or "RUN AGAIN!"
		pay.Text = info.pay
		say.Text = info.say or ""
		local words = if info.say then 32 else 0
		lastRoad = info.road or 0
		cardChoice.Position = UDim2.fromOffset(14, 118 + words)
		menu.Size = UDim2.fromOffset(420, 182 + words)
		-- the card goes away by itself, the button stays
		local this = shownCard
		task.delay(12, function()
			if this == shownCard and menu.Visible then
				menu.Visible = false
				openOffer()
			end
		end)
	end
	buttonText()
	bottom.Visible = true
	menuKeys.Enabled = true
end

function Hud.hideMenu()
	shownCard += 1
	wanted = false
	banner.Visible = false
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

-- the window and, right under its money, the power and RUN are one block
local BLOCK, BELOW = 474, 370 -- its height and where the part with RUN starts
local plain = 1 -- the scale of the rest

-- a touch screen held upright
local function upright()
	local size = workspace.CurrentCamera.ViewportSize
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch and size.Y > size.X
end

-- with the window open RUN hangs under it, else it stands at the bottom
local function placeBottom()
	if offer.Visible then
		local s = offerScale.Scale
		bottomScale.Scale = s
		bottom.AnchorPoint, bottom.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.5, (BELOW - BLOCK / 2) * s)
	else
		bottomScale.Scale = plain
		-- held upright, RUN and ROADS stand above the thumbstick and the jump button,
		-- which are bigger on a tablet
		local rise = if not upright() then 14
			elseif workspace.CurrentCamera.ViewportSize.X > 500 then 230 else 130
		bottom.AnchorPoint, bottom.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -rise)
	end
end

local function rescale()
	local size = workspace.CurrentCamera.ViewportSize
	local scale = math.clamp(math.min((size.X - 24) / 520, size.Y / 720), 0.45, 1.3)
	for _, one in scales do
		one.Scale = scale
	end
	-- the window is bigger than the rest on a phone: it must be easy to hit
	local high = if gui.AbsoluteSize.Y > 0 then gui.AbsoluteSize.Y else size.Y - 58
	offerScale.Scale = math.clamp(math.min((size.X - 24) / 540, (high - 20) / BLOCK), 0.45, 1.15)
	bannerScale.Scale = offerScale.Scale
	offer.Position = UDim2.fromScale(0.5, 0.5)
	plain = scale
	if roads then
		roads.rescale(size)
	end
	placeBottom()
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
	banner = label({ Name = "Banner", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4),
		Size = UDim2.fromOffset(460, 48), TextColor3 = Color3.fromRGB(150, 255, 90), Visible = false }, gui, 3.5)
	bannerScale = make("UIScale", {}, banner)
	-- a bundle of notes right before a sum of money, wherever the words end up
	local cash = make("ImageLabel", { AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(60, 60),
		BackgroundTransparency = 1, Image = Theme.Icons.Coin }, banner)
	local function beside()
		cash.Position = UDim2.new(0.5, -banner.TextBounds.X / 2 / bannerScale.Scale - 6, 0.5, 0)
		cash.Visible = string.find(banner.Text, "$", 1, true) ~= nil
	end
	banner:GetPropertyChangedSignal("TextBounds"):Connect(beside)
	banner:GetPropertyChangedSignal("Text"):Connect(beside)
	say = label({ Position = UDim2.fromOffset(14, 114), Size = UDim2.new(1, -28, 0, 24) }, menu)

	bottom = make("Frame", { Name = "Bottom", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(440, 104), BackgroundTransparency = 1, Visible = false }, gui)
	bottomScale = make("UIScale", {}, bottom)
	local pill = make("Frame", { Position = UDim2.fromOffset(10, -10), Size = UDim2.fromOffset(420, 44),
		BackgroundColor3 = INK, BackgroundTransparency = 0.25 }, bottom)
	round(pill, 20)
	powerLine = label({ Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -16, 1, -4) }, pill)

	runButton = card("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(170, 70),
		Size = UDim2.fromOffset(290, 60) }, bottom, "Green", 20)
	rays(runButton, 145, 30, 420, 0.7)
	local roadsButton = card("TextButton", { Name = "RoadsButton", AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(386, 70), Size = UDim2.fromOffset(108, 60) }, bottom, "Window", 20)
	label({ Position = UDim2.fromOffset(8, 10), Size = UDim2.new(1, -16, 1, -20), Text = "ROADS" }, roadsButton, 2.5)
	roadsButton.Activated:Connect(function()
		menu.Visible = false
		roadsPanel.Visible = not roadsPanel.Visible
		showOffer()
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
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(buttonText)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(rescale)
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
	wanted = true
	closeRoads()
	pick(road)
end

-- The list of the roads, and after a win the two ways on in the card
local function buildRoads()
	cardChoice = make("Frame", { Size = UDim2.new(1, -28, 0, 48), BackgroundTransparency = 1 }, menu)
	button({ Size = UDim2.new(0.5, -6, 1, 0) }, cardChoice, "Green", "NEXT ROAD ▶", function()
		choose(0)
	end)
	button({ Position = UDim2.new(0.5, 6, 0, 0), Size = UDim2.new(0.5, -6, 1, 0) }, cardChoice, "Window", "PLAY AGAIN",
		function()
			choose(lastRoad)
		end)

	roads = Roads.new(gui, { make = make, label = label, card = card, button = button, colours = colours },
		choose, closeRoads)
	roadsPanel = roads.panel
	rescale()
end

-- a bundle of banknotes: three green notes on each other, a paper band around the middle
local function notes(parent)
	local pile = make("Frame", { Position = UDim2.fromOffset(0, 4), Size = UDim2.fromOffset(54, 38),
		BackgroundTransparency = 1 }, parent)
	make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1, Image = Art.Money }, pile)
	return pile
end

-- The three upgrades in the middle of the screen, one tap each, drawn as their stands
local function buildOffer(onBuy)
	offer = make("Frame", { Name = "Offer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(530, BLOCK), BackgroundTransparency = 1, Visible = false }, gui)
	offerScale = make("UIScale", {}, offer)
	-- one dark sheet under all of it, RUN too, so that it reads as one window
	local sheet = make("Frame", { Name = "Sheet", Position = UDim2.fromOffset(-14, -4), Size = UDim2.fromOffset(558, 486),
		BackgroundColor3 = INK, BackgroundTransparency = 0.45, Active = true, ZIndex = 0 }, offer)
	round(sheet, 28, 3)
	offerCards = {}
	for i, upgrade in Signs.Upgrades do
		-- from the camera the signs stand the other way round: the last one on the left
		local one = make("TextButton", { Name = upgrade.kind, Position = UDim2.fromOffset((#Signs.Upgrades - i) * 180, 44),
			Size = UDim2.fromOffset(170, 256), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, offer)
		local change, price, buy, level = Signs.draw(one, upgrade, 0.5)
		one.Activated:Connect(function()
			onBuy(upgrade.kind)
		end)
		offerCards[upgrade.kind] = { level = level, change = change, button = buy, price = price }
	end
	headline = label({ Name = "Headline", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(470, 40),
		TextColor3 = Color3.fromRGB(255, 232, 70), Text = "" }, offer, 3.5)
	-- what he has, right under what it is for
	local wallet = make("Frame", { Name = "Wallet", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 306),
		Size = UDim2.fromOffset(230, 52), BackgroundColor3 = INK, BackgroundTransparency = 0.15 }, offer)
	round(wallet, 16)
	notes(wallet).Position = UDim2.fromOffset(14, 7)
	offerMoney = label({ Position = UDim2.fromOffset(78, 5), Size = UDim2.new(1, -90, 1, -10),
		TextColor3 = Color3.fromRGB(120, 235, 90), TextXAlignment = Enum.TextXAlignment.Left, Text = "$0" }, wallet, 3)
	local close = card("TextButton", { Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(44, 40), ZIndex = 2 }, offer, "Win", 14)
	label({ Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 1, -8), Text = "X" }, close, 2.5)
	close.Activated:Connect(function()
		Hud.closeOffer()
	end)
end

-- Money bottom left and the bar of the way in the middle of the right edge. A phone has the
-- thumbstick and the jump button down there: gems and money go in one row into the very top
-- right corner, the bar under them, long and clear of the jump button. Held upright there is
-- no room for one row: gems go into the top left corner, money into the top right one
local function placeCorners()
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local tall = upright()
	purseRow.Parent = if touch then purse else nil
	gem.Parent, gemCount.Parent = if tall then jewels else purse, if tall then jewels else purse
	jewels.Visible = tall
	purseScale.Scale, jewelScale.Scale = if tall then 0.75 else 1, if tall then 0.75 else 1
	purse.Size = UDim2.fromOffset(300, if touch then 44 else 132)
	for _, cap in keyCaps do
		cap.Visible = not touch
	end
	if touch then
		purse.AnchorPoint, purse.Position = Vector2.new(1, 0), UDim2.new(1, if tall then -20 else -48, 0, 6)
		-- beside the notch the corner is free; without one the buttons of Roblox stand there
		local notch = safe.AbsolutePosition.Y - jewels.Parent.AbsolutePosition.Y > 20
		jewels.Position = UDim2.fromOffset(if notch then 20 else GuiService.TopbarInset.Min.X + 4, 6)
		-- top left, one under the other, the thumbs keep the bottom. Held upright the ADMIN
		-- button is above them, sideways it is beside Animals
		side.AnchorPoint, side.Position = Vector2.new(0, 0), UDim2.fromOffset(12, if tall then 52 else 4)
		sideRow.FillDirection = Enum.FillDirection.Vertical
		shopButton.Size, animalsButton.Size = UDim2.fromOffset(62, 66), UDim2.fromOffset(62, 66)
		-- the jump button of Roblox is bigger and higher up on a tablet
		local low = workspace.CurrentCamera.ViewportSize.Y < 500
		bar.AnchorPoint, bar.Position = Vector2.new(1, 0), UDim2.new(1, -18, 0, 26)
		bar.Size = UDim2.new(0, 18, 1, if low then -164 else -274)
	else
		purse.AnchorPoint, purse.Position = Vector2.new(0, 1), UDim2.new(0, 14, 1, -14)
		side.AnchorPoint, side.Position = Vector2.new(0, 0.5), UDim2.new(0, 14, 0.45, 0)
		sideRow.FillDirection = Enum.FillDirection.Vertical
		shopButton.Size, animalsButton.Size = UDim2.fromOffset(86, 96), UDim2.fromOffset(86, 96)
		pile.Position, money.Position = UDim2.fromOffset(0, 92), UDim2.fromOffset(62, 90)
		gem.Position, gemCount.Position = UDim2.fromOffset(8, 52), UDim2.fromOffset(50, 56)
		bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(1, 0.5), UDim2.new(1, -18, 0.5, 0), UDim2.new(0, 18, 0.55, 0)
	end
	if admin then
		admin.Position = if touch and not tall then UDim2.fromOffset(82, 18) else UDim2.fromOffset(10, 4)
	end
end

-- The shop is offered in the lobby only: never beside the upgrades, and not in the first
-- seconds after a run that was not won
function Hud.canShop()
	return bottom.Visible and not menu.Visible and not offer.Visible and os.clock() - lostAt > 7
end

-- The table of the animals may be looked at whenever he is in the lobby
function Hud.canLook()
	return bottom.Visible and not menu.Visible
end

-- onRun(), onBuy(kind) and onPick(road) are what the start screen does, onShop() opens the
-- shop (the SHOP button and the gems)
function Hud.init(onRun, onBuy, onPick, onShop, onAnimals)
	pick = onPick
	gui = make("ScreenGui", { Name = "Hud", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	-- its own screen without insets: the corner of the screen, beside the buttons of Roblox
	local corner = make("ScreenGui", { Name = "Purse", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None },
		player.PlayerGui)
	purse = make("Frame", { Name = "Purse", Size = UDim2.fromOffset(300, 76), BackgroundTransparency = 1 }, corner)
	-- an empty screen that keeps clear of the notch: how far down it starts tells there is one
	safe = make("ScreenGui", { Name = "Safe", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets },
		player.PlayerGui)
	purseScale = make("UIScale", {}, purse)
	jewels = make("Frame", { Name = "Jewels", Size = UDim2.fromOffset(150, 44), BackgroundTransparency = 1,
		Visible = false }, corner)
	jewelScale = make("UIScale", {}, jewels)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8) }, jewels)
	pile = notes(purse)
	pile.LayoutOrder = 2
	money = label({ Size = UDim2.fromOffset(0, 42), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 3,
		TextColor3 = Color3.fromRGB(120, 235, 90), Text = "$0" }, purse, 3)
	gemCount = label({ Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1,
		TextColor3 = Color3.fromRGB(120, 225, 255), Text = "0" }, purse)
	gem = make("ImageButton", { Size = UDim2.fromOffset(36, 36), BackgroundTransparency = 1, Image = Art.Gem }, purse)
	gem.Activated:Connect(onShop)
	gemCount.Active = true
	gemCount.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			onShop()
		end
	end)
	-- the two buttons of the lobby: a big picture, its name under it and its key in the corner
	side = make("Frame", { Name = "Side", Size = UDim2.fromOffset(190, 210), BackgroundTransparency = 1 }, gui)
	sideRow = make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) }, side)
	local function square(name, order, picture, caption, letter, activated)
		local one = make("ImageButton", { Name = name, LayoutOrder = order, BackgroundTransparency = 1 }, side)
		make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromScale(0.9, 0.76), BackgroundTransparency = 1, Image = picture,
			ScaleType = Enum.ScaleType.Fit }, one)
		label({ Position = UDim2.fromScale(0, 0.68), Size = UDim2.fromScale(1, 0.32), Text = caption, ZIndex = 2 }, one, 3)
		local cap = make("Frame", { Size = UDim2.fromOffset(24, 24), BackgroundColor3 = INK, ZIndex = 2 }, one)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, cap)
		label({ Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(18, 18), Text = letter, ZIndex = 3 }, cap, 1)
		table.insert(keyCaps, cap)
		one.Activated:Connect(activated)
		return one
	end
	animalsButton = square("AnimalsButton", 1, Theme.Icons.Book, "Animals", "C", onAnimals)
	shopButton = square("ShopButton", 2, Theme.Icons.Cart, "Shop", "B", onShop)
	gem.LayoutOrder, gemCount.LayoutOrder = 0, 1
	money.TextScaled, money.TextSize = false, 40
	gemCount.TextScaled, gemCount.TextSize = false, 27
	-- B and C open the two windows, whatever else is on the screen
	local windowKeys = make("InputContext", { Name = "Windows" }, gui)
	for name, one in { Shop = { Enum.KeyCode.B, onShop }, Animals = { Enum.KeyCode.C, onAnimals } } do
		local action = make("InputAction", { Name = name, Type = Enum.InputActionType.Bool }, windowKeys)
		make("InputBinding", { KeyCode = one[1] }, action)
		action.Pressed:Connect(one[2])
	end
	-- on a touch screen only: one row that ends in the corner
	purseRow = make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8) }, nil)
	boosted = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.085),
		Size = UDim2.fromOffset(230, 26), TextColor3 = Color3.fromRGB(255, 232, 70), Visible = false }, gui, 2.5)
	hint = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.14), Size = UDim2.fromScale(0.7, 0.07),
		Visible = false }, gui)

	bar = make("Frame", { BackgroundColor3 = INK, BackgroundTransparency = 0.35 }, gui)
	placeCorners()
	-- the admin panel builds its button later; it is the core of forge, so it is moved from here
	task.spawn(function()
		admin = player.PlayerGui:WaitForChild("Admin"):WaitForChild("Open")
		placeCorners()
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(placeCorners)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(placeCorners)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeCorners)
	safe:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeCorners)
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
	-- the strong arm says what the number is
	make("ImageLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.3, 0.5),
		Size = UDim2.fromScale(0.23, 0.5), BackgroundTransparency = 1, Image = Art.PowerArm,
		ScaleType = Enum.ScaleType.Fit }, powerBoard)
	power = label({ Position = UDim2.fromScale(0.31, 0), Size = UDim2.fromScale(0.69, 1),
		TextXAlignment = Enum.TextXAlignment.Left }, powerBoard, 3)

	buildOffer(onBuy)
	buildMenu(onRun, onBuy)
	buildRoads()

	local function offered()
		shopButton.Visible = Hud.canShop()
		animalsButton.Visible = Hud.canLook()
	end
	menu:GetPropertyChangedSignal("Visible"):Connect(offered)
	bottom:GetPropertyChangedSignal("Visible"):Connect(offered)
	offer:GetPropertyChangedSignal("Visible"):Connect(offered)
	offer:GetPropertyChangedSignal("Visible"):Connect(placeBottom)
	offered()
end

-- the shop is painted as the rest
Hud.card, Hud.label, Hud.colours = card, label, colours

return Hud
