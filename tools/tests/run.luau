-- Runs tools/tests/rules_test.lua without Studio:  lune run tools/tests/run.luau
-- (in the root of the repo). The modules get a small stand-in for `script` and `require`.
local fs = require("@lune/fs")
local luau = require("@lune/luau")

-- every script must at least compile: the client ones are not run here
local function compileAll(folder)
	for _, name in fs.readDir(folder) do
		local path = folder .. "/" .. name
		if fs.isDir(path) then
			compileAll(path)
		elseif name:match("%.lua$") then
			local done, problem = pcall(function()
				luau.load(luau.compile(fs.readFile(path)), { debugName = path })
			end)
			assert(done, path .. ": " .. tostring(problem))
		end
	end
end
compileAll("src")

local modules = {}
local function run(path, environment)
	return luau.load(luau.compile(fs.readFile(path)), { debugName = path, environment = environment })()
end
local function load(name)
	if not modules[name] then
		local parent = setmetatable({}, { __index = function(_, key) return key end })
		modules[name] = run("src/ReplicatedStorage/Shared/" .. name .. ".lua", { script = { Parent = parent }, require = load })
	end
	return modules[name]
end

local shared = { Balance = load("Balance"), Rules = load("Rules") }
local services = { ReplicatedStorage = { Shared = { Balance = "Balance", Rules = "Rules" } } }
shared.Schema = run("src/ServerScriptService/Services/DataSchema.lua",
	{ game = { GetService = function(_, name) return services[name] end }, require = load })
shared.Robot = run("tools/sim/RobotPlayer.lua", { MODULES = shared })
print(run("tools/tests/rules_test.lua", { MODULES = shared }))

shared.AdminMenu = load("AdminMenu")
shared.AdminRules = run("src/ServerScriptService/Services/AdminRules.lua", {})
shared.AdminConfig = run("src/ServerScriptService/AdminConfig.lua", {})
shared.Commands = fs.readFile("src/ServerScriptService/Services/AdminCommands.lua")
print(run("tools/tests/admin_test.lua", { MODULES = shared }))
