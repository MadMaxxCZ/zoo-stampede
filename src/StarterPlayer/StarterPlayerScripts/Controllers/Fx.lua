-- Flying pieces, dust and flashes. Only for the eyes of this player: the pieces are moved
-- here by hand (no physics), so they land on the road and cost a phone very little.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Fx = {}

local MOST = 160 -- pieces in the air at once
local GRAVITY = 95
local FLOOR = 0.4 -- the top of the road
local COLOURS = {
	Color3.fromRGB(255, 201, 40),
	Color3.fromRGB(255, 92, 140),
	Color3.fromRGB(80, 200, 255),
	Color3.fromRGB(130, 235, 90),
	Color3.fromRGB(255, 255, 255),
}

local folder
local flash
local pieces = {}
local parts, frames = {}, {}

local function newPart(size, color, material)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	return p
end

local function between(a, b)
	return a + math.random() * (b - a)
end

-- Sends a part flying; it bounces on the road and fades away
function Fx.throw(part, velocity, life)
	part.Anchored = true
	part.Parent = folder
	table.insert(pieces, {
		part = part,
		pos = part.Position,
		turn = part.CFrame.Rotation,
		velocity = velocity,
		spin = Vector3.new(between(-9, 9), between(-9, 9), between(-9, 9)),
		low = math.min(part.Size.X, part.Size.Y, part.Size.Z) / 2 + FLOOR,
		life = life or between(1.1, 1.8),
		clear = part.Transparency,
	})
	if #pieces > MOST then
		table.remove(pieces, 1).part:Destroy()
	end
end

-- Small bits of wood at the place of a hit
function Fx.splinters(at, count, color)
	for _ = 1, count do
		local p = newPart(Vector3.new(between(0.3, 0.6), between(0.9, 2), 0.3), color)
		p.CFrame = CFrame.new(at + Vector3.new(between(-3, 3), between(-1, 2), 0.8))
			* CFrame.Angles(between(0, 6), between(0, 6), 0)
		Fx.throw(p, Vector3.new(between(-22, 22), between(18, 40), between(6, 28)), between(0.7, 1.1))
	end
end

function Fx.confetti(at, count)
	for i = 1, count do
		local p = newPart(Vector3.new(0.9, 0.9, 0.2), COLOURS[i % #COLOURS + 1], Enum.Material.Neon)
		p.CFrame = CFrame.new(at + Vector3.new(between(-10, 10), between(0, 4), 0))
		Fx.throw(p, Vector3.new(between(-25, 25), between(35, 70), between(-30, 20)), between(1.2, 2))
	end
end

local function emitter(at, texture, color, size, life, speed, count)
	local holder = newPart(Vector3.new(14, 1, 1), color)
	holder.Transparency = 1
	holder.Position = at
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.6, life)
	e.Speed = NumberRange.new(speed * 0.4, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.Rotation = NumberRange.new(0, 360)
	e.Rate = 0
	e.Parent = holder
	holder.Parent = folder
	e:Emit(count)
	Debris:AddItem(holder, life + 0.2)
end

function Fx.dust(at, big)
	emitter(at, "rbxasset://textures/particles/smoke_main.dds", Color3.fromRGB(230, 205, 170),
		if big then 9 else 3.5, if big then 1.1 else 0.6, if big then 34 else 12, if big then 45 else 5)
end

function Fx.sparks(at, count)
	emitter(at, "rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(255, 225, 90), 3, 0.7, 40, count)
end

-- A ring of light that runs out from the middle of a broken wall
function Fx.ring(at)
	local ring = newPart(Vector3.new(0.3, 4, 4), Color3.fromRGB(255, 240, 180), Enum.Material.Neon)
	ring.Shape = Enum.PartType.Cylinder
	ring.CFrame = CFrame.new(at) * CFrame.Angles(0, math.pi / 2, 0)
	ring.Transparency = 0.35
	ring.Parent = folder
	TweenService:Create(ring, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.1, 34, 34), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.4)
end

function Fx.flash()
	flash.Brightness = 0.22
	TweenService:Create(flash, TweenInfo.new(0.3), { Brightness = 0 }):Play()
end

function Fx.update(dt)
	table.clear(parts)
	table.clear(frames)
	for i = #pieces, 1, -1 do
		local a = pieces[i]
		a.life -= dt
		if a.life <= 0 then
			a.part:Destroy()
			table.remove(pieces, i)
			continue
		end
		a.velocity += Vector3.new(0, -GRAVITY * dt, 0)
		a.pos += a.velocity * dt
		if a.pos.Y < a.low then
			a.pos = Vector3.new(a.pos.X, a.low, a.pos.Z)
			a.velocity = Vector3.new(a.velocity.X * 0.6, -a.velocity.Y * 0.4, a.velocity.Z * 0.6)
			a.spin *= 0.6
		end
		a.turn = CFrame.Angles(a.spin.X * dt, a.spin.Y * dt, a.spin.Z * dt) * a.turn
		if a.life < 0.35 then
			a.part.Transparency = 1 - (1 - a.clear) * a.life / 0.35
		end
		table.insert(parts, a.part)
		table.insert(frames, CFrame.new(a.pos) * a.turn)
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Fx.init()
	folder = Instance.new("Folder")
	folder.Name = "MyFx"
	folder.Parent = workspace
	flash = Instance.new("ColorCorrectionEffect")
	flash.Name = "StampedeFlash"
	flash.Parent = Lighting
end

return Fx
