local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local StickmanActor = require(script.StickmanActor)
local CinematicWorld = require(script.CinematicWorld)

local Cinematic = {}

local deps = {}
local cinRemote
local folder
local world
local actors = {}
local skipped = {}
local conveyorConnection = nil
local flickerConnection = nil
local rumbleSound = nil

local ACCENTS = {
	Color3.fromRGB(220, 70, 60),
	Color3.fromRGB(70, 130, 230),
	Color3.fromRGB(230, 200, 60),
	Color3.fromRGB(160, 90, 220),
	Color3.fromRGB(80, 200, 130),
}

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

local function fire(player, kind, extra)
	cinRemote:FireClient(player, kind, extra)
end

local function addSoundCues()
	local rain = sound(folder:FindFirstChild("Pluie"), "rbxasset://sounds/impact_water.mp3", 0.5, 0.6, true, 300)
	rain:Play()
	local chime = sound(folder:FindFirstChild("PorteAuto"), "rbxasset://sounds/electronicpingshort.wav", 1.2, 0.8, false, 120)
	world.chimeSound = chime
	local beep = sound(folder:FindFirstChild("Caisse"), "rbxasset://sounds/button.wav", 1, 1, false, 80)
	world.beepSound = beep
	rumbleSound = sound(folder:FindFirstChild("PlafondMagasin"), "rbxasset://sounds/bass.wav", 0.4, 0, true, 300)
	world.rumbleSound = rumbleSound
end

local function startConveyor()
	conveyorConnection = game:GetService("RunService").Heartbeat:Connect(function(dt)
		for _, stripe in world.beltStripes do
			local x = stripe.Position.X + dt * 2.2
			if x > world.belt.Position.X + 6 then
				x -= 12
			end
			stripe.Position = Vector3.new(x, stripe.Position.Y, stripe.Position.Z)
		end
		for _, product in world.beltProducts do
			local x = product.Position.X + dt * 2.2
			if x > world.belt.Position.X + 5.5 then
				x = world.belt.Position.X - 5.5
			end
			product.Position = Vector3.new(x, product.Position.Y, product.Position.Z)
		end
	end)
end

local function stopConveyor()
	if conveyorConnection then
		conveyorConnection:Disconnect()
		conveyorConnection = nil
	end
end

local function startFlicker(hard)
	flickerConnection = game:GetService("RunService").Heartbeat:Connect(function()
		if math.random() < (hard and 0.5 or 0.15) then
			for _, entry in world.storeLights do
				entry.light.Enabled = not entry.light.Enabled
			end
		end
	end)
end

local function stopFlicker()
	if flickerConnection then
		flickerConnection:Disconnect()
		flickerConnection = nil
	end
end

local function lightsOut()
	stopFlicker()
	for _, entry in world.storeLights do
		entry.light.Enabled = false
		entry.neon.Transparency = 1
	end
end

local function finish(player, fast)
	local character = player.Character
	if character then
		for _, descendant in character:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.Transparency = 0
			end
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		if root then
			root.Anchored = false
		end
		local gameplaySpawn = deps.getGameplaySpawn and deps.getGameplaySpawn() or world.wakeSpawn
		character:PivotTo(CFrame.new(gameplaySpawn + Vector3.new(0, 1, 0)))
	end
	lightsOut()
	stopConveyor()
	if rumbleSound then
		rumbleSound:Stop()
	end
	if world.wakeLight then
		world.wakeLight.Brightness = 0.9
	end
	if world.shadow then
		world.shadow:PivotTo(world.shadowHome)
	end
	player:SetAttribute("InCinematic", false)
	player:SetAttribute("CinematicDone", true)
	fire(player, "CINE_END")
end

function Cinematic.Play(player)
	if player:GetAttribute("CinematicDone") or player:GetAttribute("InCinematic") then
		return
	end
	player:SetAttribute("InCinematic", true)
	skipped[player] = false

	local character = player.Character or player.CharacterAdded:Wait()
	local root = character:FindFirstChild("HumanoidRootPart")
	if root then
		root.Anchored = true
	end
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Transparency = 1
		end
	end

	fire(player, "CINE_START")

	local function skippedNow()
		return skipped[player]
	end

	local function waitBeat(t)
		local elapsed = 0
		while elapsed < t do
			if skippedNow() then
				return false
			end
			local step = math.min(0.1, t - elapsed)
			task.wait(step)
			elapsed += step
		end
		return not skippedNow()
	end

	local function shot(id, duration)
		if not waitBeat(duration) then
			return false
		end
		return true
	end

	local function caption(text, duration)
		fire(player, "CAPTION", { text = text, duration = duration or 3 })
	end

	fire(player, "SHOT", 1)
	task.delay(3, function()
		if not skippedNow() then
			world.thunderSound:Play()
			task.delay(1.1, function()
				if not skippedNow() then
					world.thunderSound:Play()
				end
			end)
		end
	end)
	waitBeat(5)
	if not skippedNow() then
		for _, entry in world.doorPanels do
			TweenService:Create(entry.panel, TweenInfo.new(1.4, Enum.EasingStyle.Quad), {
				CFrame = entry.panel.CFrame * CFrame.new(entry.openOffset, 0, 0),
			}):Play()
		end
		world.chimeSound:Play()
	end
	if not shot(1, 4) then
		finish(player, true)
		return
	end

	fire(player, "SHOT", 2)
	caption("Bon... on prend quoi ce soir ?", 3.5)
	for i, actor in actors do
		local path = {
			world.actorsSpawn[i],
			Vector3.new(world.actorsSpawn[i].X, world.actorsSpawn[i].Y, world.actorsSpawn[i].Z - 26),
			Vector3.new(world.actorsSpawn[i].X * 0.2, world.actorsSpawn[i].Y, world.actorsSpawn[i].Z - 34),
			Vector3.new(world.actorsSpawn[i].X * 0.2, world.actorsSpawn[i].Y, world.actorsSpawn[i].Z - 44),
		}
		StickmanActor.Walk(actor, path, 6.5)
	end
	if not shot(2, 7) then
		finish(player, true)
		return
	end

	fire(player, "SHOT", 3)
	for i, actor in actors do
		local target
		if i == 1 then
			target = Vector3.new(world.drinkSpot.X - 1.6, 0, world.drinkSpot.Z + 2.5)
		elseif i == 2 then
			target = Vector3.new(world.flashlightSpot.X - 1.6, 0, world.flashlightSpot.Z + 2.5)
		elseif i == 3 then
			target = Vector3.new(world.actorsSpawn[1].X + 22, 0, world.drinkSpot.Z - 4)
		elseif i == 4 then
			target = Vector3.new(world.drinkSpot.X + 1, 0, world.drinkSpot.Z - 8)
		else
			target = Vector3.new(world.flashlightSpot.X + 2, 0, world.flashlightSpot.Z - 8)
		end
		target = Vector3.new(target.X, world.actorsSpawn[i].Y, target.Z)
		StickmanActor.Walk(actor, { target }, 5)
	end
	if not shot(3, 5) then
		finish(player, true)
		return
	end

	fire(player, "SHOT", 4)
	caption("Prends la lampe torche, on sait jamais.", 3.5)
	StickmanActor.Face(actors[1], world.drinkSpot)
	StickmanActor.Reach(actors[1], "D", 95)
	local drink = Instance.new("Part")
	drink.Shape = Enum.PartType.Cylinder
	drink.Size = Vector3.new(1.1, 0.6, 0.6)
	drink.Color = Color3.fromRGB(200, 70, 60)
	drink.Material = Enum.Material.SmoothPlastic
	drink.CFrame = CFrame.new(world.drinkSpot) * CFrame.Angles(0, 0, math.rad(90))
	drink.Parent = folder
	task.delay(0.6, function()
		StickmanActor.Grab(actors[1], drink, "D")
	end)
	StickmanActor.Face(actors[2], world.flashlightSpot)
	StickmanActor.Reach(actors[2], "G", 95)
	local flashlight = Instance.new("Part")
	flashlight.Size = Vector3.new(1.7, 0.55, 0.55)
	flashlight.Color = Color3.fromRGB(70, 70, 75)
	flashlight.Material = Enum.Material.SmoothPlastic
	flashlight.CFrame = CFrame.new(world.flashlightSpot)
	flashlight.Parent = folder
	task.delay(0.9, function()
		StickmanActor.Grab(actors[2], flashlight, "G")
	end)
	if not shot(4, 5.5) then
		finish(player, true)
		return
	end

	fire(player, "SHOT", 5)
	for i, actor in actors do
		local lineX = 20 + (i - 1) * 2
		StickmanActor.Walk(actor, { Vector3.new(world.actorsSpawn[1].X + lineX, world.actorsSpawn[i].Y, world.actorsSpawn[1].Z - 52) }, 5.5)
	end
	startConveyor()
	if not shot(5, 7) then
		finish(player, true)
		return
	end

	fire(player, "SHOT", 6)
	caption("Attends... ce n'est pas normal là.", 3)
	for _, actor in actors do
		StickmanActor.Face(actor, world.belt.Position)
	end
	world.registerLabel.Text = "ARTICLES : 5"
	task.delay(1.2, function()
		world.registerLabel.Text = "TOTAL : 12.99"
		world.beepSound:Play()
	end)
	task.delay(2.4, function()
		startFlicker(false)
		for i = 1, 6 do
			world.registerLabel.Text = (i % 2 == 0) and "###@@!!" or "!?##0x5"
			task.wait(0.25)
		end
	end)
	if not shot(6, 4) then
		finish(player, true)
		return
	end

	fire(player, "SHOT", 7)
	rumbleSound:Play()
	TweenService:Create(rumbleSound, TweenInfo.new(4), { Volume = 0.5 }):Play()
	for _, item in world.floatItems do
		TweenService:Create(item, TweenInfo.new(2.6, Enum.EasingStyle.Sine), {
			CFrame = item.CFrame * CFrame.new(0, 4.5, 0) * CFrame.Angles(math.rad(120), math.rad(50), math.rad(20)),
		}):Play()
	end
	if not shot(7, 3) then
		finish(player, true)
		return
	end

	fire(player, "SHOT", 8)
	if not shot(8, 3) then
		finish(player, true)
		return
	end

	fire(player, "SHOT", 9)
	caption("COUREZ !!", 2.5)
	startFlicker(true)
	for i, paper in world.papers do
		TweenService:Create(paper, TweenInfo.new(1.8 + i * 0.15, Enum.EasingStyle.Sine), {
			CFrame = paper.CFrame * CFrame.new(math.random(-2, 2), 4 + i * 0.8, math.random(-2, 2)) * CFrame.Angles(math.rad(90), math.rad(160), math.rad(30)),
		}):Play()
	end
	if not shot(9, 3) then
		finish(player, true)
		return
	end

	fire(player, "SHOT", 10)
	for _, actor in actors do
		StickmanActor.Wobble(actor, 3, 0.07)
	end
	if not shot(10, 3) then
		finish(player, true)
		return
	end

	fire(player, "SHOT", 11)
	TweenService:Create(rumbleSound, TweenInfo.new(1.5), { Volume = 1.4 }):Play()
	task.delay(1.8, function()
		lightsOut()
		stopConveyor()
		world.registerLabel.Text = "ERR0R"
		for _, actor in actors do
			StickmanActor.Collapse(actor)
		end
	end)
	if not shot(11, 4) then
		finish(player, true)
		return
	end

	fire(player, "SHOT", 12)
	if rumbleSound then
		rumbleSound:Stop()
	end
	task.delay(1, function()
		if character then
			character:PivotTo(CFrame.new(world.wakeSpawn) * CFrame.Angles(0, math.rad(180), 0))
		end
		local creak = sound(folder:FindFirstChild("SolCarton"), "rbxasset://sounds/bass.wav", 1.9, 0.5, false, 120)
		creak:Play()
		task.delay(1.2, function()
			creak:Play()
		end)
	end)
	if not shot(12, 5) then
		finish(player, true)
		return
	end

	fire(player, "SHOT", 13)
	caption("où... où est-ce qu'on est ?", 4)
	TweenService:Create(world.wakeLight, TweenInfo.new(4), { Brightness = 0.9 }):Play()
	task.delay(6, function()
		if skippedNow() then
			return
		end
		world.growlSound:Play()
		world.stepsSound:Play()
		task.delay(0.9, function()
			world.stepsSound:Play()
		end)
		TweenService:Create(world.shadow, TweenInfo.new(2.4, Enum.EasingStyle.Linear), { CFrame = world.shadowGoal }):Play()
	end)
	if not shot(13, 12) then
		finish(player, true)
		return
	end

	fire(player, "SHOT", 14)
	if not shot(14, 5) then
		finish(player, true)
		return
	end

	finish(player, false)
end

function Cinematic.Skip(player)
	if player:GetAttribute("InCinematic") then
		skipped[player] = true
	end
end

function Cinematic.Init(remotesFolder, dependencies)
	deps = dependencies or {}
	cinRemote = Instance.new("RemoteEvent")
	cinRemote.Name = "CinEvent"
	cinRemote.Parent = remotesFolder

	cinRemote.OnServerEvent:Connect(function(player, kind)
		if kind == "SKIP" then
			Cinematic.Skip(player)
		end
	end)

	folder = Instance.new("Folder")
	folder.Name = "Cinematique"
	folder.Parent = workspace

	world = CinematicWorld.Build(folder)
	addSoundCues()

	for i, accent in ACCENTS do
		table.insert(actors, StickmanActor.Build(folder, world.actorsSpawn[i], accent))
	end
	for _, actor in actors do
		StickmanActor.Idle(actor)
	end

	Cinematic.world = world
end

return Cinematic
