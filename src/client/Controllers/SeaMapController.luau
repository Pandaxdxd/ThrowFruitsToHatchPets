--!strict
-- Mapa do Mar 🗺️ (ferramenta da hotbar 2). O visual é do frontend (UI/SeaMapView: o canal visto de cima,
-- as 14 áreas, os animais de cada uma e os botões); este controller abre/fecha o mapa com a ferramenta,
-- calcula a área-alvo e manda a escolha ao servidor. "Pescar aqui" escolhe a área: se o medidor de força
-- alcança o começo dela, a isca cai dentro dela; se ficar curto, cai antes (FishingService decide).
-- Sem área escolhida, vale o automático: a mais longe que a força alcança.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Zones = require(Shared.Zones)

local DataController = require(script.Parent.DataController)
local FishingController = require(script.Parent.FishingController)
local Components = require(script.Parent.Parent.UI.Components)
local SeaMapView = require(script.Parent.Parent.UI.SeaMapView)

local SeaMapController = {}

local player = Players.LocalPlayer

local TOOL_NAME = "Mapa"

local view: SeaMapView.View
local isOpen = false
local hiddenGuis: { ScreenGui } = {}

-- Esconde o resto da interface enquanto o mapa está aberto (e devolve ao fechar).
local function hideOtherGuis(hide: boolean)
	if hide then
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		for _, gui in if playerGui then playerGui:GetChildren() else {} do
			if gui:IsA("ScreenGui") and gui ~= view.Screen and gui.Enabled then
				gui.Enabled = false
				table.insert(hiddenGuis, gui)
			end
		end
	else
		for _, gui in hiddenGuis do
			if gui.Parent then
				gui.Enabled = true
			end
		end
		table.clear(hiddenGuis)
	end
end

local function controls(): any?
	local module = player:FindFirstChild("PlayerScripts")
		and player.PlayerScripts:FindFirstChild("PlayerModule")
	if not module then
		return nil
	end
	local ok, playerModule = pcall(require, module)
	return if ok and playerModule then (playerModule :: any):GetControls() else nil
end

-- Área para onde a isca vai agora: a escolhida (se alcança) ou a mais longe que a força alcança.
local function currentTarget(power: number): (Zones.Zone, boolean)
	local chosen = Formulas.targetZone(DataController:Get(), power)
	if chosen then
		return chosen, false
	end
	return Zones.forDistance(math.min(power, Zones.SeaEndDistance) - 1), true
end

local function refresh()
	local power = FishingController:GetPower()
	local target, auto = currentTarget(power)
	view:Refresh(power, target, auto)
end

local function unequip()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:UnequipTools()
	end
end

function SeaMapController:Close()
	if not isOpen then
		return
	end
	isOpen = false
	player:SetAttribute("ScopeOpen", false) -- o FishingController não lança com o mapa aberto
	view:SetVisible(false)
	hideOtherGuis(false)
	local c = controls()
	if c then
		c:Enable()
	end
end

function SeaMapController:Open()
	-- treinando no lago a vara fica na mão (o TrainingController devolve a vara): não abre o mapa
	if isOpen or player:GetAttribute("Training") then
		return
	end
	isOpen = true
	player:SetAttribute("ScopeOpen", true)
	view:SetVisible(true)
	hideOtherGuis(true)
	local c = controls()
	if c then
		c:Disable()
	end
	local power = FishingController:GetPower()
	local target, auto = currentTarget(power)
	view:SelectZone(target, power, target, auto)
	task.defer(function()
		view:ScrollToZone(target)
	end)
end

function SeaMapController:Init()
	view = SeaMapView.Create(player:WaitForChild("PlayerGui"), {
		OnClose = unequip,
		OnChooseZone = function(zoneId: string)
			Components.Invoke("SelectTargetZone", zoneId)
		end,
		OnAuto = function()
			Components.Invoke("SelectTargetZone", "")
		end,
	})
	view:SetVisible(false)

	UserInputService.InputBegan:Connect(function(input, processed)
		if
			isOpen
			and not processed
			and (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Q)
		then
			unequip()
		end
	end)

	-- Atualiza quando muda a área escolhida ou o Índice (silhuetas)
	for _, path in { "TargetZone", "Index" } do
		DataController:OnChanged(path, function()
			if isOpen then
				refresh()
			end
		end)
	end
	-- A Força sobe a cada segundo no treino: só redesenha quando uma área nova entra no alcance
	local reachable = -1
	DataController:OnChanged("Strength", function()
		local power = FishingController:GetPower()
		local count = 0
		for _, zone in Zones.List do
			if power > zone.MinDistance then
				count += 1
			end
		end
		if count ~= reachable then
			reachable = count
			if isOpen then
				refresh()
			end
		end
	end)

	-- O mapa é a ferramenta da hotbar 2: na mão = aberto; guardado = fechado
	local function watch(character: Model)
		character.ChildAdded:Connect(function(child)
			if child:IsA("Tool") and child.Name == TOOL_NAME then
				SeaMapController:Open()
			end
		end)
		character.ChildRemoved:Connect(function(child)
			if child:IsA("Tool") and child.Name == TOOL_NAME then
				SeaMapController:Close()
			end
		end)
	end
	player.CharacterAdded:Connect(function(character)
		SeaMapController:Close()
		watch(character)
	end)
	if player.Character then
		watch(player.Character)
	end
end

return SeaMapController
