-- A robot plays the whole game with the numbers from Shared/Balance:
--   lune run tools/sim/robot.luau          a good player and one who picks 3 of 10 gates wrong
-- (in the root of the repo). Prints every run: how far, seconds, pay, what he bought.
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local modules = {}
local function load(name)
	if not modules[name] then
		local parent = setmetatable({}, { __index = function(_, key) return key end })
		modules[name] = luau.load(luau.compile(fs.readFile("src/ReplicatedStorage/Shared/" .. name .. ".lua")), {
			debugName = name,
			environment = { script = { Parent = parent }, require = load },
		})()
	end
	return modules[name]
end
local Robot = luau.load(luau.compile(fs.readFile("tools/sim/RobotPlayer.lua")), {
	debugName = "RobotPlayer",
	environment = { MODULES = { Balance = load("Balance"), Rules = load("Rules") } },
})()

for _, skill in { 1, 0.7 } do
	print(`\nVybere lepší bránu v {skill * 100} % případů`)
	local runs, minutes = Robot.game(skill, 7)
	for _, run in runs do
		local bought = {}
		for _, kind in { "Herd", "Horns", "Money" } do
			if run.Bought[kind] > 0 then
				table.insert(bought, `{run.Bought[kind]}x {kind}`)
			end
		end
		print(string.format("%-7s pokus %2d  %-22s %4.0f s  +%-9d %s%s", run.Track, run.Try,
			if run.Win then "VÝHRA" elseif run.Close then string.format("%.0f %%  SO CLOSE", run.Percent) else string.format("%.0f %%", run.Percent),
			run.Seconds, run.Pay, table.concat(bought, ", "), if run.Win and run.Special then "  zvíře na ostrově" else ""))
	end
	print(string.format("celkem %d pokusů, %.1f minuty (i s 5 s na kartu a nákup)", #runs, minutes))
end
