--!strict
-- THE RAGE — constantes partagées lobby LEVEL 00
-- Réplication : ReplicatedStorage/TheRageShared (ModuleScript)

local TheRageShared = {}

TheRageShared.LOBBY_MODEL_NAME = "THE_RAGE_LEVEL_00_CARDBOARD_REFUGE"

TheRageShared.SPAWN_NODES = {
	"LobbySpawn_01", "LobbySpawn_02", "LobbySpawn_03", "LobbySpawn_04", "LobbySpawn_05",
}

TheRageShared.QUEUE_NODES = {
	"QueuePoint_01", "QueuePoint_02", "QueuePoint_03", "QueuePoint_04", "QueuePoint_05",
}

-- File d'attente vers le chapitre 1
TheRageShared.QUEUE_MAX_PLAYERS = 5
TheRageShared.QUEUE_START_DELAY = 10 -- secondes une fois la file pleine
TheRageShared.JOIN_COOLDOWN = 2 -- anti-spam du remote (secondes)

TheRageShared.REMOTES = {
	JoinQueue = "TheRage_JoinQueue",
	LeaveQueue = "TheRage_LeaveQueue",
	QueueState = "TheRage_QueueState", -- serveur -> client : {count, max, players, countdown, started}
}

-- PlaceId du chapitre 1 (à remplir quand le chapitre existe ; 0 = téléportation désactivée)
TheRageShared.CHAPTER1_PLACE_ID = 0

return TheRageShared
