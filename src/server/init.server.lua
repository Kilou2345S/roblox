local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MapGen = require(script.MapGen)
local Monster = require(script.Monster)
local GameManager = require(script.GameManager)

Players.RespawnTime = Config.RespawnTime

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local resultEvent = Instance.new("RemoteEvent")
resultEvent.Name = "GameResult"
resultEvent.Parent = remotes
remotes.Parent = ReplicatedStorage

local keysValue = Instance.new("IntValue")
keysValue.Name = "KeysCollected"
keysValue.Value = 0
keysValue.Parent = ReplicatedStorage

local mapFolder = Instance.new("Folder")
mapFolder.Name = "Map"
mapFolder.Parent = workspace

local map = MapGen.Generate(mapFolder, Config)

Players.PlayerAdded:Connect(function(player)
	GameManager.OnPlayerAdded(player)
	player.CharacterAdded:Connect(function(character)
		player:SetAttribute("Escaped", false)
		local humanoid = character:WaitForChild("Humanoid")
		humanoid.WalkSpeed = Config.WalkSpeed
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	GameManager.Save(player)
end)

local exitDoor = Instance.new("Part")
exitDoor.Name = "ExitDoor"
exitDoor.Size = Vector3.new(6, 10, 1.2)
exitDoor.CFrame = map.ExitCFrame
exitDoor.Color = Color3.fromRGB(180, 40, 40)
exitDoor.Material = Enum.Material.Neon
exitDoor.Anchored = true
exitDoor.Parent = mapFolder

local exitPrompt = Instance.new("ProximityPrompt")
exitPrompt.ActionText = "Échapper"
exitPrompt.ObjectText = "Sortie"
exitPrompt.MaxActivationDistance = 10
exitPrompt.RequiresLineOfSight = false
exitPrompt.Parent = exitDoor

exitPrompt.Triggered:Connect(function(player)
	if player:GetAttribute("Escaped") then
		return
	end
	if keysValue.Value < Config.KeysRequired then
		resultEvent:FireClient(player, "NEED_KEYS", Config.KeysRequired - keysValue.Value)
		return
	end
	player:SetAttribute("Escaped", true)
	GameManager.AddWin(player)
	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		character:PivotTo(CFrame.new(map.SpawnPosition))
	end
	resultEvent:FireClient(player, "WIN")
end)

for _, position in map.KeyPositions do
	local key = Instance.new("Part")
	key.Name = "Key"
	key.Size = Vector3.new(0.8, 0.8, 3)
	key.CFrame = CFrame.new(position) * CFrame.Angles(0, math.random() * math.pi, math.rad(45))
	key.Color = Color3.fromRGB(255, 200, 60)
	key.Material = Enum.Material.Neon
	key.Anchored = true
	key.Parent = mapFolder

	local light = Instance.new("PointLight")
	light.Color = key.Color
	light.Range = 14
	light.Parent = key

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Ramasser la clé"
	prompt.ObjectText = "Clé"
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0.3
	prompt.Parent = key

	prompt.Triggered:Connect(function()
		if keysValue.Value >= Config.KeysRequired then
			return
		end
		keysValue.Value += 1
		key:Destroy()
		if keysValue.Value >= Config.KeysRequired then
			exitDoor.Color = Color3.fromRGB(60, 220, 90)
			exitPrompt.ActionText = "FUIR !"
		end
	end)
end

local monsterModel = Monster.Build(mapFolder)
monsterModel:PivotTo(CFrame.new(map.MonsterPosition))

local monsterRoot = monsterModel.PrimaryPart
local function getTarget()
	local best, bestDistance = nil, math.huge
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Escaped") then
			continue
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and root then
			local distance = (root.Position - monsterRoot.Position).Magnitude
			if distance < bestDistance then
				best, bestDistance = character, distance
			end
		end
	end
	return best
end

Monster.Start(monsterModel, Config, getTarget, function(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Health = 0
		local player = Players:GetPlayerFromCharacter(character)
		if player then
			resultEvent:FireClient(player, "DIED")
		end
	end
end)

task.spawn(function()
	local lights = {}
	for _, part in mapFolder:GetDescendants() do
		if part.Name == "Light" then
			table.insert(lights, part)
		end
	end
	if #lights == 0 then
		return
	end
	local flicker = lights[math.random(1, #lights)]
	while flicker.Parent do
		task.wait(math.random(40, 120) / 10)
		flicker.Material = Enum.Material.Glass
		flicker.Color = Color3.fromRGB(40, 40, 35)
		task.wait(math.random(15, 50) / 10)
		flicker.Material = Enum.Material.Neon
		flicker.Color = Color3.fromRGB(255, 236, 170)
	end
end)
