local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage.Shared.Config)
local resultEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GameResult")
local keysValue = ReplicatedStorage:WaitForChild("KeysCollected")

local gui = Instance.new("ScreenGui")
gui.Name = "HorrorHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local objective = Instance.new("TextLabel")
objective.Name = "Objective"
objective.AnchorPoint = Vector2.new(0.5, 0)
objective.Position = UDim2.new(0.5, 0, 0.02, 0)
objective.Size = UDim2.new(0, 320, 0, 40)
objective.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
objective.BackgroundTransparency = 0.4
objective.TextColor3 = Color3.fromRGB(255, 236, 170)
objective.Font = Enum.Font.Code
objective.TextSize = 22
objective.Text = ""
objective.Parent = gui
local objectiveCorner = Instance.new("UICorner")
objectiveCorner.CornerRadius = UDim.new(0, 8)
objectiveCorner.Parent = objective

local message = Instance.new("TextLabel")
message.Name = "Message"
message.AnchorPoint = Vector2.new(0.5, 0.5)
message.Position = UDim2.new(0.5, 0, 0.4, 0)
message.Size = UDim2.new(0, 600, 0, 60)
message.BackgroundTransparency = 1
message.TextColor3 = Color3.fromRGB(255, 60, 60)
message.Font = Enum.Font.Code
message.TextSize = 34
message.TextStrokeTransparency = 0.4
message.Text = ""
message.Visible = false
message.Parent = gui

local hint = Instance.new("TextLabel")
hint.Name = "Hint"
hint.AnchorPoint = Vector2.new(0, 1)
hint.Position = UDim2.new(0, 12, 1, -12)
hint.Size = UDim2.new(0, 500, 0, 24)
hint.BackgroundTransparency = 1
hint.TextColor3 = Color3.fromRGB(200, 200, 200)
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.Font = Enum.Font.Code
hint.TextSize = 16
hint.TextStrokeTransparency = 0.6
hint.Text = "Shift : courir  |  F : lampe torche  |  Trouve les clés puis fuis par la sortie"
hint.Parent = gui

local staminaBack = Instance.new("Frame")
staminaBack.Name = "StaminaBack"
staminaBack.AnchorPoint = Vector2.new(0.5, 1)
staminaBack.Position = UDim2.new(0.5, 0, 1, -50)
staminaBack.Size = UDim2.new(0, 260, 0, 14)
staminaBack.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
staminaBack.BackgroundTransparency = 0.3
staminaBack.BorderSizePixel = 0
staminaBack.Parent = gui
local staminaCorner = Instance.new("UICorner")
staminaCorner.CornerRadius = UDim.new(1, 0)
staminaCorner.Parent = staminaBack

local staminaBar = Instance.new("Frame")
staminaBar.Name = "StaminaBar"
staminaBar.Size = UDim2.new(1, 0, 1, 0)
staminaBar.BackgroundColor3 = Color3.fromRGB(120, 220, 120)
staminaBar.BorderSizePixel = 0
staminaBar.Parent = staminaBack
local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(1, 0)
barCorner.Parent = staminaBar

local function showMessage(text, duration)
	message.Text = text
	message.Visible = true
	task.delay(duration or 3, function()
		if message.Text == text then
			message.Visible = false
		end
	end)
end

local function updateObjective()
	objective.Text = ("Clés : %d/%d"):format(keysValue.Value, Config.KeysRequired)
end
keysValue.Changed:Connect(updateObjective)
updateObjective()

resultEvent.OnClientEvent:Connect(function(kind, extra)
	if kind == "WIN" then
		message.TextColor3 = Color3.fromRGB(120, 255, 120)
		showMessage("Tu t'es échappé ! Victoire enregistrée", 6)
	elseif kind == "NEED_KEYS" then
		message.TextColor3 = Color3.fromRGB(255, 200, 60)
		showMessage(("Sortie verrouillée — il manque %d clé(s)"):format(extra), 3)
	elseif kind == "DIED" then
		message.TextColor3 = Color3.fromRGB(255, 60, 60)
		showMessage("Le monstre t'a attrapé...", 4)
	end
end)

local function onCharacter(character)
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.Died:Connect(function()
		message.TextColor3 = Color3.fromRGB(255, 60, 60)
		showMessage("Le monstre t'a attrapé...", 4)
	end)

	local head = character:WaitForChild("Head", 5)
	if head and not head:FindFirstChild("Flashlight") then
		local light = Instance.new("SpotLight")
		light.Name = "Flashlight"
		light.Angle = 60
		light.Range = 42
		light.Brightness = 3
		light.Face = Enum.NormalId.Front
		light.Enabled = false
		light.Parent = head
	end
end
if player.Character then
	onCharacter(player.Character)
end
player.CharacterAdded:Connect(onCharacter)

local flashlightOn = false
local stamina = 100
local sprinting = false

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.LeftShift then
		sprinting = true
	elseif input.KeyCode == Enum.KeyCode.F then
		local character = player.Character
		local head = character and character:FindFirstChild("Head")
		local light = head and head:FindFirstChild("Flashlight")
		if light then
			flashlightOn = not flashlightOn
			light.Enabled = flashlightOn
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then
		sprinting = false
	end
end)

RunService.Heartbeat:Connect(function(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	if sprinting and stamina > 0 and humanoid.MoveDirection.Magnitude > 0 then
		stamina = math.max(0, stamina - 22 * dt)
		humanoid.WalkSpeed = Config.SprintSpeed
	else
		stamina = math.min(100, stamina + 14 * dt)
		humanoid.WalkSpeed = Config.WalkSpeed
	end
	staminaBar.Size = UDim2.new(stamina / 100, 0, 1, 0)
end)
