--!strict
-- THE RAGE — UI du lobby (client)
-- Placement : StarterPlayer/StarterPlayerScripts/TheRageLobbyUI (LocalScript)
--
-- UI style "carton sombre" : titre du refuge, état de la file, bouton rejoindre/quitter.
-- Le client ne décide RIEN : il envoie JoinQueue/LeaveQueue et affiche l'état serveur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = require(ReplicatedStorage:WaitForChild("TheRageShared"))
local remotes = ReplicatedStorage:WaitForChild("TheRageRemotes")
local joinQueueRemote = remotes:WaitForChild(Shared.REMOTES.JoinQueue) :: RemoteEvent
local leaveQueueRemote = remotes:WaitForChild(Shared.REMOTES.LeaveQueue) :: RemoteEvent
local queueStateRemote = remotes:WaitForChild(Shared.REMOTES.QueueState) :: RemoteEvent

local player = Players.LocalPlayer

-- ---------- Construction de l'UI ----------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TheRageLobbyUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.Parent = player:WaitForChild("PlayerGui")

local KRAFT = Color3.fromRGB(200, 143, 88)
local KRAFT_DARK = Color3.fromRGB(90, 58, 36)
local AMBER = Color3.fromRGB(255, 179, 79)
local INK = Color3.fromRGB(24, 18, 14)

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

-- Panneau principal (bas-gauche, discret)
local panel = Instance.new("Frame")
panel.Name = "LobbyPanel"
panel.Size = UDim2.fromOffset(280, 150)
panel.Position = UDim2.new(0, 20, 1, -170)
panel.BackgroundColor3 = KRAFT_DARK
panel.BackgroundTransparency = 0.12
panel.BorderSizePixel = 0
panel.Parent = screenGui
corner(panel, 10)

local stroke = Instance.new("UIStroke")
stroke.Color = KRAFT
stroke.Thickness = 2
stroke.Transparency = 0.35
stroke.Parent = panel

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Size = UDim2.new(1, -20, 0, 34)
title.Position = UDim2.fromOffset(10, 8)
title.BackgroundTransparency = 1
title.Font = Enum.Font.Bangers
title.Text = "LE REFUGE DE CARTON"
title.TextColor3 = AMBER
title.TextScaled = true
title.Parent = panel

local status = Instance.new("TextLabel")
status.Name = "Status"
status.Size = UDim2.new(1, -20, 0, 44)
status.Position = UDim2.fromOffset(10, 44)
status.BackgroundTransparency = 1
status.Font = Enum.Font.Gotham
status.Text = "File d'attente : 0/5\n direction le Chapitre 1 "
status.TextColor3 = Color3.fromRGB(235, 215, 190)
status.TextSize = 15
status.TextWrapped = true
status.Parent = panel

local button = Instance.new("TextButton")
button.Name = "QueueButton"
button.Size = UDim2.new(1, -20, 0, 40)
button.Position = UDim2.new(0, 10, 1, -50)
button.BackgroundColor3 = AMBER
button.Font = Enum.Font.GothamBold
button.Text = "REJOINDRE LA FILE"
button.TextColor3 = INK
button.TextSize = 16
button.AutoButtonColor = true
button.Parent = panel
corner(button, 8)

local inQueue = false

local function setStatus(text: string)
	status.Text = text
end

local function refresh(state)
	local count = state.count or 0
	local max = state.max or 5
	if state.started then
		setStatus("LE CHAPITRE 1 S'OUVRE...")
		button.Text = "..."
		button.BackgroundColor3 = Color3.fromRGB(239, 104, 71)
	elseif inQueue then
		local cd = state.countdown
		local cdText = cd and string.format(" — départ dans %d s", cd) or ""
		local idx = 0
		for i, name in ipairs(state.players or {}) do
			if name == player.Name then
				idx = i
				break
			end
		end
		setStatus(string.format("File : %d/%d — position %d%s", count, max, idx, cdText))
		button.Text = "QUITTER LA FILE"
		button.BackgroundColor3 = KRAFT
	else
		setStatus(string.format("File d'attente : %d/%d\n direction le Chapitre 1 ", count, max))
		button.Text = "REJOINDRE LA FILE"
		button.BackgroundColor3 = AMBER
	end
end

button.MouseButton1Click:Connect(function()
	if inQueue then
		leaveQueueRemote:FireServer()
	else
		joinQueueRemote:FireServer()
	end
end)

queueStateRemote.OnClientEvent:Connect(function(state)
	local wasInQueue = inQueue
	inQueue = false
	for _, name in ipairs(state.players or {}) do
		if name == player.Name then
			inQueue = true
			break
		end
	end
	if inQueue ~= wasInQueue then
		-- rien de spécial : le bouton est mis à jour dans refresh
	end
	refresh(state)
end)

refresh({ count = 0, max = Shared.QUEUE_MAX_PLAYERS, players = {} })
