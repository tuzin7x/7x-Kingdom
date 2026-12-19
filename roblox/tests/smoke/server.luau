
local s
-- ======================================================================
-- Servidor simulado: aplica as ações com G.act e manda o estado como o Roblox mandaria
-- ======================================================================
local G = require(scripts["Shared/Game"])
local Data = require(scripts["Shared/Data"])
local Products = require(scripts["Shared/Products"])

s = G.newState("Teste")
local remotes = RS:WaitForChild("Remotes")
local StateRE = remotes:WaitForChild("State")
local warnings = {}

-- cópia como o Roblox manda pela rede: acusa tabela mista e NaN
local function netcopy(v, path)
	if type(v) == "number" then
		if v ~= v or v == math.huge or v == -math.huge then
			error("número inválido em " .. path)
		end
		return v
	end
	if type(v) == "function" then
		error("função no estado em " .. path)
	end
	if type(v) ~= "table" then
		return v
	end
	local n = #v
	local count, strs, nums = 0, 0, 0
	for k in v do
		count += 1
		if type(k) == "string" then
			strs += 1
		else
			nums += 1
		end
	end
	if strs > 0 and nums > 0 then
		error("tabela mista em " .. path)
	end
	if nums > 0 and count ~= n then
		error("array esparso em " .. path)
	end
	local out = {}
	for k, x in v do
		out[k] = netcopy(x, path .. "." .. tostring(k))
	end
	return out
end

local function push()
	local snap = {}
	for k, v in s do
		if k ~= "receipts" and k ~= "_ev" and k ~= "_out" and k ~= "_rid" then
			snap[k] = v
		end
	end
	snap = netcopy(snap, "s")
	snap.rank = { list = { { uid = 9, name = "Rival", power = 123456, tag = "ABC" }, { uid = 0, name = s.name, power = 1000, tag = "" } }, me = 2 }
	snap.serverTime = os.time()
	snap.studio = true
	snap.saving = false
	local ev = s._ev or {}
	s._ev = nil
	StateRE.OnClientEvent:Fire(snap, ev)
end

rawset(remotes:WaitForChild("Action"), "_invoke", function(name, args)
	local ok, err, res = pcall(G.act, s, name, netcopy(args or {}, "args"))
	if not ok then
		report("AÇÃO " .. name .. ": " .. tostring(err))
		return "Erro", nil
	end
	if err == "Inválido" or err == "Ação desconhecida" then
		report("AÇÃO " .. name .. " recusou os argumentos: " .. tostring(err))
	end
	push()
	return err, res
end)
rawset(remotes:WaitForChild("Buy"), "_invoke", function(key)
	local err = G.canBuy(s, key)
	if err then
		return err
	end
	local ok, e = pcall(G.grantProduct, s, key, "t-" .. key .. os.clock())
	if not ok then
		report("COMPRA " .. key .. ": " .. tostring(e))
	end
	push()
	return nil, "teste"
end)

