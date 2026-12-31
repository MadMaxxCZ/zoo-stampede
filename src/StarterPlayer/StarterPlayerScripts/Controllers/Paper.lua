-- On a run my own avatar is a paper cut-out, so that it belongs to the drawn world: flat
-- colours, a thick ink line, and it hops like the animals. In the lobby everybody is 3D. The real avatar stays
-- where it is and is only not drawn. Other players stay as they are: one cut-out is 18
-- copies of an avatar, too many for a full server on a phone.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Art = require(ReplicatedStorage.Shared.Art)

local Paper = {}

local LINE = 0.02 -- thickness of the ink line, part of the picture
local TOWARD = 3 -- nearer the camera by this, or the road hides the feet

local player = Players.LocalPlayer
local current -- { character, board, front, back }
local wanted = false -- is a run on

local function copy(character)
	local model = character:Clone()
	for _, item in model:GetDescendants() do
		if item:IsA("LuaSourceContainer") or item:IsA("Highlight") or item:IsA("BillboardGui") or item:IsA("Sound") then
			item:Destroy()
		elseif item:IsA("BasePart") or item:IsA("Decal") then
			item.LocalTransparencyModifier = 0
		end
	end
	model.HumanoidRootPart.Anchored = true
	model.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	model:PivotTo(CFrame.new())
	return model
end

-- one side of the figure: the picture in colour over eight dark ones pushed around it
local function side(character, parent, direction, centre, wide)
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = 1
	local distance = wide / 2 / math.tan(math.rad(6))
	for i = 0, 8 do
		local angle = i * math.pi / 4
		local view = Instance.new("ViewportFrame")
		view.BackgroundTransparency = 1
		view.Size = UDim2.fromScale(1, 1)
		view.ZIndex = if i == 8 then 2 else 1
		if i == 8 then
			view.Ambient = Color3.new(1, 1, 1)
			view.LightColor = Color3.new(0, 0, 0)
		else
			view.Position = UDim2.fromScale(math.cos(angle) * LINE, math.sin(angle) * LINE)
			view.ImageColor3 = Art.Ink
		end
		local world = Instance.new("WorldModel") -- layered clothing needs one
		world.Parent = view
		copy(character).Parent = world
		local camera = Instance.new("Camera")
		camera.FieldOfView = 12 -- nearly no perspective, as a drawing
		camera.CFrame = CFrame.lookAt(centre + direction.Unit * distance, centre)
		camera.Parent = view
		view.CurrentCamera = camera
		view.Parent = frame
	end
	frame.Parent = parent
	return frame
end

local function build(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	local wasArchivable = character.Archivable
	character.Archivable = true
	for _, item in character:GetDescendants() do
		item.Archivable = true
	end
	local probe = copy(character)
	local box, size = probe:GetBoundingBox()
	probe:Destroy()
	local centre, wide = box.Position, math.max(size.X, size.Y) * 1.2

	-- a ViewportFrame is drawn in a billboard only when the billboard lives in PlayerGui
	local board = Instance.new("BillboardGui")
	board.Name = "Paper"
	board.ResetOnSpawn = false
	board.Adornee = root
	board.Size = UDim2.fromScale(wide, wide)
	board.StudsOffsetWorldSpace = Vector3.new(0, centre.Y, 0)
	board.StudsOffset = Vector3.new(0, 0, TOWARD)
	board.LightInfluence = 0
	board.MaxDistance = 800
	board.Enabled = false -- until a run
	board.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.Position = UDim2.fromScale(0.5, 0.5 + size.Y / 2 / wide)
	shadow.Size = UDim2.fromScale(0.62, 0.11)
	shadow.BackgroundColor3 = Art.Ink
	shadow.BackgroundTransparency = 0.78
	shadow.BorderSizePixel = 0
	shadow.ZIndex = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = shadow
	shadow.Parent = board

	local back = side(character, board, Vector3.new(0, 0.25, 1), centre, wide)
	local front = side(character, board, Vector3.new(0, 0.08, -1), centre, wide)
	front.Visible = false
	board.Parent = player.PlayerGui
	character.Archivable = wasArchivable
	return { character = character, board = board, front = front, back = back, wide = wide }
end

local function drop()
	if current then
		current.board:Destroy()
		current = nil
	end
end

local function added(character)
	drop()
	if not player:HasAppearanceLoaded() then
		player.CharacterAppearanceLoaded:Wait()
	end
	character:WaitForChild("HumanoidRootPart")
	character:WaitForChild("Humanoid")
	task.wait(1) -- layered clothing is fitted a moment after it arrives
	if player.Character == character then
		drop()
		current = build(character)
	end
end

local function hideAvatar(character, hidden)
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			item.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

local function built()
	return current ~= nil and current.character == player.Character
end

-- is my avatar drawn as the cut-out now
function Paper.ready()
	return wanted and built()
end

function Paper.show(on)
	wanted = on
	if built() then
		if current.board.Enabled and not on then
			hideAvatar(current.character, false)
		end
		current.board.Enabled = on
	end
end

local function update()
	if not Paper.ready() then
		return
	end
	local character = current.character
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	hideAvatar(character, true)
	current.board.Enabled = true

	-- nearer the camera looks bigger, so the picture is shrunk by the same
	local away = (workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude
	local size = current.wide * math.max(0.5, (away - TOWARD) / away)
	current.board.Size = UDim2.fromScale(size, size)

	-- the face is seen when the avatar comes towards the camera
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local view = workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
	local towards = look.Magnitude > 0.1 and view.Magnitude > 0.1 and look.Unit:Dot(view.Unit) < -0.35
	current.front.Visible = towards
	current.back.Visible = not towards

	local moving = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 1
	local wave = if moving then math.sin(os.clock() * 9) else 0
	for _, frame in { current.front, current.back } do
		frame.Position = UDim2.fromScale(0, -math.abs(wave) * 0.08)
		frame.Rotation = wave * 3
	end
end

function Paper.init()
	player.CharacterAdded:Connect(added)
	if player.Character then
		task.spawn(added, player.Character)
	end
	-- after the camera scripts, which set the transparency of my avatar too
	RunService:BindToRenderStep("StampedePaper", Enum.RenderPriority.Last.Value, update)
end

return Paper
