-- Every number of the game. Services and controllers read them from here, none is typed
-- anywhere else. Animals, gates, cages and walls come from the browser trial that the kids
-- played (docs/zkouska/index.html); what a run pays was tuned again here with the robot.
-- Change a number, then run:  lune run tools/sim/robot.luau
local Balance = {}

Balance.PlayersPerServer = 8

-- The herd ------------------------------------------------------------------------
-- Weakest first: they ram in this order, so the strong ones last to the end.
Balance.Order = { "Hen", "Goat", "Cow", "Lion", "Tiger", "Rhino", "Elephant" }
Balance.Power = { Hen = 10, Goat = 30, Cow = 80, Lion = 130, Tiger = 180, Rhino = 250, Elephant = 700 }
Balance.ShownAnimals = 54 -- more are only counted, not drawn
Balance.ShownAnimalsOfOthers = 8 -- in the lane of another player
-- how big the running herd is drawn, so that the player behind it is seen
Balance.HerdLook = {
	Grow = 0.4, -- how much of the size above a hen is left: 1 = as drawn, 0 = all like hens
	Far = 0.65, -- the size of the animals in the very front, against those at the back
	Depth = 7, -- studs from the front of the herd to its last animals
}
-- Golden animals that only come out of the cage of their own track: as strong as the animal
-- in Like, Name is what the game calls them
Balance.Pets = {
	Monkey = { Like = "Hen", Name = "golden monkey" },
	BabyRex = { Like = "Rhino", Name = "golden baby T-Rex" },
	Camel = { Like = "Goat", Name = "golden camel" },
	Octopus = { Like = "Cow", Name = "rainbow octopus" },
	Penguin = { Like = "Elephant", Name = "golden penguin" },
	Puppy = { Like = "Hen", Name = "gingerbread puppy" },
	Alien = { Like = "Elephant", Name = "golden alien" },
}
for pet, what in Balance.Pets do
	Balance.Power[pet] = Balance.Power[what.Like]
end

-- One run -------------------------------------------------------------------------
Balance.Length = 1200 -- studs of a track
Balance.Speed = 3.1 -- percent of the track per second, about 37 studs
Balance.RamsPerSecond = 16 -- animals that hit a wall per second ...
Balance.RamSeconds = 2.2 -- ... but a big herd is through (or gone) within this time
Balance.WallDepth = 3 -- the last percents before a wall fill up while it is being broken

-- Three signs at the start -----------------------------------------------------------
-- Price of the next level = Price x Grow ^ level, what it does = Effect ^ level
Balance.Upgrades = {
	Herd = { Price = 30, Grow = 1.36, Effect = 1.3 }, -- power of the herd at the start
	Horns = { Price = 30, Grow = 1.36, Effect = 1.2 }, -- power of every animal
	Money = { Price = 40, Grow = 1.5, Effect = 1.22 }, -- what a run pays
}
Balance.StartPower = 3 -- three hens
-- The herd at the start turns into better animals: one stronger animal as soon as there is
-- twice its power and a bit
Balance.TradeUp = { Times = 2, Plus = 2 }

-- Things of some places ------------------------------------------------------------
-- Hazard: an event on one half of the road (a mummy, a T-Rex). Who is not on the other half
-- loses Share of the herd: they sit down. Jump = percent before it that the T-Rex leaps out.
Balance.Hazard = { Share = 0.2, Jump = 4 }
-- A track with Ice = true: the herd slides, steering pulls it like a spring (Pull) that is
-- slowed by Drag; the less Drag, the more it overshoots
Balance.Ice = { Pull = 10, Drag = 3.5 }
-- A gate with Evolve = true (monkey magic): every animal turns into the next stronger kind, and
-- the elephants, who have no next, bring friends: their number grows this many times
Balance.Evolve = { Elephants = 1.5 }
-- An event with Crane = true on one half: this part more of every kind (at least one)
Balance.Crane = { Share = 0.3 }
-- An event with Cake = true on one half: the herd is this many times stronger for the next wall
Balance.Cake = { Strength = 2 }
-- A cage with Treasure = true (a sand castle): no animals, Pay x the track's pay in money
Balance.Treasure = { Pay = 0.4 }
-- A track with Whirls = { { At, Side } }: from Before percents ahead of At to After behind it the
-- water drags the herd Pull studs towards that side
Balance.Whirl = { Pull = 9, Before = 7, After = 1 }

-- What a run pays ------------------------------------------------------------------
-- Track.Pay x (Base + Far x share ^ Curve) x Money. Steeper than in the trial, where a quick
-- crash into the first wall paid more per second than running on (the test checks that).
Balance.Pay = { Base = 0.2, Far = 1.7, Curve = 1.2, Win = 2 }
Balance.Close = 0.13 -- "SO CLOSE!" when at most this part of the wall was left

-- Quiet help for who is stuck: after After runs without a new best every further one gives
-- the herd Step more power, at most Max. Never written on the screen. Not in the trial.
Balance.Help = { After = 3, Step = 0.05, Max = 0.25 }

-- The island ----------------------------------------------------------------------
-- An animal brought home earns this part of its track's Pay per minute (an estimate)
Balance.Island = { PerMinute = 0.4, OfflineShare = 0.1, OfflineHours = 8 }

-- Stars ----------------------------------------------------------------------------
-- The first From tracks are played as written. Every level after them (the further tracks
-- and all tracks again with one more star, up to Most) is grown: level after level
-- the walls grow Wall times and the pay Pay times; the numbers in gates and in cages grow
-- by the walls' growth to the power of Gate. A win never paid before gives Gems, the
-- golden animal brought along SpecialGems more. Ease evens out the places: the grown walls
-- of a track are multiplied by its number.
Balance.Stars = { From = 4, Most = 5, Wall = 3.69, Pay = 1.55, Gate = 0.59, Gems = 10, SpecialGems = 5,
	Ease = { 1.32, 1.09, 2.5, 2.23,
		1.71, 1.46, 1.35, 1.24, 1.26, 1.17, 1.2 } }

-- The garden -----------------------------------------------------------------------
-- Parts open one after another, when OpenAfter levels were bought in the one before.
-- Every item has three levels at the part's Prices in gems. Needs = only after that item.
-- The garden is only to look at: it gives no power and no money.
Balance.Garden = {
	OpenAfter = 12,
	Parts = {
		{ Id = "Lawn", Prices = { 10, 20, 40 }, Items = {
			{ Id = "FlowerBed", Name = "Flower Bed" }, { Id = "AppleTree", Name = "Apple Tree" },
			{ Id = "HayPile", Name = "Hay Pile" }, { Id = "Bench", Name = "Bench" },
			{ Id = "Lantern", Name = "Lantern" }, { Id = "Swing", Name = "Swing" },
			{ Id = "BirdHouse", Name = "Bird House" }, { Id = "Barn", Name = "Barn" },
		} },
		{ Id = "Pond", Prices = { 20, 40, 80 }, Items = {
			{ Id = "Pond", Name = "Pond" }, { Id = "DuckHouse", Name = "Duck House", Needs = "Pond" },
			{ Id = "Bridge", Name = "Bridge", Needs = "Pond" }, { Id = "Slide", Name = "Slide" },
			{ Id = "Fountain", Name = "Fountain" }, { Id = "Boat", Name = "Boat", Needs = "Pond" },
			{ Id = "FrogRock", Name = "Frog Rock" }, { Id = "Lilies", Name = "Water Lilies", Needs = "Pond" },
		} },
	},
}

-- The wonders of the farm: big things bought once, all open from the start.
Balance.Wonders = {
	{ Id = "Rainbow", Name = "Rainbow", Price = 250 },
	{ Id = "Train", Name = "Little Train", Price = 350 },
	{ Id = "Wheel", Name = "Ferris Wheel", Price = 500 },
	{ Id = "Castle", Name = "Animal Castle", Price = 700 },
	{ Id = "Statue", Name = "Golden Lion", Price = 1000 },
}

-- Money for a time, paid in gems or in Robux (Max, 2. 1. 2027). It changes the money of a
-- run by Money times, never the strength. The time runs only while in the game; more of
-- it adds to what is left, it never multiplies twice.
Balance.Boost = {
	Money = 2,
	Options = {
		{ Key = "Boost15", Id = 3758824283, Name = "15 minutes", Seconds = 15 * 60, Gems = 30, Robux = 29 },
		{ Key = "Boost60", Id = 3758824284, Name = "1 hour", Seconds = 60 * 60, Gems = 80, Robux = 69 },
		{ Key = "Boost24h", Id = 3758824289, Name = "24 hours", Seconds = 24 * 60 * 60, Gems = 300, Robux = 249 },
	},
}

-- The gamepass "x2 Gems": bought once, every new win gives Times the gems. Only for Robux,
-- or it would pay for itself in gems.
Balance.DoubleGems = { Key = "DoubleGems", Id = 2136561962, Robux = 299, Times = 2 }

-- Gems for Robux (developer products). The price is set on Roblox, Robux here is what the
-- shop writes on the button: change both together.
Balance.GemPacks = {
	{ Key = "Gems50", Id = 3758120016, Gems = 50, Robux = 49 },
	{ Key = "Gems150", Id = 3758120034, Gems = 150, Robux = 129 },
	{ Key = "Gems500", Id = 3758120052, Gems = 500, Robux = 399 },
	{ Key = "Gems1200", Id = 3758824274, Gems = 1200, Robux = 799 },
	{ Key = "Gems3000", Id = 3758824279, Gems = 3000, Robux = 1699 },
}

-- Tracks --------------------------------------------------------------------------
-- At = percent of the track. Wall numbers are multiplied by WallScale. Side: -1 left, 1 right.
-- Special = the animal in the cage that has to run along to the end to live on the island.
local function add(animal, count)
	return { Animal = animal, Count = count }
end
local DOUBLE = { Times = 2 }
local EVOLVE = { Evolve = true }

Balance.Tracks = {
	{ Id = "Zoo", Name = "The Zoo", Special = "Goat", Pay = 125, WallScale = 10, Events = {
		{ At = 9, Gate = { add("Hen", 4), add("Goat", 1) } },
		{ At = 24, Wall = 8 },
		{ At = 31, Gate = { add("Goat", 2), add("Hen", 5) } },
		{ At = 37, Cage = 60, Side = -1, Inside = add("Goat", 4) },
		{ At = 46, Wall = 21 },
		{ At = 52, Gate = { DOUBLE, add("Cow", 1) } },
		{ At = 58, Cage = 80, Side = 1, Special = true },
		{ At = 70, Wall = 20 },
		{ At = 76, Gate = { add("Goat", 4), DOUBLE } },
		{ At = 83, Cage = 200, Side = 1, Inside = add("Lion", 3) },
		{ At = 100, Wall = 84 },
	} },
	{ Id = "Town", Name = "The Town", Special = "Cow", Pay = 330, WallScale = 18.5, Events = {
		{ At = 9, Gate = { add("Goat", 3), add("Hen", 7) } },
		{ At = 23, Wall = 13 },
		{ At = 30, Cage = 470, Side = 1, Inside = add("Cow", 2) },
		{ At = 36, Gate = { DOUBLE, add("Cow", 4) } },
		{ At = 46, Wall = 92, Split = { 1.35, 0.8 } },
		{ At = 53, Cage = 620, Side = -1, Special = true },
		{ At = 59, Gate = { add("Lion", 2), DOUBLE } },
		{ At = 71, Wall = 190, Split = { 0.8, 1.35 } },
		{ At = 77, Cage = 1700, Side = -1, Inside = add("Rhino", 1) },
		{ At = 84, Gate = { DOUBLE, add("Rhino", 3) } },
		{ At = 100, Wall = 520 },
	} },
	{ Id = "Harbor", Name = "The Harbor", Special = "Rhino", Pay = 1400, WallScale = 430, Events = {
		{ At = 9, Gate = { add("Tiger", 11), DOUBLE } },
		{ At = 16, Crane = true, Side = 1 },
		{ At = 22, Wall = 30 },
		{ At = 29, Cage = 27000, Side = -1, Inside = add("Rhino", 7) },
		{ At = 36, Gate = { add("Rhino", 16), DOUBLE } },
		{ At = 47, Wall = 250 },
		{ At = 54, Cage = 60000, Side = 1, Special = true },
		{ At = 60, Gate = { DOUBLE, add("Rhino", 22) } },
		{ At = 66, Crane = true, Side = -1 },
		{ At = 72, Wall = 800 },
		{ At = 78, Cage = 150000, Side = 1, Inside = add("Elephant", 8) },
		{ At = 85, Gate = { add("Elephant", 18), DOUBLE } },
		{ At = 100, Wall = 2300 },
	} },
	{ Id = "Beach", Name = "The Beach", Special = "Elephant", Pay = 7000, WallScale = 12000, Events = {
		{ At = 9, Gate = { DOUBLE, add("Rhino", 120) } },
		{ At = 22, Wall = 130 },
		{ At = 29, Cage = 2300000, Side = 1, Inside = add("Elephant", 35) },
		{ At = 36, Gate = { DOUBLE, add("Elephant", 76) } },
		{ At = 47, Wall = 950 },
		{ At = 54, Cage = 6600000, Side = -1, Special = true },
		{ At = 60, Gate = { add("Elephant", 120), DOUBLE } },
		{ At = 66, Cage = 8000000, Side = 1, Treasure = true },
		{ At = 72, Wall = 3300 },
		{ At = 78, Cage = 14000000, Side = -1, Inside = add("Elephant", 110) },
		{ At = 85, Gate = { DOUBLE, add("Elephant", 240) } },
		{ At = 100, Wall = 9800 },
	} },
	-- The tracks after the beach have its sizes: their walls, cages, gates and pay are grown
	-- by their place in the row (Rules.trackFor), so only the shape matters here
	{ Id = "Jungle", Name = "The Jungle", Special = "Monkey", Pay = 10850, WallScale = 12000, Events = {
		{ At = 9, Gate = { add("Rhino", 130), DOUBLE } },
		{ At = 22, Wall = 130 },
		{ At = 29, Cage = 2300000, Side = -1, Inside = add("Elephant", 35) },
		{ At = 36, Gate = { add("Elephant", 70), EVOLVE } },
		{ At = 47, Wall = 950 },
		{ At = 54, Cage = 6600000, Side = 1, Special = true },
		{ At = 60, Gate = { DOUBLE, add("Elephant", 130) } },
		{ At = 72, Wall = 3300 },
		{ At = 78, Cage = 14000000, Side = 1, Inside = add("Elephant", 110) },
		{ At = 85, Gate = { EVOLVE, add("Elephant", 230) } },
		{ At = 100, Wall = 9800 },
	} },
	{ Id = "Dino", Name = "Dino Valley", Special = "BabyRex", Pay = 16818, WallScale = 12000, Events = {
		{ At = 9, Gate = { DOUBLE, add("Elephant", 40) } },
		{ At = 16, Hazard = "TRex", Side = 1 },
		{ At = 22, Wall = 130 },
		{ At = 29, Cage = 2300000, Side = 1, Inside = add("Elephant", 35) },
		{ At = 36, Gate = { add("Rhino", 210), DOUBLE } },
		{ At = 47, Wall = 950 },
		{ At = 54, Cage = 6600000, Side = 1, Special = true },
		{ At = 60, Gate = { add("Elephant", 125), DOUBLE } },
		{ At = 66, Hazard = "TRex", Side = -1 },
		{ At = 72, Wall = 3300 },
		{ At = 78, Cage = 14000000, Side = -1, Inside = add("Elephant", 110) },
		{ At = 85, Gate = { DOUBLE, add("Elephant", 250) } },
		{ At = 91, Hazard = "TRex", Side = 1 },
		{ At = 100, Wall = 9800 },
	} },
	{ Id = "Egypt", Name = "Egypt", Special = "Camel", Pay = 26067, WallScale = 12000, Events = {
		{ At = 9, Gate = { DOUBLE, add("Rhino", 115) } },
		{ At = 16, Hazard = "Mummy", Side = -1 },
		{ At = 22, Wall = 130 },
		{ At = 29, Cage = 2300000, Side = -1, Inside = add("Elephant", 35) },
		{ At = 36, Gate = { DOUBLE, add("Elephant", 80) } },
		{ At = 47, Wall = 950 },
		{ At = 54, Cage = 6600000, Side = -1, Special = true },
		{ At = 60, Gate = { add("Elephant", 115), DOUBLE } },
		{ At = 66, Hazard = "Mummy", Side = 1 },
		{ At = 72, Wall = 3300 },
		{ At = 78, Cage = 14000000, Side = 1, Inside = add("Elephant", 110) },
		{ At = 85, Gate = { DOUBLE, add("Rhino", 700) } },
		{ At = 91, Hazard = "Mummy", Side = -1 },
		{ At = 100, Wall = 9800 },
	} },
	{ Id = "Ocean", Name = "The Ocean", Special = "Octopus",
		Whirls = { { At = 36, Side = -1 }, { At = 60, Side = 1 }, { At = 85, Side = -1 } }, Pay = 40404, WallScale = 12000, Events = {
		{ At = 9, Gate = { add("Elephant", 45), DOUBLE } },
		{ At = 22, Wall = 130 },
		{ At = 29, Cage = 2300000, Side = 1, Inside = add("Elephant", 35) },
		{ At = 36, Gate = { DOUBLE, add("Rhino", 200) } },
		{ At = 47, Wall = 950 },
		{ At = 54, Cage = 6600000, Side = -1, Special = true },
		{ At = 60, Gate = { DOUBLE, add("Elephant", 120) } },
		{ At = 72, Wall = 3300 },
		{ At = 78, Cage = 14000000, Side = -1, Inside = add("Elephant", 110) },
		{ At = 85, Gate = { add("Elephant", 240), DOUBLE } },
		{ At = 100, Wall = 9800 },
	} },
	{ Id = "Winter", Name = "The Snow", Ice = true, Special = "Penguin", Pay = 62626, WallScale = 12000, Events = {
		{ At = 9, Gate = { add("Rhino", 120), DOUBLE } },
		{ At = 22, Wall = 130 },
		{ At = 29, Cage = 2300000, Side = -1, Inside = add("Elephant", 35) },
		{ At = 36, Gate = { DOUBLE, add("Elephant", 76) } },
		{ At = 47, Wall = 950 },
		{ At = 54, Cage = 6600000, Side = 1, Special = true },
		{ At = 60, Gate = { DOUBLE, add("Rhino", 340) } },
		{ At = 72, Wall = 3300 },
		{ At = 78, Cage = 14000000, Side = -1, Inside = add("Elephant", 110) },
		{ At = 85, Gate = { DOUBLE, add("Elephant", 260) } },
		{ At = 100, Wall = 9800 },
	} },
	{ Id = "Candy", Name = "Candy Land", Special = "Puppy", Pay = 97071, WallScale = 12000, Events = {
		{ At = 9, Gate = { DOUBLE, add("Elephant", 44) } },
		{ At = 22, Wall = 130 },
		{ At = 29, Cage = 2300000, Side = 1, Inside = add("Elephant", 35) },
		{ At = 36, Gate = { add("Elephant", 72), DOUBLE } },
		{ At = 41, Cake = true, Side = -1 },
		{ At = 47, Wall = 950 },
		{ At = 54, Cage = 6600000, Side = -1, Special = true },
		{ At = 60, Gate = { add("Rhino", 330), DOUBLE } },
		{ At = 72, Wall = 3300 },
		{ At = 78, Cage = 14000000, Side = 1, Inside = add("Elephant", 110) },
		{ At = 85, Gate = { DOUBLE, add("Elephant", 240) } },
		{ At = 91, Cake = true, Side = 1 },
		{ At = 100, Wall = 9800 },
	} },
	{ Id = "Moon", Name = "The Moon", Special = "Alien", Pay = 150460, WallScale = 12000, Events = {
		{ At = 9, Gate = { DOUBLE, add("Rhino", 125) } },
		{ At = 16, Hazard = "Crater", Side = 1 },
		{ At = 22, Wall = 130 },
		{ At = 29, Cage = 2300000, Side = -1, Inside = add("Elephant", 35) },
		{ At = 36, Gate = { add("Elephant", 78), DOUBLE } },
		{ At = 47, Wall = 950 },
		{ At = 54, Cage = 6600000, Side = -1, Special = true },
		{ At = 60, Gate = { DOUBLE, add("Elephant", 122) } },
		{ At = 66, Hazard = "Crater", Side = -1 },
		{ At = 72, Wall = 3300 },
		{ At = 78, Cage = 14000000, Side = -1, Inside = add("Elephant", 110) },
		{ At = 85, Gate = { add("Elephant", 260), DOUBLE } },
		{ At = 100, Wall = 9800 },
	} },
}

return Balance
