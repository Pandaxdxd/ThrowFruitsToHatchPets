--!strict
-- Ponto de entrada do servidor: require de todos os services, Init() em todos e depois Start() em todos.

local Services = script.Parent:WaitForChild("Services")

local ORDER = {
	"RateLimiter",
	"DataService",
	"MonetizationService",
	"MapService",
	"ZoneService",
	"InventoryService",
	"HatchService",
	"EggService",
	"FishingService",
	"IncomeService",
	"ShopService",
	"PenService",
	"TrainingService",
	"RebirthService",
	"EventEggService",
	"LeaderboardService",
	"DevCommands",
	"AdminService",
}

local loaded: { any } = {}
for _, name in ORDER do
	local module = Services:FindFirstChild(name)
	assert(module and module:IsA("ModuleScript"), "Service não encontrado: " .. name)
	table.insert(loaded, { name = name, service = (require :: any)(module) })
end

for _, entry in loaded do
	if entry.service.Init then
		entry.service:Init()
	end
end

for _, entry in loaded do
	if entry.service.Start then
		task.spawn(function()
			entry.service:Start()
		end)
	end
end

print("[Server] Throw Fruits to Hatch Pets iniciado")
