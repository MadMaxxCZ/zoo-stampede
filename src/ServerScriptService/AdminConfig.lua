-- Who may use the admin panel. Server only.
-- A full admin may use it on himself and on other players, a mini admin only on himself.
-- The owner of the group is always a full admin; in a Studio test everybody is.
return {
	-- Roblox usernames (not display names)
	FullNames = {},
	-- by user id, a name can be changed: stays mini even with a group role that would make
	-- him full
	MiniIds = { 5183239769 }, -- AdaNejlepsi (Adam)
	-- group rank from which one is a full admin: the role "Admin" (254) and the owner (255)
	GroupRank = 254,
}
