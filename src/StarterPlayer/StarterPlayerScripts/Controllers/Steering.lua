-- Where the player wants the herd, -Layout.SteerHalf .. Layout.SteerHalf from the middle of
-- the lane: a finger drags, a mouse points, A and D (or arrows) slide.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Layout = require(ReplicatedStorage.Shared.Layout)

local Steering = {}

local KEY_SPEED = 34 -- studs per second
local DRAG_PART = 0.6 -- this part of the screen width drags from one edge of the lane to the other

local target = 0
local enabled = false
local context, action
local dragFrom, dragTarget

local function clamp(x)
	return math.clamp(x, -Layout.SteerHalf, Layout.SteerHalf)
end

local function width()
	return workspace.CurrentCamera.ViewportSize.X
end

function Steering.init(parent)
	context = Instance.new("InputContext")
	context.Name = "Steer"
	context.Priority = 3000 -- over walking with the same keys
	context.Sink = true
	context.Enabled = false
	action = Instance.new("InputAction")
	action.Name = "Slide"
	action.Type = Enum.InputActionType.Direction1D
	action.Parent = context
	for _, keys in { { Enum.KeyCode.D, Enum.KeyCode.A }, { Enum.KeyCode.Right, Enum.KeyCode.Left } } do
		local binding = Instance.new("InputBinding")
		binding.Up = keys[1]
		binding.Down = keys[2]
		binding.Parent = action
	end
	context.Parent = parent

	UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if enabled and (kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1) then
			dragFrom, dragTarget = input.Position.X, target
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not enabled then
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch and dragFrom then
			target = clamp(dragTarget + (input.Position.X - dragFrom) / (width() * DRAG_PART) * 2 * Layout.SteerHalf)
		elseif input.UserInputType == Enum.UserInputType.MouseMovement then
			target = clamp((input.Position.X - width() / 2) / (width() * DRAG_PART) * 2 * Layout.SteerHalf)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
			dragFrom = nil
		end
	end)
end

function Steering.setEnabled(value, x)
	enabled = value
	context.Enabled = value
	dragFrom = nil
	if x then
		target = clamp(x)
	end
end

function Steering.update(dt)
	local slide = action:GetState()
	if slide ~= 0 then
		target = clamp(target + slide * KEY_SPEED * dt)
	end
	return target
end

return Steering
