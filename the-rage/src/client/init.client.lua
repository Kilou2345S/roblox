local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local feedbackRemote = remotes:WaitForChild("Feedback")
local chapterRemote = remotes:WaitForChild("Chapter")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

camera.CameraType = Enum.CameraType.Custom
player.CameraMode = Enum.CameraMode.LockFirstPerson

local gui = Instance.new("ScreenGui")
gui.Name = "TheRageHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local objective = Instance.new("TextLabel")
objective.AnchorPoint = Vector2.new(0.5, 0)
objective.Position = UDim2.new(0.5, 0, 0.03, 0)
objective.Size = UDim2.new(0, 520, 0, 34)
objective.BackgroundColor3 = Color3.fromRGB(15, 12, 10)
objective.BackgroundTransparency = 0.4
objective.TextColor3 = Color3.fromRGB(240, 220, 180)
objective.Font = Enum.Font.PatrickHand
objective.TextSize = 20
objective.Text = "Bienvenue dans " .. Config.Title
objective.Parent = gui

local chapterNames = Config.Chapters

chapterRemote.OnClientEvent:Connect(function(chapter)
	objective.Text = chapterNames[chapter] or ("Chapitre " .. tostring(chapter))
end)

feedbackRemote.OnClientEvent:Connect(function(message)
	objective.Text = tostring(message)
	task.delay(4, function()
		objective.Text = ""
	end)
end)

local sprinting = false

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.LeftShift then
		sprinting = true
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then
		sprinting = false
	end
end)

local function onCharacterAdded(character)
	local humanoid = character:WaitForChild("Humanoid")
	while character.Parent do
		local target = sprinting and Config.SprintSpeed or Config.WalkSpeed
		humanoid.WalkSpeed = target
		task.wait(0.1)
	end
end

if player.Character then
	task.spawn(onCharacterAdded, player.Character)
end
player.CharacterAdded:Connect(onCharacterAdded)

print("[THE RAGE] Client prêt")
