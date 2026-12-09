local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CinematicConfig"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local CinematicClient = {}

local active = false
local currentShot = 0
local shotStartedAt = 0
local shakeIntensity = 0

local overlay, letterboxTop, letterboxBottom, title
local handsModel
local postEffects

local function buildOverlay()
	local gui = Instance.new("ScreenGui")
	gui.Name = "CinematicGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 50
	gui.Parent = player:WaitForChild("PlayerGui")

	overlay = Instance.new("Frame")
	overlay.Name = "Noir"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.new(0, 0, 0)
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 10
	overlay.Parent = gui

	letterboxTop = Instance.new("Frame")
	letterboxTop.Size = UDim2.new(1, 0, 0, 0)
	letterboxTop.Position = UDim2.new(0, 0, 0, 0)
	letterboxTop.BackgroundColor3 = Color3.new(0, 0, 0)
	letterboxTop.BorderSizePixel = 0
	letterboxTop.ZIndex = 5
	letterboxTop.Parent = gui

	letterboxBottom = Instance.new("Frame")
	letterboxBottom.Size = UDim2.new(1, 0, 0, 0)
	letterboxBottom.Position = UDim2.new(0, 0, 1, 0)
	letterboxBottom.BackgroundColor3 = Color3.new(0, 0, 0)
	letterboxBottom.BorderSizePixel = 0
	letterboxBottom.ZIndex = 5
	letterboxBottom.Parent = gui

	title = Instance.new("TextLabel")
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.new(0.5, 0, 0.5, 0)
	title.Size = UDim2.new(0.8, 0, 0.12, 0)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.PatrickHand
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(235, 225, 205)
	title.TextStrokeTransparency = 0.6
	title.Text = ""
	title.Visible = false
	title.ZIndex = 6
	title.Parent = gui

	local hint = Instance.new("TextLabel")
	hint.Name = "SkipHint"
	hint.AnchorPoint = Vector2.new(1, 0)
	hint.Position = UDim2.new(1, -16, 0, 16)
	hint.Size = UDim2.new(0, 260, 0, 26)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.Code
	hint.TextSize = 16
	hint.TextColor3 = Color3.fromRGB(200, 200, 200)
	hint.TextXAlignment = Enum.TextXAlignment.Right
	hint.Text = "Entrée : passer la cinématique"
	hint.Visible = false
	hint.ZIndex = 6
	hint.Parent = gui
	CinematicClient.skipHint = hint

	return gui
end

local function fadeBlack(target, duration)
	TweenService:Create(overlay, TweenInfo.new(duration, Enum.EasingStyle.Sine), { BackgroundTransparency = target }):Play()
end

local function setPostEffects(enabled)
	if not postEffects then
		postEffects = {}
		local lighting = game:GetService("Lighting")

		local dof = Instance.new("DepthOfFieldEffect")
		dof.FarIntensity = 0.35
		dof.FocusDistance = 45
		dof.NearIntensity = 0.6
		dof.Enabled = false
		dof.Parent = lighting

		local color = Instance.new("ColorCorrectionEffect")
		color.Brightness = 0.02
		color.Contrast = 0.14
		color.Saturation = -0.18
		color.TintColor = Color3.fromRGB(245, 240, 230)
		color.Enabled = false
		color.Parent = lighting

		local vignette = Instance.new("ColorCorrectionEffect")
		vignette.Brightness = -0.06
		vignette.Enabled = false
		vignette.Parent = lighting

		postEffects = { dof, color, vignette }
	end
	for _, effect in postEffects do
		effect.Enabled = enabled
	end
end

local function letterbox(inOut)
	local height = inOut and UDim2.new(1, 0, 0.11, 0) or UDim2.new(1, 0, 0, 0)
	local posTop = inOut and UDim2.new(0, 0, 0, 0) or UDim2.new(0, 0, 0, 0)
	local posBottom = inOut and UDim2.new(0, 0, 0.89, 0) or UDim2.new(0, 0, 1, 0)
	TweenService:Create(letterboxTop, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { Size = height, Position = posTop }):Play()
	TweenService:Create(letterboxBottom, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { Size = height, Position = posBottom }):Play()
end

local function findAnchor(name)
	return workspace:FindFirstChild("Cinematique", true) and workspace.Cinematique:FindFirstChild(name, true)
end

local function buildHands()
	if handsModel then
		handsModel:Destroy()
	end
	handsModel = Instance.new("Model")
	handsModel.Name = "MainsStickman"

	local function makeArm(side)
		local arm = Instance.new("Part")
		arm.Name = side .. "Bras"
		arm.Size = Vector3.new(0.22, 0.22, 1.6)
		arm.Color = Color3.fromRGB(20, 20, 20)
		arm.Material = Enum.Material.SmoothPlastic
		arm.CanCollide = false
		arm.CastShadow = false
		arm.Anchored = true
		arm.Parent = handsModel

		local hand = Instance.new("Part")
		hand.Name = side .. "Main"
		hand.Shape = Enum.PartType.Ball
		hand.Size = Vector3.new(0.55, 0.55, 0.55)
		hand.Color = Color3.fromRGB(245, 245, 245)
		hand.Material = Enum.Material.SmoothPlastic
		hand.CanCollide = false
		hand.CastShadow = false
		hand.Anchored = true
		hand.Parent = handsModel
		return arm, hand
	end

	local armR, handR = makeArm("D")
	local armL, handL = makeArm("G")
	handsModel.Parent = camera

	local connection
	connection = RunService.RenderStepped:Connect(function()
		if not handsModel.Parent then
			connection:Disconnect()
			return
		end
		local t = os.clock()
		local sway = math.sin(t * 2.2) * 0.02
		local bob = math.sin(t * 4.4) * 0.012
		armR.CFrame = camera.CFrame * CFrame.new(0.5 + sway, -0.55 + bob, -1.1) * CFrame.Angles(math.rad(12), math.rad(-14), 0)
		handR.CFrame = armR.CFrame * CFrame.new(0, 0, -0.95)
		armL.CFrame = camera.CFrame * CFrame.new(-0.55 - sway, -0.58 - bob, -1.15) * CFrame.Angles(math.rad(14), math.rad(13), 0)
		handL.CFrame = armL.CFrame * CFrame.new(0, 0, -0.95)
	end)
end

local captionLabel

function CinematicClient.Caption(text, duration)
	if not captionLabel then
		captionLabel = Instance.new("TextLabel")
		captionLabel.AnchorPoint = Vector2.new(0.5, 1)
		captionLabel.Position = UDim2.new(0.5, 0, 0.82, 0)
		captionLabel.Size = UDim2.new(0.7, 0, 0, 40)
		captionLabel.BackgroundTransparency = 0.45
		captionLabel.BackgroundColor3 = Color3.new(0, 0, 0)
		captionLabel.Font = Enum.Font.PatrickHand
		captionLabel.TextScaled = true
		captionLabel.TextColor3 = Color3.fromRGB(235, 225, 205)
		captionLabel.Text = ""
		captionLabel.Visible = false
		captionLabel.ZIndex = 6
		captionLabel.Parent = overlay.Parent
	end
	captionLabel.Text = text
	captionLabel.Visible = true
	task.delay(duration, function()
		if captionLabel.Text == text then
			captionLabel.Visible = false
		end
	end)
end

function CinematicClient.End()
	setPostEffects(false)
	if not active then
		return
	end
	active = false
	currentShot = 0
	letterbox(false)
	fadeBlack(1, 0.8)
	title.Visible = false
	if captionLabel then
		captionLabel.Visible = false
	end
	CinematicClient.skipHint.Visible = false
	camera.CameraType = Enum.CameraType.Custom
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	buildHands()
end

function CinematicClient.Setup(remotes, callbacks)
	buildOverlay()

	local cinRemote = remotes:WaitForChild("CinEvent")

	cinRemote.OnClientEvent:Connect(function(kind, extra)
		if kind == "CINE_START" then
			active = true
			if callbacks and callbacks.onStart then
				callbacks.onStart()
			end
			camera.CameraType = Enum.CameraType.Scriptable
			setPostEffects(true)
			fadeBlack(0, 0)
			task.delay(0.2, function()
				fadeBlack(1, 1.8)
			end)
			letterbox(true)
			CinematicClient.skipHint.Visible = true
		elseif kind == "SHOT" then
			currentShot = extra
			shotStartedAt = os.clock()
			shakeIntensity = 0
			if extra == 12 then
				fadeBlack(0, 0.9)
			elseif extra == 13 then
				task.delay(1.4, function()
					if currentShot == 13 then
						fadeBlack(1, 3)
					end
				end)
			elseif extra == 14 then
				title.Text = Config.Title
				title.TextTransparency = 1
				title.Visible = true
				TweenService:Create(title, TweenInfo.new(1.5), { TextTransparency = 0, TextStrokeTransparency = 0.6 }):Play()
			end
		elseif kind == "CAPTION" then
			CinematicClient.Caption(extra and extra.text or "", extra and extra.duration or 3)
		elseif kind == "CINE_END" then
			CinematicClient.End()
			if callbacks and callbacks.onEnd then
				callbacks.onEnd()
			end
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not active then
			return
		end
		if input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
			cinRemote:FireServer("SKIP")
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not active or currentShot == 0 then
			return
		end
		local duration = Config.Shots[currentShot]
		if not duration then
			return
		end
		local fromPart = findAnchor("CinShot" .. currentShot .. "From")
		local toPart = findAnchor("CinShot" .. currentShot .. "To")
		if not fromPart or not toPart then
			return
		end
		local alpha = math.clamp((os.clock() - shotStartedAt) / duration, 0, 1)
		local eased = alpha * alpha * (3 - 2 * alpha)
		local from = fromPart.CFrame
		local to = toPart.CFrame
		local cframe = from:Lerp(to, eased)
		if currentShot == 9 or currentShot == 10 then
			shakeIntensity = 0.35
		elseif currentShot == 11 then
			shakeIntensity = 0.2
		else
			shakeIntensity = 0
		end
		if shakeIntensity > 0 then
			cframe = cframe * CFrame.Angles(
				math.sin(os.clock() * 47) * math.rad(shakeIntensity),
				math.sin(os.clock() * 53) * math.rad(shakeIntensity),
				math.sin(os.clock() * 41) * math.rad(shakeIntensity * 0.5)
			)
		end
		camera.CFrame = cframe
		camera.FieldOfView = (currentShot >= 9 and currentShot <= 11) and 68 or 55
	end)
end

return CinematicClient
