--!strict
-- Ponto de entrada do cliente: require de todos os controllers e da UI, Init() em todos e depois Start().

local Controllers = script.Parent:WaitForChild("Controllers")
local UI = script.Parent:WaitForChild("UI")

local ORDER = {
	Controllers:WaitForChild("DataController"),
	Controllers:WaitForChild("SoundController"),
	Controllers:WaitForChild("NotificationController"),
	Controllers:WaitForChild("BaitController"),
	Controllers:WaitForChild("CastCinematicController"),
	Controllers:WaitForChild("FishingController"),
	Controllers:WaitForChild("TrainingController"),
	Controllers:WaitForChild("SeaMapController"),
	Controllers:WaitForChild("PenController"),
	Controllers:WaitForChild("WorldController"),
	Controllers:WaitForChild("PerformanceController"),
	Controllers:WaitForChild("HatchAnimationController"),
	UI:WaitForChild("HUD"),
}

local loaded: { any } = {}
for _, module in ORDER do
	table.insert(loaded, (require :: any)(module))
end

for _, controller in loaded do
	if controller.Init then
		controller:Init()
	end
end

for _, controller in loaded do
	if controller.Start then
		task.spawn(function()
			controller:Start()
		end)
	end
end
