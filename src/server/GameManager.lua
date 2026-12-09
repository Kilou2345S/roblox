local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local GameManager = {}

local store
pcall(function()
	store = DataStoreService:GetDataStore("HorrorEscape_v1")
end)

function GameManager.OnPlayerAdded(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local wins = Instance.new("IntValue")
	wins.Name = "Victoires"
	wins.Parent = stats
	stats.Parent = player

	player:SetAttribute("Escaped", false)

	if store then
		local ok, data = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if ok and type(data) == "table" and type(data.Wins) == "number" then
			wins.Value = data.Wins
		end
	end
end

function GameManager.AddWin(player)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats.Victoires.Value += 1
	end
	if store then
		pcall(function()
			store:SetAsync("player_" .. player.UserId, { Wins = (stats and stats.Victoires.Value) or 0 })
		end)
	end
end

function GameManager.Save(player)
	if not store then
		return
	end
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		return
	end
	pcall(function()
		store:SetAsync("player_" .. player.UserId, { Wins = stats.Victoires.Value })
	end)
end

return GameManager
