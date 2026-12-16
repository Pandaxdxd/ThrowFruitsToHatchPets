--!strict
-- Limite de chamadas por jogador e por remote + embrulho padrão para RemoteFunctions.

local Players = game:GetService("Players")

local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)

local RateLimiter = {}

local DEFAULT_PER_SECOND = 10

-- buckets[player][key] = { timestamps }
local buckets: { [Player]: { [string]: { number } } } = {}

-- Janela deslizante de 1 segundo.
function RateLimiter:Check(player: Player, key: string, maxPerSecond: number?): boolean
	local limit = maxPerSecond or DEFAULT_PER_SECOND
	local playerBuckets = buckets[player]
	if not playerBuckets then
		playerBuckets = {}
		buckets[player] = playerBuckets
	end
	local list = playerBuckets[key]
	if not list then
		list = {}
		playerBuckets[key] = list
	end
	local now = os.clock()
	while #list > 0 and now - list[1] > 1 do
		table.remove(list, 1)
	end
	if #list >= limit then
		return false
	end
	table.insert(list, now)
	return true
end

-- Liga uma RemoteFunction a um handler. O handler recebe (player, ...) e retorna { ok, err? }.
-- Erros e retornos inválidos viram { ok = false, err = "Err_Generic" }.
function RateLimiter:BindFunction(name: string, handler: (Player, ...any) -> { ok: boolean, err: string? })
	local remote = Remotes.Functions[name]
	assert(remote, "RemoteFunction inexistente: " .. name)
	remote.OnServerInvoke = function(player: Player, ...)
		if not RateLimiter:Check(player, name) then
			return { ok = false, err = "Err_RateLimit" }
		end
		local args = table.pack(...)
		local ok, result = pcall(function()
			return handler(player, table.unpack(args, 1, args.n))
		end)
		if not ok then
			warn(string.format("[RateLimiter] Erro em %s: %s", name, tostring(result)))
			return { ok = false, err = "Err_Generic" }
		end
		if type(result) ~= "table" then
			return { ok = false, err = "Err_Generic" }
		end
		return result
	end
end

function RateLimiter:Init()
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

return RateLimiter
