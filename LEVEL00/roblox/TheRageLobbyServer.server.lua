--!strict
-- THE RAGE — serveur du lobby LEVEL 00 "THE CARDBOARD REFUGE"
-- Placement : ServerScriptService/TheRageLobbyServer (Script, RunContext = Legacy/Server)
--
-- Responsabilités (autorité serveur uniquement) :
--   1. Téléporter chaque joueur sur un LobbySpawn_0X libre (réservation par slot).
--   2. Gérer la file d'attente vers le chapitre 1 (QueuePoint_0X, max 5).
--   3. Diffuser l'état de la file aux clients. Ne JAMAIS faire confiance aux payloads client.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

-- Bootstrap mono-fichier : place les scripts là où le jeu les attend.
local StarterPlayer = game:GetService("StarterPlayer")
local bundle = script.Parent
if bundle and bundle.Name == "THE_RAGE_LOBBY" then
	local sharedModule = bundle:FindFirstChild("TheRageShared")
	if sharedModule then
		sharedModule.Parent = ReplicatedStorage
	end
	local uiScript = bundle:FindFirstChild("TheRageLobbyUI")
	local sps = StarterPlayer:FindFirstChild("StarterPlayerScripts")
	if uiScript and sps then
		uiScript.Parent = sps
	end
end

local Shared = require(ReplicatedStorage:WaitForChild("TheRageShared"))

-- ---------- Remotes ----------
local remotesFolder = ReplicatedStorage:FindFirstChild("TheRageRemotes")
if not remotesFolder then
	remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "TheRageRemotes"
	remotesFolder.Parent = ReplicatedStorage
end

local function getRemote(name: string): RemoteEvent
	local r = remotesFolder:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotesFolder
	end
	return r :: RemoteEvent
end

local joinQueueRemote = getRemote(Shared.REMOTES.JoinQueue)
local leaveQueueRemote = getRemote(Shared.REMOTES.LeaveQueue)
local queueStateRemote = getRemote(Shared.REMOTES.QueueState)

-- ---------- Localisation du niveau ----------
local function findLobbyModel(): Model?
	for _, obj in ipairs(workspace:GetChildren()) do
		if obj:IsA("Model") then
			local hasFloor = obj:FindFirstChild("Floor")
			local hasSpawns = obj:FindFirstChild(Shared.SPAWN_NODES[1])
			if hasFloor and hasSpawns then
				return obj
			end
		end
	end
	return nil
end

local lobby = findLobbyModel()
while not lobby do
	task.wait(1)
	lobby = findLobbyModel()
end

-- ---------- Spawn : slots réservés ----------
local broadcastQueueState: () -> ()  -- forward declaration
local spawnSlots: {[Player]: string} = {}

local function takeSpawnSlot(player: Player): Instance?
	for _, nodeName in ipairs(Shared.SPAWN_NODES) do
		local taken = false
		for _, used in pairs(spawnSlots) do
			if used == nodeName then
				taken = true
				break
			end
		end
		if not taken then
			spawnSlots[player] = nodeName
			return lobby:FindFirstChild(nodeName)
		end
	end
	return lobby:FindFirstChild(Shared.SPAWN_NODES[1])
end

local function releasePlayer(player: Player)
	spawnSlots[player] = nil
	local idx = table.find(queueOrder, player)
	if idx then
		table.remove(queueOrder, idx)
	end
	lastJoinAt[player] = nil
	broadcastQueueState()
end

local function teleportToNode(player: Player, node: Instance)
	local character = player.Character
	if not character then
		return
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		local pivot = node:IsA("BasePart") and node.CFrame
			or (node:IsA("Attachment") and node.WorldCFrame)
			or CFrame.new(node:GetPivot().Position + Vector3.new(0, 4, 0))
		character:PivotTo(pivot + Vector3.new(0, 4, 0))
	end
end

Players.PlayerAdded:Connect(function(player)
	local node = takeSpawnSlot(player)
	if node then
		local function onCharacter(character: Model)
			task.wait(0.2)
			teleportToNode(player, node)
		end
		if player.Character then
			onCharacter(player.Character)
		end
		player.CharacterAdded:Connect(onCharacter)
	end
end)

Players.PlayerRemoving:Connect(releasePlayer)

-- ---------- File d'attente ----------
local queueOrder: {Player} = {}
local lastJoinAt: {[Player]: number} = {}
local countdownEndsAt: number? = nil
local chapterStarting = false

local function broadcastQueueState()
	local names = {}
	for _, p in ipairs(queueOrder) do
		table.insert(names, p.Name)
	end
	queueStateRemote:FireAllClients({
		count = #queueOrder,
		max = Shared.QUEUE_MAX_PLAYERS,
		players = names,
		countdown = countdownEndsAt and math.max(0, math.ceil(countdownEndsAt - os.clock())) or nil,
		started = chapterStarting,
	})
end

local function startChapter()
	if chapterStarting then
		return
	end
	chapterStarting = true
	broadcastQueueState()

	if Shared.CHAPTER1_PLACE_ID > 0 then
		for _, p in ipairs(queueOrder) do
			task.spawn(function()
				pcall(function()
					TeleportService:TeleportAsync(Shared.CHAPTER1_PLACE_ID, { p })
				end)
			end)
		end
	else
		-- Chapitre 1 pas encore publié : on notifie et on vide la file.
		broadcastQueueState()
		task.wait(5)
	end

	chapterStarting = false
	countdownEndsAt = nil
	table.clear(queueOrder)
	broadcastQueueState()
end

joinQueueRemote.OnServerEvent:Connect(function(player)
	-- Anti-spam : cooldown par joueur (payload client non utilisé)
	local now = os.clock()
	if lastJoinAt[player] and now - lastJoinAt[player] < Shared.JOIN_COOLDOWN then
		return
	end
	lastJoinAt[player] = now

	if chapterStarting then
		return
	end
	for _, p in ipairs(queueOrder) do
		if p == player then
			return -- déjà dans la file
		end
	end
	if #queueOrder >= Shared.QUEUE_MAX_PLAYERS then
		return -- file pleine
	end

	table.insert(queueOrder, player)
	if #queueOrder >= Shared.QUEUE_MAX_PLAYERS and not countdownEndsAt then
		countdownEndsAt = os.clock() + Shared.QUEUE_START_DELAY
		task.delay(Shared.QUEUE_START_DELAY, startChapter)
	end
	broadcastQueueState()
end)

leaveQueueRemote.OnServerEvent:Connect(function(player)
	local idx = table.find(queueOrder, player)
	if idx then
		table.remove(queueOrder, idx)
		if #queueOrder < Shared.QUEUE_MAX_PLAYERS then
			countdownEndsAt = nil
		end
		broadcastQueueState()
	end
end)

-- Boucle de diffusion du compte à rebours (1 Hz, léger)
task.spawn(function()
	while true do
		if countdownEndsAt then
			broadcastQueueState()
		end
		task.wait(1)
	end
end)

-- Positionne les joueurs en file sur les QueuePoint_0X à chaque changement
local function placeQueuePlayers()
	for i, p in ipairs(queueOrder) do
		local node = lobby:FindFirstChild(Shared.QUEUE_NODES[i])
		if node and p.Character then
			teleportToNode(p, node)
		end
	end
end

local lastCount = 0
task.spawn(function()
	while true do
		if #queueOrder ~= lastCount then
			lastCount = #queueOrder
			placeQueuePlayers()
		end
		task.wait(0.5)
	end
end)

print("[THE RAGE] Lobby LEVEL 00 prêt — spawns et file d'attente actifs.")
