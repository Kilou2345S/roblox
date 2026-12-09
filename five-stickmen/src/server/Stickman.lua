local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")

local Stickman = {}

function Stickman.Build(parent, spawnPosition)
	local model = Instance.new("Model")
	model.Name = "GrandStickman"

	local function limb(name, size, color)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color or Color3.fromRGB(35, 30, 27)
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end

	local FEET_DEPTH = 7

	local torso = limb("Root", Vector3.new(4, 6, 2), Color3.fromRGB(20, 17, 15))
	torso.Anchored = true
	torso.CFrame = CFrame.new(spawnPosition + Vector3.new(0, FEET_DEPTH, 0))

	local function motor(part1, c0, c1)
		local m = Instance.new("Motor6D")
		m.Part0 = torso
		m.Part1 = part1
		m.C0 = c0
		m.C1 = c1
		m.Parent = torso
		return m
	end

	local head = limb("Tete", Vector3.new(4.4, 4.4, 4.4), Color3.fromRGB(20, 17, 15))
	head.Shape = Enum.PartType.Ball
	local headMotor = motor(head, CFrame.new(0, 6.9, 0), CFrame.new(0, 2, 0))
	head.CFrame = torso.CFrame * headMotor.C0 * headMotor.C1:Inverse()

	local armL = limb("BrasG", Vector3.new(1, 8, 1))
	local armR = limb("BrasD", Vector3.new(1, 8, 1))
	local armLMotor = motor(armL, CFrame.new(-2.6, 2.8, 0), CFrame.new(0, 4, 0))
	local armRMotor = motor(armR, CFrame.new(2.6, 2.8, 0), CFrame.new(0, 4, 0))
	armL.CFrame = torso.CFrame * armLMotor.C0 * armLMotor.C1:Inverse()
	armR.CFrame = torso.CFrame * armRMotor.C0 * armRMotor.C1:Inverse()

	local legL = limb("JambeG", Vector3.new(1.2, 5.5, 1.2))
	local legR = limb("JambeD", Vector3.new(1.2, 5.5, 1.2))
	local legLMotor = motor(legL, CFrame.new(-1.4, -2.6, 0), CFrame.new(0, 2.75, 0))
	local legRMotor = motor(legR, CFrame.new(1.4, -2.6, 0), CFrame.new(0, 2.75, 0))
	legL.CFrame = torso.CFrame * legLMotor.C0 * legLMotor.C1:Inverse()
	legR.CFrame = torso.CFrame * legRMotor.C0 * legRMotor.C1:Inverse()

	for _, offset in { -1.05, 1.05 } do
		local eye = Instance.new("Part")
		eye.Name = "Oeil"
		eye.Size = Vector3.new(1.15, 0.75, 0.25)
		eye.Color = Color3.fromRGB(255, 255, 255)
		eye.Material = Enum.Material.Neon
		eye.CanCollide = false
		eye.Massless = true
		eye.CFrame = head.CFrame * CFrame.new(offset, 0.85, -1.76) * CFrame.Angles(0, 0, offset > 0 and math.rad(-20) or math.rad(20))
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = eye
		weld.Parent = eye
		eye.Parent = model
	end

	local mouth = limb("Bouche", Vector3.new(3.3, 1.15, 0.7), Color3.fromRGB(70, 12, 10))
	mouth.Shape = Enum.PartType.Ball
	mouth.CFrame = head.CFrame * CFrame.new(0, -0.75, -1.7)
	local mouthWeld = Instance.new("WeldConstraint")
	mouthWeld.Part0 = head
	mouthWeld.Part1 = mouth
	mouthWeld.Parent = mouth

	for i = 0, 8 do
		local angle = math.rad(-36 + i * 9)
		local tooth = limb("Dent" .. i, Vector3.new(0.34, 0.52, 0.14), Color3.fromRGB(250, 248, 240))
		tooth.Material = Enum.Material.Neon
		local radius = 2.24
		local pos = Vector3.new(math.sin(angle) * radius, -0.45, -math.cos(angle) * radius)
		tooth.CFrame = head.CFrame * CFrame.new(pos) * CFrame.Angles(0, -angle, 0)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = tooth
		weld.Parent = tooth

		local lower = limb("DentBas" .. i, Vector3.new(0.3, 0.45, 0.14), Color3.fromRGB(245, 243, 235))
		lower.Material = Enum.Material.Neon
		lower.CFrame = head.CFrame * CFrame.new(pos + Vector3.new(0, -0.55, -0.02)) * CFrame.Angles(0, -angle, 0)
		local lowerWeld = Instance.new("WeldConstraint")
		lowerWeld.Part0 = head
		lowerWeld.Part1 = lower
		lowerWeld.Parent = lower
	end

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(235, 240, 255)
	light.Brightness = 2
	light.Range = 26
	light.Parent = torso

	local ember = Instance.new("PointLight")
	ember.Color = Color3.fromRGB(255, 115, 25)
	ember.Brightness = 1.2
	ember.Range = 20
	ember.Parent = torso

	for _, side in { -1, 1 } do
		local armPart = side < 0 and armL or armR
		local hand = limb(side < 0 and "MainG" or "MainD", Vector3.new(1.6, 0.6, 1.9), Color3.fromRGB(15, 13, 12))
		hand.CFrame = armPart.CFrame * CFrame.new(0, -4.6, 0)
		local handWeld = Instance.new("WeldConstraint")
		handWeld.Part0 = armPart
		handWeld.Part1 = hand
		handWeld.Parent = hand

		for finger = 1, 5 do
			local fx = (finger - 3) * 0.32
			local flen = 1.1 - math.abs(finger - 3) * 0.12
			local digit = limb(side < 0 and "DoigtG" .. finger or "DoigtD" .. finger,
				Vector3.new(0.22, flen, 0.22), Color3.fromRGB(15, 13, 12))
			digit.CFrame = hand.CFrame * CFrame.new(fx, -0.9 - flen / 2, 0)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hand
			weld.Part1 = digit
			weld.Parent = digit
		end
	end

	local stepSound = Instance.new("Sound")
	stepSound.SoundId = "rbxasset://sounds/bass.wav"
	stepSound.PlaybackSpeed = 0.42
	stepSound.Volume = 4
	stepSound.RollOffMaxDistance = 220
	stepSound.Parent = torso

	model.PrimaryPart = torso
	model:SetAttribute("SpeedMultiplier", 1)
	model.Parent = parent
	return model
end

function Stickman.Start(model, config, ctx)
	local root = model.PrimaryPart
	local head = model:FindFirstChild("Tete")
	local stepSound = root:FindFirstChildOfClass("Sound")
	local torsoMotors = {}
	for _, m in root:GetChildren() do
		if m:IsA("Motor6D") then
			torsoMotors[m.Part1.Name] = m
		end
	end
	local baseC0 = {}
	for name, m in torsoMotors do
		baseC0[name] = m.C0
	end

	local path = PathfindingService:CreatePath({
		AgentRadius = 4,
		AgentHeight = 18,
		AgentCanJump = false,
		WaypointSpacing = 5,
	})

	local state = "PATROUILLE"
	local waypoints = {}
	local waypointIndex = 1
	local nextPathAt = 0
	local stateSince = os.clock()
	local lastKnown = nil
	local patrolIndex = 0
	local walkPhase = 0
	local lastStepPhase = 0
	local breakTimer = 0
	local lastCatchAt = 0

	local function aggression()
		return ctx.getAggression and ctx.getAggression() or 1
	end

	local function speedFor(chasing)
		local mult = model:GetAttribute("SpeedMultiplier") or 1
		local base = chasing and config.ChaseSpeed[aggression()] or config.PatrolSpeed[aggression()]
		return base * mult
	end

	local function computePath(targetPosition, chase)
		local ok = pcall(function()
			path:ComputeAsync(root.Position, targetPosition)
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			waypoints = path:GetWaypoints()
			waypointIndex = 2
			nextPathAt = os.clock() + (chase and 0.4 or 1.2)
			return true
		end
		nextPathAt = os.clock() + 0.8
		return false
	end

	local function moveTo(point, speed, dt)
		local flat = Vector3.new(point.X, root.Position.Y, point.Z)
		local direction = flat - root.Position
		if direction.Magnitude < 2.5 then
			return true
		end
		local step = root.Position + direction.Unit * speed * dt
		root.CFrame = CFrame.lookAt(step, step + direction.Unit)
		return false
	end

	local function playersVisible(maxDistance, requireFacing)
		local found = nil
		local best = maxDistance
		local origin = head and head.Position or root.Position
		for _, player in game:GetService("Players"):GetPlayers() do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local targetRoot = character and character:FindFirstChild("HumanoidRootPart")
			if humanoid and humanoid.Health > 0 and targetRoot and not player:GetAttribute("Hidden") then
				local offset = targetRoot.Position - origin
				local distance = offset.Magnitude
				if distance < best then
					local facingOk = true
					if requireFacing then
						facingOk = root.CFrame.LookVector:Dot(offset.Unit) > 0.05
					end
					if facingOk then
						local params = RaycastParams.new()
						params.FilterDescendantsInstances = { model }
						params.FilterType = Enum.RaycastFilterType.Exclude
						local hit = workspace:Raycast(origin, offset, params)
						if not hit or hit.Instance:IsDescendantOf(character) then
							found = character
							best = distance
						end
					end
				end
			end
		end
		return found
	end

	local function nearestNoise()
		if not ctx.getNoise then
			return nil
		end
		return ctx.getNoise(config.HearingRadius[aggression()], root.Position)
	end

	local function setState(newState)
		if state ~= newState then
			state = newState
			stateSince = os.clock()
		end
	end

	local breakableCache = {}
	do
		for _, descendant in workspace:GetDescendants() do
			if descendant:IsA("BasePart") and descendant:GetAttribute("Breakable") then
				table.insert(breakableCache, descendant)
			end
		end
	end

	local function nearestBreakable()
		local best, bestDistance = nil, 9
		for i = #breakableCache, 1, -1 do
			local part = breakableCache[i]
			if part.Parent == nil or part:GetAttribute("Breakable") == false then
				table.remove(breakableCache, i)
			else
				local d = (part.Position - root.Position).Magnitude
				if d < bestDistance then
					best, bestDistance = part, d
				end
			end
		end
		return best
	end

	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		local agg = aggression()
		if agg < 1 then
			return
		end
		local speed = speedFor(state == "POURSUITE")
		local goal = nil
		local chasing = false

		if ctx.orderedGoal then
			goal = ctx.orderedGoal()
		end

		if state ~= "POURSUITE" then
			local seen = playersVisible(config.DetectRadius[agg], state == "PATROUILLE")
			if seen then
				lastKnown = seen:FindFirstChild("HumanoidRootPart").Position
				setState("POURSUITE")
			else
				local noise = nearestNoise()
				if noise then
					lastKnown = noise
					setState("ENQUETE")
					goal = nil
				end
			end
		end

		if state == "POURSUITE" then
			chasing = true
			local target = playersVisible(config.DetectRadius[agg] + 25, false)
			if ctx.onCatch then
				local catchCharacter = target or playersVisible(13, false)
				local catchRoot = catchCharacter and catchCharacter:FindFirstChild("HumanoidRootPart")
				if catchRoot then
					local offset = catchRoot.Position - root.Position
					if Vector3.new(offset.X, 0, offset.Z).Magnitude < 9 and math.abs(offset.Y) < 12 and os.clock() - lastCatchAt > 2 then
						lastCatchAt = os.clock()
						ctx.onCatch(catchCharacter)
					end
				end
			end
			if target then
				lastKnown = target:FindFirstChild("HumanoidRootPart").Position
				if os.clock() >= nextPathAt or waypointIndex > #waypoints then
					computePath(lastKnown, true)
				end
			elseif lastKnown then
				if os.clock() >= nextPathAt or waypointIndex > #waypoints then
					computePath(lastKnown, true)
				end
				if (lastKnown - root.Position).Magnitude < 6 or os.clock() - stateSince > config.LoseSightTime * 2 then
					setState("RECHERCHE")
					stateSince = os.clock()
				end
			else
				setState("RECHERCHE")
			end

			local breakable = nearestBreakable()
			if breakable then
				breakTimer += dt
				speed = speedFor(true) * 0.2
				if breakTimer >= config.BreakTime then
					breakTimer = 0
					breakable:Destroy()
					if stepSound then
						stepSound:Play()
					end
					if ctx.onBreak then
						ctx.onBreak()
					end
				end
			else
				breakTimer = 0
			end
		elseif state == "ENQUETE" then
			if lastKnown then
				if os.clock() >= nextPathAt or waypointIndex > #waypoints then
					computePath(lastKnown, false)
				end
				if (lastKnown - root.Position).Magnitude < 6 then
					setState("RECHERCHE")
				end
			else
				setState("PATROUILLE")
			end
		elseif state == "RECHERCHE" then
			if lastKnown and (lastKnown - root.Position).Magnitude > 6 then
				if os.clock() >= nextPathAt or waypointIndex > #waypoints then
					computePath(lastKnown, false)
				end
			end
			if os.clock() - stateSince > config.PatienceTime then
				setState("PATROUILLE")
				lastKnown = nil
			end
		elseif state == "PATROUILLE" then
			if not goal then
				if waypointIndex > #waypoints or #waypoints == 0 then
					local points = ctx.patrolPoints
					if #points > 0 then
						patrolIndex = patrolIndex % #points + 1
						computePath(points[patrolIndex], false)
					end
				end
			elseif os.clock() >= nextPathAt or waypointIndex > #waypoints then
				computePath(goal, false)
			end
		end

		local waypoint = waypoints[waypointIndex]
		local arrived = false
		if waypoint then
			arrived = moveTo(waypoint.Position, speed, dt)
			if arrived then
				waypointIndex += 1
			end
			walkPhase += speed * dt * 0.55
		else
			walkPhase += dt * 0.5
		end

		local swing = math.sin(walkPhase) * (chasing and 0.9 or 0.55)
		if torsoMotors.JambeG then
			torsoMotors.JambeG.C0 = baseC0.JambeG * CFrame.Angles(swing, 0, 0)
			torsoMotors.JambeD.C0 = baseC0.JambeD * CFrame.Angles(-swing, 0, 0)
		end
		if torsoMotors.BrasG then
			if chasing then
				torsoMotors.BrasG.C0 = baseC0.BrasG * CFrame.Angles(math.rad(-80) + swing * 0.25, 0, 0)
				torsoMotors.BrasD.C0 = baseC0.BrasD * CFrame.Angles(math.rad(-80) - swing * 0.25, 0, 0)
			else
				torsoMotors.BrasG.C0 = baseC0.BrasG * CFrame.Angles(-swing, 0, 0)
				torsoMotors.BrasD.C0 = baseC0.BrasD * CFrame.Angles(swing, 0, 0)
			end
		end
		if torsoMotors.Tete then
			local lean = chasing and math.rad(22) or 0
			torsoMotors.Tete.C0 = baseC0.Tete * CFrame.Angles(math.sin(walkPhase * 2) * 0.04 + lean, math.sin(walkPhase * 0.5) * 0.15, 0)
		end

		if stepSound and math.floor(walkPhase / math.pi) > math.floor(lastStepPhase / math.pi) then
			stepSound:Play()
		end
		lastStepPhase = walkPhase
	end)

	return connection
end

return Stickman
