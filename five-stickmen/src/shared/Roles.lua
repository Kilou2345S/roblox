local Roles = {
	Courageux = {
		label = "Le Courageux",
		desc = "+50 PV max. Celui qui encourage les autres et tient devant le danger.",
		color = Color3.fromRGB(220, 70, 60),
		apply = function(player)
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.MaxHealth = 150
				humanoid.Health = 150
			end
		end,
	},
	Rapide = {
		label = "Le Rapide",
		desc = "Sprint plus rapide et endurance qui remonte plus vite.",
		color = Color3.fromRGB(90, 170, 240),
		apply = function(player)
			player:SetAttribute("SprintBonus", 4)
			player:SetAttribute("StaminaBonus", 6)
		end,
	},
	Intelligent = {
		label = "L'Intelligent",
		desc = "Résout les mécanismes deux fois plus vite.",
		color = Color3.fromRGB(200, 190, 80),
		apply = function(player)
			player:SetAttribute("PuzzleBonus", true)
		end,
	},
	Discret = {
		label = "Le Discret",
		desc = "Tes bruits de course s'entendent deux fois moins loin.",
		color = Color3.fromRGB(150, 120, 200),
		apply = function(player)
			player:SetAttribute("NoiseBonus", true)
		end,
	},
	Bricoleur = {
		label = "Le Bricoleur",
		desc = "Répare leviers et mécanismes en un clin d'œil.",
		color = Color3.fromRGB(90, 200, 130),
		apply = function(player)
			player:SetAttribute("RepairBonus", true)
		end,
	},
}

function Roles.Apply(player, roleName)
	local role = Roles[roleName]
	if not role then
		return false
	end
	player:SetAttribute("Role", roleName)
	role.apply(player)
	return true
end

return Roles
