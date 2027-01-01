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
local WOOD = rgb(196, 126, 62)
local RAYS = "rbxassetid://128297489846041"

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

local function label(parent, y, height, text, color)
	local l = make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.05, y),
		Size = UDim2.fromScale(0.9, height), Font = Enum.Font.FredokaOne, TextScaled = true,
		TextColor3 = color or WHITE, Text = text, ZIndex = 3 }, parent)
	make("UIStroke", { Color = Art.Ink, Thickness = 4 }, l)
	return l
end

local function round(parent, radius, stroke)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
	make("UIStroke", { Color = Art.Ink, Thickness = stroke, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
end

local function face(board, upgrade)
	local gui = make("SurfaceGui", { Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 40, LightInfluence = 0 }, board)
	local back = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true }, gui)
	round(back, 26, 8)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(upgrade.light, upgrade.dark) }, back)
	make("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromOffset(620, 620), Image = RAYS, ImageTransparency = 0.45 }, back)
	label(back, 0.02, 0.15, upgrade.title, YELLOW)
	local props = { BackgroundTransparency = 1, Position = UDim2.fromScale(0.06, 0.16), Size = UDim2.fromScale(0.88, 0.34),
		ZIndex = 2 }
	if upgrade.animal then
		Art.picture(upgrade.animal, back, props)
	else
		props.Image, props.ScaleType = upgrade.picture, Enum.ScaleType.Fit
		make("ImageLabel", props, back)
	end
	local level = label(back, 0.49, 0.08, "")
	local change = label(back, 0.575, 0.22, "", YELLOW)
	local button = make("Frame", { Position = UDim2.fromScale(0.05, 0.81), Size = UDim2.fromScale(0.9, 0.16),
		BackgroundColor3 = WHITE, ZIndex = 2 }, back)
	round(button, 20, 6)
	local price = label(button, 0.08, 0.84, "")
	return change, price, button, level
end

-- walk up and press E, or click / tap the stand from anywhere
local function build(upgrade, onBuy)
	local at = Layout.Signs[upgrade.kind]
	part(Vector3.new(8.3, 12.8, 0.6), at + Vector3.new(0, 7.2, -0.5), Art.Ink)
	local board = part(Vector3.new(7.5, 12, 0.8), at + Vector3.new(0, 7.2, 0), upgrade.dark, upgrade.kind)
	for _, x in { -4.1, 4.1 } do
		part(Vector3.new(0.9, 14.6, 1.4), at + Vector3.new(x, 7.3, -0.2), WOOD)
		part(Vector3.new(1.4, 1.4, 1.8), at + Vector3.new(x, 15, -0.2), YELLOW).Shape = Enum.PartType.Ball
	end
	part(Vector3.new(9.4, 1.1, 2), at + Vector3.new(0, 14, -0.1), WOOD)
	part(Vector3.new(8.8, 0.8, 4.5), at + Vector3.new(0, 0.4, 1), rgb(216, 222, 232))
	local pad = part(Vector3.new(7, 0.2, 3.4), at + Vector3.new(0, 0.9, 1.4), YELLOW)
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
