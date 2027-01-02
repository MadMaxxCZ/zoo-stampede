-- The drawings of the web trial (docs/zkouska/index.html) in one picture, assets/ui/atlas.png:
-- cells of 256 px, four in a row. Everything in the game that is drawn comes from here.
local Art = {}

Art.Atlas = "rbxassetid://122971517695909"
-- the same cells with the other leg forward (assets/ui/atlas_step.png)
Art.AtlasStep = "rbxassetid://114248443280047"
-- the animals seen from behind, for running away from the player (atlas_back*.png)
Art.AtlasBack = "rbxassetid://80542683075577"
Art.AtlasBackStep = "rbxassetid://88467299066988"
Art.Ink = Color3.fromRGB(29, 36, 51)
local CELL = 256
-- a few drawings touch the edge of their cell and would show as a line in the next one
local INSET = 4
Art.Crop = CELL - 2 * INSET

-- the money bag on the upgrade card, a picture of its own (assets/ui/money.png, tools/money.html)
Art.Money = "rbxassetid://115772959654632"

local INDEX = {
	Hen = 0, Goat = 1, Cow = 2, Rhino = 3, Elephant = 4,
	HenGold = 5, GoatGold = 6, CowGold = 7, RhinoGold = 8, ElephantGold = 9,
	Kid = 10, Tree = 11, Cloud = 12,
}

-- the golden animals of the other tracks (Balance.Pets), drawn in this order in a picture of
-- their own (assets/ui/pets*.png, tools/atlas.html?pets); the same four poses as above
local PETS = { "Monkey", "BabyRex", "Camel", "Octopus", "Penguin", "Puppy", "Alien" }
local SHEETS = {
	idle = Art.Atlas, step = Art.AtlasStep, back = Art.AtlasBack, backStep = Art.AtlasBackStep,
}
local PET_SHEETS = {
	idle = "rbxassetid://124108618683698", step = "rbxassetid://83760815045860",
	back = "rbxassetid://115099752584471", backStep = "rbxassetid://131066124330621",
}
local inPetSheet = {} -- [key in the drawings]
for i, pet in PETS do
	INDEX[pet .. "Gold"] = i - 1
	inPetSheet[pet .. "Gold"] = true
	inPetSheet[pet] = true
end
-- the lion and the tiger are in the same picture, the one of the herd has no cell left
for i, key in { "Lion", "Tiger", "LionGold", "TigerGold" } do
	INDEX[key] = #PETS + i - 1
	inPetSheet[key] = true
end

-- the picture an animal of `kind` is drawn from; `away` = seen from behind
function Art.atlas(kind, step, away)
	local sheets = if inPetSheet[kind] then PET_SHEETS else SHEETS
	return if away
		then (if step then sheets.backStep else sheets.back)
		else (if step then sheets.step else sheets.idle)
end

-- every picture with animals in it, to load before the first run
function Art.animalSheets()
	local list = {}
	for _, sheets in { SHEETS, PET_SHEETS } do
		for _, image in sheets do
			table.insert(list, image)
		end
	end
	return list
end

-- side of the square drawing in studs; the drawing itself fills only a part of it
Art.Size = { Hen = 4.2, Goat = 5.4, Cow = 7.5, Lion = 8, Tiger = 8.5, Rhino = 10, Elephant = 10, Kid = 6.2,
	Monkey = 6, BabyRex = 8.5, Camel = 9, Octopus = 8, Penguin = 7, Puppy = 6, Alien = 6 }

-- how high above the ground the middle of the square is, so that the feet touch it
Art.Feet = 0.43

-- the drawings of the gardens (assets/ui/garden.png, tools/garden.html): x, y, wide, high
Art.GardenAtlas = "rbxassetid://105005032682268"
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
	image.Image = Art.atlas(key, false, false)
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

-- a drawing cut out of a bigger picture: rect = { x, y, wide, high } in its pixels
local function cut(image, rect, parent, props)
	local label = Instance.new("ImageLabel")
	label.Name = "Picture"
	label.BackgroundTransparency = 1
	label.Image = image
	label.ImageRectOffset = Vector2.new(rect[1], rect[2])
	label.ImageRectSize = Vector2.new(rect[3], rect[4])
	label.Size = UDim2.fromScale(1, 1)
	for name, value in props or {} do
		label[name] = value
	end
	label.Parent = parent
	return label
end

Art.Gem = "rbxassetid://102024978865233"

-- the pictures of the roads on their cards (assets/ui/roads.png, tools/roads.html): cells of
-- 256 px, four in a row, in the order of Balance.Tracks
Art.Roads = "rbxassetid://138888847276873"


-- the board of the animals (assets/ui/board.png, tools/lobby.html?board)
Art.Board = "rbxassetid://88905382779675"
-- the strong arm beside the power of the herd (assets/ui/power.png, tools/lobby.html?arm)
Art.PowerArm = "rbxassetid://98023591884355"

-- the START arch and the three upgrade stands (assets/ui/lobby.png, tools/lobby.html)
Art.LobbyAtlas = "rbxassetid://82694215029366"
local LOBBY = {
	Arch = { 0, 0, 1024, 512 }, Herd = { 0, 512, 340, 512 }, Horns = { 340, 512, 340, 512 },
	Money = { 680, 512, 340, 512 },
}

function Art.lobby(key, parent, props)
	return cut(Art.LobbyAtlas, LOBBY[key], parent, props)
end

-- the things of the gardens, a picture for every level (assets/ui/items_*.png,
-- tools/items.html): cells of 256 px, four in a row, in this order
local ITEM_SHEETS = { "rbxassetid://70550864444569", "rbxassetid://94149584420023", "rbxassetid://124532439990750" }
local ITEMS = { "FlowerBed", "AppleTree", "HayPile", "Bench", "Lantern", "Swing", "BirdHouse", "Barn",
	"Pond", "DuckHouse", "Bridge", "Boat", "Lilies", "FrogRock", "Slide", "Fountain" }

-- the five wonders (assets/ui/items_4.png, tools/items.html?l=4), one picture each
local WONDER_SHEET = "rbxassetid://73210048046558"
local WONDERS = { "Rainbow", "Train", "Wheel", "Castle", "Statue" }

function Art.item(id, level, parent, props)
	local wonder = table.find(WONDERS, id)
	local index = (wonder or table.find(ITEMS, id)) - 1
	return cut(if wonder then WONDER_SHEET else ITEM_SHEETS[level], { index % 4 * CELL + 2, index // 4 * CELL + 2, CELL - 4, CELL - 4 }, parent, props)
end

-- the drawings beside the way (assets/ui/scenery_*.png, tools/scenery.html): four of 512 px
-- in each picture, feet 22 px above the bottom of their square
Art.SceneryAtlas = {
	Zoo = "rbxassetid://91090750708904",
	Town = "rbxassetid://111788079972026",
	Harbor = "rbxassetid://70383644842967",
	Beach = "rbxassetid://105831883621472",
	Jungle = "rbxassetid://137488271192325",
	Egypt = "rbxassetid://78677368007257",
	Dino = "rbxassetid://93275776724892",
	Moon = "rbxassetid://78796144029141",
	Ocean = "rbxassetid://121473118303603",
	Candy = "rbxassetid://99948097701708",
	Winter = "rbxassetid://133057873190256",
	-- the bosses at the end of every track (assets/ui/boss_*.png)
	Boss0 = "rbxassetid://106643994685909",
	Boss1 = "rbxassetid://81768734317580",
	Boss2 = "rbxassetid://95237774893753",
}
local SCENERY = {
	Giraffe = { "Zoo", 0 }, AppleTree = { "Zoo", 1 }, Kiosk = { "Zoo", 2 }, Shrub = { "Zoo", 3 },
	Shop = { "Town", 0 }, House = { "Town", 1 }, Cottage = { "Town", 2 }, Lamp = { "Town", 3 },
	Containers = { "Harbor", 0 }, Ship = { "Harbor", 1 }, Crane = { "Harbor", 2 }, Lighthouse = { "Harbor", 3 },
	Palm = { "Beach", 0 }, Umbrella = { "Beach", 1 }, Tower = { "Beach", 2 }, Castle = { "Beach", 3 },
	Vines = { "Jungle", 0 }, Leaves = { "Jungle", 1 }, Temple = { "Jungle", 2 }, Monkey = { "Jungle", 3 },
	Pyramid = { "Egypt", 0 }, Camel = { "Egypt", 1 }, Sphinx = { "Egypt", 2 }, Obelisk = { "Egypt", 3 },
	Rex = { "Dino", 0 }, Volcano = { "Dino", 1 }, Bronto = { "Dino", 2 }, Nest = { "Dino", 3 },
	Rocket = { "Moon", 0 }, Dome = { "Moon", 1 }, Alien = { "Moon", 2 }, Crater = { "Moon", 3 },
	Coral = { "Ocean", 0 }, Octopus = { "Ocean", 1 }, Wreck = { "Ocean", 2 }, Seaweed = { "Ocean", 3 },
	Lolly = { "Candy", 0 }, Gingerbread = { "Candy", 1 }, Cupcake = { "Candy", 2 }, Canes = { "Candy", 3 },
	Snowman = { "Winter", 0 }, Pine = { "Winter", 1 }, Igloo = { "Winter", 2 }, Penguin = { "Winter", 3 },
	-- "Boss" and the Id of the track
	BossZoo = { "Boss0", 0 }, BossTown = { "Boss0", 1 }, BossHarbor = { "Boss0", 2 }, BossBeach = { "Boss0", 3 },
	BossJungle = { "Boss1", 0 }, BossDino = { "Boss1", 1 }, BossEgypt = { "Boss1", 2 }, BossOcean = { "Boss1", 3 },
	BossWinter = { "Boss2", 0 }, BossCandy = { "Boss2", 1 }, BossMoon = { "Boss2", 2 },
	Mummy = { "Boss2", 3 }, -- the small ones in the way
}

-- One of them standing at the origin, `size` studs high: move it by its position
function Art.standing(key, size)
	local atlas, cell = SCENERY[key][1], SCENERY[key][2]
	local part = Instance.new("Part")
	part.Name = key
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Position = Vector3.new(0, size * (490 / 512 - 0.5), 0)
	local board = Instance.new("BillboardGui")
	board.Name = "Art"
	board.Size = UDim2.fromScale(size, size)
	board.StudsOffset = Vector3.new(0, 0, 2) -- or the ground cuts the feet
	board.LightInfluence = 0
	board.MaxDistance = 700
	board.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local oval = Instance.new("Frame")
	oval.Name = "Shadow"
	oval.AnchorPoint = Vector2.new(0.5, 0.5)
	oval.Position = UDim2.fromScale(0.5, 0.95)
	oval.Size = UDim2.fromScale(0.8, 0.09)
	oval.BackgroundColor3 = Art.Ink
	oval.BackgroundTransparency = 0.82
	oval.BorderSizePixel = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = oval
	oval.Parent = board
	local image = Instance.new("ImageLabel")
	image.Name = "Picture"
	image.BackgroundTransparency = 1
	image.Image = Art.SceneryAtlas[atlas]
	image.ImageRectOffset = Vector2.new(cell % 2, math.floor(cell / 2)) * 512 + Vector2.new(INSET, INSET)
	image.ImageRectSize = Vector2.new(512 - 2 * INSET, 512 - 2 * INSET)
	image.Size = UDim2.fromScale(1, 1)
	image.ZIndex = 2
	image.Parent = board
	board.Parent = part
	return part
end

return Art
