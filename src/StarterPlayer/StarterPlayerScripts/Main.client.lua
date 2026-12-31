-- One player's game on his screen: walk past the signs, cross the line, steer the herd, see
-- the card. The server is told only the choices; money and levels come back as attributes.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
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
local Hud = require(Controllers:WaitForChild("Hud"))

local TRACK = 1
local AFTER = 0.75 -- seconds from the last hit to the card
local CROSSING = 3 -- seconds of the herd running to the island
local speed = Balance.Speed * Layout.StudsPerPercent

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local map = workspace:WaitForChild("Map")

while not player:GetAttribute("Lane") do
	player:GetAttributeChangedSignal("Lane"):Wait()
end
local lane = player:GetAttribute("Lane")
local laneX = Layout.laneX(lane)

Steering.init(player:WaitForChild("PlayerGui"))
Herd.init()
Course.init()
Hud.init()

local state = "ready" -- ready, starting, run, over, cross, card
local run -- the current run
local herdX = 0
local shake = 0
local timer = 0
local islandAnimals = {}
local buying, lastBuy = nil, 0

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

local function boards()
	local result = {}
	local folder = map:FindFirstChild("Signs" .. lane)
	for kind in Balance.Upgrades do
		local model = folder and folder:FindFirstChild(kind)
		local board = model and model:FindFirstChild("Board")
		if board then
			result[kind] = board
		end
	end
	return result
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
	local special = if attempt.sim.Special then Balance.Power[attempt.track.Special] * attempt.sim.Strength else 0
	return Rules.power(attempt.sim.Herd, attempt.sim.Strength) + special
end

local function drawHerd()
	Herd.sync(run.sim.Herd, if run.sim.Special then run.track.Special else nil)
	local power = powerOf(run)
	Course.colour(power)
end

-- The herd of the current levels waiting beyond the line
local function prepare()
	local upgrades = levels()
	local track = Rules.trackFor(TRACK, player:GetAttribute("Round") or 0)
	run = {
		track = track,
		sim = Rules.begin(upgrades, player:GetAttribute("Stuck") or 0),
		choices = table.create(#track.Events, 0),
		percent = 0,
		next = 1,
	}
	Herd.reset()
	Course.build(track, lane)
	drawHerd()
end

local function refresh()
	local cash = player:GetAttribute("Money") or 0
	Hud.money(cash)
	Hud.signs(boards(), levels(), cash)
end

local function toReady()
	state = "ready"
	herdX = 0
	Steering.setEnabled(false, 0)
	GuiService.TouchControlsEnabled = true
	Hud.hideCard()
	prepare()
	refresh()
	Hud.hint(if (player:GetAttribute("Money") or 0) == 0 then "Run forward!" else nil)
end

local function runAgain()
	local model, humanoid = character()
	if model then
		humanoid.WalkSpeed = 16
		model:PivotTo(CFrame.new(laneX, 4, Layout.SpawnZ))
	end
	toReady()
end

local function start()
	state = "starting"
	local answer = Remotes.StartRun:InvokeServer()
	if state ~= "starting" then
		return
	end
	if not answer then
		state = "ready"
		return
	end
	run.track = Rules.trackFor(TRACK, answer.Round)
	run.sim = Rules.begin(answer.Upgrades, answer.Stuck)
	drawHerd()
	local _, _, root = character()
	herdX = if root then math.clamp(root.Position.X - laneX, -Layout.SteerHalf, Layout.SteerHalf) else 0
	Steering.setEnabled(true, herdX)
	GuiService.TouchControlsEnabled = false
	Hud.hint("Drag to steer!")
	task.delay(3, function()
		if state == "run" then
			Hud.hint(nil)
		end
	end)
	state = "run"
end

local function over()
	state = "over"
	timer = 0
	Steering.setEnabled(false)
	Hud.hint(nil)
end

local function broken(index, event)
	Course.shatter(index)
	shake = 1.2
	if event.Special then
		run.sim.Special = true
	elseif event.Inside then
		Rules.join(run.sim.Herd, event.Inside)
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
	while ram.acc >= 1 and ram.left > 1e-9 do
		ram.acc -= 1
		local golden = run.sim.Special and Rules.count(run.sim.Herd) == 0
		local animal, left = Rules.ramOne(run.sim, run.track, ram.left)
		if not animal then
			break
		end
		ram.left = left
		local x = if ram.event.Cage then laneX + ram.event.Side * Layout.LaneWidth / 4 else laneX + herdX * 0.5
		Herd.ram(animal, golden, Vector3.new(x, 0, wallZ + 1), laneX)
		Course.hit(ram.index, left)
		shake = math.min(0.7, shake + 0.16)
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
		run.percent = nextPercent
		return
	end
	run.percent = event.At
	run.next = index + 1
	if event.Gate then
		local side = if herdX < 1 then 1 else 2 -- who does not steer takes the left one
		run.choices[index] = side
		Rules.join(run.sim.Herd, event.Gate[side])
		Course.remove(index)
		drawHerd()
	elseif event.Cage and herdX * event.Side < Layout.CageReach then
		task.delay(0.6, Course.remove, index)
	else
		if event.Cage then
			run.choices[index] = 1
		end
		local hard = Rules.hardness(run.track, event)
		run.next = index
		run.ram = { index = index, event = event, hard = hard, left = hard, acc = 0.6,
			rate = Rules.ramRate(Rules.count(run.sim.Herd)) }
	end
end

local function showCard()
	state = "card"
	local result = Remotes.FinishRun:InvokeServer(run.choices)
	if state ~= "card" then
		return
	end
	if not result then
		runAgain()
		return
	end
	local percent = `NEW BEST! {math.floor(result.Percent)}%`
	local info = { pay = "+$" .. Rules.format(result.Pay), button = "RUN AGAIN", win = result.Win }
	if result.Win then
		info.title = "YOU BROKE OUT!"
		info.say = if result.Special then "The golden goat is safe on your island!" else "The golden goat is still waiting."
		info.button = "NEXT"
	elseif result.Close then
		info.title = `SO CLOSE! {Rules.format(result.Left)} left`
		info.say = if result.Record then percent else nil
	elseif result.Record then
		info.title = percent
	end
	Hud.card(info, runAgain)
	refresh()
end

local function cross()
	state = "cross"
	timer = 0
	local x = Layout.islandX(lane)
	-- from the end of the track straight to the foot of the bridge, then over it
	Herd.gather(Vector3.new(laneX, 0, Layout.IslandZ), 10)
	Herd.walkTo(Vector3.new(x, 0, Layout.IslandZ), Layout.IslandSize * 0.6)
	if run.sim.Special then
		local golden = Herd.model(run.track.Special, true)
		golden.CFrame = CFrame.new(x + #islandAnimals % 5 * 5 - 10, Herd.ground(run.track.Special) + 1,
			Layout.IslandZ - 8) * CFrame.Angles(0, if lane == 1 then -math.pi / 2 else math.pi / 2, 0)
		golden.Parent = workspace
		table.insert(islandAnimals, golden)
		Herd.removeGolden()
	end
end

-- Buying by running up to a sign
local function shop(root)
	local near
	for kind, board in boards() do
		local offset = root.Position - board.Position
		if math.abs(offset.X) < 4.5 and offset.Z > -2 and offset.Z < 5 then
			near = kind
		end
	end
	if near and (near ~= buying or os.clock() - lastBuy > 0.8) then
		lastBuy = os.clock()
		task.spawn(function()
			Remotes.Buy:InvokeServer(near)
		end)
	end
	buying = near
end

local function follow()
	local _, humanoid, root = character()
	if not root then
		return
	end
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	if state == "ready" then
		humanoid.WalkSpeed = 16
		return
	end
	local velocity = Vector3.zero
	if state == "run" then
		local target = Vector3.new(laneX + herdX, root.Position.Y, Layout.StartZ - run.percent * Layout.StudsPerPercent)
		velocity = (target - root.Position) * 5
		if not run.ram then
			velocity += Vector3.new(0, 0, -speed)
		end
	end
	humanoid.WalkSpeed = math.min(velocity.Magnitude, speed * 1.6)
	humanoid:Move(if velocity.Magnitude > 0.5 then velocity.Unit else Vector3.zero, false)
end

local function camera(dt)
	local view = workspace.CurrentCamera
	view.CameraType = Enum.CameraType.Scriptable
	local _, _, root = character()
	if not root then
		return
	end
	local size = view.ViewportSize
	local back = math.clamp(size.Y / math.max(1, size.X), 1, 1.7) -- a tall phone needs to stand farther
	local focus = Vector3.new(laneX + (root.Position.X - laneX) * 0.5, 0, root.Position.Z)
	local eye = focus + Vector3.new(0, 19, 21) * back
	local look = focus + Vector3.new(0, 0, -19)
	if state == "cross" then
		local island = Vector3.new(Layout.islandX(lane), 0, Layout.IslandZ)
		eye = island + Vector3.new(if lane == 1 then 40 else -40, 34, 30) * back
		look = island
	end
	shake = math.max(0, shake - dt * 3)
	local jolt = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * shake
	view.CFrame = CFrame.lookAt(eye + jolt, look + jolt)
end

local function step(dt)
	dt = math.min(dt, 0.1)
	local _, _, root = character()
	local wanted = Steering.update(dt)
	if state == "run" then
		herdX += (wanted - herdX) * math.min(1, dt * 11)
		running(dt)
	elseif state == "over" then
		timer += dt
		if timer >= AFTER then
			if run.win then
				cross()
			else
				task.spawn(showCard)
			end
		end
	elseif state == "cross" then
		timer += dt
		if timer >= CROSSING then
			task.spawn(showCard)
		end
	elseif state == "ready" and root then
		herdX = math.clamp(root.Position.X - laneX, -Layout.SteerHalf, Layout.SteerHalf) * 0.5
		shop(root)
		if root.Position.Z < Layout.StartZ and math.abs(root.Position.X - laneX) <= Layout.LaneWidth / 2 then
			task.spawn(start)
		end
	end

	local percent = run.percent
	local front = Vector3.new(laneX + herdX, 0, Layout.frontZ(percent))
	Herd.update(dt, os.clock(), front, state == "run" and not run.ram)
	Hud.power(if state == "ready" or state == "run" then root else nil, powerOf(run))
	Hud.progress(run.lostAt or percent, player:GetAttribute("Best") or 0, specialAt(run.track))
end

toReady()
for _, name in { "Money", "Herd", "Horns", "MoneyLevel" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		refresh()
		if state == "ready" then
			prepare()
		end
	end)
end
workspace:GetAttributeChangedSignal("HerdTest"):Connect(function()
	if run then
		drawHerd()
	end
end)
player.CharacterAdded:Connect(function()
	toReady()
end)

RunService:BindToRenderStep("StampedeWalk", Enum.RenderPriority.Input.Value + 1, follow)
RunService:BindToRenderStep("StampedeGame", Enum.RenderPriority.Camera.Value + 1, function(dt)
	step(dt)
	camera(dt)
end)
