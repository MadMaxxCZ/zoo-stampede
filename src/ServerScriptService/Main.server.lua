local ServerScriptService = game:GetService("ServerScriptService")

local MapBuilder = require(ServerScriptService.Services.MapBuilder)
local GameService = require(ServerScriptService.Services.GameService)
local AdminService = require(ServerScriptService.Services.AdminService)

MapBuilder.build()
GameService.start()
AdminService.start()
