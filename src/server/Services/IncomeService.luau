--!strict
-- Gera moedas a cada segundo a partir dos personagens equipados.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)

local DataService = require(script.Parent.DataService)
local MonetizationService = require(script.Parent.MonetizationService)

local IncomeService = {}

local carry: { [Player]: number } = {}

function IncomeService:GetIncome(player: Player): number
	local data = DataService:Get(player)
	if not data then
		return 0
	end
	return Formulas.totalIncome(data, MonetizationService:GetPasses(player))
end

function IncomeService:Init()
	Players.PlayerRemoving:Connect(function(player)
		carry[player] = nil
	end)
end

function IncomeService:Start()
	task.spawn(function()
		while true do
			task.wait(Config.IncomeTickSeconds)
			for _, player in DataService:GetLoadedPlayers() do
				local income = IncomeService:GetIncome(player)
				player:SetAttribute("Income", income)
				if income > 0 then
					local amount = income * Config.IncomeTickSeconds + (carry[player] or 0)
					local whole = math.floor(amount)
					carry[player] = amount - whole
					if whole > 0 then
						DataService:AddCoins(player, whole)
					end
				end
			end
		end
	end)
end

return IncomeService
