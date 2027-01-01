-- forge: AdminService 0.1.0
-- Admin skeleton (forge), the same in every game: roles, the one remote and its checks. The
-- client only asks. What the commands do is in AdminCommands, what the window shows in
-- Shared/AdminMenu, who may in AdminConfig.
--
-- AdminCommands returns:
--   run = { [command] = function(target, ...) -> message | false, why }
--   state(target) -> { [key] = text }   the lines of the cards
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Parent.AdminConfig)
local AdminMenu = require(ReplicatedStorage.Shared.AdminMenu)
local AdminRules = require(script.Parent.AdminRules)
local Commands = require(script.Parent.AdminCommands)

local PAUSE = 0.15
local ROLE = "AdminRole" -- the attribute the client shows the button by

local AdminService = {}

local roles = {} -- [player] = "full" | "mini"
local asked = {} -- [player] = os.clock() of the last command

local function groupOf(userId)
	if game.CreatorType ~= Enum.CreatorType.Group then
		return userId == game.CreatorId, 0
	end
	local owner, rank = false, 0
	-- the role is asked once a visit, so a hiccup of Roblox is tried again
	local function ask(call, what)
		for try = 1, 3 do
			local ok, result = pcall(call, GroupService, what)
			if ok then
				return result
			end
			warn(`[admin] group of {userId}: {result}`)
			task.wait(try)
		end
		return nil
	end
	local info = ask(GroupService.GetGroupInfoAsync, game.CreatorId)
	if info and info.Owner then
		owner = info.Owner.Id == userId
	end
	for _, group in ask(GroupService.GetGroupsAsync, userId) or {} do
		if group.Id == game.CreatorId then
			rank = group.Rank
		end
	end
	return owner, rank
end

local function join(player)
	local studio = RunService:IsStudio()
	local who = { id = player.UserId, name = player.Name, studio = studio,
		limit = studio and workspace:GetAttribute("AdminLimitTest") == true }
	if not studio then
		who.owner, who.rank = groupOf(player.UserId)
	end
	local role = AdminRules.role(who, Config)
	if role and player.Parent == Players then
		roles[player] = role
		player:SetAttribute(ROLE, role)
	end
end

local function reply(admin, target, ok, message)
	local players = {}
	if roles[admin] == "full" then
		for _, other in Players:GetPlayers() do
			table.insert(players, { userId = other.UserId, name = other.DisplayName })
		end
	end
	return { ok = ok, message = message, players = players, target = target.UserId, state = Commands.state(target) }
end

-- command "look" only reads
local function asks(admin, command, targetId, args)
	local role = roles[admin]
	if not role or type(command) ~= "string" then
		return nil
	end
	-- looking only reads, and a second player may be picked right after the first
	if command ~= "look" then
		local now = os.clock()
		if now - (asked[admin] or 0) < PAUSE then
			return nil
		end
		asked[admin] = now
	end
	-- never fall back to himself: a command meant for one who has left must not hit another
	local target = if type(targetId) == "number" then Players:GetPlayerByUserId(targetId) else nil
	if command == "look" then
		return reply(admin, if role == "full" and target then target else admin, true, "")
	end
	if not target then
		return reply(admin, admin, false, "That player is not here")
	end
	local may, why = AdminRules.allowed(role, AdminMenu.Commands[command], target == admin, not RunService:IsStudio())
	if not may then
		return reply(admin, admin, false, why)
	end
	args = if type(args) == "table" then args else {}
	local ok, message, problem = pcall(Commands.run[command], target, args[1], args[2])
	if not ok then
		warn(`[admin] {command} failed: {message}`)
		return reply(admin, target, false, "It failed, see the console")
	end
	if message == false then
		return reply(admin, target, false, problem)
	end
	print(`[admin] {admin.Name} -> {target.Name}: {command} {args[1]} {args[2]}`)
	return reply(admin, target, true, message)
end

function AdminService.start()
	local remote = Instance.new("RemoteFunction")
	remote.Name = "Admin"
	remote.OnServerInvoke = asks
	remote.Parent = ReplicatedStorage:WaitForChild("Remotes")
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(function(player)
		roles[player], asked[player] = nil, nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end
end

return AdminService
