-- The colours of each track's scenery, taken from the web trial (docs/zkouska/index.html).
-- A key is the name of the parts it paints; the client paints its own view only.
local rgb = Color3.fromRGB

return {
	Zoo = {
		Ground = rgb(108, 198, 68), GrassStripe = rgb(98, 186, 59),
		Road = rgb(236, 203, 140), RoadStripe = rgb(228, 192, 124),
		Wall = rgb(184, 115, 58), Hill = rgb(78, 180, 98), FarHill = rgb(122, 196, 196),
		Verge = rgb(246, 227, 180),
	},
	Town = {
		Ground = rgb(141, 191, 90), GrassStripe = rgb(131, 181, 81),
		Road = rgb(111, 118, 134), RoadStripe = rgb(103, 110, 126),
		Wall = rgb(201, 85, 63), Hill = rgb(183, 122, 154), FarHill = rgb(217, 165, 181),
		Verge = rgb(207, 211, 222),
	},
	Harbor = {
		Ground = rgb(47, 143, 208), GrassStripe = rgb(42, 134, 198),
		Road = rgb(201, 205, 214), RoadStripe = rgb(191, 196, 206),
		Wall = rgb(224, 103, 47), Hill = rgb(63, 111, 174), FarHill = rgb(127, 168, 214),
		Verge = rgb(170, 178, 196), VergeEdge = rgb(185, 111, 48),
	},
	Beach = {
		Ground = rgb(255, 226, 160), GrassStripe = rgb(251, 217, 143),
		Road = rgb(255, 240, 200), RoadStripe = rgb(251, 231, 182),
		Wall = rgb(127, 138, 148), Hill = rgb(31, 166, 160), FarHill = rgb(127, 208, 204),
		Sea = rgb(53, 183, 240), Foam = rgb(255, 255, 255),
	},
	-- Night = the dark sky of the Moon; NoClouds = no clouds and no sun (under the sea too)
	Jungle = {
		Ground = rgb(63, 154, 63), GrassStripe = rgb(55, 139, 55),
		Road = rgb(185, 138, 85), RoadStripe = rgb(172, 126, 75),
		Wall = rgb(122, 128, 104), Hill = rgb(35, 128, 74), FarHill = rgb(95, 174, 124),
		Verge = rgb(47, 125, 50),
	},
	Egypt = {
		Ground = rgb(244, 205, 124), GrassStripe = rgb(238, 196, 112),
		Road = rgb(217, 193, 153), RoadStripe = rgb(207, 181, 139),
		Wall = rgb(201, 154, 82), Hill = rgb(217, 154, 90), FarHill = rgb(233, 185, 120),
		Verge = rgb(201, 154, 82),
	},
	Dino = {
		Ground = rgb(121, 168, 74), GrassStripe = rgb(112, 160, 66),
		Road = rgb(168, 128, 90), RoadStripe = rgb(156, 117, 79),
		Wall = rgb(138, 90, 74), Hill = rgb(106, 138, 90), FarHill = rgb(185, 138, 154),
		Verge = rgb(111, 143, 63),
	},
	Moon = {
		Ground = rgb(180, 186, 203), GrassStripe = rgb(169, 175, 193),
		Road = rgb(217, 221, 232), RoadStripe = rgb(205, 210, 223),
		Wall = rgb(124, 131, 152), Hill = rgb(118, 125, 152), FarHill = rgb(90, 96, 130),
		Night = true, NoClouds = true,
	},
	Ocean = {
		Ground = rgb(233, 212, 154), GrassStripe = rgb(224, 202, 140),
		Road = rgb(246, 230, 184), RoadStripe = rgb(237, 220, 170),
		Wall = rgb(201, 110, 120), Hill = rgb(31, 112, 144), FarHill = rgb(47, 143, 176),
		NoClouds = true,
	},
	Candy = {
		Ground = rgb(168, 232, 192), GrassStripe = rgb(157, 224, 182),
		Road = rgb(255, 240, 208), RoadStripe = rgb(255, 230, 189),
		Wall = rgb(160, 96, 60), Hill = rgb(255, 143, 192), FarHill = rgb(201, 160, 240),
		Verge = rgb(255, 154, 200),
	},
	Winter = {
		Ground = rgb(238, 246, 255), GrassStripe = rgb(226, 238, 252),
		Road = rgb(201, 220, 240), RoadStripe = rgb(188, 210, 234),
		Wall = rgb(111, 168, 216), Hill = rgb(159, 192, 228), FarHill = rgb(196, 220, 244),
	},
}
