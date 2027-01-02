-- One player's game on his screen: walking in the lobby (upgrade signs, gardens), then over
-- the start line and steering the herd. The server is told only the choices; money and
-- levels come back as attributes.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Rules = require(Shared:WaitForChild("Rules"))
local Layout = require(Shared:WaitForChild("Layout"))

local Controllers = script.Parent:WaitForChild("Controllers")
local Steering = require(Controllers:WaitForChild("Steering"))
local Herd = require(Controllers:WaitForChild("Herd"))
local Course = require(Controllers:WaitForChild("Course"))
local Fx = require(Controllers:WaitForChild("Fx"))
local Sfx = require(Controllers:WaitForChild("Sfx"))
local Hud = require(Controllers:WaitForChild("Hud"))
local Lobby = require(Controllers:WaitForChild("Lobby"))
local GardenShop = require(Controllers:WaitForChild("GardenShop"))
local Shop = require(Controllers:WaitForChild("Shop"))
local AnimalBook = require(Controllers:WaitForChild("AnimalBook"))
local Paper = require(Controllers:WaitForChild("Paper"))
local AdminPanel = require(Controllers:WaitForChild("AdminPanel"))

local AFTER = 1.4 -- seconds from the last hit back to the start: time to see the stars
local CROSSING = 3 -- seconds of the herd running to the garden
local showResult -- defined below
local speed = Balance.Speed * Layout.StudsPerPercent

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
workspace:WaitForChild("Map")

-- "Level" comes last, when the saved game is loaded
while not player:GetAttribute("Level") do
	player:GetAttributeChangedSignal("Level"):Wait()
end
local lane = player:GetAttribute("Lane")
local laneX = Layout.laneX(lane)

Steering.init(player:WaitForChild("PlayerGui"))
Herd.init()
Fx.init()
Sfx.init()
Course.init()

local state = "ready" -- ready, starting, run, over, cross, result
local run -- the current run
local herdX = 0
local slide = 0 -- sideways speed on ice
local shake = 0
local timer = 0
local lastZ -- where I stood a frame ago, to see the step over the start line
local puff = 0

local function character()
	local model = player.Character
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 then
		return model, humanoid, root
	end
	return nil
end

local function levels()
	return {
		Herd = player:GetAttribute("Herd") or 0,
		Horns = player:GetAttribute("Horns") or 0,
		Money = player:GetAttribute("MoneyLevel") or 0,
	}
end

local function specialAt(track)
	for _, event in track.Events do
		if event.Special then
			return event.At
		end
	end
	return 0
end

local function powerOf(attempt)
	local special = if attempt.sim.Special then Rules.unit(attempt.track.Special, attempt.sim.Strength) else 0
	return Rules.power(attempt.sim.Herd, attempt.sim.Strength) + special
end

local function drawHerd()
	Herd.sync(run.sim.Herd, if run.sim.Special then run.track.Special else nil)
	local power = powerOf(run)
	Course.colour(power, run.sim.Strength)
end

-- The level of the next run (the road he picked, or on), and whether it is ridden again
local function chosen()
	local frontier = player:GetAttribute("Level") or 1
	local level = Rules.chosen(frontier, player:GetAttribute("Pick") or 0)
	return level, level ~= frontier
end

local function stuckNow()
	local _, replay = chosen()
	return if replay then 0 else player:GetAttribute("Stuck") or 0
end

-- The walls of the next run stand beyond the line, to be seen from the lobby
local function prepare()
	local upgrades = levels()
	local level, replay = chosen()
	local track = Rules.trackFor(level)
	run = {
		track = track,
		replay = replay,
		sim = Rules.begin(upgrades, stuckNow()),
		choices = table.create(#track.Events, 0),
		percent = 0,
		next = 1,
	}
	Herd.reset()
	Course.build(track, lane)
	Course.colour(powerOf(run), run.sim.Strength)
end

local function firstWall(track)
	for _, event in track.Events do
		if event.Wall then
			return Rules.hardness(track, event)
		end
	end
	return 0
end

local function refresh()
	local cash = player:GetAttribute("Money") or 0
	Hud.money(cash)
	Hud.gems(player:GetAttribute("Gems") or 0)
	Hud.roads(player:GetAttribute("Level") or 1, player:GetAttribute("Pick") or 0)
	if run then
		local stuck = stuckNow()
		Hud.shop(levels(), cash, stuck, firstWall(run.track))
		Lobby.signs(levels(), cash, stuck)
	end
end

local function place(z)
	local model = character()
	if model then
		model:PivotTo(CFrame.new(laneX, 4, z))
	end
	lastZ = nil
end

-- `result` = what to say about the run that just ended, nil before the first one
local function toReady(result)
	local back = state ~= "ready"
	state = "ready"
	herdX = 0
	Steering.setEnabled(false, 0)
	GuiService.TouchControlsEnabled = true
	if back then
		place(Layout.ReturnZ)
	end
	prepare()
	refresh()
	Hud.hint(nil)
	Hud.showMenu(result)
end

local function start()
	if state ~= "ready" or not character() then
		return
	end
	state = "starting"
	Sfx.play("Click")
	Shop.close()
	AnimalBook.close()
	Hud.hideMenu()
	GuiService.TouchControlsEnabled = false
	place(Layout.StartZ) -- RUN may be pressed from a garden
	local answer = Remotes.StartRun:InvokeServer()
	if state ~= "starting" then
		return
	end
	if not answer then
		toReady()
		return
	end
	run.track = Rules.trackFor(answer.Level)
	run.replay = answer.Level ~= player:GetAttribute("Level")
	run.sim = Rules.begin(answer.Upgrades, answer.Stuck)
	run.money, run.treasures = answer.Upgrades.Money, 0 -- for the sum over the road
	run.boost = answer.Boost
	Course.build(run.track, lane)
	drawHerd()
	herdX = 0
	Steering.setEnabled(true, 0)
	slide = 0
	if run.track.Ice then
		Hud.hint("ICE! The herd slides!")
	elseif run.track.Whirls then
		Hud.hint("Whirlpools! Hold on!")
	else
		Hud.steerHint()
	end
	Sfx.play("Go")
	Sfx.play("Goat")
	task.delay(3, function()
		if state == "run" then
			Hud.hint(nil)
		end
	end)
	state = "run"
end

local function buy(kind)
	if state == "ready" then
		Remotes.Buy:InvokeServer(kind)
	end
end

local function pickRoad(road)
	if state == "ready" then
		Remotes.PickRoad:InvokeServer(road)
	end
end

local function buyGarden(id)
	if state == "ready" then
		Remotes.BuyGarden:InvokeServer(id)
	end
end

local function buyBoost(key)
	if state == "ready" then
		Remotes.BuyBoost:InvokeServer(key)
	end
end

local function over()
	Herd.grow(1)
	state = "over"
	timer = 0
	Steering.setEnabled(false)
	Hud.hint(nil)
end

-- where the middle of the thing at `event` is: a half of the road, or where the herd goes
local function spotOf(event, z)
	return Vector3.new(laneX + event.Side * Layout.LaneWidth / 4, 14, z)
end

local function broken(index, event)
	Course.shatter(index)
	Rules.digest(run.sim)
	Herd.grow(1)
	shake = 2.2
	Sfx.play("Break")
	Sfx.play("Boards")
	if event.Wall then
		Hud.pop(Vector3.new(laneX, 14, Layout.frontZ(event.At)), "+$" .. Rules.format(Rules.wallPay(run.track, index)
				* Rules.effect("Money", run.money) * run.boost),
			Color3.fromRGB(255, 201, 40))
	end
	if event.Inside then
		local kind = if event.Special then run.track.Special else event.Inside.Animal
		Sfx.play(if kind == "Elephant" or kind == "Rhino" then "Elephant"
			elseif kind == "Lion" or kind == "Tiger" then "Roar" else "Goat")
	end
	if event.Treasure then
		run.treasures += 1
		Sfx.play("Coins")
		Hud.pop(spotOf(event, Layout.frontZ(event.At)),
			"+$" .. Rules.format(run.boost * Rules.pay(run.track, 0, levels().Money, false, 1)
				- run.boost * Rules.pay(run.track, 0, levels().Money, false)), Color3.fromRGB(255, 201, 40))
	elseif event.Special then
		run.sim.Special = true
		Hud.pop(spotOf(event, Layout.frontZ(event.At)), "GOLDEN!", Color3.fromRGB(255, 201, 40))
	elseif event.Inside then
		Rules.join(run.sim.Herd, event.Inside)
		Hud.pop(spotOf(event, Layout.frontZ(event.At)), "+" .. Rules.format(Rules.joinPower(event.Inside, run.sim.Strength)),
			Color3.fromRGB(156, 240, 79))
	end
	run.ram = nil
	run.next = index + 1
	drawHerd()
	if event.At == 100 then
		run.percent = 100
		run.win = true
		over()
	end
end

local function ramming(dt)
	local ram = run.ram
	ram.acc += dt * ram.rate
	local wallZ = Layout.frontZ(ram.event.At)
	-- a big herd arrives in bunches: the whole bunch counts, two of it are seen to hit
	while ram.acc >= 1 and ram.left > 0 do
		local golden = run.sim.Special and Rules.count(run.sim.Herd) == 0
		local animal, count, left = Rules.ram(run.sim, run.track, ram.left, ram.acc)
		if not animal then
			break
		end
		ram.acc -= count
		ram.left = left
		local x = if ram.event.Cage then laneX + ram.event.Side * Layout.LaneWidth / 4
			elseif ram.half then laneX + ram.half * Layout.LaneWidth / 4
			else laneX + herdX * 0.5
		for _ = 1, math.min(count, 2) do
			Herd.ram(animal, golden, Vector3.new(x, 0, wallZ + 1), laneX)
		end
		Course.hit(ram.index, left)
		shake = math.min(0.9, shake + 0.25)
	end
	if ram.left <= 1e-9 then
		broken(ram.index, ram.event)
	elseif Rules.count(run.sim.Herd) == 0 and not run.sim.Special then
		drawHerd()
		if ram.event.Wall then
			run.lostAt = Rules.percentAt(ram.event, ram.left, ram.hard) -- the bar shows what the card says
		end
		over()
	end
end

local function running(dt)
	if run.ram then
		ramming(dt)
		return
	end
	local index = run.next
	local event = run.track.Events[index]
	local nextPercent = run.percent + Balance.Speed * dt
	if not event or nextPercent < event.At then
		if event and event.Hazard and nextPercent >= event.At - Balance.Hazard.Jump then
			Course.leap(index)
		end
		run.percent = nextPercent
		return
	end
	run.percent = event.At
	run.next = index + 1
	if event.Gate then
		local side = if herdX < 1 then 1 else 2 -- who does not steer takes the left one
		run.choices[index] = side
		Rules.join(run.sim.Herd, event.Gate[side])
		Sfx.play(if event.Gate[side].Times then "Times" else "Gate")
		Fx.sparks(Vector3.new(laneX + herdX, 4, Layout.frontZ(event.At) - 1), 14)
		Course.remove(index)
		drawHerd()
		local what = event.Gate[side]
		Hud.pop(Vector3.new(laneX + herdX, 12, Layout.frontZ(run.percent)),
			if what.Evolve then "EVOLVE!" elseif what.Times then "x" .. what.Times else "+" .. Rules.format(Rules.joinPower(what, run.sim.Strength)),
			Color3.fromRGB(156, 240, 79))
	elseif event.Hazard then
		-- safe is only who is clearly on the other half
		local caught = herdX * event.Side > -Layout.CageReach
		Course.passed(index, caught)
		local at = Vector3.new(laneX + herdX, 0, Layout.frontZ(event.At))
		if caught then
			run.choices[index] = 1
			local mummy = event.Hazard == "Mummy"
			Herd.caught(Rules.catch(run.sim.Herd), at, laneX, if mummy then Color3.fromRGB(233, 224, 196) else nil)
			Hud.pop(at + Vector3.new(0, 12, 0),
				if mummy then "WRAPPED!" elseif event.Hazard == "Crater" then "OOPS!" else "ROAR!", Color3.fromRGB(255, 138, 120))
			shake = 1.2
			drawHerd()
		elseif event.Hazard == "Crater" then
			Herd.jump()
			Sfx.play("Go")
			Hud.pop(at + Vector3.new(0, 14, 0), "WHEEE!", Color3.fromRGB(156, 240, 79))
		end
	elseif event.Crane or event.Cake then
		-- taken by who is clearly on that half, as with a cage
		local got = herdX * event.Side >= Layout.CageReach
		Course.passed(index, got)
		if got then
			run.choices[index] = 1
			if event.Crane then
				Rules.reinforce(run.sim.Herd)
			else
				Rules.feed(run.sim)
				Herd.grow(1.45)
			end
			Sfx.play("Times")
			Hud.pop(Vector3.new(laneX + herdX, 14, Layout.frontZ(event.At)),
				if event.Crane then `+{math.floor(Balance.Crane.Share * 100 + 0.5)}% HERD!`
				else `x{Balance.Cake.Strength} POWER!`, Color3.fromRGB(156, 240, 79))
			drawHerd()
		end
	elseif event.Cage and herdX * event.Side < Layout.CageReach then
		task.delay(0.6, Course.remove, index)
	else
		if event.Cage then
			run.choices[index] = 1
		end
		local side, half
		if event.Split then
			side = if herdX < 1 then 1 else 2
			half = if side == 1 then -1 else 1
			run.choices[index] = side
			Course.choose(index, side)
		end
		local hard = Rules.hardness(run.track, event, side)
		run.next = index
		run.ram = { index = index, event = event, hard = hard, left = hard, acc = 0.6, half = half,
			rate = Rules.ramRate(Rules.count(run.sim.Herd)) }
	end
end

function showResult()
	state = "result"
	local result = Remotes.FinishRun:InvokeServer(run.choices)
	if state ~= "result" then
		return
	end
	if not result then
		toReady()
		return
	end
	Sfx.play(if result.Win then "Win" else "Coins")
	local percent = `NEW BEST! {math.floor(result.Percent)}%`
	local info = { pay = "+$" .. Rules.format(result.Pay), rows = result.Rows, win = result.Win, replay = result.Replay,
		road = result.Road }
	if result.Gems > 0 then
		info.pay ..= `   +{result.Gems} GEMS`
	end
	if result.Win then
		local pet = Balance.Pets[run.track.Special]
		local golden = if pet then pet.Name else `golden {string.lower(run.track.Special)}`
		info.title = if run.track.Id == "Zoo" then "YOU BROKE OUT!" else "YOU MADE IT!"
		info.say = if result.Special then `The {golden} is in your garden!`
			else `The {golden} stayed behind.`
		if result.Next then
			info.say ..= ` Next: {result.Next}`
		end
	elseif result.Close then
		info.title = `SO CLOSE! {Rules.format(result.Left)} left`
		info.say = if result.Record then percent else nil
	elseif result.Record then
		info.title = percent
	end
	toReady(info)
end

local function garden()
	local n = player:GetAttribute("Plot")
	return Layout.plot(if n and n > 0 then n else 1)
end

local function cross()
	state = "cross"
	timer = 0
	local home = garden()
	-- the herd comes in through the gate: not all who ran, only those who will live there
	Herd.sync(Lobby.arrivals(if run.sim.Special then run.track.Special else nil),
		if run.sim.Special then run.track.Special else nil)
	Herd.gather(home * Vector3.new(0, 0, -Layout.PlotDeep), 10)
	Herd.walkTo(home.Position, Layout.PlotDeep * 0.6)
end

local function follow()
	local _, humanoid, root = character()
	if not root then
		return
	end
	-- jumping is for the lobby only
	local free = state == "ready"
	humanoid.JumpPower = if free then StarterPlayer.CharacterJumpPower else 0
	humanoid.JumpHeight = if free then StarterPlayer.CharacterJumpHeight else 0
	if state == "ready" then
		-- free walking; over the start line on the road = off he goes
		humanoid.WalkSpeed = Layout.LobbySpeed
		if humanoid.MoveDirection.Magnitude > 0.1 then
			Hud.closeOffer(true) -- he walks: the signs are there for him
		end
		local z = root.Position.Z
		if lastZ and lastZ > Layout.StartZ and z <= Layout.StartZ
			and math.abs(root.Position.X - laneX) <= Layout.LaneWidth / 2 then
			task.spawn(start)
		end
		lastZ = z
		return
	end
	local velocity = Vector3.zero
	if state == "run" then
		local target = Vector3.new(laneX + herdX, root.Position.Y, Layout.frontZ(run.percent) + Layout.KeeperBehind)
		velocity = (target - root.Position) * 5
		if not run.ram then
			velocity += Vector3.new(0, 0, -speed)
		end
	end
	humanoid.WalkSpeed = math.min(velocity.Magnitude, speed * 1.6)
	humanoid:Move(if velocity.Magnitude > 0.5 then velocity.Unit else Vector3.zero, false)
end

-- The camera of the web trial: behind and a bit above, straight down the lane, the herd in
-- the lower part of the screen and the horizon in the upper third
local function camera(dt)
	local view = workspace.CurrentCamera
	-- the run starts with the camera behind the START arch: it would fill the screen
	local arch = workspace.Map:FindFirstChild("StartArch")
	if arch then
		for _, face in arch:GetChildren() do
			if face:IsA("SurfaceGui") then
				face.Enabled = state == "ready" or state == "cross"
			end
		end
	end
	if state == "ready" then
		-- the usual Roblox camera in the lobby
		if view.CameraType ~= Enum.CameraType.Custom then
			local _, humanoid = character()
			view.CameraType = Enum.CameraType.Custom
			view.CameraSubject = humanoid
			view.FieldOfView = 70
		end
		Course.horizon(laneX, 0)
		return
	end
	view.CameraType = Enum.CameraType.Scriptable
	local size = view.ViewportSize
	-- a tall phone stands farther so that the whole road fits
	local back = math.clamp(size.Y / math.max(1, size.X) * 1.6, 1, 2)
	local focus = Vector3.new(laneX, 0, Layout.frontZ(run.percent))
	local eye = focus + Vector3.new(0, 16, 30) * back
	local look = eye + Vector3.new(0, -8, -30)
	if state == "cross" then
		local home = garden()
		eye = home * (Vector3.new(0, 30, -42) * back)
		look = home.Position
	end
	shake = math.max(0, shake - dt * 3)
	local jolt = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * shake
	view.CFrame = CFrame.lookAt(eye + jolt, look + jolt)
	view.FieldOfView = 62 + math.max(0, shake - 0.9) * 6 -- a kick when a wall gives way
	Course.horizon(laneX, focus.Z)
end

local function transparency(model, value)
	for _, child in model:GetDescendants() do
		if child:IsA("BasePart") or child:IsA("Decal") then
			child.LocalTransparencyModifier = value
		end
	end
end

-- On a run the others are out of the way, in the lobby everybody is seen
local wasHidden = false
local function hide()
	local hidden = state ~= "ready"
	if not hidden and not wasHidden then
		return
	end
	wasHidden = hidden
	for _, other in Players:GetPlayers() do
		local model = other.Character
		if model and other ~= player then
			transparency(model, if hidden then 1 else 0)
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.DisplayDistanceType = if hidden
					then Enum.HumanoidDisplayDistanceType.None
					else Enum.HumanoidDisplayDistanceType.Viewer
			end
		end
	end
end

local function step(dt)
	dt = math.min(dt, 0.1)
	local wanted = Steering.update(dt)
	if state == "run" then
		if run.track.Ice then
			local step = math.min(dt, 1 / 30) -- a hitch must not fling the herd
			slide += ((wanted - herdX) * Balance.Ice.Pull - slide * Balance.Ice.Drag) * step
			herdX += slide * step
			if math.abs(herdX) > Layout.SteerHalf then
				herdX, slide = math.sign(herdX) * Layout.SteerHalf, 0
			end
		else
			herdX += (wanted - herdX) * math.min(1, dt * 11)
		end
		-- a whirlpool drags the herd to its side while it is near
		for _, whirl in run.track.Whirls or {} do
			if run.percent > whirl.At - Balance.Whirl.Before and run.percent < whirl.At + Balance.Whirl.After
				and not run.ram then
				local drag = whirl.Side * Balance.Whirl.Pull * math.min(1, dt * 11)
				herdX = math.clamp(herdX + drag, -Layout.SteerHalf, Layout.SteerHalf)
			end
		end
		running(dt)
	elseif state == "over" then
		timer += dt
		if timer >= AFTER then
			if run.win then
				cross()
			else
				task.spawn(showResult)
			end
		end
	elseif state == "cross" then
		timer += dt
		if timer >= CROSSING then
			task.spawn(showResult)
		end
	end

	local percent = run.percent
	local front = Vector3.new(laneX + herdX, 0, Layout.frontZ(percent))
	Herd.update(dt, os.clock(), front, state == "run" and not run.ram, state == "run")
	puff -= dt
	if state == "run" and not run.ram and puff <= 0 then
		puff = 0.14
		Fx.dust(front + Vector3.new(math.random(-3, 3), 0.8, 9), false)
	end
	Fx.update(dt)
	local home = run.win and (state == "cross" or state == "result")
	Lobby.update(dt, state == "ready",
		if home then { golden = if run.sim.Special then run.track.Special else nil } else nil)
	GardenShop.update(state == "ready")
	AdminPanel.update(state == "ready")
	if state == "run" or state == "over" or state == "cross" then
		-- as the server will count it; what is hit of a wall counts as way gone
		local ram = run.ram
		local gone = run.lostAt or (if ram and ram.event.Wall then Rules.percentAt(ram.event, ram.left, ram.hard) else percent)
		Hud.earned(Rules.pay(run.track, gone, run.money, false, run.treasures) * (run.boost or 1))
	end
	Hud.power(if state == "run" then Herd.kid else nil, powerOf(run), herdX > 4)
	Hud.progress(run.lostAt or percent, if run.replay then 0 else player:GetAttribute("Best") or 0, specialAt(run.track))
end

local bought = levels()
player.CameraMinZoomDistance = 22 -- the herd needs room on the screen
Lobby.init(buy)
GardenShop.init(buyGarden)
Paper.init()
Hud.init(start, buy, pickRoad, function()
	AnimalBook.close()
	if Shop.isOpen() then
		Shop.close()
	else
		Shop.open()
	end
end, function()
	Shop.close()
	if AnimalBook.isOpen() then
		AnimalBook.close()
	else
		AnimalBook.open()
	end
end)
Shop.init(buyGarden, buyBoost)
AnimalBook.init()
toReady()
task.spawn(AdminPanel.init)
for _, name in { "Money", "Herd", "Horns", "MoneyLevel", "Level", "Pick", "Gems", "Garden" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		if state == "ready" then
			prepare()
		end
		refresh()
		Shop.update()
		AnimalBook.update()
		local now = levels()
		if now.Herd > bought.Herd or now.Horns > bought.Horns or now.Money > bought.Money then
			Sfx.play("Buy")
		end
		bought = now
	end)
end
-- the time of the boost ticks every second: only its own corner and the shop follow it
local function boostChanged()
	Hud.boost(player:GetAttribute("Boost") or 0)
	Shop.update()
end
player:GetAttributeChangedSignal("Boost"):Connect(boostChanged)
player:GetAttributeChangedSignal("Pass_" .. Balance.DoubleGems.Key):Connect(Shop.update)
boostChanged()
workspace:GetAttributeChangedSignal("HerdTest"):Connect(function()
	if run then
		drawHerd()
	end
end)
player.CharacterAdded:Connect(function()
	toReady()
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable -- set anew for the new avatar
end)

RunService:BindToRenderStep("StampedeWalk", Enum.RenderPriority.Input.Value + 1, follow)
RunService:BindToRenderStep("StampedeGame", Enum.RenderPriority.Camera.Value + 1, function(dt)
	step(dt)
	camera(dt)
	hide()
end)
