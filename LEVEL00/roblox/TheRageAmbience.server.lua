--!strict
-- THE RAGE — ambiance du lobby (serveur)
-- Placement : ServerScriptService/TheRageAmbience (Script)
--
-- Applique l'éclairage sombre, ajoute les lueurs ambrées dans le mesh Glow
-- et crée la pluie au-dessus de l'arène (répliquée à tous les clients).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = require(ReplicatedStorage:WaitForChild("TheRageShared"))

-- ---------- Éclairage sombre / pluvieux ----------
Lighting.ClockTime = 0.2
Lighting.Brightness = 1.2
Lighting.Ambient = Color3.fromRGB(40, 38, 46)
Lighting.OutdoorAmbient = Color3.fromRGB(55, 52, 62)
Lighting.FogColor = Color3.fromRGB(28, 26, 34)
Lighting.FogStart = 120
Lighting.FogEnd = 500
Lighting.EnvironmentDiffuseScale = 0.2
Lighting.EnvironmentSpecularScale = 0.1

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Parent = Lighting
atmosphere.Density = 0.45
atmosphere.Offset = 0.4
atmosphere.Color = Color3.fromRGB(90, 88, 100)
atmosphere.Decay = Color3.fromRGB(40, 30, 30)
atmosphere.Glare = 0
atmosphere.Haze = 1.5

-- ---------- Lueurs ambrées dans le mesh Glow ----------
local function findLobbyModel(): Model?
	for _, obj in ipairs(workspace:GetChildren()) do
		if obj:IsA("Model") and obj:FindFirstChild("Floor") and obj:FindFirstChild("Glow") then
			return obj
		end
	end
	return nil
end

task.spawn(function()
	local lobby = findLobbyModel()
	while not lobby do
		task.wait(1)
		lobby = findLobbyModel()
	end
	local glow = lobby:FindFirstChild("Glow")
	if glow and glow:IsA("MeshPart") then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 179, 79)
		light.Brightness = 2
		light.Range = 24
		light.Shadows = false
		light.Parent = glow
	end

	-- Lueur rouge discrète autour de la lanterne flottante (accent, pas une lampe principale)
	local fl = lobby:FindFirstChild("FloatingLantern")
	if fl and fl:IsA("MeshPart") then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 120, 60)
		light.Brightness = 0.8
		light.Range = 14
		light.Shadows = false
		light.Parent = fl
	end
end)

-- ---------- Pluie (particules au-dessus de l'arène) ----------
local rainPart = workspace:FindFirstChild("TheRage_Rain")
if not rainPart then
	rainPart = Instance.new("Part")
	rainPart.Name = "TheRage_Rain"
	rainPart.Anchored = true
	rainPart.CanCollide = false
	rainPart.CanQuery = false
	rainPart.CanTouch = false
	rainPart.Transparency = 1
	rainPart.Size = Vector3.new(170, 1, 150)
	rainPart.Position = Vector3.new(0, 90, 0)
	rainPart.Parent = workspace

	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(170, 190, 210))
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 0.55),
	})
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(1, 0.12),
	})
	emitter.Lifetime = NumberRange.new(1.4, 1.8)
	emitter.Rate = 900
	emitter.Speed = NumberRange.new(85, 95)
	emitter.Acceleration = Vector3.new(-6, -60, -2)
	emitter.SpreadAngle = Vector2.new(2, 2)
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.LightInfluence = 0.6
	emitter.Parent = rainPart
end

print("[THE RAGE] Ambiance appliquée : nuit, brouillard, lueurs ambrées, pluie.")
