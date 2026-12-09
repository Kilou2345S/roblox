local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Config = require(ReplicatedStorage.Shared.Config)
local Roles = require(ReplicatedStorage.Shared.Roles)
local CinematicClient = require(script.CinematicClient)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local setRoleRemote = remotes:WaitForChild("SetRole")
local noiseRemote = remotes:WaitForChild("Noise")
local feedbackRemote = remotes:WaitForChild("Feedback")
local objectiveValue = ReplicatedStorage:WaitForChild("Objective")
local chapterValue = ReplicatedStorage:WaitForChild("Chapter")

camera.CameraType = Enum.CameraType.Custom
player.CameraMode = Enum.CameraMode.LockFirstPerson

local gui = Instance.new("ScreenGui")
gui.Name = "StickmenHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local showRoleSelection = false

CinematicClient.Setup(remotes, {
	onStart = function()
		gui.Enabled = false
	end,
	onEnd = function()
		gui.Enabled = true
		showRoleSelection = true
	end,
})



local objective = Instance.new("TextLabel")
objective.AnchorPoint = Vector2.new(0.5, 0)
objective.Position = UDim2.new(0.5, 0, 0.03, 0)
objective.Size = UDim2.new(0, 560, 0, 36)
objective.BackgroundColor3 = Color3.fromRGB(20, 15, 10)
objective.BackgroundTransparency = 0.35
objective.TextColor3 = Color3.fromRGB(240, 220, 180)
objective.Font = Enum.Font.PatrickHand
objective.TextSize = 20
objective.Text = objectiveValue.Value
objective.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = objective

local message = Instance.new("TextLabel")
message.AnchorPoint = Vector2.new(0.5, 0.5)
message.Position = UDim2.new(0.5, 0, 0.38, 0)
message.Size = UDim2.new(0, 700, 0, 90)
message.BackgroundTransparency = 1
message.TextColor3 = Color3.fromRGB(255, 80, 60)
message.Font = Enum.Font.PatrickHand
message.TextScaled = true
message.TextStrokeTransparency = 0.5
message.Text = ""
message.Visible = false
message.Parent = gui

local chapterTitle = Instance.new("TextLabel")
chapterTitle.AnchorPoint = Vector2.new(0.5, 0.5)
chapterTitle.Position = UDim2.new(0.5, 0, 0.3, 0)
chapterTitle.Size = UDim2.new(0, 800, 0, 70)
chapterTitle.BackgroundTransparency = 1
chapterTitle.TextColor3 = Color3.fromRGB(240, 220, 180)
chapterTitle.Font = Enum.Font.PatrickHand
chapterTitle.TextScaled = true
chapterTitle.TextStrokeTransparency = 0.4
chapterTitle.Text = ""
chapterTitle.Visible = false
chapterTitle.Parent = gui

local staminaBack = Instance.new("Frame")
staminaBack.AnchorPoint = Vector2.new(0.5, 1)
staminaBack.Position = UDim2.new(0.5, 0, 1, -46)
staminaBack.Size = UDim2.new(0, 240, 0, 12)
staminaBack.BackgroundColor3 = Color3.fromRGB(25, 20, 15)
staminaBack.BackgroundTransparency = 0.3
staminaBack.BorderSizePixel = 0
staminaBack.Parent = gui
local staminaCorner = Instance.new("UICorner")
staminaCorner.CornerRadius = UDim.new(1, 0)
staminaCorner.Parent = staminaBack

local staminaBar = Instance.new("Frame")
staminaBar.Size = UDim2.new(1, 0, 1, 0)
staminaBar.BackgroundColor3 = Color3.fromRGB(210, 170, 110)
staminaBar.BorderSizePixel = 0
staminaBar.Parent = staminaBack
local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(1, 0)
barCorner.Parent = staminaBar

local roleFrame = Instance.new("Frame")
roleFrame.AnchorPoint = Vector2.new(0.5, 0.5)
roleFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
roleFrame.Size = UDim2.new(0, 560, 0, 330)
roleFrame.BackgroundColor3 = Color3.fromRGB(30, 24, 18)
roleFrame.BackgroundTransparency = 0.08
roleFrame.Parent = gui
local roleCorner = Instance.new("UICorner")
roleCorner.CornerRadius = UDim.new(0, 14)
roleCorner.Parent = roleFrame

local roleTitle = Instance.new("TextLabel")
roleTitle.Size = UDim2.new(1, 0, 0, 50)
roleTitle.BackgroundTransparency = 1
roleTitle.TextColor3 = Color3.fromRGB(240, 220, 180)
roleTitle.Font = Enum.Font.PatrickHand
roleTitle.TextScaled = true
roleTitle.Text = "Qui es-tu parmi les cinq Stickmen ?"
roleTitle.Parent = roleFrame

local roleList = Instance.new("ScrollingFrame")
roleList.Position = UDim2.new(0, 16, 0, 56)
roleList.Size = UDim2.new(1, -32, 1, -72)
roleList.BackgroundTransparency = 1
roleList.ScrollBarThickness = 6
roleList.CanvasSize = UDim2.new(0, 0, 0, 0)
roleList.Parent = roleFrame
local roleLayout = Instance.new("UIListLayout")
roleLayout.Padding = UDim.new(0, 8)
roleLayout.Parent = roleList

for roleName, role in Roles do
	if roleName ~= "Apply" then
		local button = Instance.new("TextButton")
		button.Size = UDim2.new(1, 0, 0, 44)
		button.BackgroundColor3 = Color3.fromRGB(45, 36, 26)
		button.TextColor3 = role.color
		button.Font = Enum.Font.PatrickHand
		button.TextSize = 20
		button.Text = role.label .. "  —  " .. role.desc
		button.TextXAlignment = Enum.TextXAlignment.Left
		button.Parent = roleList
		local bCorner = Instance.new("UICorner")
		bCorner.CornerRadius = UDim.new(0, 8)
		bCorner.Parent = button
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.Parent = button
		button.MouseButton1Click:Connect(function()
			setRoleRemote:FireServer(roleName)
		end)
	end
end

if showRoleSelection and not player:GetAttribute("Role") then
	roleFrame.Visible = true
end

objectiveValue.Changed:Connect(function(value)
	objective.Text = value
end)

local function showMessage(text, color, duration)
	message.TextColor3 = color or Color3.fromRGB(255, 80, 60)
	message.Text = text
	message.Visible = true
	task.delay(duration or 3.5, function()
		if message.Text == text then
			message.Visible = false
		end
	end)
end

local chapterNames = {
	[1] = "Chapitre 1 — Le réveil",
	[2] = "Chapitre 2 — Le bâtiment",
	[3] = "Chapitre 3 — La chasse",
	[4] = "Chapitre 4 — La destruction",
	[5] = "Chapitre 5 — L'évasion",
}

chapterValue.Changed:Connect(function(value)
	roleFrame.Visible = false
	chapterTitle.Text = chapterNames[value] or ""
	chapterTitle.Visible = true
	task.delay(3.5, function()
		if chapterTitle.Text == chapterNames[value] then
			chapterTitle.Visible = false
		end
	end)
end)

feedbackRemote.OnClientEvent:Connect(function(kind, extra)
	if kind == "PICKUP" then
		showMessage(tostring(extra), Color3.fromRGB(140, 220, 120), 3.5)
	elseif kind == "LOCKED" then
		showMessage(tostring(extra), Color3.fromRGB(255, 200, 80), 3)
	elseif kind == "DIED" then
		showMessage("Le grand Stickman t'a attrapé...", Color3.fromRGB(255, 60, 50), 4)
	elseif kind == "ROLE" then
		roleFrame.Visible = false
		showMessage("Tu es " .. tostring(extra) .. " !", Color3.fromRGB(140, 220, 120), 3)
	elseif kind == "ENDING" then
		showMessage("LES CINQ STICKMEN SONT ÉCHAPPÉS... mais le carton bouge encore.", Color3.fromRGB(240, 220, 180), 9)
	end
end)

local stamina = Config.MaxStamina
local sprinting = false
local crouching = false
local lastNoiseAt = 0

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.LeftShift then
		sprinting = true
	elseif input.KeyCode == Enum.KeyCode.LeftControl then
		crouching = true
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then
		sprinting = false
	elseif input.KeyCode == Enum.KeyCode.LeftControl then
		crouching = false
	end
end)

RunService.Heartbeat:Connect(function(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return
	end

	local sprintBonus = player:GetAttribute("SprintBonus") or 0
	local staminaBonus = player:GetAttribute("StaminaBonus") or 0
	local sprintSpeed = Config.SprintSpeed + sprintBonus
	local moving = humanoid.MoveDirection.Magnitude > 0.1

	local effectiveSprint = sprinting and not crouching and not player:GetAttribute("Hidden")
	if effectiveSprint and stamina > 0 and moving then
		stamina = math.max(0, stamina - Config.SprintStaminaDrain * dt)
		humanoid.WalkSpeed = sprintSpeed
	else
		stamina = math.min(Config.MaxStamina, stamina + (Config.StaminaRegen + staminaBonus) * dt)
		humanoid.WalkSpeed = crouching and Config.CrouchSpeed or Config.WalkSpeed
	end
	staminaBar.Size = UDim2.new(stamina / Config.MaxStamina, 0, 1, 0)

	if effectiveSprint and moving and stamina > 0 and os.clock() - lastNoiseAt > 0.6 then
		lastNoiseAt = os.clock()
		noiseRemote:FireServer()
	end

	local speed = humanoid.WalkSpeed
	local bobAmount = moving and (speed >= sprintSpeed and 0.35 or 0.18) or 0.05
	local bobSpeed = moving and (speed >= sprintSpeed and 11 or 7) or 2
	local bob = math.sin(os.clock() * bobSpeed) * bobAmount
	local crouchOffset = crouching and -1.2 or 0
	humanoid.CameraOffset = Vector3.new(0, crouchOffset, 0)
	local currentCFrame = camera.CFrame
	camera.CFrame = currentCFrame * CFrame.new(0, bob * 0.1, 0)
end)
