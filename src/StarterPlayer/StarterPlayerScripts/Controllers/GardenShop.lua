-- The shop of my own garden: over every thing that can be bought there is a button with its
-- price in gems. Clicked or tapped from the garden. The server does the buying and builds
-- the thing; the client only asks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(ReplicatedStorage.Shared.Art)
local Balance = require(ReplicatedStorage.Shared.Balance)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Fx = require(script.Parent.Fx)
local Sfx = require(script.Parent.Sfx)

local GardenShop = {}

local WHITE = Color3.new(1, 1, 1)
local GREEN = Color3.fromRGB(61, 201, 58)
local GREY = Color3.fromRGB(125, 135, 152)
local HIGH = 5 -- studs above the ground the button hangs

local player = Players.LocalPlayer
local onBuy
local folder, screen
local stands = {} -- [item id] = stand
local locks = {} -- [part number] = the board over a part that is not open yet
local shownPlot, before

local function make(class, props, parent)
	local instance = Instance.new(class)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function text(parent, y, height, value)
	local l = make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.05, y),
		Size = UDim2.fromScale(0.9, height), Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = WHITE,
		Text = value }, parent)
	make("UIStroke", { Color = Art.Ink, Thickness = 2.5 }, l)
	return l
end

local function anchor(name)
	return make("Part", { Name = name, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false,
		CastShadow = false, Transparency = 1, Size = Vector3.one }, folder)
end

-- the same size on the screen from near and far, or the nearest one covers half of it
local function board(name, wide, high, far)
	local at = anchor(name)
	local gui = make("BillboardGui", { Name = name, Adornee = at, Size = UDim2.fromOffset(wide, high), MaxDistance = far,
		LightInfluence = 0, AlwaysOnTop = true, Active = true, ResetOnSpawn = false, Enabled = false }, screen)
	return at, gui
end

local function stand(item)
	local at, gui = board(item.Id, 112, 52, 55)
	local button = make("TextButton", { Size = UDim2.fromScale(1, 1), Text = "", AutoButtonColor = true,
		BackgroundColor3 = GREY }, gui)
	make("UICorner", { CornerRadius = UDim.new(0.25, 0) }, button)
	make("UIStroke", { Color = Art.Ink, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
	local name = text(button, 0.04, 0.44, item.Name)
	local price = text(button, 0.5, 0.46, "")
	price.Position, price.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.45, 0.46)
	price.TextXAlignment = Enum.TextXAlignment.Left
	make("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.48, 0.48),
		Size = UDim2.fromScale(0.25, 0.5), Image = Art.Gem, ScaleType = Enum.ScaleType.Fit }, button)
	button.Activated:Connect(function()
		onBuy(item.Id)
	end)
	return { at = at, gui = gui, button = button, name = name, price = price, item = item }
end

local function spot(home, id)
	return home * (Layout.GardenSpots[id] + Vector3.new(0, HIGH, 0))
end

-- `walking` = I am in the lobby
function GardenShop.update(walking)
	local plot = player:GetAttribute("Plot")
	if not plot or plot < 1 then
		return
	end
	local gems = player:GetAttribute("Gems") or 0
	local owned = Rules.readGarden(player:GetAttribute("Garden"))
	local home = Layout.plot(plot)
	if plot ~= shownPlot then
		shownPlot = plot
		for id, one in stands do
			one.at.Position = spot(home, id)
		end
		for number, one in locks do
			one.at.Position = spot(home, Balance.Garden.Parts[number].Items[1].Id)
		end
	end
	for id, one in stands do
		local price = Rules.gardenPrice(owned, id)
		one.gui.Enabled = walking and price ~= nil
		if price then
			local level = owned[id] or 0
			one.name.Text = if level > 0 then `{one.item.Name} {level + 1}` else one.item.Name
			one.price.Text = tostring(price)
			one.button.BackgroundColor3 = if gems >= price then GREEN else GREY
		end
	end
	for number, one in locks do
		one.gui.Enabled = walking and not Rules.gardenOpen(owned, number)
	end
	-- a thing was just bought
	if before then
		for id, level in owned do
			if level > (before[id] or 0) then
				Sfx.play("Buy")
				Fx.confetti(spot(home, id), 24)
			end
		end
	end
	before = owned
end

-- onBuy(id) buys one level of a thing
function GardenShop.init(buy)
	onBuy = buy
	folder = make("Folder", { Name = "MyShop" }, workspace)
	screen = make("Folder", { Name = "GardenShop" }, player:WaitForChild("PlayerGui"))
	for number, part in Balance.Garden.Parts do
		for _, item in part.Items do
			stands[item.Id] = stand(item)
		end
		if number > 1 then
			local at, gui = board("Lock" .. number, 210, 64, 90)
			local back = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = GREY }, gui)
			make("UICorner", { CornerRadius = UDim.new(0.2, 0) }, back)
			text(back, 0.04, 0.46, `🔒 {part.Id}`)
			text(back, 0.52, 0.42, `buy {Balance.Garden.OpenAfter} {Balance.Garden.Parts[number - 1].Id} things first`)
			locks[number] = { at = at, gui = gui }
		end
	end
end

return GardenShop
