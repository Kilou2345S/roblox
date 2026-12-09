local TweenService = game:GetService("TweenService")
local CARDBOARD_MAT = (function()
	local ok, material = pcall(function()
		return Enum.Material.Cardboard
	end)
	return ok and material or Enum.Material.WoodPlanks
end)()



local Cardboard = {}

local COLORS = {
	wall = Color3.fromRGB(186, 148, 102),
	wallDark = Color3.fromRGB(150, 114, 76),
	floor = Color3.fromRGB(200, 165, 118),
	flap = Color3.fromRGB(168, 130, 88),
	tape = Color3.fromRGB(138, 136, 130),
	box = Color3.fromRGB(178, 140, 98),
}

local WALL_HEIGHT = 14
local DOOR_WIDTH = 8

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local hasMaterial = props.Material ~= nil
	for key, value in props do
		p[key] = value
	end
	if not hasMaterial then
		p.Material = CARDBOARD_MAT
	end
	p.Parent = parent
	return p
end

local function doodle(parent, cframe, text)
	local plate = part({
		Name = "Doodle",
		Size = Vector3.new(4, 3, 0.15),
		CFrame = cframe,
		Color = COLORS.wallDark,
	}, parent)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 25
	gui.Parent = plate
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.PatrickHand
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(30, 25, 20)
	label.Text = text
	label.Parent = gui
	return plate
end

function Cardboard.buildWall(folder, axis, fixed, from, to, gaps)
	local cuts = {}
	for _, gap in gaps or {} do
		table.insert(cuts, gap)
	end
	table.sort(cuts, function(a, b)
		return a[1] < b[1]
	end)
	local segments = {}
	local cursor = from
	for _, cut in cuts do
		if cut[1] > cursor then
			table.insert(segments, { cursor, cut[1] })
		end
		cursor = math.max(cursor, cut[2])
	end
	if cursor < to then
		table.insert(segments, { cursor, to })
	end

	for _, seg in segments do
		local length = seg[2] - seg[1]
		local mid = (seg[1] + seg[2]) / 2
		local size, cframe
		if axis == "x" then
			size = Vector3.new(length, WALL_HEIGHT, 1)
			cframe = CFrame.new(mid, WALL_HEIGHT / 2, fixed)
		else
			size = Vector3.new(1, WALL_HEIGHT, length)
			cframe = CFrame.new(fixed, WALL_HEIGHT / 2, mid)
		end
		part({ Name = "MurCarton", Size = size, CFrame = cframe, Color = COLORS.wall }, folder)

		if length > 4 then
			local stripCount = math.min(math.floor(length / 5), 6)
			local spacing = length / (stripCount + 1)
			for i = 1, stripCount do
				local offset = -length / 2 + spacing * i
				local stripSize = axis == "x" and Vector3.new(0.35, WALL_HEIGHT - 1, 1.1) or Vector3.new(1.1, WALL_HEIGHT - 1, 0.35)
				local stripCf = axis == "x"
					and CFrame.new(mid + offset, WALL_HEIGHT / 2, fixed)
					or CFrame.new(fixed, WALL_HEIGHT / 2, mid + offset)
				part({
					Name = "Ondulation",
					Size = stripSize,
					CFrame = stripCf,
					Color = COLORS.wallDark,
					Transparency = 0.25,
				}, folder)
			end
		end

		local flapSize = axis == "x" and Vector3.new(length, 0.6, 1.3) or Vector3.new(1.3, 0.6, length)
		part({ Name = "Rabat", Size = flapSize, CFrame = cframe * CFrame.new(0, WALL_HEIGHT / 2 + 0.3, 0), Color = COLORS.flap }, folder)

		if length > 8 then
			local tapeOffset = length * 0.3
			local tapeCf = axis == "x"
				and CFrame.new(mid + tapeOffset, WALL_HEIGHT * 0.55, fixed)
				or CFrame.new(fixed, WALL_HEIGHT * 0.55, mid + tapeOffset)
			part({
				Name = "Scotch",
				Size = axis == "x" and Vector3.new(2.2, 1.4, 1.08) or Vector3.new(1.08, 1.4, 2.2),
				CFrame = tapeCf,
				Color = COLORS.tape,
				Transparency = 0.35,
			}, folder)
		end
	end
end

function Cardboard.makeDoor(folder, gapCenter, axis, opts)
	opts = opts or {}
	local half = DOOR_WIDTH / 2 - 0.3
	local panelSize = axis == "x" and Vector3.new(DOOR_WIDTH - 0.6, 11, 0.5) or Vector3.new(0.5, 11, DOOR_WIDTH - 0.6)
	local panel = part({
		Name = "Porte",
		Size = panelSize,
		CFrame = CFrame.new(gapCenter.X, 5.5, gapCenter.Z),
		Color = COLORS.flap,
	})

	local handle = part({
		Name = "PoigneeBricolee",
		Size = Vector3.new(0.25, 0.25, 1.4),
		CFrame = CFrame.new(2.8, 0, 0) * CFrame.Angles(math.rad(90), 0, 0),
		Color = Color3.fromRGB(90, 70, 50),
	}, nil)
	handle.Anchored = false
	handle.Massless = true
	handle.Parent = panel
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = panel
	weld.Part1 = handle
	weld.Parent = panel

	local hingeOffset = axis == "x" and Vector3.new(-half, 0, 0) or Vector3.new(0, 0, -half)
	local hingeCFrame = CFrame.new(gapCenter.X, 5.5, gapCenter.Z) * CFrame.new(hingeOffset)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = opts.locked and "Ouvrir (verrouillé)" or "Ouvrir"
	prompt.ObjectText = opts.name or "Porte en carton"
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Parent = panel

	local door = {
		panel = panel,
		prompt = prompt,
		isOpen = false,
		locked = opts.locked or false,
	}

	function door.open()
		if door.isOpen then
			return
		end
		door.isOpen = true
		prompt.Enabled = false
		local goal = hingeCFrame * CFrame.Angles(0, math.rad(105), 0) * CFrame.new(half, 0, 0)
		local tween = TweenService:Create(panel, TweenInfo.new(0.8, Enum.EasingStyle.Quad), { CFrame = goal })
		tween:Play()
	end

	prompt.Triggered:Connect(function(player)
		if door.onTrigger then
			door.onTrigger(player, door)
		end
	end)

	return door
end

function Cardboard.buildWorld(folder)
	folder:ClearAllChildren()
	local world = { doors = {}, hideBoxes = {}, patrolPoints = {} }
	local rng = Random.new()

	local function floorSlab(name, cx, cz, w, d)
		part({ Name = name, Size = Vector3.new(w, 1, d), CFrame = CFrame.new(cx, -0.5, cz), Color = COLORS.floor }, folder)
		part({ Name = name .. "Plafond", Size = Vector3.new(w, 1, d), CFrame = CFrame.new(cx, WALL_HEIGHT + 0.5, cz), Color = COLORS.wallDark }, folder)
	end

	local function lamp(cx, cz)
		local shade = part({
			Name = "Lampe",
			Size = Vector3.new(3, 0.5, 3),
			CFrame = CFrame.new(cx, WALL_HEIGHT - 1, cz),
			Color = Color3.fromRGB(255, 240, 200),
			Material = Enum.Material.Neon,
		}, folder)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 230, 180)
		light.Brightness = 1
		light.Range = 32
		light.Parent = shade
		table.insert(world.patrolPoints, Vector3.new(cx, 3, cz))
		return shade
	end

	local function boxStack(cx, cz)
		for i = 1, rng:NextInteger(2, 3) do
			local s = rng:NextInteger(3, 5)
			part({
				Name = "Boite",
				Size = Vector3.new(s, s, s),
				CFrame = CFrame.new(cx + rng:NextNumber(-1, 1), s / 2 + (i - 1) * s, cz + rng:NextNumber(-1, 1))
					* CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
				Color = COLORS.box,
			}, folder)
		end
	end

	local function hideBox(cx, cz)
		local group = Instance.new("Model")
		group.Name = "Cache"
		local inner = 6
		part({ Name = "CacheMur1", Size = Vector3.new(inner, 7, 0.6), CFrame = CFrame.new(cx - inner / 2, 3.5, cz), Color = COLORS.box }, group)
		part({ Name = "CacheMur2", Size = Vector3.new(inner, 7, 0.6), CFrame = CFrame.new(cx + inner / 2, 3.5, cz), Color = COLORS.box }, group)
		part({ Name = "CacheMur3", Size = Vector3.new(inner, 7, 0.6), CFrame = CFrame.new(cx, 3.5, cz + inner / 2), Color = COLORS.box }, group)
		part({ Name = "CacheToit", Size = Vector3.new(inner + 0.6, 0.6, inner), CFrame = CFrame.new(cx, 7.2, cz), Color = COLORS.box }, group)
		local floorPad = part({ Name = "CacheSol", Size = Vector3.new(inner, 0.4, inner), CFrame = CFrame.new(cx, 0.2, cz), Color = COLORS.wallDark }, group)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Se cacher"
		prompt.ObjectText = "Boîte en carton"
		prompt.MaxActivationDistance = 8
		prompt.RequiresLineOfSight = false
		prompt.Parent = floorPad
		world.hideBoxes[#world.hideBoxes + 1] = { model = group, center = Vector3.new(cx, 3, cz), prompt = prompt, pad = floorPad }
		group.Parent = folder
	end

	floorSlab("Chambre", 0, 0, 24, 24)
	lamp(0, 0)
	floorSlab("Couloir", 28, 0, 32, 10)
	lamp(28, 0)
	floorSlab("Hall", 54, 0, 20, 20)
	lamp(54, 0)
	floorSlab("Machines", 78, 0, 28, 28)
	lamp(78, 0)
	floorSlab("Annexe", 80, 24, 20, 20)
	lamp(80, 24)
	floorSlab("Reserve", 54, -24, 20, 28)
	lamp(54, -24)
	floorSlab("GrandeSalle", 50, 26, 36, 32)
	lamp(50, 26)

	Cardboard.buildWall(folder, "z", 12, -12, 12, { { -4, 4 } })
	Cardboard.buildWall(folder, "z", -12, -12, 12, {})
	Cardboard.buildWall(folder, "x", -12, -12, 12, {})
	Cardboard.buildWall(folder, "x", 12, -12, 12, {})
	Cardboard.buildWall(folder, "x", -5, 12, 44, {})
	Cardboard.buildWall(folder, "x", 5, 12, 44, {})
	Cardboard.buildWall(folder, "x", -10, 44, 64, { { 46, 54 } })
	Cardboard.buildWall(folder, "x", 10, 44, 64, { { 46, 54 } })
	Cardboard.buildWall(folder, "z", 64, -10, 10, { { -4, 4 } })
	Cardboard.buildWall(folder, "x", -14, 64, 92, {})
	Cardboard.buildWall(folder, "z", 92, -14, 14, {})
	Cardboard.buildWall(folder, "x", 14, 64, 92, { { 72, 88 } })
	Cardboard.buildWall(folder, "z", 70, 14, 34, {})
	Cardboard.buildWall(folder, "z", 90, 14, 34, {})
	Cardboard.buildWall(folder, "x", 34, 70, 90, {})
	Cardboard.buildWall(folder, "z", 44, -38, -10, {})
	Cardboard.buildWall(folder, "z", 64, -38, -10, {})
	Cardboard.buildWall(folder, "x", -38, 44, 64, {})
	Cardboard.buildWall(folder, "z", 32, 10, 42, {})
	Cardboard.buildWall(folder, "z", 68, 10, 42, {})
	Cardboard.buildWall(folder, "x", 42, 32, 68, { { 46, 54 } })

	world.doors.chambre = Cardboard.makeDoor(folder, Vector3.new(12, 0, 0), "z", { locked = true, name = "Porte de la chambre" })
	world.doors.grande = Cardboard.makeDoor(folder, Vector3.new(50, 0, 10), "x", { locked = true, name = "Grande porte" })
	world.doors.sortie = Cardboard.makeDoor(folder, Vector3.new(50, 0, 42), "x", { locked = true, name = "SORTIE" })

	local barricade = Instance.new("Model")
	barricade.Name = "Barricade"
	for i = 1, 4 do
		local plank = part({
			Name = "Planche",
			Size = Vector3.new(9, 2.2, 0.8),
			CFrame = CFrame.new(80, 1.5 + i * 2.4, 14 + (i % 2) * 0.6) * CFrame.Angles(0, math.rad(i % 2 == 0 and 4 or -3), 0),
			Color = COLORS.flap,
		}, barricade)
		plank:SetAttribute("Breakable", true)
	end
	barricade.Parent = folder
	world.barricade = barricade

	hideBox(48, -32)
	hideBox(60, -32)
	hideBox(54, -16)
	hideBox(46, 6)
	hideBox(62, -6)
	hideBox(62, 6)
	hideBox(40, 20)
	hideBox(60, 20)
	hideBox(36, 36)

	boxStack(-4, -4)
	boxStack(5, -6)
	boxStack(-6, 5)
	boxStack(70, 8)
	boxStack(88, 10)
	boxStack(44, -34)
	boxStack(38, 34)
	boxStack(62, 22)
	boxStack(66, 38)

	local doodles = { ">:((", "?!", "AIDE", "NE CRIE PAS", "IL NOUS VOIT", "COUREZ", "5 STICKMEN", "SORTIE ?" }
	local doodleSpots = {
		{ CFrame.new(-6, 6, 11.4) },
		{ CFrame.new(11.4, 6, -6) * CFrame.Angles(0, math.rad(-90), 0) },
		{ CFrame.new(28, 6, -4.4) * CFrame.Angles(0, math.rad(180), 0) },
		{ CFrame.new(43.4, 6, 6) * CFrame.Angles(0, math.rad(90), 0) },
		{ CFrame.new(70, 6, 6.6) * CFrame.Angles(0, math.rad(90), 0) },
		{ CFrame.new(50, 6, -9.4) * CFrame.Angles(0, math.rad(180), 0) },
		{ CFrame.new(64.6, 6, -4) * CFrame.Angles(0, math.rad(-90), 0) },
		{ CFrame.new(38.6, 6, 26) * CFrame.Angles(0, math.rad(90), 0) },
	}
	for i, spot in doodleSpots do
		doodle(folder, spot[1], doodles[(i % #doodles) + 1])
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size = Vector3.new(10, 0.6, 10)
	spawn.CFrame = CFrame.new(0, 0.3, 4)
	spawn.Color = COLORS.wallDark
	spawn.Anchored = true
	spawn.Duration = 0
	spawn.Parent = folder

	world.spawnPosition = Vector3.new(0, 4, 4)
	world.leverSpots = {
		Vector3.new(68, 2, -10),
		Vector3.new(88, 2, -10),
		Vector3.new(88, 2, 10),
	}
	world.handleSpot = Vector3.new(-8, 2.2, -6)
	world.keySpot = Vector3.new(80, 2.2, 24)
	world.monsterSpawn = Vector3.new(54, 3, 0)
	world.barricadePosition = Vector3.new(80, 3, 14)

	return world
end

return Cardboard
