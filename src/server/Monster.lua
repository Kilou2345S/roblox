local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")

local Monster = {}

function Monster.Build(parent)
	local model = Instance.new("Model")
	model.Name = "Monstre"

	local body = Instance.new("Part")
	body.Name = "Root"
	body.Size = Vector3.new(3, 7, 3)
	body.Color = Color3.fromRGB(15, 15, 15)
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = true
	body.CanCollide = false
	body.Parent = model

	local aura = Instance.new("PointLight")
	aura.Color = Color3.fromRGB(255, 30, 30)
	aura.Brightness = 0.6
	aura.Range = 14
	aura.Parent = body

	for _, offset in { -0.6, 0.6 } do
		local eye = Instance.new("Part")
		eye.Name = "Eye"
		eye.Size = Vector3.new(0.45, 0.45, 0.2)
		eye.Color = Color3.fromRGB(255, 40, 40)
		eye.Material = Enum.Material.Neon
		eye.CanCollide = false
		eye.Massless = true
		eye.CFrame = body.CFrame * CFrame.new(offset, 1.8, -1.45)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = eye
		weld.Parent = eye
		eye.Parent = model
	end

	model.PrimaryPart = body
	model.Parent = parent
	return model
end

function Monster.Start(model, config, getTarget, onCatch)
	local root = model.PrimaryPart
	local speed = config.MonsterSpeed
	local catchDistance = config.CatchDistance

	local path = PathfindingService:CreatePath({
		AgentRadius = 3,
		AgentHeight = 8,
		AgentCanJump = false,
		WaypointSpacing = 4,
	})

	local waypoints = {}
	local waypointIndex = 1
	local nextPathAt = 0

	local function computePath(targetPosition)
		local ok = pcall(function()
			path:ComputeAsync(root.Position, targetPosition)
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			waypoints = path:GetWaypoints()
			waypointIndex = 2
		end
	end

	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		local target = getTarget()
		if not target then
			return
		end
		local targetRoot = target:FindFirstChild("HumanoidRootPart")
		if not targetRoot then
			return
		end

		local distance = (targetRoot.Position - root.Position).Magnitude
		if distance <= catchDistance then
			onCatch(target)
			return
		end

		if os.clock() >= nextPathAt or waypointIndex > #waypoints then
			nextPathAt = os.clock() + 0.75
			computePath(targetRoot.Position)
		end

		local waypoint = waypoints[waypointIndex]
		if waypoint then
			local flat = Vector3.new(waypoint.Position.X, root.Position.Y, waypoint.Position.Z)
			local direction = flat - root.Position
			if direction.Magnitude < 2 then
				waypointIndex += 1
			else
				local step = root.Position + direction.Unit * speed * dt
				root.CFrame = CFrame.lookAt(step, step + direction.Unit)
			end
		end
	end)

	return connection
end

return Monster
