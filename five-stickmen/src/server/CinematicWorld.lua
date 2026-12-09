local CinematicWorld = {}

local CARDBOARD_MAT = (function()
	local ok, material = pcall(function()
		return Enum.Material.Cardboard
	end)
	return ok and material or Enum.Material.WoodPlanks
end)()

local function local_thunder_part(parent, position)
	local holder = Instance.new("Part")
	holder.Name = "SonOrage"
	holder.Size = Vector3.new(1, 1, 1)
	holder.Transparency = 1
	holder.CanCollide = false
	holder.CanQuery = false
	holder.Anchored = true
	holder.CFrame = CFrame.new(position)
	holder.Parent = parent
	return holder
end

local function sound(parent, id, pitch, volume, looped, distance)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.PlaybackSpeed = pitch or 1
	s.Volume = volume or 1
	s.Looped = looped or false
	s.RollOffMaxDistance = distance or 200
	s.Parent = parent
	return s
end

local ORIGIN = Vector3.new(0, 1500, 0)
local WAKE = Vector3.new(600, 0, 0)

local C = {
	wall = Color3.fromRGB(186, 148, 102),
	flap = Color3.fromRGB(168, 130, 88),
	tape = Color3.fromRGB(138, 136, 130),
	box = Color3.fromRGB(178, 140, 98),
}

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

local function anchor(folder, name, from, to)
	part({ Name = name .. "From", Size = Vector3.new(0.5, 0.5, 0.5), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CFrame = from }, folder)
	part({ Name = name .. "To", Size = Vector3.new(0.5, 0.5, 0.5), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CFrame = to }, folder)
end

local function textPlate(parent, cframe, size, text, textColor, font, bgTransparency)
	local plate = part({ Size = size, CFrame = cframe, Color = Color3.fromRGB(235, 233, 228), Transparency = bgTransparency or 0 }, parent)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.Parent = plate
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = font or Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = textColor or Color3.fromRGB(40, 40, 40)
	label.Text = text
	label.Parent = gui
	return plate, label
end

local function rainEmitter(parent, cframe, size, rate, speed)
	local holder = part({ Name = "Pluie", Size = size, CFrame = cframe, Transparency = 1, CanCollide = false, CanQuery = false }, parent)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = rate
	emitter.Lifetime = NumberRange.new(1, 1.5)
	emitter.Speed = NumberRange.new(speed)
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Acceleration = Vector3.new(0, -30, 0)
	emitter.Size = NumberSequence.new(0.12)
	emitter.Transparency = NumberSequence.new(0.55)
	emitter.Color = ColorSequence.new(Color3.fromRGB(180, 200, 230))
	emitter.Parent = holder
	return holder
end

local function stickmanDoodle(parent, cframe)
	local group = Instance.new("Model")
	group.Name = "DoodleStickman"
	local ink = Color3.fromRGB(25, 22, 18)
	local function stroke(size, offset, rotation)
		part({
			Name = "Trait",
			Size = size,
			CFrame = cframe * offset * (rotation or CFrame.new()),
			Color = ink,
		}, group)
	end
	stroke(Vector3.new(0.15, 1.6, 0.1), CFrame.new(0, 0, 0.02))
	stroke(Vector3.new(1.2, 0.15, 0.1), CFrame.new(0, 0.5, 0.02), CFrame.Angles(0, 0, math.rad(-20)))
	stroke(Vector3.new(1.2, 0.15, 0.1), CFrame.new(0, 0.5, 0.02), CFrame.Angles(0, 0, math.rad(20)))
	stroke(Vector3.new(0.15, 1.1, 0.1), CFrame.new(-0.3, -1.3, 0.02), CFrame.Angles(0, 0, math.rad(12)))
	stroke(Vector3.new(0.15, 1.1, 0.1), CFrame.new(0.3, -1.3, 0.02), CFrame.Angles(0, 0, math.rad(-12)))
	stroke(Vector3.new(0.8, 0.8, 0.1), CFrame.new(0, 1.15, 0.02))
	group.Parent = parent
end

function CinematicWorld.Build(folder)
	folder:ClearAllChildren()
	local world = { floatItems = {}, papers = {}, storeLights = {}, actorsSpawn = {} }

	local base = ORIGIN

	local function P(props)
		return part(props, folder)
	end

	local function ground(cx, cz, w, d, color, reflectance)
		P({ Name = "Sol", Size = Vector3.new(w, 2, d), CFrame = CFrame.new(base.X + cx, base.Y - 1, base.Z + cz), Color = color, Reflectance = reflectance or 0 })
	end

	ground(0, 4, 240, 130, Color3.fromRGB(28, 28, 32), 0.18)
	for i = 0, 9 do
		P({ Name = "Marquage", Size = Vector3.new(6, 0.1, 0.5), CFrame = CFrame.new(base.X - 90 + i * 20, base.Y + 0.06, base.Z + 4), Color = Color3.fromRGB(200, 200, 190) })
	end
	ground(0, -25, 240, 12, Color3.fromRGB(66, 66, 72))
	ground(0, 34, 240, 10, Color3.fromRGB(66, 66, 72))

	for _, puddle in { { -30, 8, 14, 6 }, { 0, 18, 22, 8 }, { 38, 10, 16, 6 }, { -60, 16, 12, 7 }, { 62, 20, 14, 6 } } do
		P({ Name = "Flaque", Size = Vector3.new(puddle[3], 0.08, puddle[4]), CFrame = CFrame.new(base.X + puddle[1], base.Y + 0.07, base.Z + puddle[2]), Color = Color3.fromRGB(36, 40, 48), Reflectance = 0.6 })
	end

	local lightningHolder = P({ Name = "Eclair", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, CanQuery = false, CFrame = CFrame.new(base.X, base.Y + 90, base.Z - 20) })
	local lightningLight = Instance.new("PointLight")
	lightningLight.Color = Color3.fromRGB(210, 225, 255)
	lightningLight.Brightness = 0
	lightningLight.Range = 600
	lightningLight.Parent = lightningHolder
	world.lightningLight = lightningLight
	world.thunderSound = sound(local_thunder_part(folder, base), "rbxasset://sounds/bass.wav", 0.3, 6, false, 600)
	world.growlSound = sound(local_thunder_part(folder, base + WAKE + Vector3.new(-40, 20, -50)), "rbxasset://sounds/bass.wav", 0.22, 7, false, 400)

	for _, x in { -70, -25, 25, 70 } do
		P({ Name = "Lampadaire", Size = Vector3.new(0.8, 18, 0.8), CFrame = CFrame.new(base.X + x, base.Y + 9, base.Z - 20), Color = Color3.fromRGB(45, 45, 50) })
		local head = P({ Name = "LampeRue", Size = Vector3.new(2.4, 0.6, 1.4), CFrame = CFrame.new(base.X + x, base.Y + 18, base.Z - 20), Color = Color3.fromRGB(255, 240, 200), Material = Enum.Material.Neon })
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 220, 160)
		light.Brightness = 2
		light.Range = 45
		light.Parent = head
	end

	for _, info in { { -45, Color3.fromRGB(60, 40, 45) }, { 5, Color3.fromRGB(35, 45, 60) }, { 55, Color3.fromRGB(40, 40, 42) } } do
		local carX, carColor = info[1], info[2]
		local body = P({ Name = "Voiture", Size = Vector3.new(9, 2.6, 4.4), CFrame = CFrame.new(base.X + carX, base.Y + 2.3, base.Z + 14), Color = carColor, Reflectance = 0.25 })
		P({ Name = "Cabine", Size = Vector3.new(4.6, 1.8, 4), CFrame = body.CFrame * CFrame.new(-0.4, 2, 0), Color = carColor, Reflectance = 0.25 })
		P({ Name = "Vitre", Size = Vector3.new(4, 1.2, 4.1), CFrame = body.CFrame * CFrame.new(-0.4, 2, 0), Color = Color3.fromRGB(120, 150, 180), Material = Enum.Material.Glass, Transparency = 0.4 })
		for _, w in { -2.8, 2.8 } do
			local wheel = Instance.new("Part")
			wheel.Shape = Enum.PartType.Cylinder
			wheel.Size = Vector3.new(0.6, 1.6, 1.6)
			wheel.Color = Color3.fromRGB(15, 15, 15)
			wheel.Anchored = true
			wheel.CFrame = body.CFrame * CFrame.new(w, -1.3, 0) * CFrame.Angles(0, 0, math.rad(90))
			wheel.Parent = folder
		end
	end

	P({ Name = "MagasinFacade", Size = Vector3.new(14, 22, 2), CFrame = CFrame.new(base.X - 34, base.Y + 11, base.Z - 30), Color = Color3.fromRGB(92, 88, 98) })
	P({ Name = "MagasinFacade", Size = Vector3.new(14, 22, 2), CFrame = CFrame.new(base.X + 34, base.Y + 11, base.Z - 30), Color = Color3.fromRGB(92, 88, 98) })
	P({ Name = "MagasinFacade", Size = Vector3.new(64, 10, 2), CFrame = CFrame.new(base.X, base.Y + 17, base.Z - 30), Color = Color3.fromRGB(92, 88, 98) })
	P({ Name = "MagasinFacade", Size = Vector3.new(18, 4, 2), CFrame = CFrame.new(base.X, base.Y + 2, base.Z - 30), Color = Color3.fromRGB(92, 88, 98) })
	for _, x in { -17, 17 } do
		P({ Name = "Vitrine", Size = Vector3.new(22, 12, 0.4), CFrame = CFrame.new(base.X + x, base.Y + 8, base.Z - 30), Color = Color3.fromRGB(170, 200, 220), Material = Enum.Material.Glass, Transparency = 0.45 })
	end

	local sign = P({ Name = "Enseigne", Size = Vector3.new(18, 4, 0.5), CFrame = CFrame.new(base.X, base.Y + 19.5, base.Z - 28.6), Color = Color3.fromRGB(30, 30, 35) })
	textPlate(folder, sign.CFrame, sign.Size, "MART", Color3.fromRGB(255, 90, 90), Enum.Font.GothamBlack, 1)
	local signLight = Instance.new("PointLight")
	signLight.Color = Color3.fromRGB(255, 120, 120)
	signLight.Brightness = 2
	signLight.Range = 22
	signLight.Parent = sign

	world.doorPanels = {}
	for _, x in { -2, 2 } do
		local panel = P({ Name = "PorteAuto", Size = Vector3.new(3.8, 8, 0.3), CFrame = CFrame.new(base.X + x, base.Y + 4, base.Z - 30), Color = Color3.fromRGB(180, 210, 230), Material = Enum.Material.Glass, Transparency = 0.35 })
		table.insert(world.doorPanels, { panel = panel, closedX = base.X + x, openOffset = x < 0 and -4.4 or 4.4 })
	end

	ground(0, -52, 80, 44, Color3.fromRGB(216, 213, 206))
	P({ Name = "PlafondMagasin", Size = Vector3.new(80, 1, 44), CFrame = CFrame.new(base.X, base.Y + 15, base.Z - 52), Color = Color3.fromRGB(120, 118, 112) })
	for _, x in { -27, -9, 9, 27 } do
		local strip = P({ Name = "Neon", Size = Vector3.new(1.6, 0.25, 36), CFrame = CFrame.new(base.X + x, base.Y + 14.4, base.Z - 52), Color = Color3.fromRGB(255, 255, 250), Material = Enum.Material.Neon })
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(250, 250, 240)
		light.Brightness = 1.1
		light.Range = 38
		light.Parent = strip
		table.insert(world.storeLights, { light = light, neon = strip })
	end

	P({ Name = "MurFond", Size = Vector3.new(80, 16, 2), CFrame = CFrame.new(base.X, base.Y + 8, base.Z - 73), Color = Color3.fromRGB(100, 98, 94) })
	for _, x in { -52, -34, 34, 52 } do
		P({ Name = "MurCote", Size = Vector3.new(2, 16, 44), CFrame = CFrame.new(base.X + x, base.Y + 8, base.Z - 52), Color = Color3.fromRGB(100, 98, 94) })
	end

	local rng = Random.new()
	for _, aisleX in { -20, 0, 20 } do
		P({ Name = "RayonDos", Size = Vector3.new(1.2, 8, 26), CFrame = CFrame.new(base.X + aisleX, base.Y + 4, base.Z - 52), Color = Color3.fromRGB(150, 152, 158) })
		for _, shelfY in { 1.2, 3.4, 5.6, 7.8 } do
			for _, side in { -1, 1 } do
				P({ Name = "Etagere", Size = Vector3.new(2.4, 0.15, 26), CFrame = CFrame.new(base.X + aisleX + side * 1.8, base.Y + shelfY, base.Z - 52), Color = Color3.fromRGB(190, 192, 198) })
				for i = 1, 7 do
					local product = P({
						Name = "Produit",
						Size = Vector3.new(rng:NextNumber(0.7, 1.2), rng:NextNumber(0.7, 1.3), rng:NextNumber(0.7, 1.2)),
						CFrame = CFrame.new(base.X + aisleX + side * 1.8, base.Y + shelfY + 0.7, base.Z - 62 + i * 3.2) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
						Color = Color3.fromRGB(rng:NextInteger(120, 255), rng:NextInteger(90, 200), rng:NextInteger(80, 180)),
					})
					if #world.floatItems < 6 and rng:NextNumber() < 0.25 then
						table.insert(world.floatItems, product)
					end
				end
				if shelfY < 6 then
					textPlate(folder, CFrame.new(base.X + aisleX + side * 3.1, base.Y + shelfY + 0.5, base.Z - 52) * CFrame.Angles(0, side * math.rad(90), 0), Vector3.new(0.1, 0.7, 1.4), "1.99", Color3.fromRGB(180, 40, 40))
				end
			end
		end
	end

	for _, fx in { -10, 10 } do
		P({ Name = "Frigidaire", Size = Vector3.new(9, 10, 2), CFrame = CFrame.new(base.X + fx, base.Y + 5, base.Z - 71.8), Color = Color3.fromRGB(55, 58, 64) })
		local fridgeGlass = P({ Name = "FrigioVitre", Size = Vector3.new(8, 8.4, 0.2), CFrame = CFrame.new(base.X + fx, base.Y + 5, base.Z - 70.6), Color = Color3.fromRGB(160, 200, 220), Material = Enum.Material.Glass, Transparency = 0.35 })
		local fridgeLight = Instance.new("PointLight")
		fridgeLight.Color = Color3.fromRGB(220, 235, 255)
		fridgeLight.Brightness = 1
		fridgeLight.Range = 14
		fridgeLight.Parent = fridgeGlass
		for i = 1, 6 do
			P({
				Name = "Boisson",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(1.4, 0.7, 0.7),
				CFrame = CFrame.new(base.X + fx - 3 + i * 1.2, base.Y + 3 + (i % 2) * 2.2, base.Z - 71) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Color3.fromRGB(rng:NextInteger(80, 220), rng:NextInteger(60, 160), rng:NextInteger(60, 200)),
			})
		end
	end

	P({ Name = "Comptoir", Size = Vector3.new(16, 3.4, 5), CFrame = CFrame.new(base.X + 34, base.Y + 1.7, base.Z - 46), Color = Color3.fromRGB(120, 100, 80) })
	world.belt = P({ Name = "Tapis", Size = Vector3.new(12, 0.5, 3), CFrame = CFrame.new(base.X + 30, base.Y + 3.7, base.Z - 46), Color = Color3.fromRGB(35, 35, 38) })
	world.beltStripes = {}
	for i = 1, 6 do
		local stripe = P({ Name = "BandeTapis", Size = Vector3.new(0.9, 0.55, 2.9), CFrame = CFrame.new(base.X + 24.5 + i * 2, base.Y + 3.72, base.Z - 46), Color = Color3.fromRGB(230, 200, 60) })
		table.insert(world.beltStripes, stripe)
	end
	world.beltProducts = {}
	for i, color in { Color3.fromRGB(200, 80, 70), Color3.fromRGB(90, 140, 220), Color3.fromRGB(120, 200, 110) } do
		local product = P({ Name = "ProduitTapis", Size = Vector3.new(1.2, 1.2, 1.2), CFrame = CFrame.new(base.X + 26 + i * 2, base.Y + 4.6, base.Z - 46), Color = color })
		table.insert(world.beltProducts, product)
	end

	local register = P({ Name = "Caisse", Size = Vector3.new(3, 4, 3), CFrame = CFrame.new(base.X + 41, base.Y + 2, base.Z - 46), Color = Color3.fromRGB(60, 62, 68) })
	local screen = P({ Name = "EcranCaisse", Size = Vector3.new(2.8, 1.9, 0.2), CFrame = register.CFrame * CFrame.new(0, 2.6, -0.4) * CFrame.Angles(math.rad(-25), math.rad(180), 0), Color = Color3.fromRGB(10, 12, 10) })
	local screenGui = Instance.new("SurfaceGui")
	screenGui.Face = Enum.NormalId.Front
	screenGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	screenGui.PixelsPerStud = 40
	screenGui.Parent = screen
	local screenLabel = Instance.new("TextLabel")
	screenLabel.Size = UDim2.fromScale(1, 1)
	screenLabel.BackgroundTransparency = 1
	screenLabel.Font = Enum.Font.Code
	screenLabel.TextScaled = true
	screenLabel.TextColor3 = Color3.fromRGB(120, 255, 130)
	screenLabel.Text = " > "
	screenLabel.Parent = screenGui
	world.registerLabel = screenLabel

	for i = 1, 6 do
		local paper = P({
			Name = "Papier",
			Size = Vector3.new(1.1, 0.06, 1.5),
			CFrame = CFrame.new(base.X + 26 + rng:NextNumber(0, 14), base.Y + 0.15, base.Z - 46 + rng:NextNumber(-3, 3)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
			Color = Color3.fromRGB(235, 235, 230),
		})
		table.insert(world.papers, paper)
	end

	for i = 1, 4 do
		P({ Name = "Paniers", Size = Vector3.new(2.6, 0.5, 2), CFrame = CFrame.new(base.X - 36, base.Y + 0.5 + i * 0.55, base.Z - 40) * CFrame.Angles(0, math.rad(i * 6), 0), Color = Color3.fromRGB(180, 60, 60) })
	end

	world.drinkSpot = Vector3.new(base.X + 1.4, base.Y + 4.2, base.Z - 50)
	world.flashlightSpot = Vector3.new(base.X - 18.4, base.Y + 4.2, base.Z - 50)
	for i = 1, 5 do
		table.insert(world.actorsSpawn, Vector3.new(base.X - 8 + i * 3.5, base.Y, base.Z + 10))
	end
	table.insert(world.actorsSpawn, 1, Vector3.new(base.X - 8, base.Y, base.Z + 10))

	anchor(folder, "CinShot1", CFrame.lookAt(base + Vector3.new(-16, 17, 74), base + Vector3.new(0, 8, -30)), CFrame.lookAt(base + Vector3.new(-4, 7.5, 26), base + Vector3.new(0, 6, -30)))
	anchor(folder, "CinShot2", CFrame.lookAt(base + Vector3.new(0, 6, -14), base + Vector3.new(0, 4, -40)), CFrame.lookAt(base + Vector3.new(0, 5.5, -40), base + Vector3.new(0, 4, -60)))
	anchor(folder, "CinShot3", CFrame.lookAt(base + Vector3.new(0, 1.4, -44), base + Vector3.new(0, 4, -58)), CFrame.lookAt(base + Vector3.new(0, 2, -46), base + Vector3.new(0, 3.5, -60)))
	anchor(folder, "CinShot4", CFrame.lookAt(base + Vector3.new(3.5, 4.6, -47), base + Vector3.new(0.5, 3.8, -50)), CFrame.lookAt(base + Vector3.new(2.8, 4.3, -47.5), base + Vector3.new(0.8, 3.6, -50.5)))
	anchor(folder, "CinShot5", CFrame.lookAt(base + Vector3.new(24, 5.5, -38), base + Vector3.new(31, 3.5, -46)), CFrame.lookAt(base + Vector3.new(26, 4.5, -41), base + Vector3.new(32, 3.5, -46)))
	anchor(folder, "CinShot6", CFrame.lookAt(base + Vector3.new(37.5, 5.5, -41.5), base + Vector3.new(41, 4.8, -46)), CFrame.lookAt(base + Vector3.new(38.5, 5.2, -42.5), base + Vector3.new(41, 4.8, -46)))
	anchor(folder, "CinShot7", CFrame.lookAt(base + Vector3.new(17, 6, -49), base + Vector3.new(21, 4.5, -55)), CFrame.lookAt(base + Vector3.new(16.5, 5.6, -49.5), base + Vector3.new(21, 5, -55)))
	anchor(folder, "CinShot8", CFrame.lookAt(base + Vector3.new(22.5, 5.2, -43.5), base + Vector3.new(24, 4.2, -46)), CFrame.lookAt(base + Vector3.new(22.2, 5, -43.2), base + Vector3.new(24, 4.2, -46)))
	anchor(folder, "CinShot9", CFrame.lookAt(base + Vector3.new(-30, 13, -36), base + Vector3.new(5, 4, -50)), CFrame.lookAt(base + Vector3.new(-29, 12.4, -37), base + Vector3.new(5, 4, -50)))
	anchor(folder, "CinShot10", CFrame.lookAt(base + Vector3.new(27, 1.1, -41), base + Vector3.new(24, 2.8, -46)), CFrame.lookAt(base + Vector3.new(27.4, 1.2, -41.4), base + Vector3.new(24, 2.8, -46)))
	anchor(folder, "CinShot11", CFrame.lookAt(base + Vector3.new(-28, 15, -33), base + Vector3.new(10, 3, -52)), CFrame.lookAt(base + Vector3.new(-27.5, 14.6, -33.5), base + Vector3.new(10, 3, -52)))
	anchor(folder, "CinShot12", CFrame.lookAt(base + Vector3.new(-28, 15, -33), base + Vector3.new(10, 3, -52)), CFrame.lookAt(base + Vector3.new(-28, 15, -33), base + Vector3.new(10, 3, -52)))

	rainEmitter(folder, CFrame.new(base + Vector3.new(0, 70, 4)), Vector3.new(240, 2, 130), 1400, 70)
	rainEmitter(folder, CFrame.new(base + Vector3.new(0, 55, -60)), Vector3.new(100, 2, 60), 700, 65)

	local wakeBase = base + WAKE
	local function WP(props)
		props.CFrame = props.CFrame
		return part(props, folder)
	end
	local function wakeC(x, y, z)
		return CFrame.new(wakeBase.X + x, wakeBase.Y + y, wakeBase.Z + z)
	end

	WP({ Name = "SolCarton", Size = Vector3.new(124, 2, 94), CFrame = wakeC(0, -1, 0), Color = C.box })
	WP({ Name = "PlafondCarton", Size = Vector3.new(124, 2, 94), CFrame = wakeC(0, 46, 0), Color = C.flap })

	local wallH = 45
	WP({ Name = "MurC", Size = Vector3.new(124, wallH, 2), CFrame = wakeC(0, wallH / 2, 45), Color = C.wall })
	WP({ Name = "MurC", Size = Vector3.new(2, wallH, 94), CFrame = wakeC(-62, wallH / 2, 0), Color = C.wall })
	WP({ Name = "MurC", Size = Vector3.new(2, wallH, 94), CFrame = wakeC(62, wallH / 2, 0), Color = C.wall })
	WP({ Name = "MurC", Size = Vector3.new(2, wallH, 32), CFrame = wakeC(0, wallH / 2, -45), Color = C.wall })
	WP({ Name = "MurC", Size = Vector3.new(62, wallH, 2), CFrame = wakeC(30, wallH / 2, -45), Color = C.wall })
	WP({ Name = "MurC", Size = Vector3.new(32, 9, 2), CFrame = wakeC(-40, wallH - 4.5, -45), Color = C.wall })
	WP({ Name = "MurC", Size = Vector3.new(32, 4, 2), CFrame = wakeC(-40, 2, -45), Color = C.wall })
	WP({ Name = "MurC", Size = Vector3.new(2, 23, 2), CFrame = wakeC(-55, 17, -45), Color = C.wall })

	WP({ Name = "ChassisFenetre", Size = Vector3.new(44, 2, 3), CFrame = wakeC(-40, 32.5, -45), Color = C.flap })
	WP({ Name = "ChassisFenetre", Size = Vector3.new(44, 2, 3), CFrame = wakeC(-40, 7.5, -45), Color = C.flap })
	WP({ Name = "ChassisFenetre", Size = Vector3.new(3, 26, 3), CFrame = wakeC(-61, 20, -45), Color = C.flap })
	WP({ Name = "ChassisFenetre", Size = Vector3.new(3, 26, 3), CFrame = wakeC(-19, 20, -45), Color = C.flap })
	WP({ Name = "VitreFenetre", Size = Vector3.new(42, 25, 0.4), CFrame = wakeC(-40, 20, -45), Color = Color3.fromRGB(150, 175, 200), Material = Enum.Material.Glass, Transparency = 0.3, Reflectance = 0.08 })

	WP({ Name = "DehorsSol", Size = Vector3.new(200, 2, 120), CFrame = wakeC(-40, -1, -140), Color = Color3.fromRGB(30, 32, 30) })
	for _, tree in { { -70, -80 }, { -20, -95 }, { -45, -115 } } do
		WP({ Name = "Arbre", Shape = Enum.PartType.Cylinder, Size = Vector3.new(26, 3, 3), CFrame = wakeC(tree[1], 13, tree[2]) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(18, 18, 20) })
		WP({ Name = "Feuillage", Shape = Enum.PartType.Ball, Size = Vector3.new(14, 12, 14), CFrame = wakeC(tree[1], 28, tree[2]), Color = Color3.fromRGB(14, 16, 14) })
	end
	rainEmitter(folder, wakeC(-40, 55, -60), Vector3.new(90, 2, 80), 600, 55)

	world.shadow = Instance.new("Model")
	world.shadow.Name = "OmbreGeante"
	local shadowColor = Color3.fromRGB(8, 8, 9)
	part({ Name = "OmbreTete", Size = Vector3.new(9, 9, 1), CFrame = wakeC(-40, 33, -55), Color = shadowColor }, world.shadow)
	part({ Name = "OmbreCorps", Size = Vector3.new(7, 15, 1), CFrame = wakeC(-40, 21, -55), Color = shadowColor }, world.shadow)
	part({ Name = "OmbreJambeG", Size = Vector3.new(2.5, 14, 1), CFrame = wakeC(-42.5, 7, -55), Color = shadowColor }, world.shadow)
	part({ Name = "OmbreJambeD", Size = Vector3.new(2.5, 14, 1), CFrame = wakeC(-37.5, 7, -55), Color = shadowColor }, world.shadow)
	part({ Name = "OmbreBrasG", Size = Vector3.new(1.6, 12, 1), CFrame = wakeC(-45, 21, -55), Color = shadowColor }, world.shadow)
	part({ Name = "OmbreBrasD", Size = Vector3.new(1.6, 12, 1), CFrame = wakeC(-35, 21, -55), Color = shadowColor }, world.shadow)
	world.shadow.PrimaryPart = world.shadow:FindFirstChild("OmbreCorps")
	world.shadow.Parent = folder
	world.shadowHome = wakeC(-40, 0, -55)
	world.shadowGoal = wakeC(-20, 0, -55)

	WP({ Name = "PiedTable", Size = Vector3.new(11, 45, 11), CFrame = wakeC(40, 22.5, -18), Color = C.wall })
	WP({ Name = "PlateauTable", Size = Vector3.new(50, 3, 34), CFrame = wakeC(40, 46, -18), Color = C.flap })
	WP({ Name = "MontagneBoites1", Size = Vector3.new(18, 18, 18), CFrame = wakeC(-42, 9, 26), Color = C.box })
	WP({ Name = "MontagneBoites2", Size = Vector3.new(15, 15, 15), CFrame = wakeC(-26, 7.5, 30), Color = C.box })
	WP({ Name = "MontagneBoites3", Size = Vector3.new(12, 12, 12), CFrame = wakeC(-35, 33, 27), Color = C.flap })
	WP({ Name = "Boite", Size = Vector3.new(6, 6, 6), CFrame = wakeC(20, 3, 30), Color = C.box })
	WP({ Name = "Boite", Size = Vector3.new(5, 5, 5), CFrame = wakeC(26, 2.5, 34) * CFrame.Angles(0, math.rad(18), 0), Color = C.box })
	WP({ Name = "EscalierCarton", Size = Vector3.new(8, 1.5, 6), CFrame = wakeC(50, 0.75, 10), Color = C.wall })
	for i = 2, 6 do
		WP({ Name = "EscalierCarton", Size = Vector3.new(8, 1.5 * i, 6), CFrame = wakeC(50, (1.5 * i) / 2, 10 + (i - 1) * 6), Color = C.wall })
	end

	for _, tapeSpot in { wakeC(-20, 38, 44.6), wakeC(10, 20, 44.6), wakeC(-55, 10, -43.4) } do
		WP({ Name = "Scotch", Size = Vector3.new(3, 1.6, 0.3), CFrame = tapeSpot, Color = C.tape, Transparency = 0.3 })
	end

	for _, wy in { 6, 14, 22, 30, 38 } do
		WP({ Name = "Ondulation", Size = Vector3.new(120, 0.3, 0.15), CFrame = wakeC(0, wy, 44.4), Color = Color3.fromRGB(160, 126, 86) })
		WP({ Name = "Ondulation", Size = Vector3.new(0.3, wallH, 0.15), CFrame = wakeC(-61.4, wallH / 2, 0), Color = Color3.fromRGB(160, 126, 86) })
	end
	WP({ Name = "CartonDechire", Size = Vector3.new(6, 4, 0.4), CFrame = wakeC(30, 8, 30) * CFrame.Angles(0, math.rad(15), math.rad(8)), Color = C.flap })
	WP({ Name = "CartonDechire", Size = Vector3.new(4, 5, 0.4), CFrame = wakeC(-50, 6, -35) * CFrame.Angles(0, math.rad(-25), math.rad(-6)), Color = C.flap })

	stickmanDoodle(folder, wakeC(0, 30, 44.5) * CFrame.Angles(0, math.rad(180), 0))
	stickmanDoodle(folder, wakeC(12, 28, 44.5) * CFrame.Angles(0, math.rad(180), 0))
	stickmanDoodle(folder, wakeC(-70, 26, 10) * CFrame.Angles(0, math.rad(90), 0))
	textPlate(folder, wakeC(6, 34, 44.5) * CFrame.Angles(0, math.rad(180), 0), Vector3.new(0.2, 4, 10), "NE PAS CRIER", Color3.fromRGB(25, 22, 18), Enum.Font.PatrickHand)
	textPlate(folder, wakeC(-61.4, 26, -10) * CFrame.Angles(0, math.rad(-90), 0), Vector3.new(0.2, 3, 7), "ÉTAGE 7 ?", Color3.fromRGB(25, 22, 18), Enum.Font.PatrickHand)
	textPlate(folder, wakeC(-30, 20, 44.5) * CFrame.Angles(0, math.rad(180), 0), Vector3.new(0.2, 3, 8), ">>> SORTIE", Color3.fromRGB(25, 22, 18), Enum.Font.PatrickHand)

	world.wakeLight = Instance.new("PointLight")
	world.wakeLight.Color = Color3.fromRGB(255, 230, 180)
	world.wakeLight.Brightness = 0
	world.wakeLight.Range = 90
	world.wakeLight.Parent = WP({ Name = "LumiereReveil", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, CanQuery = false, CFrame = wakeC(0, 40, 0) })

	local steps = Instance.new("Sound")
	steps.SoundId = "rbxasset://sounds/bass.wav"
	steps.PlaybackSpeed = 0.32
	steps.Volume = 6
	steps.RollOffMaxDistance = 400
	steps.Parent = WP({ Name = "PasLourds", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, CanQuery = false, CFrame = wakeC(-40, 20, -44) })
	world.stepsSound = steps

	anchor(folder, "CinShot13", CFrame.lookAt(wakeBase + Vector3.new(4, 1.8, 24), wakeBase + Vector3.new(-10, 16, -45)), CFrame.lookAt(wakeBase + Vector3.new(2, 4.6, 27), wakeBase + Vector3.new(-10, 14, -45)))
	anchor(folder, "CinShot14", CFrame.lookAt(wakeBase + Vector3.new(2, 4.6, 27), wakeBase + Vector3.new(-10, 14, -45)), CFrame.lookAt(wakeBase + Vector3.new(0, 4.8, 28), wakeBase + Vector3.new(-12, 13, -45)))

	world.wakeSpawn = (wakeBase + Vector3.new(2, 3.5, 24))
	world.streetSpawn = (base + Vector3.new(-8, 3, 14))

	return world
end

return CinematicWorld
