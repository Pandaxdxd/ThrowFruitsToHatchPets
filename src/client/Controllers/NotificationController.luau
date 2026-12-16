--!strict
-- Toasts empilhados no canto superior direito e banner grande para anúncios do servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Localization = require(Shared.Localization)
local Rarities = require(Shared.Rarities)
local Remotes = require(Shared.Remotes)

local Theme = require(script.Parent.Parent.UI.Theme)
local SoundController = require(script.Parent.SoundController)

local NotificationController = {}

local KIND_COLORS = {
	info = Color3.fromHex("#3A3555"),
	success = Color3.fromHex("#2E9E4F"),
	error = Color3.fromHex("#D93C3C"),
	rare = Color3.fromHex("#B04DFF"),
}

local TOAST_SECONDS = 3
local MAX_TOASTS = 5

local gui: ScreenGui? = nil
local toastList: Frame? = nil
local bannerHolder: Frame? = nil
local toastCount = 0

local function buildGui()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local screen = Instance.new("ScreenGui")
	screen.Name = "Notifications"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 40
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = playerGui
	gui = screen

	local list = Instance.new("Frame")
	list.Name = "Toasts"
	list.AnchorPoint = Vector2.new(1, 0)
	list.Position = UDim2.fromScale(0.99, 0.12)
	list.Size = UDim2.fromScale(0.28, 0.6)
	list.BackgroundTransparency = 1
	list.Parent = screen
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.Padding = UDim.new(0.015, 0)
	layout.Parent = list
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(380, math.huge)
	constraint.Parent = list
	toastList = list

	local banner = Instance.new("Frame")
	banner.Name = "Banners"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.fromScale(0.5, 0.14)
	banner.Size = UDim2.fromScale(0.6, 0.09)
	banner.BackgroundTransparency = 1
	banner.Parent = screen
	bannerHolder = banner
end

function NotificationController:Show(text: string, kind: string?)
	local list = toastList
	if not list then
		return
	end
	toastCount += 1
	local children = {}
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			table.insert(children, child)
		end
	end
	if #children >= MAX_TOASTS then
		table.sort(children, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		children[1]:Destroy()
	end

	local toast = Instance.new("Frame")
	toast.Name = "Toast"
	toast.LayoutOrder = toastCount
	toast.Size = UDim2.fromScale(1, 0.13)
	toast.BackgroundColor3 = KIND_COLORS[kind or "info"] or KIND_COLORS.info
	toast.BackgroundTransparency = 0.05
	toast.Parent = list
	Theme.corner(toast, 0.3)
	Theme.stroke(toast, 2)

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Theme.TextFont
	label.TextScaled = true
	label.TextColor3 = Theme.Text
	label.Text = text
	label.Parent = toast
	Theme.padding(label, 0.12)
	Theme.textStroke(label, 1.5)

	local scale = Instance.new("UIScale")
	scale.Scale = 0.6
	scale.Parent = toast
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()

	task.delay(TOAST_SECONDS, function()
		if toast.Parent then
			local tween = TweenService:Create(scale, TweenInfo.new(0.2), { Scale = 0 })
			tween:Play()
			tween.Completed:Once(function()
				toast:Destroy()
			end)
		end
	end)
end

function NotificationController:ShowKey(key: string, args: { any }?, kind: string?)
	NotificationController:Show(Localization.T(key, args), kind)
	if kind == "error" then
		SoundController:Play("Error")
	end
end

function NotificationController:Banner(text: string, color: Color3?)
	local holder = bannerHolder
	if not holder then
		return
	end
	holder:ClearAllChildren()
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Theme.Background
	frame.BackgroundTransparency = 0.1
	frame.Parent = holder
	Theme.corner(frame, 0.3)
	local stroke = Theme.stroke(frame, 4, color or Theme.Coins)
	stroke.Color = color or Theme.Coins

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Theme.TitleFont
	label.TextScaled = true
	label.RichText = true
	label.TextColor3 = color or Theme.Coins
	label.Text = text
	label.Parent = frame
	Theme.padding(label, 0.12)
	Theme.textStroke(label, 2)

	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = frame
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(4.5, function()
		if frame.Parent then
			local tween = TweenService:Create(scale, TweenInfo.new(0.25), { Scale = 0 })
			tween:Play()
			tween.Completed:Once(function()
				frame:Destroy()
			end)
		end
	end)
end

function NotificationController:Init()
	buildGui()
	Remotes.Events.Notify.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" or type(payload.key) ~= "string" then
			return
		end
		NotificationController:ShowKey(payload.key, payload.args, payload.kind)
	end)
	Remotes.Events.ServerAnnounce.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" or type(payload.key) ~= "string" then
			return
		end
		local text = Localization.T(payload.key, payload.args)
		local rarity = payload.rarity and Rarities.ById[payload.rarity]
		if rarity then
			-- Deixa o nome do personagem em negrito com a cor da raridade
			NotificationController:Banner(text, rarity.Color)
			if rarity.Order >= 5 then
				SoundController:Play("Legendary")
			end
		else
			NotificationController:Banner(text, Theme.Coins)
		end
	end)
end

function NotificationController:GetGui(): ScreenGui?
	return gui
end

return NotificationController
