local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local StickmanActor = {}

function StickmanActor.Build(parent, groundPosition, accentColor)
	local model = Instance.new("Model")
	model.Name = "Stickman"

	local function limb(name, size)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = Color3.fromRGB(20, 20, 20)
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end

	local torso = limb("Root", Vector3.new(0.7, 1.8, 0.45))
	torso.Anchored = true
	torso.CFrame = CFrame.new(groundPosition + Vector3.new(0, 2.9, 0))

	local function motor(part1, c0, c1)
		local m = Instance.new("Motor6D")
		m.Part0 = torso
		m.Part1 = part1
		m.C0 = c0
		m.C1 = c1
		m.Parent = torso
		return m
	end

	local head = Instance.new("Part")
	head.Name = "Tete"
	head.Shape = Enum.PartType.Ball
	head.Size = Vector3.new(1.5, 1.5, 1.5)
	head.Color = Color3.fromRGB(245, 245, 245)
	head.Material = Enum.Material.SmoothPlastic
	head.CanCollide = false
	head.Massless = true
	head.Parent = model
	local headMotor = motor(head, CFrame.new(0, 1.55, 0), CFrame.new(0, 0, 0))
	head.CFrame = torso.CFrame * headMotor.C0

	for _, offset in { -0.28, 0.28 } do
		local eye = Instance.new("Part")
		eye.Name = "Oeil"
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.new(0.18, 0.18, 0.18)
		eye.Color = Color3.fromRGB(15, 15, 15)
		eye.CanCollide = false
		eye.Massless = true
		eye.CFrame = head.CFrame * CFrame.new(offset, 0.15, -0.66)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = eye
		weld.Parent = eye
		eye.Parent = model
	end

	local mouth = Instance.new("Part")
	mouth.Name = "Bouche"
	mouth.Size = Vector3.new(0.36, 0.09, 0.1)
	mouth.Color = Color3.fromRGB(15, 15, 15)
	mouth.CanCollide = false
	mouth.Massless = true
	mouth.CFrame = head.CFrame * CFrame.new(0, -0.3, -0.7)
	local mouthWeld = Instance.new("WeldConstraint")
	mouthWeld.Part0 = head
	mouthWeld.Part1 = mouth
	mouthWeld.Parent = mouth
	mouth.Parent = model

	local armL = limb("BrasG", Vector3.new(0.25, 2.2, 0.25))
	local armR = limb("BrasD", Vector3.new(0.25, 2.2, 0.25))
	local legL = limb("JambeG", Vector3.new(0.3, 2.1, 0.3))
	local legR = limb("JambeD", Vector3.new(0.3, 2.1, 0.3))

	local armLMotor = motor(armL, CFrame.new(-0.55, 0.85, 0), CFrame.new(0, 1.1, 0))
	local armRMotor = motor(armR, CFrame.new(0.55, 0.85, 0), CFrame.new(0, 1.1, 0))
	local legLMotor = motor(legL, CFrame.new(-0.28, -0.9, 0), CFrame.new(0, 1.05, 0))
	local legRMotor = motor(legR, CFrame.new(0.28, -0.9, 0), CFrame.new(0, 1.05, 0))

	armL.CFrame = torso.CFrame * armLMotor.C0 * armLMotor.C1:Inverse()
	armR.CFrame = torso.CFrame * armRMotor.C0 * armRMotor.C1:Inverse()
	legL.CFrame = torso.CFrame * legLMotor.C0 * legLMotor.C1:Inverse()
	legR.CFrame = torso.CFrame * legRMotor.C0 * legRMotor.C1:Inverse()

	local band = Instance.new("Part")
	band.Name = "Bandeau"
	band.Size = Vector3.new(0.78, 0.3, 0.5)
	band.Color = accentColor
	band.Material = Enum.Material.SmoothPlastic
	band.CanCollide = false
	band.Massless = true
	band.CFrame = torso.CFrame * CFrame.new(0, 0.5, 0)
	local bandWeld = Instance.new("WeldConstraint")
	bandWeld.Part0 = torso
	bandWeld.Part1 = band
	bandWeld.Parent = band
	band.Parent = model

	model.PrimaryPart = torso
	model.Parent = parent

	local actor = {
		model = model,
		root = torso,
		head = head,
		motors = {
			Tete = headMotor,
			BrasG = armLMotor,
			BrasD = armRMotor,
			JambeG = legLMotor,
			JambeD = legRMotor,
		},
		baseC0 = {
			Tete = headMotor.C0,
			BrasG = armLMotor.C0,
			BrasD = armRMotor.C0,
			JambeG = legLMotor.C0,
			JambeD = legRMotor.C0,
		},
		phase = 0,
		connections = {},
	}
	return actor
end

function StickmanActor.StopAll(actor)
	for _, connection in actor.connections do
		connection:Disconnect()
	end
	actor.connections = {}
end

function StickmanActor.Walk(actor, waypoints, speed, onDone)
	StickmanActor.StopAll(actor)
	local root = actor.root
	local index = 1
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		local target = waypoints[index]
		if not target then
			connection:Disconnect()
			if onDone then
				onDone()
			end
			return
		end
		local flat = Vector3.new(target.X, root.Position.Y, target.Z)
		local direction = flat - root.Position
		if direction.Magnitude < 0.6 then
			index += 1
			return
		end
		local step = root.Position + direction.Unit * speed * dt
		root.CFrame = CFrame.lookAt(step, step + direction.Unit)
		actor.phase += speed * dt * 1.6
		local swing = math.sin(actor.phase) * 0.7
		actor.motors.JambeG.C0 = actor.baseC0.JambeG * CFrame.Angles(swing, 0, 0)
		actor.motors.JambeD.C0 = actor.baseC0.JambeD * CFrame.Angles(-swing, 0, 0)
		actor.motors.BrasG.C0 = actor.baseC0.BrasG * CFrame.Angles(-swing * 0.8, 0, 0)
		actor.motors.BrasD.C0 = actor.baseC0.BrasD * CFrame.Angles(swing * 0.8, 0, 0)
		actor.motors.Tete.C0 = actor.baseC0.Tete * CFrame.Angles(math.sin(actor.phase * 2) * 0.05, 0, 0)
	end)
	table.insert(actor.connections, connection)
	return connection
end

function StickmanActor.Idle(actor)
	local connection
	connection = RunService.Heartbeat:Connect(function()
		actor.phase += 0.03
		actor.motors.Tete.C0 = actor.baseC0.Tete * CFrame.Angles(math.sin(actor.phase) * 0.06, math.sin(actor.phase * 0.6) * 0.3, 0)
		actor.motors.BrasG.C0 = actor.baseC0.BrasG * CFrame.Angles(math.sin(actor.phase * 0.8) * 0.05, 0, math.rad(4))
		actor.motors.BrasD.C0 = actor.baseC0.BrasD * CFrame.Angles(math.sin(actor.phase * 0.8 + 1) * 0.05, 0, math.rad(-4))
	end)
	table.insert(actor.connections, connection)
	return connection
end

function StickmanActor.Reach(actor, arm, forward, up)
	local motor = arm == "G" and actor.motors.BrasG or actor.motors.BrasD
	local base = actor.baseC0[arm == "G" and "BrasG" or "BrasD"]
	local goal = base * CFrame.Angles(math.rad(-(forward or 90)), 0, 0) * CFrame.new(0, -(up or 0.4), 0)
	TweenService:Create(motor, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { C0 = goal }):Play()
end

function StickmanActor.LowerArms(actor)
	TweenService:Create(actor.motors.BrasG, TweenInfo.new(0.5), { C0 = actor.baseC0.BrasG }):Play()
	TweenService:Create(actor.motors.BrasD, TweenInfo.new(0.5), { C0 = actor.baseC0.BrasD }):Play()
end

function StickmanActor.Face(actor, position)
	local root = actor.root
	local flat = Vector3.new(position.X, root.Position.Y, position.Z)
	if (flat - root.Position).Magnitude > 0.5 then
		root.CFrame = CFrame.lookAt(root.Position, flat)
	end
end

function StickmanActor.Grab(actor, item, arm)
	local parentArm = arm == "G" and actor.model:FindFirstChild("BrasG") or actor.model:FindFirstChild("BrasD")
	if not parentArm then
		return
	end
	item.Anchored = false
	item.Massless = true
	item.CFrame = parentArm.CFrame * CFrame.new(0, -1.2, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = parentArm
	weld.Part1 = item
	weld.Parent = item
	item.Parent = actor.model
end

function StickmanActor.Collapse(actor)
	StickmanActor.StopAll(actor)
	local root = actor.root
	TweenService:Create(root, TweenInfo.new(0.9, Enum.EasingStyle.Quad), {
		CFrame = root.CFrame * CFrame.Angles(math.rad(78), math.random() * 1 - 0.5, 0) * CFrame.new(0, -1.6, 0.8),
	}):Play()
	TweenService:Create(actor.motors.BrasG, TweenInfo.new(0.9), { C0 = actor.baseC0.BrasG * CFrame.Angles(0, 0, math.rad(50)) }):Play()
	TweenService:Create(actor.motors.BrasD, TweenInfo.new(0.9), { C0 = actor.baseC0.BrasD * CFrame.Angles(0, 0, math.rad(-50)) }):Play()
	TweenService:Create(actor.motors.JambeG, TweenInfo.new(0.9), { C0 = actor.baseC0.JambeG * CFrame.Angles(math.rad(-30), 0, math.rad(15)) }):Play()
	TweenService:Create(actor.motors.JambeD, TweenInfo.new(0.9), { C0 = actor.baseC0.JambeD * CFrame.Angles(math.rad(-20), 0, math.rad(-15)) }):Play()
end

function StickmanActor.Wobble(actor, duration, intensity)
	local connection
	local elapsed = 0
	connection = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed > duration then
			connection:Disconnect()
			return
		end
		actor.root.CFrame = actor.root.CFrame * CFrame.Angles(
			math.sin(os.clock() * 9) * (intensity or 0.06),
			0,
			math.sin(os.clock() * 7.3) * (intensity or 0.06)
		)
	end)
	table.insert(actor.connections, connection)
	return connection
end

return StickmanActor
