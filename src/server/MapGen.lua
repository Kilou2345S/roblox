local MapGen = {}

local function makePart(props, parent)
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		part[key] = value
	end
	part.Parent = parent
	return part
end

local function shuffle(rng, list)
	for i = #list, 2, -1 do
		local j = rng:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
	return list
end

function MapGen.Generate(folder, config)
	folder:ClearAllChildren()

	local rng = Random.new()
	local cells = config.MazeCells
	local cellSize = config.CellSize
	local wallHeight = config.WallHeight
	local size = cells * cellSize
	local half = (cells - 1) / 2
	local wallColor = Color3.fromRGB(196, 176, 118)

	local function center(x, z)
		return Vector3.new((x - 1 - half) * cellSize, 0, (z - 1 - half) * cellSize)
	end

	makePart({
		Name = "Floor",
		Size = Vector3.new(size + 40, 1, size + 40),
		CFrame = CFrame.new(0, -0.5, 0),
		Color = Color3.fromRGB(138, 122, 84),
		Material = Enum.Material.Concrete,
	}, folder)

	makePart({
		Name = "Ceiling",
		Size = Vector3.new(size + 40, 1, size + 40),
		CFrame = CFrame.new(0, wallHeight + 0.5, 0),
		Color = Color3.fromRGB(96, 86, 60),
		Material = Enum.Material.Concrete,
	}, folder)

	local visited, pass = {}, {}
	for z = 1, cells do
		visited[z], pass[z] = {}, {}
		for x = 1, cells do
			visited[z][x] = false
			pass[z][x] = {}
		end
	end

	local opposite = { N = "S", S = "N", E = "W", W = "E" }
	local stack = { { 1, 1 } }
	visited[1][1] = true
	while #stack > 0 do
		local current = stack[#stack]
		local x, z = current[1], current[2]
		local neighbors = {}
		if z > 1 and not visited[z - 1][x] then
			table.insert(neighbors, { x, z - 1, "N" })
		end
		if z < cells and not visited[z + 1][x] then
			table.insert(neighbors, { x, z + 1, "S" })
		end
		if x > 1 and not visited[z][x - 1] then
			table.insert(neighbors, { x - 1, z, "W" })
		end
		if x < cells and not visited[z][x + 1] then
			table.insert(neighbors, { x + 1, z, "E" })
		end
		if #neighbors == 0 then
			table.remove(stack)
		else
			local pick = neighbors[rng:NextInteger(1, #neighbors)]
			local nx, nz, dir = pick[1], pick[2], pick[3]
			pass[z][x][dir] = true
			pass[nz][nx][opposite[dir]] = true
			visited[nz][nx] = true
			table.insert(stack, { nx, nz })
		end
	end

	for z = 1, cells do
		for x = 1, cells do
			local c = center(x, z)
			if not pass[z][x].N then
				makePart({
					Name = "Wall",
					Size = Vector3.new(cellSize + 1, wallHeight, 1),
					CFrame = CFrame.new(c.X, wallHeight / 2, c.Z - cellSize / 2),
					Color = wallColor,
					Material = Enum.Material.Concrete,
				}, folder)
			end
			if not pass[z][x].W then
				makePart({
					Name = "Wall",
					Size = Vector3.new(1, wallHeight, cellSize + 1),
					CFrame = CFrame.new(c.X - cellSize / 2, wallHeight / 2, c.Z),
					Color = wallColor,
					Material = Enum.Material.Concrete,
				}, folder)
			end
			if z == cells then
				makePart({
					Name = "Wall",
					Size = Vector3.new(cellSize + 1, wallHeight, 1),
					CFrame = CFrame.new(c.X, wallHeight / 2, c.Z + cellSize / 2),
					Color = wallColor,
					Material = Enum.Material.Concrete,
				}, folder)
			end
			if x == cells then
				makePart({
					Name = "Wall",
					Size = Vector3.new(1, wallHeight, cellSize + 1),
					CFrame = CFrame.new(c.X + cellSize / 2, wallHeight / 2, c.Z),
					Color = wallColor,
					Material = Enum.Material.Concrete,
				}, folder)
			end
			if (x + z) % 2 == 0 then
				local light = makePart({
					Name = "Light",
					Size = Vector3.new(6, 0.3, 6),
					CFrame = CFrame.new(c.X, wallHeight - 0.4, c.Z),
					Color = Color3.fromRGB(255, 236, 170),
					Material = Enum.Material.Neon,
				}, folder)
				local pointLight = Instance.new("PointLight")
				pointLight.Color = Color3.fromRGB(255, 220, 150)
				pointLight.Brightness = 1.2
				pointLight.Range = 26
				pointLight.Parent = light
			end
		end
	end

	local deadEnds, allCells = {}, {}
	for z = 1, cells do
		for x = 1, cells do
			local passageCount = 0
			for _ in pass[z][x] do
				passageCount += 1
			end
			table.insert(allCells, { x, z })
			if passageCount == 1 then
				table.insert(deadEnds, { x, z })
			end
		end
	end

	shuffle(rng, deadEnds)
	local keyCells = {}
	for _, cell in deadEnds do
		if #keyCells >= config.KeysRequired then
			break
		end
		table.insert(keyCells, cell)
	end
	while #keyCells < config.KeysRequired do
		table.insert(keyCells, allCells[rng:NextInteger(1, #allCells)])
	end

	local mid = math.ceil(cells / 2)
	local spawnCell = { mid, mid }
	local corners = { { 1, 1 }, { cells, 1 }, { 1, cells }, { cells, cells } }
	local monsterCell = corners[1]
	local bestDistance = -1
	for _, corner in corners do
		local d = math.abs(corner[1] - spawnCell[1]) + math.abs(corner[2] - spawnCell[2])
		if d > bestDistance then
			bestDistance = d
			monsterCell = corner
		end
	end

	local exitCell = { rng:NextInteger(1, cells), cells }
	local exitCenter = center(exitCell[1], exitCell[2])

	local spawnPart = Instance.new("SpawnLocation")
	spawnPart.Name = "Spawn"
	spawnPart.Size = Vector3.new(12, 1, 12)
	spawnPart.CFrame = CFrame.new(center(spawnCell[1], spawnCell[2]).X, 0.5, center(spawnCell[1], spawnCell[2]).Z)
	spawnPart.Color = Color3.fromRGB(120, 110, 80)
	spawnPart.Material = Enum.Material.Concrete
	spawnPart.Anchored = true
	spawnPart.Duration = 0
	spawnPart.Parent = folder

	local keyPositions = {}
	for _, cell in keyCells do
		local c = center(cell[1], cell[2])
		table.insert(keyPositions, Vector3.new(c.X, 2, c.Z))
	end

	return {
		SpawnPosition = Vector3.new(center(spawnCell[1], spawnCell[2]).X, 3, center(spawnCell[1], spawnCell[2]).Z),
		MonsterPosition = Vector3.new(center(monsterCell[1], monsterCell[2]).X, 3.5, center(monsterCell[1], monsterCell[2]).Z),
		KeyPositions = keyPositions,
		ExitCFrame = CFrame.new(exitCenter.X, 5, exitCenter.Z + cellSize / 2 - 0.8),
	}
end

return MapGen
