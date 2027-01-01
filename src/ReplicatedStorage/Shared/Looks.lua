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
	-- Jungle and Egypt are drawn and ready; no road uses them yet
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
}
