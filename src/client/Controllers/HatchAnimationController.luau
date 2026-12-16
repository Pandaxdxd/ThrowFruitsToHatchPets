--!strict
-- Animação de chocagem: tela escurece, escada de chances (1/2, 1/4, 1/10...) subindo até a raridade obtida
-- com o ovo tremendo, flash, personagem aparece girando com raios na cor da raridade.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterFactory = require(Shared.Factories.CharacterFactory)
local Characters = require(Shared.Characters)
local EggFactory = require(Shared.Factories.EggFactory)
local Format = require(Shared.Util.Format)
local Formulas = require(Shared.Formulas)
local Localization = require(Shared.Localization)
local Rarities = require(Shared.Rarities)
local Remotes = require(Shared.Remotes)

local Components = require(script.Parent.Parent.UI.Components)
local Theme = require(script.Parent.Parent.UI.Theme)
local DataController = require(script.Parent.DataController)
local SoundController = require(script.Parent.SoundController)

local HatchAnimationController = {}

local T = Localization.T
local queue: { any } = {}
local playing = false

local DISPLAY_SECONDS = 2.5

local function cameraShake(duration: number, strength: number)
	local camera = Workspace.CurrentCamera
	local started = os.clock()
	local name = "TFTHA_HatchShake"
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
		local elapsed = os.clock() - started
		if elapsed > duration then
			RunService:UnbindFromRenderStep(name)
			return
		end
		local fade = 1 - elapsed / duration
		local s = strength * fade
		camera.CFrame = camera.CFrame
			* CFrame.Angles(math.rad((math.random() - 0.5) * s), math.rad((math.random() - 0.5) * s), 0)
	end)
end

local function confetti(parent: Instance, color: Color3)
	for _ = 1, 40 do
		local piece = Instance.new("Frame")
		piece.BorderSizePixel = 0
		piece.Size = UDim2.fromScale(0.012, 0.022)
		piece.Position = UDim2.fromScale(math.random(), -0.05)
		piece.Rotation = math.random(0, 360)
		piece.BackgroundColor3 = if math.random() > 0.5 then color else Color3.fromHSV(math.random(), 0.7, 1)
		piece.ZIndex = 8
		piece.Parent = parent
		local tween = TweenService:Create(
			piece,
			TweenInfo.new(math.random(15, 28) / 10, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{
				Position = UDim2.fromScale(piece.Position.X.Scale + (math.random() - 0.5) * 0.3, 1.05),
				Rotation = piece.Rotation + math.random(-360, 360),
			}
		)
		tween:Play()
		tween.Completed:Once(function()
			piece:Destroy()
		end)
	end
end

local function play(result: any)
	local def = Characters.get(result.characterId)
	if not def then
		return
	end
	local rarity = Rarities.get(def.Rarity)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HatchOverlay"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 30
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local dim = Instance.new("TextButton")
	dim.Name = "Dim"
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 1
	dim.Size = UDim2.fromScale(1, 1)
	dim.Parent = gui
	TweenService:Create(dim, TweenInfo.new(0.25), { BackgroundTransparency = 0.5 }):Play()

	-- Raios de luz (atrás do personagem)
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.45)
	rays.Size = UDim2.fromScale(0.9, 0.9)
	rays.SizeConstraint = Enum.SizeConstraint.RelativeYY
	rays.BackgroundTransparency = 1
	rays.Visible = false
	rays.Parent = gui
	for i = 1, 10 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(0.06, 1)
		ray.Rotation = i * 18
		ray.BorderSizePixel = 0
		ray.BackgroundColor3 = rarity.Color
		ray.BackgroundTransparency = 0.55
		ray.Parent = rays
		local gradient = Instance.new("UIGradient")
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Rotation = 90
		gradient.Parent = ray
	end

	local viewportHolder = Instance.new("Frame")
	viewportHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	viewportHolder.Position = UDim2.fromScale(0.5, 0.45)
	viewportHolder.Size = UDim2.fromScale(0.6, 0.6)
	viewportHolder.SizeConstraint = Enum.SizeConstraint.RelativeYY
	viewportHolder.BackgroundTransparency = 1
	viewportHolder.Parent = gui

	-- 2. Escada de chances: "1/2 → 1/4 → 1/10 → ..." subindo pelas raridades do ovo até a obtida.
	--    A cada degrau o ovo treme mais forte. Se existir uma raridade acima, ela pisca e "falha".
	local poolZone = result.eggZoneId or def.Zone
	local egg = EggFactory.create(poolZone, 1, false)
	local eggViewport = Components.ModelViewport(egg, 0.95)
	eggViewport.Parent = viewportHolder
	SoundController:Play("Hatch")

	local ladder = Formulas.baseOdds(poolZone)
	local finalIndex = 1
	for i, step in ladder do
		if step.rarityId == rarity.Id then
			finalIndex = i
		end
	end

	local oddsLabel = Components.Label({
		Name = "Odds",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Text,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.14),
		Size = UDim2.fromScale(0.5, 0.11),
		MaxSize = 80,
		Parent = gui,
	})
	oddsLabel.ZIndex = 5
	local oddsStroke = oddsLabel:FindFirstChildOfClass("UIStroke")
	if oddsStroke then
		oddsStroke.Thickness = 4
	end
	local oddsScale = Instance.new("UIScale")
	oddsScale.Parent = oddsLabel
	local rarityLabel = Components.Label({
		Name = "OddsRarity",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Text,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.22),
		Size = UDim2.fromScale(0.4, 0.05),
		MaxSize = 36,
		Parent = gui,
	})
	rarityLabel.ZIndex = 5

	local function showStep(index: number, failed: boolean?)
		local step = ladder[index]
		local stepRarity = Rarities.get(step.rarityId)
		local color = if failed then Color3.fromRGB(120, 120, 120) else stepRarity.Color
		oddsLabel.Text = "1/" .. Format.short(step.odds)
		oddsLabel.TextColor3 = color
		rarityLabel.Text = T(stepRarity.NameKey)
		rarityLabel.TextColor3 = color
		oddsScale.Scale = 1.6
		TweenService:Create(oddsScale, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		SoundController:Play("Click")
		-- Treme o ovo proporcional ao degrau
		local strength = 0.08 + index * 0.07
		for _ = 1, 5 do
			egg:PivotTo(CFrame.Angles(0, 0, (math.random() - 0.5) * strength * 2))
			task.wait(0.035)
		end
		egg:PivotTo(CFrame.new())
	end

	for index = 1, finalIndex do
		showStep(index)
		-- Mais suspense nos degraus altos
		task.wait(0.22 + index * 0.06)
	end
	if ladder[finalIndex + 1] then
		task.wait(0.15)
		showStep(finalIndex + 1, true)
		task.wait(0.25)
		showStep(finalIndex)
	end
	task.wait(0.35)
	oddsLabel:Destroy()
	rarityLabel:Destroy()
	local finalOdds = if ladder[finalIndex] then ladder[finalIndex].odds else 1

	-- 3. Flash branco
	local flash = Instance.new("Frame")
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 0
	flash.Size = UDim2.fromScale(1, 1)
	flash.ZIndex = 9
	flash.Parent = gui
	TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	eggViewport:Destroy()

	-- 4. Personagem girando
	local model = CharacterFactory.create(def.Id, { showName = false })
	local viewport = Components.ModelViewport(model, 1.05)
	viewport.Parent = viewportHolder
	rays.Visible = true

	local info = Instance.new("Frame")
	info.AnchorPoint = Vector2.new(0.5, 0)
	info.Position = UDim2.fromScale(0.5, 0.72)
	info.Size = UDim2.fromScale(0.6, 0.22)
	info.BackgroundTransparency = 1
	info.Parent = gui
	Components.Label({
		Text = def.Name,
		Font = Theme.TitleFont,
		Color = rarity.Color,
		Size = UDim2.fromScale(1, 0.4),
		MaxSize = 54,
		Parent = info,
	})
	local maxZone = Formulas.maxZoneOrder(DataController:Get("UnlockedZones"))
	local income = Formulas.characterIncome(def.Id, maxZone)
	Components.Label({
		Text = T(rarity.NameKey) .. " (1/" .. Format.short(finalOdds) .. ")  •  " .. T(
			"Inventory_Income",
			{ Format.short(income) }
		) .. " 💰",
		Color = Theme.Text,
		Size = UDim2.fromScale(1, 0.25),
		Position = UDim2.fromScale(0, 0.42),
		MaxSize = 32,
		Parent = info,
	})
	local badges = {}
	if result.isNew then
		table.insert(badges, { text = T("Hatch_New"), color = Theme.Accent })
	end
	if result.autoSold then
		table.insert(
			badges,
			{ text = T("Hatch_AutoSold", { Format.short(result.soldFor or 0) }), color = Theme.Coins }
		)
	end
	for i, badge in badges do
		local label = Components.Label({
			Text = badge.text,
			Font = Theme.TitleFont,
			Color = badge.color,
			Size = UDim2.fromScale(0.5, 0.25),
			Position = UDim2.fromScale(0.25, 0.7 + (i - 1) * 0.28),
			MaxSize = 30,
			Parent = info,
		})
		local scale = Instance.new("UIScale")
		scale.Scale = 0
		scale.Parent = label
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	Components.Label({
		Text = T("Hatch_Tap"),
		Color = Theme.SubText,
		Size = UDim2.fromScale(0.4, 0.04),
		Position = UDim2.fromScale(0.3, 0.95),
		MaxSize = 18,
		Parent = gui,
	})

	-- 5. Lendário/Mítico: tremor e confete
	if rarity.Order >= 5 then
		cameraShake(0.8, if rarity.Order >= 6 then 4 else 2.5)
		confetti(gui, rarity.Color)
		SoundController:Play("Legendary")
	end

	local spin = RunService.RenderStepped:Connect(function(dt)
		rays.Rotation += dt * 25
		model:PivotTo(model:GetPivot() * CFrame.Angles(0, dt * 1.8, 0))
	end)

	-- 6. Some sozinho ou ao tocar
	local done = false
	dim.Activated:Connect(function()
		done = true
	end)
	local started = os.clock()
	while not done and os.clock() - started < DISPLAY_SECONDS do
		task.wait(0.05)
	end
	spin:Disconnect()
	TweenService:Create(dim, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
	task.wait(0.15)
	gui:Destroy()
end

local function processQueue()
	if playing then
		return
	end
	playing = true
	while #queue > 0 do
		local result = table.remove(queue, 1)
		local ok, err = pcall(play, result)
		if not ok then
			warn("[HatchAnimation] " .. tostring(err))
			local leftover = Players.LocalPlayer.PlayerGui:FindFirstChild("HatchOverlay")
			if leftover then
				leftover:Destroy()
			end
		end
	end
	playing = false
end

-- Tem animação tocando ou na fila (o medidor de força espera isto acabar).
function HatchAnimationController:IsBusy(): boolean
	return playing or #queue > 0
end

function HatchAnimationController:Init()
	-- Pré-carrega as malhas dos personagens 3D para aparecerem na hora na animação e no índice
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("CharacterModels", 10)
		if folder then
			pcall(function()
				game:GetService("ContentProvider"):PreloadAsync({ folder })
			end)
		end
	end)
	Remotes.Events.HatchResult.OnClientEvent:Connect(function(result: any)
		if type(result) ~= "table" or type(result.characterId) ~= "string" then
			return
		end
		table.insert(queue, result)
		task.spawn(processQueue)
	end)
end

return HatchAnimationController
