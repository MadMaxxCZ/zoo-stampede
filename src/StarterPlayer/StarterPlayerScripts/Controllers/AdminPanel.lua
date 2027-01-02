-- forge: AdminPanel 0.1.0
-- Admin skeleton (forge), the same in every game: the ADMIN button and its window. A red
-- header (drag it to move the window), sections in a rail, chips of the players (full admin), coloured cards and the answer
-- of the server at the bottom. What is in it comes from Shared/AdminMenu; the server checks
-- every command again. Shown only to who has the attribute AdminRole.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local AdminMenu = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AdminMenu"))

local WIDTH, HEIGHT = 680, 440
local CONFIRM = 4 -- seconds to tap a dangerous button again
local FONT = Enum.Font.FredokaOne

local rgb = Color3.fromRGB
local INK, WHITE = rgb(29, 36, 51), Color3.new(1, 1, 1)
local PAINT = {
	Red = rgb(232, 62, 72), Blue = rgb(52, 132, 240), Green = rgb(62, 190, 70), Yellow = rgb(240, 166, 28),
	Teal = rgb(24, 172, 178), Purple = rgb(150, 96, 226), Orange = rgb(240, 124, 40), Grey = rgb(120, 130, 150),
}

local AdminPanel = {}

local player = Players.LocalPlayer
local remote, gui, opener, window, rail, chips, page, answer
local section = AdminMenu.Sections[1].Key
local chosen = {} -- [choice] = value
local target = player.UserId
local reply -- the last answer of the server
local busy = false
local armed -- { button, text, at }

local function make(class, props, parent)
	local instance = Instance.new(class)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function outline(parent, thickness, mode)
	return make("UIStroke", { Color = INK, Thickness = thickness, ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Contextual }, parent)
end

local function rounded(parent, radius, thickness)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
	if thickness then
		outline(parent, thickness, Enum.ApplyStrokeMode.Border)
	end
end

local function text(props, parent, size)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font, props.TextSize = FONT, size
	props.TextColor3 = props.TextColor3 or WHITE
	local label = make("TextLabel", props, parent)
	outline(label, 1.5)
	return label
end

local function button(parent, width, caption, colour, activated)
	local one = make("TextButton", { Size = UDim2.fromOffset(width, 38), BackgroundColor3 = colour, Text = caption,
		Font = FONT, TextSize = 17, TextColor3 = WHITE, TextWrapped = true, AutoButtonColor = true,
		LayoutOrder = #parent:GetChildren() }, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, one)
	outline(one, 1.5)
	outline(one, 2.5, Enum.ApplyStrokeMode.Border)
	one.Activated:Connect(activated)
	return one
end

local function list(parent, direction, gap, wraps)
	make("UIListLayout", { FillDirection = direction, Padding = UDim.new(0, gap), Wraps = wraps or false,
		SortOrder = Enum.SortOrder.LayoutOrder }, parent)
end

local function clear(frame)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local render

local function send(command, args)
	if busy then
		return
	end
	busy = true
	local asked = target
	local ok, result = pcall(remote.InvokeServer, remote, command, asked, args)
	busy = false
	if ok and result then
		reply = result
		render()
		if target ~= asked then -- another player was picked while the server answered
			send("look")
		end
	end
end

-- a button of a card; a dangerous one, and any on another player, wants a second tap
local function act(parent, width, spec, colour)
	local one
	one = button(parent, width, spec[1], colour, function()
		local command = spec[2]
		local args = {}
		for i = 3, #spec do
			local value = spec[i]
			if type(value) == "string" and string.sub(value, 1, 1) == "$" then
				value = chosen[string.sub(value, 2)]
			end
			table.insert(args, value)
		end
		if AdminMenu.Commands[command].Confirm or spec.Confirm or target ~= player.UserId then
			if not armed or armed.button ~= one or os.clock() - armed.at > CONFIRM then
				local mine = { button = one, text = one.Text, at = os.clock() }
				armed = mine
				one.Text = "Tap again!"
				task.delay(CONFIRM, function()
					if armed == mine and one.Parent then
						one.Text, armed = mine.text, nil
					end
				end)
				return
			end
			armed = nil
			one.Text = spec[1]
		end
		send(command, args)
	end)
end

local function row(parent)
	local frame = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, LayoutOrder = #parent:GetChildren() }, parent)
	list(frame, Enum.FillDirection.Horizontal, 8, true)
	return frame
end

local function line(parent, value, size, colour)
	text({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, Text = value,
		TextColor3 = colour, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = #parent:GetChildren() }, parent, size)
end

local function card(spec, colour)
	local frame = make("Frame", { Size = UDim2.new(1, -12, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = colour, LayoutOrder = #page:GetChildren() }, page)
	rounded(frame, 14, 3)
	make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 8) }, frame)
	list(frame, Enum.FillDirection.Vertical, 8)
	line(frame, spec.Title, 22)
	-- never the numbers of one player over buttons that would go to another
	if spec.State and reply and reply.target == target and reply.state[spec.State] then
		line(frame, reply.state[spec.State], 17, rgb(255, 240, 150))
	end
	if spec.Note then
		line(frame, spec.Note, 14)
	end
	for _, entries in spec.Rows do
		local frameRow = row(frame)
		if entries.Choice then
			local key = entries.Choice
			chosen[key] = chosen[key] or entries.Options[1][2]
			for _, option in entries.Options do
				button(frameRow, 64, option[1], if chosen[key] == option[2] then PAINT.Orange else PAINT.Grey, function()
					chosen[key] = option[2]
					render()
				end)
			end
		else
			-- the buttons of a row share the width, but none is wider than 170
			local width = math.min(170, (500 - 8 * (#entries - 1)) // math.max(3, #entries))
			for _, entry in entries do
				act(frameRow, width, entry, if entry.Color then PAINT[entry.Color] else INK:Lerp(colour, 0.35))
			end
		end
	end
end

function render()
	local scrolled = page.CanvasPosition
	armed = nil
	clear(rail)
	clear(chips)
	clear(page)
	local colour
	for _, one in AdminMenu.Sections do
		local here = one.Key == section
		if here then
			colour = PAINT[one.Color]
		end
		button(rail, 112, one.Key, if here then PAINT[one.Color] else PAINT.Grey, function()
			section = one.Key
			page.CanvasPosition = Vector2.zero
			render()
		end)
	end
	local others = reply and reply.players or {}
	local found = false
	for _, other in others do
		found = found or other.userId == target
		button(chips, 112, if other.userId == player.UserId then "Me" else other.name,
			if other.userId == target then PAINT.Orange else PAINT.Grey, function()
				target = other.userId
				render()
				send("look")
			end)
	end
	-- one who has left stays picked (nothing reaches anybody) until another chip is tapped
	local gone = #others > 0 and not found
	chips.Visible = #others > 1 or gone
	page.Position = UDim2.fromOffset(134, if chips.Visible then 102 else 56)
	page.Size = UDim2.new(1, -140, 1, if chips.Visible then -142 else -96)
	for _, spec in AdminMenu.Cards do
		if spec.Section == section then
			card(spec, colour)
		end
	end
	page.CanvasPosition = scrolled
	answer.Text = reply and reply.message or ""
	answer.TextColor3 = if reply and not reply.ok then rgb(255, 160, 150) else rgb(160, 255, 150)
end

local function build()
	gui = make("ScreenGui", { Name = "Admin", ResetOnSpawn = false, DisplayOrder = 20,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	opener = button(gui, 86, "ADMIN", PAINT.Red, function()
		window.Visible = not window.Visible
		if window.Visible then
			render()
			send("look")
		end
	end)
	opener.Name = "Open"
	-- top left, just under the buttons of Roblox
	opener.Position = UDim2.fromOffset(10, 4)

	window = make("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDTH, HEIGHT), BackgroundColor3 = rgb(110, 196, 255), Visible = false, Active = true }, gui)
	rounded(window, 18, 5)
	local header = make("Frame", { Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = PAINT.Red }, window)
	rounded(header, 18, 3)
	text({ Size = UDim2.new(1, -120, 1, 0), Position = UDim2.fromOffset(60, 0), Text = "ADMIN PANEL" }, header, 28)
	local close = button(header, 44, "X", PAINT.Orange, function()
		window.Visible = false
	end)
	close.AnchorPoint, close.Position = Vector2.new(1, 0.5), UDim2.new(1, -8, 0.5, 0)

	-- the header moves the window, so that it need not be closed to see what happens
	local grabbed, from
	header.Active = true
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			grabbed, from = input, window.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if grabbed and (input == grabbed or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local moved = input.Position - grabbed.Position
			window.Position = from + UDim2.fromOffset(moved.X, moved.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == grabbed then
			grabbed = nil
		end
	end)

	rail = make("Frame", { Position = UDim2.fromOffset(10, 56), Size = UDim2.new(0, 112, 1, -96), BackgroundTransparency = 1 }, window)
	list(rail, Enum.FillDirection.Vertical, 8)
	chips = make("ScrollingFrame", { Position = UDim2.fromOffset(134, 56), Size = UDim2.new(1, -144, 0, 42),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.X }, window)
	list(chips, Enum.FillDirection.Horizontal, 8)
	make("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 3) }, chips)
	page = make("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y }, window)
	list(page, Enum.FillDirection.Vertical, 12)
	make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingBottom = UDim.new(0, 6) }, page)
	answer = text({ Position = UDim2.new(0, 10, 1, -34), Size = UDim2.new(1, -20, 0, 28), BackgroundColor3 = INK,
		BackgroundTransparency = 0.3, Text = "" }, window, 17)
	rounded(answer, 12)

	local scale = make("UIScale", {}, window)
	local function fit()
		local view = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.clamp(math.min((view.X - 16) / WIDTH, (view.Y - 16) / HEIGHT), 0.4, 1.15)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

-- `free` = the game lets the panel be used now (not in the middle of a run)
function AdminPanel.update(free)
	if gui then
		gui.Enabled = free and player:GetAttribute("AdminRole") ~= nil
	end
end

function AdminPanel.init()
	remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Admin")
	build()
end

return AdminPanel
