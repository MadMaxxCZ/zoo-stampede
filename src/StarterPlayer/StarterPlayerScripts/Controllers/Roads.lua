-- The choice of the road: a row of big cards that slides to the sides (arrows, finger,
-- wheel). A known road can be played, the next one is greyed, the further ones are only a
-- dark shape. Roads are not bought: a win opens them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Art = require(ReplicatedStorage.Shared.Art)
local Balance = require(ReplicatedStorage.Shared.Balance)
local Rules = require(ReplicatedStorage.Shared.Rules)

local Roads = {}

local CARD, HIGH, GAP = 180, 318, 28
local WIDE, TALL = 680, 410 -- the window; narrower on an upright phone
local SHAPE, GREY = Color3.fromRGB(29, 36, 51), Color3.fromRGB(135, 142, 165)

-- "x2.6", "x56", "x1.2K": how much more than the first road it pays
local function times(level)
	local value = Rules.trackFor(level).Pay / Balance.Tracks[1].Pay
	if value >= 9.95 then
		return "x" .. Rules.format(math.round(value))
	end
	return "x" .. (string.format("%.1f", value):gsub("%.0$", ""))
end

-- kit = the helpers of the Hud: make, label, card, button, colours;
-- choose(number) and close() = what the buttons do
function Roads.new(gui, kit, choose, close)
	local make, label, card, button = kit.make, kit.label, kit.card, kit.button
	local count = #Balance.Tracks
	local frontier, picked, chosen = 1, 0, 1
	local cards = {}

	local panel = card("Frame", { Name = "Roads", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48),
		Size = UDim2.fromOffset(WIDE, TALL), Visible = false, Active = true, ZIndex = 5 }, gui, "Window", 24)
	local scale = make("UIScale", {}, panel)
	label({ Position = UDim2.fromOffset(60, 10), Size = UDim2.new(1, -120, 0, 44), Text = "CHOOSE A ROAD" }, panel, 3.5)
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(44, 40) },
		panel, "Win", "X", close)

	local list = make("ScrollingFrame", { Position = UDim2.fromOffset(44, 66), Size = UDim2.new(1, -88, 0, HIGH + 20),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.X,
		CanvasSize = UDim2.fromOffset(count * (CARD + GAP) - GAP + 12, 0), ScrollBarThickness = 8,
		ScrollBarImageColor3 = Color3.new(1, 1, 1), Selectable = false }, panel)

	local function pill(parent, y, high)
		local frame = make("Frame", { Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, high),
			BackgroundColor3 = SHAPE, BackgroundTransparency = 0.3 }, parent)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, frame)
		return label({ Position = UDim2.fromOffset(6, 2), Size = UDim2.new(1, -12, 1, -4) }, frame, 2)
	end

	for number in Balance.Tracks do
		local x = 6 + (number - 1) * (CARD + GAP)
		local frame = card("Frame", { Name = Balance.Tracks[number].Id, Position = UDim2.fromOffset(x, 6),
			Size = UDim2.fromOffset(CARD, HIGH) }, list, "Window", 18)
		local name = label({ Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 32) }, frame, 3)
		local order = pill(frame, 44, 22)
		order.TextColor3 = Color3.fromRGB(255, 214, 50)
		-- the pictures stand in Art.Roads in cells of 256, four in a row
		local picture = make("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 68),
			Size = UDim2.fromOffset(168, 168), Image = Art.Roads, ImageRectSize = Vector2.new(252, 252),
			ImageRectOffset = Vector2.new((number - 1) % 4 * 256 + 2, (number - 1) // 4 * 256 + 2) }, frame)
		local pays = pill(frame, 234, 26)
		local play, caption = button({ Position = UDim2.fromOffset(12, 264), Size = UDim2.new(1, -24, 0, 46) },
			frame, "Green", "PLAY", function()
				if Rules.road(frontier, number) then
					choose(number)
				end
			end)
		cards[number] = { frame = frame, name = name, order = order, picture = picture, pays = pays, play = play,
			caption = caption }
		if number < count then
			label({ Position = UDim2.fromOffset(x + CARD + 4, 150), Size = UDim2.fromOffset(GAP - 8, 30), Text = ">" }, list)
		end
	end

	local function offsetOf(number)
		local one = cards[number].frame
		local middle = one.AbsolutePosition.X - list.AbsolutePosition.X + list.CanvasPosition.X + one.AbsoluteSize.X / 2
		local most = math.max(0, list.AbsoluteCanvasSize.X - list.AbsoluteWindowSize.X)
		return Vector2.new(math.clamp(middle - list.AbsoluteWindowSize.X / 2, 0, most), 0)
	end

	-- an arrow moves by one card
	local function slide(by)
		local one = (CARD + GAP) * scale.Scale
		local most = math.max(0, list.AbsoluteCanvasSize.X - list.AbsoluteWindowSize.X)
		local goal = Vector2.new(math.clamp(list.CanvasPosition.X + by * one, 0, most), 0)
		TweenService:Create(list, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { CanvasPosition = goal }):Play()
	end
	for side, caption in { [-1] = "◀", [1] = "▶" } do
		button({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(if side < 0 then 0 else 1, -side * 26, 0, 225),
			Size = UDim2.fromOffset(40, 56), ZIndex = 3 }, panel, "Window", caption, function()
			slide(side)
		end)
	end

	-- it opens on the road he is on
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible then
			task.defer(function()
				list.CanvasPosition = offsetOf(chosen)
			end)
		end
	end)

	local roads = { panel = panel }

	function roads.draw(atLevel, road)
		frontier, picked = atLevel, road
		local reached = (Rules.split(frontier))
		chosen = if picked == 0 then reached else picked
		for number, one in cards do
			local level = Rules.road(frontier, number)
			local nextOne = not level and number == reached + 1
			local hidden = not level and not nextOne
			one.frame.Paint.Color = kit.colours(if not level then "Locked" elseif number == chosen then "Win" else "Window")
			one.name.Text = if hidden then "???" else Rules.trackName(level or number)
			one.order.Text = `{number} of {count}`
			one.order.Parent.Visible = not hidden
			one.picture.ImageColor3 = if level then Color3.new(1, 1, 1) elseif nextOne then GREY else Color3.new(0, 0, 0)
			one.pays.Text = if hidden then "???" else `Pays <font color="#96ff5a">{times(level or number)}</font>`
			one.pays.RichText = true
			one.play.Paint.Color = kit.colours(if level then "Green" else "Locked")
			one.caption.Text = if level then "PLAY" elseif nextOne then "After that" else "Later"
		end
	end

	-- `view` = the size of the screen
	function roads.rescale(view)
		local s = math.clamp(math.min((view.X - 24) / 440, (view.Y - 70) / (TALL + 20)), 0.45, 1.15)
		scale.Scale = s
		panel.Size = UDim2.fromOffset(math.min(WIDE, (view.X - 24) / s), TALL)
	end

	return roads
end

return Roads
