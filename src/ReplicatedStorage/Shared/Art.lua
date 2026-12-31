-- The drawings of the web trial (docs/zkouska/index.html) in one picture, assets/ui/atlas.png:
-- cells of 256 px, four in a row. Everything in the game that is drawn comes from here.
local Art = {}

Art.Atlas = "rbxassetid://105600781686679"
-- the same cells with the other leg forward (assets/ui/atlas_step.png)
Art.AtlasStep = "rbxassetid://116798145744930"
-- the animals seen from behind, for running away from the player (atlas_back*.png)
Art.AtlasBack = "rbxassetid://79448856397954"
Art.AtlasBackStep = "rbxassetid://100043062420101"
Art.Ink = Color3.fromRGB(29, 36, 51)
local CELL = 256
-- a few drawings touch the edge of their cell and would show as a line in the next one
local INSET = 4
Art.Crop = CELL - 2 * INSET

-- the money bag on the upgrade card, a picture of its own (assets/ui/money.png, tools/money.html)
Art.Money = "rbxassetid://76906649667680"

local INDEX = {
	Hen = 0, Goat = 1, Cow = 2, Rhino = 3, Elephant = 4,
	HenGold = 5, GoatGold = 6, CowGold = 7, RhinoGold = 8, ElephantGold = 9,
	Kid = 10, Tree = 11, Cloud = 12,
}

-- side of the square drawing in studs; the drawing itself fills only a part of it
Art.Size = { Hen = 4.2, Goat = 5.4, Cow = 7.5, Rhino = 10, Elephant = 12.6, Kid = 6.2 }

-- how high above the ground the middle of the square is, so that the feet touch it
Art.Feet = 0.43

-- the drawings of the gardens (assets/ui/garden.png, tools/garden.html): x, y, wide, high
Art.GardenAtlas = "rbxassetid://90078042972930"
local GARDEN = {
	Barn = { 0, 0, 512, 512 }, Pond = { 512, 0, 512, 512 }, Fence = { 0, 512, 512, 256 },
	Gate = { 512, 512, 512, 320 }, Hay = { 0, 768, 256, 256 }, Bush = { 256, 768, 256, 256 },
	Flowers = { 512, 832, 256, 192 },
}

function Art.garden(key, parent, props)
	local rect = GARDEN[key]
	local image = Instance.new("ImageLabel")
	image.Name = "Picture"
	image.BackgroundTransparency = 1
	image.Image = Art.GardenAtlas
	image.ImageRectOffset = Vector2.new(rect[1], rect[2])
	image.ImageRectSize = Vector2.new(rect[3], rect[4])
	image.Size = UDim2.fromScale(1, 1)
	for name, value in props or {} do
		image[name] = value
	end
	image.Parent = parent
	return image
end

-- the drawing for a screen or a billboard
function Art.picture(key, parent, props)
	local index = INDEX[key]
	local image = Instance.new("ImageLabel")
	image.Name = "Picture"
	image.BackgroundTransparency = 1
	image.Image = Art.Atlas
	image.ImageRectOffset = Vector2.new(index % 4, math.floor(index / 4)) * CELL + Vector2.new(INSET, INSET)
	image.ImageRectSize = Vector2.new(Art.Crop, Art.Crop)
	image.ScaleType = Enum.ScaleType.Fit
	image.Size = UDim2.fromScale(1, 1)
	for name, value in props or {} do
		image[name] = value
	end
	image.Parent = parent
	return image
end

-- A flat drawing standing in the world and always facing the camera. `shadow` puts a soft
-- oval under the feet, `toward` moves it to the camera so the road does not cut it.
function Art.sprite(key, size, shadow, toward)
	local part = Instance.new("Part")
	part.Name = key
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(size * 0.7, size * Art.Feet * 2, 0.2)
	local board = Instance.new("BillboardGui")
	board.Name = "Art"
	board.Size = UDim2.fromScale(size, size)
	board.StudsOffset = Vector3.new(0, 0, toward or 0)
	board.LightInfluence = 0
	board.MaxDistance = 800
	board.ClipsDescendants = false
	board.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	if shadow then
		local oval = Instance.new("Frame")
		oval.Name = "Shadow"
		oval.AnchorPoint = Vector2.new(0.5, 0.5)
		oval.Position = UDim2.fromScale(0.5, 0.93)
		oval.Size = UDim2.fromScale(0.72, 0.16)
		oval.BackgroundColor3 = Art.Ink
		oval.BackgroundTransparency = 0.78
		oval.BorderSizePixel = 0
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = oval
		oval.Parent = board
	end
	Art.picture(key, board, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 2 })
	board.Parent = part
	return part
end

return Art
