-- The table of the animals, on a board right of the START gate and in the window of the
-- Animals button: how strong one of each
-- kind is, and how strong it is with my horns. The quiet help is not in it, it stays unseen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(ReplicatedStorage.Shared.Art)
local Balance = require(ReplicatedStorage.Shared.Balance)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Hud = require(script.Parent.Hud)

local AnimalBook = {}

local WHITE = Color3.new(1, 1, 1)
local YELLOW = Color3.fromRGB(255, 232, 70)
local ROW = 62 -- from one row of the drawing to the next

local player = Players.LocalPlayer
local WIDE, HIGH = 640, 700 -- the drawing, Art.Board
local TALL = 1000 -- with its posts, that lift it over the head of the player in the lobby
local window, scale
local tables = {} -- the board in the lobby and the window: { yours = { [animal] = label }, horns = label }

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

function AnimalBook.isOpen()
	return window ~= nil and window.Visible
end

function AnimalBook.close()
	if window then
		window.Visible = false
	end
end

-- the numbers follow the horns I have
function AnimalBook.update()
	local level = player:GetAttribute("Horns") or 0
	for _, one in tables do
		one.horns.Text = `YOUR HORNS x{(string.format("%.1f", Rules.effect("Horns", level)):gsub("%.0$", ""))}`
		for animal, label in one.yours do
			label.Text = Rules.animalPower(animal, level)
		end
	end
end

function AnimalBook.open()
	if not Hud.canLook() then
		return
	end
	Hud.closeOffer() -- one window at a time
	local size = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min((size.X - 24) / WIDE, (size.Y - 40) / HIGH), 0.3, 0.9)
	window.Visible = true
	AnimalBook.update()
end

-- the words on the drawn stand, one animal in every painted row
-- `high` = how much of the drawing is shown: the window leaves the posts away
local function draw(back, high)
	local cut = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(WIDE, high), ClipsDescendants = true,
		ZIndex = 0 }, back)
	make("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(WIDE, TALL), Image = Art.Board }, cut)
	local yours = {}
	text(back, 150, 20, 340, 68, "ANIMALS", WHITE, 5)
	text(back, 320, 166, 110, 34, "BASE", WHITE, 3.5)
	text(back, 424, 166, 140, 34, "YOURS", YELLOW, 3.5)
	for i, animal in Balance.Order do
		local y = 204 + (i - 1) * ROW
		local picture = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(92, y),
			Size = UDim2.fromOffset(56, 56) }, back)
		Art.picture(animal, picture)
		text(back, 164, y + 11, 156, 34, string.upper(animal), WHITE, 3.5)
		text(back, 326, y + 8, 98, 40, Rules.format(Balance.Power[animal]), WHITE, 4)
		yours[animal] = text(back, 428, y + 7, 132, 42, "", YELLOW, 4)
	end
	table.insert(tables, { yours = yours, horns = text(back, 174, 642, 292, 36, "", WHITE, 3.5) })
end

-- the stand right of the START gate, across the road from the upgrade stands
local function board()
	local wide = 11.5 -- studs in the world
	local high = wide * TALL / WIDE
	local folder = make("Folder", { Name = "MyBoard" }, workspace)
	-- the part only carries the drawing and stops the walker
	local part = make("Part", { Name = "Animals", Anchored = true, Size = Vector3.new(wide, high, 0.2),
		Position = Layout.AnimalBoard + Vector3.new(0, high / 2, 0), Transparency = 1 }, folder)
	local gui = make("SurfaceGui", { Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = WIDE / wide, LightInfluence = 0, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, part)
	draw(make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui), TALL)
end

function AnimalBook.init()
	local gui = make("ScreenGui", { Name = "Animals", ResetOnSpawn = false, DisplayOrder = 10,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	window = make("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDE, HIGH), BackgroundTransparency = 1, Visible = false, Active = true }, gui)
	scale = make("UIScale", {}, window)
	draw(window, HIGH)
	local close = Hud.card("TextButton", { Position = UDim2.fromOffset(566, 0), Size = UDim2.fromOffset(74, 68), ZIndex = 2 },
		window, "Win", 18)
	text(close, 12, 9, 50, 50, "X")
	close.Activated:Connect(AnimalBook.close)
	board()
	AnimalBook.update()
end

return AnimalBook
