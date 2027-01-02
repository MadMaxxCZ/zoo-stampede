-- The three upgrade stands of the lobby, built on this client because every player has his
-- own prices. One that can be paid glows, carries a jumping arrow and pops when bought.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Art = require(ReplicatedStorage.Shared.Art)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Fx = require(script.Parent.Fx)

local Signs = {}

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local YELLOW = rgb(255, 232, 70)

local folder
local signs = {} -- [kind] = { board, change, price, button, level, arrow, pad, upgrade }

local function times(value)
	return "x" .. (string.format("%.1f", value):gsub("%.0$", ""))
end

local function herdPower(herdLevel, hornsLevel, stuck)
	return Rules.formatPower(Rules.power(Rules.startHerd(herdLevel), Rules.strength(hornsLevel, stuck)))
end

local UPGRADES = {
	{ kind = "Herd", title = "HERD", animal = "Hen", light = rgb(140, 242, 90), dark = rgb(30, 138, 42),
		change = function(levels, stuck)
			return `POWER\n{herdPower(levels.Herd, levels.Horns, stuck)} → {herdPower(levels.Herd + 1, levels.Horns, stuck)}`
		end },
	{ kind = "Horns", title = "HORNS", animal = "Rhino", light = rgb(255, 143, 107), dark = rgb(168, 27, 43),
		change = function(levels)
			return `HIT\n{times(Rules.effect("Horns", levels.Horns))} → {times(Rules.effect("Horns", levels.Horns + 1))}`
		end },
	{ kind = "Money", title = "MONEY", picture = Art.Money, light = rgb(199, 125, 255), dark = rgb(75, 27, 168),
		change = function(levels)
			return `CASH\n{times(Rules.effect("Money", levels.Money))} → {times(Rules.effect("Money", levels.Money + 1))}`
		end },
}

local function make(class, props, parent)
	local instance = Instance.new(class)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function part(size, at, color, name)
	return make("Part", { Name = name or "Part", Anchored = true, CanCollide = false, CanTouch = false, CastShadow = false,
		Size = size, Position = at, Color = color, Material = Enum.Material.SmoothPlastic }, folder)
end

local function label(parent, y, height, text, color, ink)
	local l = make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.05, y),
		Size = UDim2.fromScale(0.9, height), Font = Enum.Font.FredokaOne, TextScaled = true,
		TextColor3 = color or WHITE, Text = text, ZIndex = 3 }, parent)
	make("UIStroke", { Color = Art.Ink, Thickness = ink or 4 }, l)
	return l
end

local function round(parent, radius, stroke)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
	make("UIStroke", { Color = Art.Ink, Thickness = stroke, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
end

-- the stand is a drawing (Art.lobby), this writes on it; the window on the screen (Hud)
-- draws the same one, k = how big beside the stand in the lobby
function Signs.draw(back, upgrade, k)
	Art.lobby(upgrade.kind, back)
	label(back, 0.022, 0.115, upgrade.title, nil, 4 * k)
	local props = { BackgroundTransparency = 1, Position = UDim2.fromScale(0.16, 0.275), Size = UDim2.fromScale(0.68, 0.29),
		ZIndex = 2 }
	if upgrade.animal then
		Art.picture(upgrade.animal, back, props)
	else
		props.Image, props.ScaleType = upgrade.picture, Enum.ScaleType.Fit
		make("ImageLabel", props, back)
	end
	local level = label(back, 0.575, 0.065, "", nil, 4 * k)
	local change = label(back, 0.65, 0.155, "", YELLOW, 4 * k)
	local button = make("Frame", { Position = UDim2.fromScale(0.15, 0.815), Size = UDim2.fromScale(0.7, 0.11),
		BackgroundColor3 = WHITE, ZIndex = 2 }, back)
	round(button, 26 * k, 6 * k)
	local price = label(button, 0.08, 0.84, "", nil, 4 * k)
	return change, price, button, level
end

local function face(board, upgrade)
	local gui = make("SurfaceGui", { Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 43, LightInfluence = 0, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, board)
	local back = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	return Signs.draw(back, upgrade, 1)
end

-- the window on the screen offers the same three (Hud)
Signs.Upgrades = UPGRADES

-- walk up and press E, or click / tap the stand from anywhere
local function build(upgrade, onBuy)
	local at = Layout.Signs[upgrade.kind]
	-- the part only carries the drawing and takes the clicks
	local board = part(Vector3.new(7.97, 12, 0.2), at + Vector3.new(0, 6, 0), upgrade.dark, upgrade.kind)
	board.Transparency = 1
	local pad = part(Vector3.new(6, 0.2, 2.6), at + Vector3.new(0, 0.3, 1.6), YELLOW)
	pad.Material = Enum.Material.Neon

	local arrow = make("BillboardGui", { Size = UDim2.fromScale(7, 3.4), StudsOffsetWorldSpace = Vector3.new(0, 10, 0),
		MaxDistance = 200, Enabled = false }, board)
	local word = label(arrow, 0, 1, "UPGRADE!\n▼", rgb(156, 240, 79))
	TweenService:Create(word, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = UDim2.fromScale(0.05, -0.22) }):Play()

	local click = make("ClickDetector", { MaxActivationDistance = 250 }, board)
	click.MouseClick:Connect(function()
		onBuy(upgrade.kind)
	end)
	local prompt = make("ProximityPrompt", { ActionText = "Upgrade", ObjectText = upgrade.title, MaxActivationDistance = 9,
		RequiresLineOfSight = false }, board)
	prompt.Triggered:Connect(function()
		onBuy(upgrade.kind)
	end)

	local change, price, button, level = face(board, upgrade)
	signs[upgrade.kind] = { board = board, change = change, price = price, button = button, level = level,
		arrow = arrow, pad = pad, upgrade = upgrade }
end

local function pop(sign)
	local rest = sign.board:GetAttribute("Rest") or sign.board.Size
	sign.board:SetAttribute("Rest", rest)
	sign.board.Size = rest * 1.18
	TweenService:Create(sign.board, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = rest }):Play()
	Fx.confetti(sign.board.Position + Vector3.new(0, 6, 2), 24)
end

function Signs.update(levels, cash, stuck)
	for kind, sign in signs do
		local price = Rules.price(kind, levels[kind])
		local enough = cash >= price
		if sign.shown and levels[kind] > sign.shown then
			pop(sign)
		end
		sign.shown = levels[kind]
		sign.level.Text = "LEVEL " .. levels[kind] + 1
		sign.change.Text = sign.upgrade.change(levels, stuck)
		sign.price.Text = if enough then `BUY ${Rules.format(price)}` else `${Rules.format(price)}`
		sign.button.BackgroundColor3 = if enough then rgb(61, 201, 58) else rgb(125, 135, 152)
		sign.arrow.Enabled = enough
		sign.pad.Transparency = if enough then 0 else 1
	end
end

-- onBuy(kind) buys one level
function Signs.init(onBuy)
	folder = make("Folder", { Name = "MySigns" }, workspace)
	for _, upgrade in UPGRADES do
		build(upgrade, onBuy)
	end
end

return Signs
