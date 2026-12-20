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

-- Cada efeito fica pré-carregado num pequeno grupo de AudioPlayers reutilizados: criar o player na hora
-- de tocar fazia o som carregar (e atrasar) a cada vez.
local POOL_MAX = 4
local SFX_VOLUME = 0.6
local pools: { [string]: { AudioPlayer } } = {}

local function poolFor(name: string): { AudioPlayer }?
	local pool = pools[name]
	if pool then
		return pool
	end
	local asset = assetFor(name)
	if not asset then
		return nil
	end
	local first = makePlayer(asset, false, SFX_VOLUME)
	if not first then
		return nil
	end
	pool = { first }
	pools[name] = pool
	return pool
end

-- Toca um efeito. volume (0..1) é opcional; sem ele usa o volume padrão dos efeitos.
function SoundController:Play(name: string, volume: number?)
	local settings = DataController:Get("Settings")
	if settings and settings.SFX == false then
		return
	end
	local pool = poolFor(name)
	if not pool then
		return
	end
	local player: AudioPlayer? = nil
	for _, p in pool do
		if not p.IsPlaying then
			player = p
			break
		end
	end
	if not player then
		if #pool < POOL_MAX then
			player = makePlayer(pool[1].Asset, false, SFX_VOLUME)
			if player then
				table.insert(pool, player)
			end
		else
			player = pool[1] -- todos ocupados: reinicia o mais antigo
		end
	end
	if player then
		player:Stop()
		player.Volume = volume or SFX_VOLUME
		player.TimePosition = 0
		player:Play()
	end
end

-- Sons em loop (ambiente): um por nome; respeita a opção de efeitos e para com StopLoop.
local loops: { [string]: AudioPlayer } = {}

function SoundController:StartLoop(name: string, volume: number?)
	local settings = DataController:Get("Settings")
	if loops[name] or (settings and settings.SFX == false) then
		return
	end
	local asset = assetFor(name)
	local player = asset and makePlayer(asset, true, volume or SFX_VOLUME)
	if player then
		loops[name] = player
		player:Play()
	end
end

function SoundController:StopLoop(name: string)
	local player = loops[name]
	if player then
		loops[name] = nil
		player:Destroy()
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
	-- Pré-carrega todos os efeitos para tocarem sem atraso na primeira vez.
	for name in Config.Sounds :: any do
		if name ~= "Music" then
			poolFor(name)
		end
	end
	DataController:WaitForData()
	updateMusic()
	DataController:OnChanged("Settings.Music", updateMusic)
end

return SoundController
