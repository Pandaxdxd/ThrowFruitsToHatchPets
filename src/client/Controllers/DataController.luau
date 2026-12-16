--!strict
-- Cópia local dos dados do jogador, mantida pelo servidor via DataUpdated. Só leitura no cliente.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Localization = require(Shared.Localization)
local Remotes = require(Shared.Remotes)
local Signal = require(Shared.Util.Signal)

local DataController = {
	Ready = false,
	ReadySignal = Signal.new(),
	PassesChanged = Signal.new(),
	LanguageChanged = Signal.new(),
}

type Listener = { path: string, callback: (any) -> (), connected: boolean }

local data: any = nil
local listeners: { Listener } = {}
local passes: { [string]: boolean } = {}
local currentLanguage = ""

local function getPath(path: string?): any
	if not data then
		return nil
	end
	if path == nil or path == "" then
		return data
	end
	local node = data
	for _, part in string.split(path :: string, ".") do
		if type(node) ~= "table" then
			return nil
		end
		node = node[part]
	end
	return node
end

local function setPath(path: string, value: any)
	local parts = string.split(path, ".")
	local node = data
	for i = 1, #parts - 1 do
		if type(node[parts[i]]) ~= "table" then
			node[parts[i]] = {}
		end
		node = node[parts[i]]
	end
	node[parts[#parts]] = value
end

-- Um listener de "A" dispara para mudanças em "A.B" e vice-versa.
local function related(a: string, b: string): boolean
	if a == "" or b == "" or a == b then
		return true
	end
	return string.sub(b, 1, #a + 1) == a .. "." or string.sub(a, 1, #b + 1) == b .. "."
end

local function fire(changedPath: string)
	for _, listener in table.clone(listeners) do
		if listener.connected and related(listener.path, changedPath) then
			task.spawn(listener.callback, getPath(listener.path))
		end
	end
end

local function updateLanguage()
	local setting = getPath("Settings.Language")
	local resolved = Localization.resolve(setting)
	Localization.setLanguage(setting)
	if resolved ~= currentLanguage then
		local first = currentLanguage == ""
		currentLanguage = resolved
		if not first then
			DataController.LanguageChanged:Fire(resolved)
		end
	end
end

function DataController:Get(path: string?): any
	return getPath(path)
end

-- Registra um callback para mudanças em um caminho ("" = qualquer mudança).
function DataController:OnChanged(path: string, callback: (any) -> ()): { Disconnect: () -> () }
	local listener: Listener = { path = path, callback = callback, connected = true }
	table.insert(listeners, listener)
	return {
		Disconnect = function()
			listener.connected = false
			local index = table.find(listeners, listener)
			if index then
				table.remove(listeners, index)
			end
		end,
	}
end

function DataController:WaitForData(): any
	while not DataController.Ready do
		DataController.ReadySignal:Wait()
	end
	return data
end

function DataController:HasPass(passId: string): boolean
	return passes[passId] == true
end

local function readPasses()
	local raw = Players.LocalPlayer:GetAttribute("Passes")
	local list = {}
	if type(raw) == "string" then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if ok and type(decoded) == "table" then
			list = decoded
		end
	end
	passes = {}
	for _, id in list do
		passes[id] = true
	end
	DataController.PassesChanged:Fire()
end

function DataController:Init()
	Localization.setLanguage("auto")
	Remotes.Events.DataUpdated.OnClientEvent:Connect(function(path: string?, value: any)
		if path == nil then
			data = value
			updateLanguage()
			if not DataController.Ready then
				DataController.Ready = true
				DataController.ReadySignal:Fire(data)
			end
			fire("")
			return
		end
		if not data then
			return
		end
		setPath(path, value)
		if related("Settings.Language", path) then
			updateLanguage()
		end
		fire(path)
	end)
	Players.LocalPlayer:GetAttributeChangedSignal("Passes"):Connect(readPasses)
	readPasses()
end

return DataController
