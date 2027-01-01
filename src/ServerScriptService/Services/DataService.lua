-- forge: DataService 0.4.1
-- Loads and saves player data. Server only. This is the game-agnostic core; what the
-- data looks like lives in DataSchema (next to this module).
--
-- Rules it keeps: a failed load kicks the player and nothing is ever saved for him;
-- data that was never loaded (or is nil) is never written; the store is written with
-- UpdateAsync and the user id (RTBF); every player is saved every AUTOSAVE seconds,
-- on release and on shutdown.
--
-- Session lock: the metadata of the player's key holds LockId (one token per load) and
-- LockAt, written by the same UpdateAsync as the data. A server only writes while the
-- LockId in the store is its own, so an old server can never write over a newer one.
-- A load waits while another server holds the lock; a lock that was not refreshed for
-- LOCK_EXPIRE seconds may be taken over.
--
-- DataSchema must return:
--   STORE: string                      name of the DataStore
--   defaults() -> table                data of a new player
--   migrate(stored, deps) -> table     brings a save up to date (stored may be nil);
--                                      deps = { now, guid(), passUse(overrides) }.
--                                      migrate(defaults()) must give what migrate(nil) gives
--   keep: { string }                   keys an admin reset leaves alone
--   afterReset(data, deps)             after the defaults and the kept keys are back
--                                    (apply passes here too: deps.passUse)
--   publish(player, data, extra)       sends what the HUD shows
-- and may return (all optional):
--   onLoaded(player, data)             a session started
--   onWaiting(player)                  the load waits for the last save of the player (another
--                                      server, or this one for over NOTICE_AFTER s); once
--   usePasses(player, overrides)       applies the pass overrides of the player
--   beforeSave(data)                   just before every save
--   extend(DataService)                adds the helpers of the game to the core
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Schema = require(script.Parent.DataSchema)

local DataService = {}
DataService.ATTEMPTS = 3
DataService.RELEASE_ATTEMPTS = 6 -- the last save waits 2+4+6+8+10 = 30 s
DataService.RETRY_DELAY = 2
DataService.AUTOSAVE = 60
DataService.LOCK_EXPIRE = 150 -- seconds without a refresh after which a lock is free
DataService.LOCK_POLL = 5
-- how long a load waits before the player is asked to come back; over LOCK_EXPIRE, so that
-- the lock of a crashed server runs out while he waits
DataService.LOCK_WAIT = 160
DataService.NOTICE_AFTER = 1 -- the wait for the own last save is told after this long
-- tests replace these two
DataService.STUDIO = RunService:IsStudio()
DataService.now = os.time

local STUDIO_PREFIX = "studio-" -- a lock taken in Studio is never respected

local store = nil -- created on first use
-- [player] = { player, userId, key, token, data, wanted, saved, writing, leaving, done,
-- lost }, only for successfully loaded players
local sessions = {}
local loading = {} -- [player] = true while DataService.load runs
local saving = {} -- [userId] = session that is being released
local left = setmetatable({}, { __mode = "k" }) -- [player] = true once released
local closing = false
local stopped = false

local function getStore()
	if not store then
		store = DataStoreService:GetDataStore(Schema.STORE)
	end
	return store
end

local function keyFor(player)
	return "User_" .. player.UserId
end

-- `abort` (optional) ends the retries early.
local function withRetries(label, action, attempts, abort)
	attempts = attempts or DataService.ATTEMPTS
	for attempt = 1, attempts do
		local ok, result = pcall(action)
		if ok then
			return true, result
		end
		warn(`{label} failed (attempt {attempt}/{attempts}): {result}`)
		if attempt < attempts then
			if abort and abort() then
				break
			end
			task.wait(DataService.RETRY_DELAY * attempt)
			if abort and abort() then
				break
			end
		end
	end
	return false
end

-- UpdateAsync drops the user ids and the metadata that are not returned again.
local function metadataOf(info)
	return info and table.clone(info:GetMetadata()) or {}
end

local function usersOf(info, userId)
	local users = info and table.clone(info:GetUserIds()) or {}
	if not table.find(users, userId) then
		table.insert(users, userId)
	end
	return users
end

local function setLock(metadata, token)
	metadata.LockId = token
	metadata.LockAt = tostring(DataService.now())
	return metadata
end

local function clearLock(metadata)
	metadata.LockId = nil
	metadata.LockAt = nil
	return metadata
end

-- Seconds another server still holds the key, 0 = it is free for `mine`.
local function holds(metadata, mine)
	local token = metadata.LockId
	if not token or token == mine or string.sub(token, 1, #STUDIO_PREFIX) == STUDIO_PREFIX then
		return 0
	end
	-- a time far in the future is as old as one far in the past
	local age = math.abs(DataService.now() - (tonumber(metadata.LockAt) or 0))
	return math.max(0, DataService.LOCK_EXPIRE - age)
end

local function depsFor(player)
	return {
		now = os.time(),
		guid = function()
			return HttpService:GenerateGUID(false)
		end,
		passUse = function(overrides)
			if Schema.usePasses then
				Schema.usePasses(player, overrides)
			end
		end,
	}
end

function DataService.get(player)
	local session = sessions[player]
	return session and session.data
end

-- Sends the numbers the HUD shows. `extra` is merged into the message.
function DataService.publish(player, extra)
	local data = DataService.get(player)
	if not data then
		return
	end
	Schema.publish(player, data, extra)
end

-- Takes the lock in the same update that reads the save.
-- Returns "mine" (session.stored is the save, nil for a new player), "locked" and the
-- seconds left, or "error".
local function acquire(session)
	local state, wait
	local ok = withRetries("Load " .. session.userId, function()
		getStore():UpdateAsync(session.key, function(old, info)
			local metadata = metadataOf(info)
			wait = holds(metadata, session.token)
			if wait > 0 then
				state = "locked"
				return nil -- nothing is written
			end
			state = "mine"
			-- Our own lock is already there when an earlier attempt was written and then
			-- failed: what it found (a new player or not) stays.
			if metadata.LockId ~= session.token then
				session.fresh = old == nil
			end
			session.stored = nil
			if not session.fresh then
				session.stored = old
			end
			-- returning nil would cancel the write, so a new player gets the defaults
			local value = old
			if value == nil then
				value = Schema.defaults()
			end
			return value, usersOf(info, session.userId), setLock(metadata, session.token)
		end)
	end)
	if not ok then
		return "error"
	end
	return state, wait
end

-- Gives the lock back without touching the data.
local function unlock(session)
	withRetries("Unlock " .. session.userId, function()
		getStore():UpdateAsync(session.key, function(old, info)
			local metadata = metadataOf(info)
			if old == nil or metadata.LockId ~= session.token then
				return nil
			end
			return old, usersOf(info, session.userId), clearLock(metadata)
		end)
	end)
end

local function gone(player)
	return closing or left[player] or player.Parent ~= Players
end

local function loadSession(player)
	local session = {
		player = player,
		userId = player.UserId,
		key = keyFor(player),
		-- one token for the whole load, also across the attempts
		token = (DataService.STUDIO and STUDIO_PREFIX or "") .. HttpService:GenerateGUID(false),
		wanted = 0,
		saved = 0,
		writing = false,
		leaving = false,
		done = false,
		lost = false,
	}
	local told = false
	local function tell()
		if told then
			return
		end
		told = true
		if Schema.onWaiting then
			local ok, problem = pcall(Schema.onWaiting, player)
			if not ok then
				warn(`onWaiting failed: {problem}`)
			end
		end
	end
	-- back on the same server while the last save still runs
	local began = os.clock()
	while saving[session.userId] and not gone(player) do
		if os.clock() - began >= DataService.NOTICE_AFTER then
			tell()
		end
		task.wait()
	end
	local started = os.clock()
	while true do
		if gone(player) then
			return nil
		end
		local state, wait = acquire(session)
		if state == "error" then
			-- Never continue with empty data: it would overwrite the real save.
			player:Kick("Your data could not be loaded. Please rejoin in a moment.")
			unlock(session) -- an attempt may have been written before it failed
			return nil
		end
		if state == "mine" then
			break
		end
		if os.clock() - started >= DataService.LOCK_WAIT then
			local minutes = math.max(1, math.ceil(wait / 60))
			player:Kick(`Your last game is still being saved. Please come back in about {minutes} min.`)
			return nil
		end
		tell()
		task.wait(DataService.LOCK_POLL)
	end
	if gone(player) then
		unlock(session)
		return nil
	end

	local ok, data = pcall(Schema.migrate, session.stored, depsFor(player))
	if not ok then
		unlock(session)
		error(data, 0)
	end
	session.stored = nil
	session.data = data
	sessions[player] = session
	if Schema.onLoaded then
		Schema.onLoaded(player, data)
	end
	return data
end

-- Returns the data, or nil when the player was kicked or has already left. Waits while
-- another server holds the save.
function DataService.load(player)
	loading[player] = true
	local ok, result = pcall(loadSession, player)
	loading[player] = nil
	if not ok then
		error(result, 0)
	end
	return result
end

-- Admin reset: everything back to the start, only what the schema keeps stays. The
-- table is kept, so whoever holds it sees the new values.
function DataService.reset(player)
	local data = DataService.get(player)
	if not data then
		return nil
	end
	local kept = {}
	for _, key in Schema.keep do
		kept[key] = data[key]
	end
	table.clear(data)
	for key, value in Schema.defaults() do
		data[key] = value
	end
	for key, value in kept do
		data[key] = value
	end
	Schema.afterReset(data, depsFor(player))
	return data
end

-- One write of a session. `final` gives the lock back. Returns true once stored.
local function write(session, final)
	if Schema.beforeSave then
		local ok, problem = pcall(Schema.beforeSave, session.data)
		if not ok then
			warn(`beforeSave failed: {problem}`)
		end
	end
	local outcome, covered
	local tries = 0
	local ok = withRetries("Save " .. session.userId, function()
		tries += 1
		getStore():UpdateAsync(session.key, function(old, info)
			local metadata = metadataOf(info)
			-- not our lock: another server has the save, or the key was removed or
			-- rewritten by hand. Nothing is written, deleted data stays deleted.
			if metadata.LockId ~= session.token then
				outcome = "lost"
				return nil
			end
			outcome = "stored"
			covered = session.wanted -- the data is taken now
			if final then
				clearLock(metadata)
			else
				setLock(metadata, session.token)
			end
			return session.data, usersOf(info, session.userId), metadata
		end)
	end, final and DataService.RELEASE_ATTEMPTS or DataService.ATTEMPTS, function()
		-- the last save is waiting, do not hold it up
		return session.leaving and not final
	end)
	if not ok then
		return false
	end
	if outcome == "lost" then
		session.lost = true
		if final and tries > 1 then
			-- a failed attempt may have been written and have given the lock back already
			warn(`Save {session.userId}: the lock is gone after a failed attempt, which may have been stored`)
		else
			warn(`Save {session.userId}: the lock is gone, nothing written`)
		end
		if not final then
			session.player:Kick("Your game data was changed elsewhere. Please rejoin.")
		end
		return false
	end
	session.saved = math.max(session.saved, covered)
	return true
end

-- Writes while no other write of the session runs. Never throws.
local function guardedWrite(session, final)
	session.writing = true
	local ok, result = pcall(write, session, final)
	session.writing = false
	if not ok then
		warn(`Save {session.userId} failed: {result}`)
		return false
	end
	return result
end

-- True only when what the data holds at the time of this call was stored under this
-- server's lock. Never writes without a loaded session.
function DataService.save(player)
	local session = sessions[player]
	if not session or session.lost or session.done then
		return false
	end
	session.wanted += 1
	local mine = session.wanted
	-- only a write that takes the data after this call counts
	while session.saved < mine do
		if session.lost or session.done then
			return false
		end
		if session.writing or session.leaving then
			task.wait()
		elseif not guardedWrite(session, false) then
			return false
		end
	end
	return true
end

-- Final save when the player leaves or the server shuts down.
function DataService.release(player)
	left[player] = true
	local session = sessions[player]
	if not session or session.leaving then
		return
	end
	session.leaving = true
	saving[session.userId] = session
	while session.writing do
		task.wait()
	end
	if not session.lost then
		guardedWrite(session, true)
	end
	session.done = true
	sessions[player] = nil
	if saving[session.userId] == session then
		saving[session.userId] = nil
	end
end

-- Tests only: a stand-in for the DataStore (UpdateAsync), a stand-in for the schema,
-- and a way to stop the autosave of a test copy.
function DataService.useStore(fake)
	store = fake
end

function DataService.useSchema(fake)
	Schema = fake
end

function DataService.stop()
	stopped = true
end

task.spawn(function()
	while not stopped do
		task.wait(DataService.AUTOSAVE)
		for player in table.clone(sessions) do
			task.spawn(DataService.save, player)
		end
	end
end)

-- Studio in Edit mode (where the tests run) cannot bind it; a real server always can.
if not RunService:IsStudio() or RunService:IsRunning() then
	game:BindToClose(function()
		closing = true -- a load that still waits gives up and leaves no lock
		for player in table.clone(sessions) do
			task.spawn(DataService.release, player)
		end
		while next(sessions) or next(loading) do
			task.wait()
		end
	end)
end

if Schema.extend then
	Schema.extend(DataService)
end

return DataService
