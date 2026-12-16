--!strict
-- Efeitos sonoros e música com a Audio API (AudioPlayer → Wire → AudioDeviceOutput).
-- IDs vazios em Config.Sounds são ignorados.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local DataController = require(script.Parent.DataController)

local SoundController = {}

local output: AudioDeviceOutput? = nil
local musicPlayer: AudioPlayer? = nil

local function assetFor(name: string): string?
	local id = (Config.Sounds :: any)[name]
	if type(id) ~= "string" or id == "" then
		return nil
	end
	if string.find(id, "rbxassetid://") then
		return id
	end
	return "rbxassetid://" .. id
end

local function makePlayer(asset: string, looping: boolean, volume: number): AudioPlayer?
	if not output then
		return nil
	end
	local ok, player = pcall(function()
		local p = Instance.new("AudioPlayer")
		p.Asset = asset
		p.Looping = looping
		p.Volume = volume
		p.Parent = SoundService
		local wire = Instance.new("Wire")
		wire.SourceInstance = p
		wire.TargetInstance = output
		wire.Parent = p
		return p
	end)
	return if ok then player else nil
end

function SoundController:Play(name: string)
	local settings = DataController:Get("Settings")
	if settings and settings.SFX == false then
		return
	end
	local asset = assetFor(name)
	if not asset then
		return
	end
	local player = makePlayer(asset, false, 0.6)
	if player then
		player:Play()
		player.Ended:Once(function()
			player:Destroy()
		end)
		task.delay(10, function()
			if player.Parent then
				player:Destroy()
			end
		end)
	end
end

local function updateMusic()
	local settings = DataController:Get("Settings")
	local wanted = settings == nil or settings.Music ~= false
	local asset = assetFor("Music")
	if not asset then
		return
	end
	if wanted and not musicPlayer then
		musicPlayer = makePlayer(asset, true, 0.3)
		if musicPlayer then
			musicPlayer:Play()
		end
	elseif not wanted and musicPlayer then
		musicPlayer:Destroy()
		musicPlayer = nil
	end
end

function SoundController:Init()
	local ok, device = pcall(function()
		local d = Instance.new("AudioDeviceOutput")
		d.Name = "TFTHA_Output"
		d.Parent = SoundService
		return d
	end)
	if ok then
		output = device
	end
end

function SoundController:Start()
	DataController:WaitForData()
	updateMusic()
	DataController:OnChanged("Settings.Music", updateMusic)
end

return SoundController
