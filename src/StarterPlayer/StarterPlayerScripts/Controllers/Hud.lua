-- Money, the bar of the way, the big number beside the player, the signs and the card.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Shared.Rules)

local Hud = {}

local INK = Color3.fromRGB(29, 36, 51)
local SUN = Color3.fromRGB(255, 201, 40)
local GO = Color3.fromRGB(53, 183, 41)
local GREY = Color3.fromRGB(125, 135, 152)
local WHITE = Color3.new(1, 1, 1)

local player = Players.LocalPlayer
local gui, money, hint, bar, fill, best, percent, goldMark, power, powerBoard, card
local cardTitle, cardPay, cardSay, cardButton
local signs = {}
local pressed -- the connection of the card button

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
function Hud.power(root, value)
	if powerBoard.Adornee ~= root then
		powerBoard.Adornee = root
	end
	powerBoard.Enabled = root ~= nil
	power.Text = Rules.format(value)
end

local function times(value)
	return "x" .. string.format(if value < 10 then "%.1f" else "%.0f", value):gsub("%.0$", "")
end

local SIGNS = {
	Herd = { "HERD", function(level) return Rules.format(Rules.power(Rules.startHerd(level), 1)) end },
	Horns = { "HORNS", function(level) return times(Rules.effect("Horns", level)) end },
	Money = { "MONEY", function(level) return times(Rules.effect("Money", level)) end },
}

-- boards = { Herd = part, ... } of the player's lane; the text lives on this client only
function Hud.signs(boards, levels, cash)
	for kind, board in boards do
		local sign = signs[kind]
		if not sign or sign.gui.Adornee ~= board then
			if sign then
				sign.gui:Destroy()
			end
			local surface = make("SurfaceGui", {
				Name = kind .. "Sign", Adornee = board, Face = Enum.NormalId.Back, ResetOnSpawn = false,
				SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 0,
			}, player.PlayerGui)
			sign = {
				gui = surface,
				name = label({ Size = UDim2.fromScale(1, 0.3), Text = SIGNS[kind][1] }, surface, 4),
				change = label({ Position = UDim2.fromScale(0.04, 0.34), Size = UDim2.fromScale(0.92, 0.26) }, surface, 4),
				price = label({ Position = UDim2.fromScale(0.08, 0.66), Size = UDim2.fromScale(0.84, 0.3),
					BackgroundTransparency = 0 }, surface, 4),
			}
			round(sign.price, 20)
			signs[kind] = sign
		end
		local level = levels[kind]
		local price = Rules.price(kind, level)
		sign.change.Text = `{SIGNS[kind][2](level)} > {SIGNS[kind][2](level + 1)}`
		sign.price.Text = "$" .. Rules.format(price)
		sign.price.BackgroundColor3 = if cash >= price then GO else GREY
	end
end

function Hud.hideCard()
	if pressed then
		pressed:Disconnect()
		pressed = nil
	end
	card.Visible = false
end

function Hud.pressed(again)
	if pressed then
		pressed:Disconnect()
	end
	pressed = cardButton.Activated:Once(again)
end

-- info = { title, pay, say, button, win }; `again` runs on the one big button
function Hud.card(info, again)
	card.BackgroundColor3 = if info.win then Color3.fromRGB(255, 159, 28) else Color3.fromRGB(63, 127, 232)
	cardTitle.Text = info.title or ""
	cardPay.Text = info.pay
	cardSay.Text = info.say or ""
	cardButton.Text = info.button
	card.Visible = true
	Hud.pressed(again)
end

function Hud.init()
	gui = make("ScreenGui", { Name = "Hud", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	money = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), Size = UDim2.new(0, 220, 0, 40),
		TextColor3 = SUN, TextXAlignment = Enum.TextXAlignment.Right, Text = "$0" }, gui)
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

	powerBoard = make("BillboardGui", { Name = "Power", Size = UDim2.fromScale(6, 3), StudsOffset = Vector3.new(5, 0.5, 0),
		AlwaysOnTop = true, ResetOnSpawn = false, Enabled = false }, player.PlayerGui)
	power = label({ Size = UDim2.fromScale(1, 1) }, powerBoard, 3)

	card = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48),
		Size = UDim2.fromScale(0.86, 0.56), Visible = false }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(420, 380) }, card)
	round(card, 24, 5)
	cardTitle = label({ Position = UDim2.fromScale(0.05, 0.05), Size = UDim2.fromScale(0.9, 0.18), TextColor3 = SUN }, card, 3)
	cardPay = label({ Position = UDim2.fromScale(0.05, 0.26), Size = UDim2.fromScale(0.9, 0.24) }, card, 3)
	cardSay = label({ Position = UDim2.fromScale(0.08, 0.53), Size = UDim2.fromScale(0.84, 0.13) }, card)
	cardButton = make("TextButton", { Position = UDim2.fromScale(0.07, 0.72), Size = UDim2.fromScale(0.86, 0.22),
		BackgroundColor3 = GO, Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = WHITE, AutoButtonColor = true }, card)
	round(cardButton, 18, 5)
	make("UIPadding", { PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0) }, cardButton)
end

return Hud
