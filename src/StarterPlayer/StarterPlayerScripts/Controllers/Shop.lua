-- The shop window, in the look of the forge shop (colours in Shared/ShopStyle): one list
-- with a heading for every part, the squares on the left jump to it. Farm = the things of my
-- garden for gems (the server buys and builds, as with the buttons in the garden) with the
-- wonders after them, x2 = double money for a time for gems or Robux, Gems = the packs for
-- Robux. Nothing for Robux is shown before the first win.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(ReplicatedStorage.Shared.Art)
local Balance = require(ReplicatedStorage.Shared.Balance)
local Rules = require(ReplicatedStorage.Shared.Rules)
local ShopStyle = require(ReplicatedStorage.Shared.ShopStyle)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Hud = require(script.Parent.Hud)

local Shop = {}

local WHITE = Color3.new(1, 1, 1)
local YELLOW = Color3.fromRGB(255, 232, 70)
local ROBUX = utf8.char(0xE002) -- the Robux sign in the fonts of Roblox

local player = Players.LocalPlayer
local gui, window, scale, gems, list, farm, packs, farmTab, gemsTab, gemsHead, boostTab, left
local boosts = {} -- { option, gems button, Robux button }
local doubleBuy, doubleWord -- the button of the x2 Gems pass and what it says
local cards = {} -- [item id] = card
local INK = Color3.fromRGB(18, 20, 36)
local PART_COLOURS = { "Green", "Blue", "Purple", "Orange" } -- a colour for every part of the garden
local PACK_COLOURS = { "Teal", "Blue", "Purple", "Pink", "Orange" }

local function make(class, props, parent)
	local instance = Instance.new(class)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function text(parent, x, y, wide, high, value, color, stroke)
	return Hud.label({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(wide, high), Text = value,
		TextColor3 = color or WHITE }, parent, stroke)
end

-- the pile of money with "x2" on its corner
local function doubleMoney(parent, x, y, size)
	make("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size),
		Image = Art.Money, ZIndex = 2 }, parent)
	text(parent, x + size * 0.45, y + size * 0.6, size * 0.65, size * 0.46, `x{Balance.Boost.Money}`, WHITE, 3.5).ZIndex = 3
end

local function gemIcon(parent, x, y, size)
	return make("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size), Image = Art.Gem, ZIndex = 3 }, parent)
end

local function colours(key)
	local light, base, dark = ShopStyle.stops(key)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, light),
		ColorSequenceKeypoint.new(0.45, base),
		ColorSequenceKeypoint.new(1, dark),
	})
end

local function paint(card, key)
	card.Paint.Color = colours(key)
end

-- a bright card: gradient, thick dark outline, a pale line just inside
local function card(class, props, parent, key, radius)
	props.BackgroundColor3 = WHITE
	if class == "TextButton" then
		props.Text, props.AutoButtonColor = "", false
	end
	local frame = make(class, props, parent)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, frame)
	make("UIStroke", { Color = INK, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
	make("UIGradient", { Name = "Paint", Rotation = 90, Color = colours(key) }, frame)
	local rim = make("Frame", { Name = "Rim", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8),
		BackgroundTransparency = 1 }, frame)
	make("UICorner", { CornerRadius = UDim.new(0, radius - 3) }, rim)
	make("UIStroke", { Color = WHITE, Thickness = 2, Transparency = 0.4 }, rim)
	return frame
end

-- the light and the rays behind a picture, its middle at (x, y) of the card
local function shine(parent, x, y, size)
	local clip = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true }, parent)
	for _, one in { { Theme.GlowImages.Rays, size * 2, 0.75 }, { Theme.GlowImages.Glow, size, 0.4 } } do
		make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(one[2], one[2]), BackgroundTransparency = 1, Image = one[1],
			ImageTransparency = one[3] }, clip)
	end
end

-- why a thing cannot be bought yet, nil = it can
local function locked(owned, number, item)
	if not number then -- a wonder is open from the start
		return nil
	end
	if not Rules.gardenOpen(owned, number) then
		return `Buy {Balance.Garden.OpenAfter} {Balance.Garden.Parts[number - 1].Id} first`
	end
	if item.Needs and not owned[item.Needs] then
		return "Needs " .. item.Needs
	end
	return nil
end

local function itemCard(number, item, order, onBuy)
	local colour = if number then PART_COLOURS[(number - 1) % #PART_COLOURS + 1] else "Yellow"
	local one = card("Frame", { Name = item.Id, LayoutOrder = order }, farm, colour, 16)
	shine(one, 139, 92, 120)
	text(one, 8, 8, 262, 32, item.Name, WHITE, 3.5)
	local picture = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(83, 40),
		Size = UDim2.fromOffset(112, 112), ZIndex = 2 }, one)
	local level = text(one, 8, 150, 262, 24, "", YELLOW, 2.5)
	local buy = card("TextButton", { Position = UDim2.fromOffset(14, 178), Size = UDim2.fromOffset(250, 48), ZIndex = 2 },
		one, "Green", 12)
	local icon = gemIcon(buy, 74, 5, 38)
	local price = text(buy, 118, 7, 100, 34, "", WHITE, 3.5)
	local word = text(buy, 10, 10, 230, 28, "", WHITE, 2.5)
	buy.Activated:Connect(function()
		onBuy(item.Id)
	end)
	cards[item.Id] = { number = number, item = item, card = one, colour = colour, picture = picture, level = level,
		buy = buy, icon = icon, price = price, word = word }
end

-- a pack is a wide card: picture, name, price
local function packCard(pack, i)
	local one = card("Frame", { Name = pack.Key, LayoutOrder = i }, packs, PACK_COLOURS[(i - 1) % #PACK_COLOURS + 1], 16)
	shine(one, 66, 50, 110)
	local size = 46 + i * 8 -- the bigger the pack, the bigger the stone
	gemIcon(one, 66 - size / 2, 50 - size / 2, size)
	local name = text(one, 136, 14, 230, 42, `{pack.Gems} Gems`, WHITE, 4)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local about = text(one, 136, 60, 230, 24, "For your farm", YELLOW, 2.5)
	about.TextXAlignment = Enum.TextXAlignment.Left
	local buy = card("TextButton", { Position = UDim2.fromOffset(382, 20), Size = UDim2.fromOffset(176, 60), ZIndex = 2 },
		one, "Green", 14)
	local price = text(buy, 10, 11, 156, 38, `<font face="GothamBold">{ROBUX}</font> {pack.Robux}`, WHITE, 3.5)
	price.RichText = true
	buy.Activated:Connect(function()
		ReplicatedStorage.Remotes.BuyProduct:FireServer(pack.Key)
	end)
	if i == #Balance.GemPacks then -- the most gems for a Robux
		local tag = card("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, -10),
			Size = UDim2.fromOffset(130, 30), Rotation = -6, ZIndex = 5 }, one, "Red", 8)
		text(tag, 6, 4, 118, 22, "BEST VALUE", WHITE, 2.5)
	end
end

-- double money for a time: the name, a button for gems and one for Robux
local function boostCard(option, i, parent, onBoost)
	local one = card("Frame", { Name = option.Key, LayoutOrder = i }, parent, "Yellow", 16)
	shine(one, 66, 50, 110)
	doubleMoney(one, 20, 8, 82)
	local name = text(one, 128, 16, 190, 36, option.Name, WHITE, 4)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local about = text(one, 128, 60, 190, 24, "Double money", WHITE, 2.5)
	about.TextXAlignment = Enum.TextXAlignment.Left
	local forGems = card("TextButton", { Position = UDim2.fromOffset(326, 20), Size = UDim2.fromOffset(116, 60), ZIndex = 2 },
		one, "Green", 14)
	gemIcon(forGems, 10, 12, 36)
	text(forGems, 48, 13, 60, 34, tostring(option.Gems), WHITE, 3.5)
	forGems.Activated:Connect(function()
		onBoost(option.Key)
	end)
	local forRobux = card("TextButton", { Position = UDim2.fromOffset(450, 20), Size = UDim2.fromOffset(112, 60), ZIndex = 2 },
		one, "Green", 14)
	local price = text(forRobux, 8, 13, 96, 34, `<font face="GothamBold">{ROBUX}</font> {option.Robux}`, WHITE, 3.5)
	price.RichText = true
	forRobux.Activated:Connect(function()
		ReplicatedStorage.Remotes.BuyProduct:FireServer(option.Key)
	end)
	table.insert(boosts, { option = option, gems = forGems, robux = forRobux })
end

-- the pass that doubles the gems of every win, first among the gems
local function passCard()
	local pass = Balance.DoubleGems
	local one = card("Frame", { Name = pass.Key, LayoutOrder = 0 }, packs, "Yellow", 16)
	shine(one, 66, 50, 110)
	gemIcon(one, 16, 18, 64)
	gemIcon(one, 62, 34, 56)
	local name = text(one, 136, 14, 230, 42, `x{pass.Times} Gems`, WHITE, 4)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local about = text(one, 136, 60, 230, 24, "Every win, forever", WHITE, 2.5)
	about.TextXAlignment = Enum.TextXAlignment.Left
	doubleBuy = card("TextButton", { Position = UDim2.fromOffset(382, 20), Size = UDim2.fromOffset(176, 60), ZIndex = 2 },
		one, "Green", 14)
	doubleWord = text(doubleBuy, 10, 11, 156, 38, "", WHITE, 3.5)
	doubleWord.RichText = true
	doubleBuy.Activated:Connect(function()
		if not player:GetAttribute("Pass_" .. pass.Key) then
			MarketplaceService:PromptGamePassPurchase(player, pass.Id)
		end
	end)
end

function Shop.isOpen()
	return window ~= nil and window.Visible
end

function Shop.close()
	if window then
		window.Visible = false
	end
end

-- what is on the window follows what I own
function Shop.update()
	if not window or not window.Visible then
		return
	end
	local have = player:GetAttribute("Gems") or 0
	local owned = Rules.readGarden(player:GetAttribute("Garden"))
	local sells = (player:GetAttribute("Level") or 1) > 1 -- not before the first win
	gems.Text = Rules.format(have)
	gemsTab.Visible, gemsHead.Visible, packs.Visible = sells, sells, sells
	for id, one in cards do
		local level = owned[id] or 0
		local most = if one.number then #Balance.Garden.Parts[one.number].Prices else 1
		local why = locked(owned, one.number, one.item)
		local price = Rules.gardenPrice(owned, id)
		local shown = math.min(level + 1, most) -- what he gets with the next buy
		if one.shown ~= shown then
			one.shown = shown
			one.picture:ClearAllChildren()
			Art.item(id, shown, one.picture)
		end
		one.level.Text = `{level} / {most}`
		one.icon.Visible, one.price.Visible = price ~= nil, price ~= nil
		one.word.Visible = price == nil
		one.price.Text = tostring(price or "")
		one.word.Text = why or "MAX"
		paint(one.buy, if price and have >= price then "Green" else "Far")
		paint(one.card, if why then "Far" else one.colour)
	end
	for _, one in boosts do
		one.robux.Visible = sells
		paint(one.gems, if have >= one.option.Gems then "Green" else "Far")
	end
	local mine = player:GetAttribute("Pass_" .. Balance.DoubleGems.Key) == true
	doubleWord.Text = if mine then "OWNED" else `<font face="GothamBold">{ROBUX}</font> {Balance.DoubleGems.Robux}`
	paint(doubleBuy, if mine then "Far" else "Green")
	local seconds = player:GetAttribute("Boost") or 0
	left.Text = if seconds > 0 then `{Rules.clock(seconds)} left` else "Time runs only while you play"
end

local function choose(which)
	for _, tab in { farmTab, boostTab, gemsTab } do
		tab.Rim.Chosen.Enabled = tab == which
	end
end

-- scrolls the list so that `heading` is at its top
local function jump(heading)
	list.CanvasPosition = Vector2.new(0, list.CanvasPosition.Y + heading.AbsolutePosition.Y - list.AbsolutePosition.Y)
end

function Shop.open()
	if not Hud.canShop() then
		return
	end
	Hud.closeOffer() -- one window at a time, and no Robux beside the upgrades
	local size = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min((size.X - 24) / 780, (size.Y - 40) / 540), 0.4, 1.3)
	window.Visible = true
	list.CanvasPosition = Vector2.zero
	choose(farmTab)
	Shop.update()
end

-- the name of a part between two lines
local function heading(order, caption, key)
	local row = make("Frame", { LayoutOrder = order, Size = UDim2.fromOffset(576, 44), BackgroundTransparency = 1 }, list)
	for _, x in { 0, 406 } do
		make("Frame", { Position = UDim2.fromOffset(x, 20), Size = UDim2.fromOffset(170, 4), BorderSizePixel = 0,
			BackgroundColor3 = ShopStyle.Palette[key][2] }, row)
	end
	local pill = card("Frame", { Position = UDim2.fromOffset(184, 2), Size = UDim2.fromOffset(208, 40) }, row, key, 20)
	text(pill, 10, 6, 188, 28, caption, WHITE, 3)
	return row
end

-- onBuy(id) buys one level of a garden thing, onBoost(key) double money for gems
function Shop.init(onBuy, onBoost)
	gui = make("ScreenGui", { Name = "Shop", ResetOnSpawn = false, DisplayOrder = 10,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	window = make("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(750, 500), Visible = false, Active = true, BackgroundColor3 = ShopStyle.Body }, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, window)
	make("UIStroke", { Color = INK, Thickness = 5 }, window)
	scale = make("UIScale", {}, window)

	-- the orange bar with the cart and the title, the gems I have and the red cross
	local bar = make("Frame", { Size = UDim2.new(1, 0, 0, 76), BackgroundColor3 = WHITE }, window)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, bar)
	make("UIStroke", { Color = INK, Thickness = 4 }, bar)
	local header = ShopStyle.Header.Shop
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(header[1], header[2]) }, bar)
	make("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(44, 30),
		Size = UDim2.fromOffset(110, 110), Rotation = -8, Image = Theme.Icons.Cart, ZIndex = 4 }, window)
	local title = text(window, 110, 8, 200, 62, "Shop", WHITE, 5)
	title.TextXAlignment = Enum.TextXAlignment.Left
	gemIcon(window, 540, 16, 44)
	gems = text(window, 590, 22, 100, 34, "0", WHITE, 3)
	gems.TextXAlignment = Enum.TextXAlignment.Left
	local close = card("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.fromOffset(60, 60), ZIndex = 5 }, window, "Red", 14)
	text(close, 12, 10, 36, 40, "X", WHITE, 3)
	close.Activated:Connect(Shop.close)

	local well = make("Frame", { Position = UDim2.fromOffset(134, 88), Size = UDim2.fromOffset(604, 400),
		BackgroundColor3 = ShopStyle.Well }, window)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, well)
	list = make("ScrollingFrame", { Position = UDim2.fromOffset(4, 6), Size = UDim2.fromOffset(596, 388),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y }, well)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) }, list)
	make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 10) }, list)

	local farmHead = heading(1, "Your farm", "Green")
	farm = make("Frame", { LayoutOrder = 2, Size = UDim2.fromOffset(576, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1 }, list)
	make("UIGridLayout", { CellSize = UDim2.fromOffset(282, 236), CellPadding = UDim2.fromOffset(12, 12),
		SortOrder = Enum.SortOrder.LayoutOrder }, farm)
	local order = 0
	for number, part in Balance.Garden.Parts do
		for _, item in part.Items do
			order += 1
			itemCard(number, item, order, onBuy)
		end
	end

	for i, wonder in Balance.Wonders do
		itemCard(nil, wonder, order + i, onBuy)
	end

	local boostHead = heading(3, `x{Balance.Boost.Money} Money`, "Orange")
	local times = make("Frame", { LayoutOrder = 4, Size = UDim2.fromOffset(576, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1 }, list)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) }, times)
	for i, option in Balance.Boost.Options do
		local row = make("Frame", { LayoutOrder = i, Size = UDim2.fromOffset(576, 100), BackgroundTransparency = 1 }, times)
		boostCard(option, i, row, onBoost)
		row:FindFirstChild(option.Key).Size = UDim2.fromScale(1, 1)
	end
	left = text(times, 0, 0, 576, 24, "", YELLOW, 2.5)
	left.LayoutOrder = #Balance.Boost.Options + 1

	gemsHead = heading(5, "Gems", "Blue")
	packs = make("Frame", { LayoutOrder = 6, Size = UDim2.fromOffset(576, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1 }, list)
	make("UIGridLayout", { CellSize = UDim2.fromOffset(576, 100), CellPadding = UDim2.fromOffset(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder }, packs)
	passCard()
	for i, pack in Balance.GemPacks do
		packCard(pack, i)
	end

	-- the squares on the left, the chosen one has a white frame
	local function tabButton(y, caption, target, colour)
		local one = card("TextButton", { Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(108, 108) }, window,
			colour, 16)
		make("UIStroke", { Name = "Chosen", Color = WHITE, Thickness = 6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
			one.Rim)
		text(one, 4, 76, 100, 28, caption, WHITE, 3).ZIndex = 3
		one.Activated:Connect(function()
			choose(one)
			jump(target)
		end)
		return one
	end
	farmTab = tabButton(90, "Farm", farmHead, "Green")
	boostTab = tabButton(210, "Money", boostHead, "Orange")
	gemsTab = tabButton(330, "Gems", gemsHead, "Blue")
	Art.item("Barn", 3, farmTab, { Position = UDim2.fromOffset(18, 6), Size = UDim2.fromOffset(72, 72), ZIndex = 2 })
	doubleMoney(boostTab, 18, 6, 68)
	gemIcon(gemsTab, 24, 12, 60)
	choose(farmTab)
end

return Shop
