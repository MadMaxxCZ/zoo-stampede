local ServerScriptService = game:GetService("ServerScriptService")

local MapBuilder = require(ServerScriptService.Services.MapBuilder)
local GameService = require(ServerScriptService.Services.GameService)

MapBuilder.build()
GameService.start()
