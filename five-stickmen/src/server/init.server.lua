local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Roles = require(ReplicatedStorage.Shared.Roles)
local Cardboard = require(script.CardboardWorld)
local Stickman = require(script.Stickman)
local Progression = require(script.Progression)

Progression.Setup()

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local setRoleRemote = Instance.new("RemoteEvent")
setRoleRemote.Name = "SetRole"
setRoleRemote.Parent = remotes
local noiseRemote = Instance.new("RemoteEvent")
noiseRemote.Name = "Noise"
noiseRemote.Parent = remotes
local feedbackRemote = Instance.new("RemoteEvent")
feedbackRemote.Name = "Feedback"
feedbackRemote.Parent = remotes
remotes.Parent = ReplicatedStorage

local worldFolder = Instance.new("Folder")
worldFolder.Name = "Monde"
worldFolder.Parent = workspace

local world = nil
local monster = nil
local monsterConnection = nil
local noises = {}
local endingInProgress = false

local function feedback(player, kind, extra)
	feedbackRemote:FireClient(player, kind, extra)
end

local function broadcast(kind, extra)
	feedbackRemote:FireAllClients(kind, extra)
end

local function makePickup(position, name, color, actionText, objectText)
	local item = Instance.new("Part")
	item.Name = name
	item.Size = Vector3.new(1.2, 1.2, 1.2)
	item.CFrame = CFrame.new(position) * CFrame.Angles(0, math.random() * math.pi, math.rad(20))
	item.Color = color
	item.Material = Enum.Material.Neon
	item.Anchored = true
	item.Parent = worldFolder

	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 12
	light.Parent = item

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = item

	return item, prompt
end

local function makeLever(position)
	local base = Instance.new("Part")
	base.Name = "LevierBase"
	base.Size = Vector3.new(2, 3, 2)
	base.CFrame = CFrame.new(position)
	base.Color = Color3.fromRGB(140, 105, 70)
	base.Anchored = true
	base.Parent = worldFolder

	local handle = Instance.new("Part")
	handle.Name = "LevierPoignee"
	handle.Size = Vector3.new(0.4, 2.4, 0.4)
	handle.CFrame = base.CFrame * CFrame.new(0, 2.2, 0) * CFrame.Angles(math.rad(35), 0, 0)
	handle.Color = Color3.fromRGB(200, 60, 50)
	handle.Anchored = true
	handle.Parent = worldFolder

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Réparer le levier"
	prompt.ObjectText = "Levier de courant"
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 2
	prompt.Parent = base

	return base, handle, prompt
end

local function stopMonster()
	if monsterConnection then
		monsterConnection:Disconnect()
		monsterConnection = nil
	end
	if monster then
		monster:Destroy()
		monster = nil
	end
end

local function buildAll()
	stopMonster()
	Progression.Reset()
	noises = {}
	endingInProgress = false

	world = Cardboard.buildWorld(worldFolder)

	local ambience = Instance.new("Sound")
	ambience.Name = "Ambiance"
	ambience.SoundId = "rbxasset://sounds/bass.wav"
	ambience.Pitch = 0.18
	ambience.Volume = 0.35
	ambience.Looped = true
	ambience.RollOffMaxDistance = 250
	ambience.Parent = worldFolder
	ambience:Play()

	monster = Stickman.Build(worldFolder, world.monsterSpawn)
	monsterConnection = Stickman.Start(monster, Config, {
		getAggression = function()
			if not Progression.IsMonsterActive() then
				return 0
			end
			return Progression.GetAggression()
		end,
		getNoise = function(radius, position)
			local best, bestTime = nil, 0
			for _, player in Players:GetPlayers() do
				local noise = noises[player]
				if noise and os.clock() - noise.t < 1.2 then
					local effectiveRadius = radius
					if player:GetAttribute("Role") == "Discret" then
						effectiveRadius = radius * 0.5
					end
					local d = (noise.pos - position).Magnitude
					if d < effectiveRadius and noise.t > bestTime then
						best, bestTime = noise.pos, noise.t
					end
				end
			end
			return best
		end,
		patrolPoints = world.patrolPoints,
		orderedGoal = function()
			if Progression.GetChapter() >= 3 and not Progression.barricadeBroken then
				return world.barricadePosition
			end
			return nil
		end,
		onBreak = function()
			local remaining = 0
			for _, descendant in world.barricade:GetDescendants() do
				if descendant:IsA("BasePart") and descendant:GetAttribute("Breakable") then
					remaining += 1
				end
			end
			if remaining == 0 and not Progression.barricadeBroken then
				Progression.barricadeBroken = true
				if Progression.GetChapter() == 3 then
					Progression.SetChapter(4)
					broadcast("CHAPTER", 4)
					local keyItem, keyPrompt = makePickup(world.keySpot, "CleRouille", Color3.fromRGB(190, 90, 40), "Prendre la clé rouillée", "Clé rouillée")
					keyPrompt.Triggered:Connect(function(player)
						if Progression.keyFound then
							return
						end
						Progression.keyFound = true
						keyItem:Destroy()
						world.doors.sortie.locked = false
						world.doors.sortie.prompt.ActionText = "FUIR PAR LA SORTIE"
						feedback(player, "PICKUP", "Clé rouillée récupérée ! Direction la grande sortie.")
						Progression.SetChapter(5)
						broadcast("CHAPTER", 5)
					end)
				end
			end
		end,
		onCatch = function(character)
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local player = Players:GetPlayerFromCharacter(character)
			if humanoid then
				humanoid.Health = 0
			end
			if player then
				feedback(player, "DIED")
			end
		end,
	})

	for _, hideBox in world.hideBoxes do
		hideBox.prompt.Triggered:Connect(function(player)
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not humanoid or not root then
				return
			end
			if player:GetAttribute("Hidden") then
				player:SetAttribute("Hidden", false)
				hideBox.prompt.ActionText = "Se cacher"
				character:PivotTo(CFrame.new(hideBox.center + Vector3.new(0, 3, 6)))
				humanoid.WalkSpeed = Config.WalkSpeed
			else
				player:SetAttribute("Hidden", true)
				hideBox.prompt.ActionText = "Sortir"
				character:PivotTo(CFrame.new(hideBox.center))
				humanoid.WalkSpeed = 0
			end
		end)
	end

	world.doors.chambre.onTrigger = function(player, door)
		if door.locked and not Progression.handleFound then
			feedback(player, "LOCKED", "Cette porte n'a pas de poignée... cherche dans la chambre.")
			return
		end
		door.open()
	end

	world.doors.grande.onTrigger = function(player, door)
		if door.locked then
			feedback(player, "LOCKED", "La grande porte est sans courant. Il faut réparer les leviers.")
			return
		end
		door.open()
		if Progression.GetChapter() == 2 then
			Progression.SetChapter(3)
			broadcast("CHAPTER", 3)
		end
	end

	world.doors.sortie.onTrigger = function(player, door)
		if door.locked and not Progression.keyFound then
			feedback(player, "LOCKED", "La sortie est verrouillée. Il faut la clé rouillée.")
			return
		end
		door.open()
		if not endingInProgress then
			endingInProgress = true
			broadcast("ENDING")
			task.delay(10, function()
				buildAll()
				for _, plr in Players:GetPlayers() do
					plr:LoadCharacter()
				end
			end)
		end
	end

	local handleItem, handlePrompt = makePickup(world.handleSpot, "Poignee", Color3.fromRGB(255, 220, 120), "Prendre la poignée", "Poignée bricolée")
	handlePrompt.Triggered:Connect(function(player)
		if Progression.handleFound then
			return
		end
		Progression.handleFound = true
		handleItem:Destroy()
		world.doors.chambre.locked = false
		world.doors.chambre.prompt.ActionText = "Ouvrir"
		feedback(player, "PICKUP", "Poignée récupérée ! Fixe-la sur la porte.")
		Progression.SetChapter(2)
		broadcast("CHAPTER", 2)
	end)

	for _, leverSpot in world.leverSpots do
		local base, leverHandle, prompt = makeLever(leverSpot)
		prompt.Triggered:Connect(function(player)
			if Progression.GetChapter() < 2 or prompt.Enabled == false then
				return
			end
			prompt.Enabled = false
			TweenService:Create(leverHandle, TweenInfo.new(0.4), { CFrame = base.CFrame * CFrame.new(0, 2.2, 0) * CFrame.Angles(math.rad(-35), 0, 0) }):Play()
			Progression.leversDone += 1
			if player:GetAttribute("Role") == "Bricoleur" then
				monster:SetAttribute("SpeedMultiplier", 0.55)
				task.delay(8, function()
					if monster then
						monster:SetAttribute("SpeedMultiplier", 1)
					end
				end)
			end
			if Progression.leversDone >= #world.leverSpots then
				world.doors.grande.locked = false
				world.doors.grande.prompt.ActionText = "Ouvrir"
				broadcast("PICKUP", "Tous les leviers sont réparés. La grande porte s'ouvre... et IL t'a entendu.")
			else
				broadcast("PICKUP", "Levier réparé (" .. Progression.leversDone .. "/3)")
			end
			Progression.RefreshObjective()
		end)
	end
end

setRoleRemote.OnServerEvent:Connect(function(player, roleName)
	if player:GetAttribute("Role") then
		return
	end
	if Roles.Apply(player, roleName) then
		feedback(player, "ROLE", roleName)
	end
end)

noiseRemote.OnServerEvent:Connect(function(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		noises[player] = { pos = root.Position, t = os.clock() }
	end
end)

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		player:SetAttribute("Hidden", false)
		local humanoid = character:WaitForChild("Humanoid")
		humanoid.WalkSpeed = Config.WalkSpeed
		local role = player:GetAttribute("Role")
		if role then
			Roles.Apply(player, role)
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	noises[player] = nil
end)

buildAll()

Cinematic.Init(remotes, {
	getGameplaySpawn = function()
		return world.spawnPosition
	end,
})

for _, player in Players:GetPlayers() do
	if player.Character and not player:GetAttribute("CinematicDone") then
		task.spawn(Cinematic.Play, player)
	end
end
