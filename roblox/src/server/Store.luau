-- 7x Kingdom — salvar e carregar o progresso no DataStore, com trava de sessão
-- (impede que dois servidores mexam no mesmo save ao mesmo tempo).
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Retry = require(script.Parent:WaitForChild("Retry"))

local Store = {}
local STORE_NAME = "7xKingdom_v1"
local LOCK_SECONDS = 90

local ok, ds = pcall(function()
	return DataStoreService:GetDataStore(STORE_NAME)
end)
Store.available = ok and ds ~= nil
if not Store.available then
	warn("[7x] DataStore indisponível. No Studio, ative: Game Settings > Security > Enable Studio Access to API Services. O progresso não será salvo nesta sessão.")
end

local function key(userId: number): string
	return "player_" .. userId
end

-- remove campos temporários (e as bases de outros jogadores) antes de salvar
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local G = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game"))
local function clean(s)
	return G.saveCopy(s)
end

-- Carrega o save e pega a trava. Retorna (estado ou nil, erro ou nil)
function Store.load(userId: number)
	if not Store.available then
		return nil, nil
	end
	local result, lockedBy
	for attempt = 1, 8 do
		local force = attempt >= 7 -- depois de ~30 s, assume que o outro servidor caiu
		local success, err = pcall(function()
			ds:UpdateAsync(key(userId), function(old)
				old = old or {}
				local lock = old.lock
				if not force and lock and lock.job ~= game.JobId and os.time() - (lock.t or 0) < LOCK_SECONDS then
					lockedBy = lock.job
					return nil -- cancela: outro servidor está usando
				end
				lockedBy = nil
				old.lock = { job = game.JobId, t = os.time() }
				result = old
				return old
			end)
		end)
		if success and not lockedBy then
			return result and result.s or nil, nil
		end
		if not success then
			warn("[7x] Erro ao carregar (tentativa " .. attempt .. "): " .. tostring(err))
			if RunService:IsStudio() and string.find(tostring(err), "403") then
				Store.available = false
				return nil, nil
			end
		end
		task.wait(5)
	end
	return nil, "Não foi possível carregar seu progresso. Tente entrar de novo."
end

-- Salva. release = true solta a trava (jogador saiu).
function Store.save(userId: number, s, release: boolean?): boolean
	if not Store.available then
		return true
	end
	local data = clean(s)
	local stolen = false
	-- falha passageira do DataStore: tenta de novo com espera crescente (o ProcessReceipt só confirma depois)
	local success, err = Retry.call(function()
		stolen = false
		ds:UpdateAsync(key(userId), function(old)
			old = old or {}
			if old.lock and old.lock.job ~= game.JobId and os.time() - (old.lock.t or 0) < LOCK_SECONDS then
				stolen = true
				return nil
			end
			return { s = data, lock = (not release) and { job = game.JobId, t = os.time() } or nil, savedAt = os.time() }
		end)
	end, { attempts = 3 })
	if not success then
		warn("[7x] Erro ao salvar: " .. tostring(err))
		return false
	end
	if stolen then
		warn("[7x] Save em uso por outro servidor; não sobrescrito.")
		return false
	end
	return true
end

return Store
