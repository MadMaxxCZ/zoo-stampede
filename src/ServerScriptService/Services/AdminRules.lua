-- forge: AdminRules 0.1.0
-- Admin skeleton (forge), the same in every game: who is what and who may do what. Pure.
local AdminRules = {}

-- who = { id, name, owner, rank, studio, limit }; returns "full", "mini" or nil.
-- `limit` = the Studio switch that shows what a mini admin sees.
function AdminRules.role(who, config)
	if who.studio then
		return if who.limit then "mini" else "full"
	end
	if who.owner then
		return "full"
	end
	if table.find(config.MiniIds, who.id) then
		return "mini"
	end
	if table.find(config.FullNames, who.name) or (who.rank or 0) >= config.GroupRank then
		return "full"
	end
	return nil
end

-- May a `role` use a command (its entry in AdminMenu.Commands) on himself or on another?
-- `live` = a published server. Returns true, or false and why.
function AdminRules.allowed(role, command, isSelf, live)
	if not role or not command then
		return false, "Not allowed"
	end
	if isSelf then
		return true
	end
	if role ~= "full" then
		return false, "A mini admin works on himself only"
	end
	if command.SelfOnly and live then
		return false, "Nobody can do that to another player"
	end
	return true
end

return AdminRules
