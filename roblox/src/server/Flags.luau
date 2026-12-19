-- 7x Kingdom — Território da Aliança no servidor: o registro global das bandeiras no DataStore.
-- Só oficiais e o líder fincam ou recolhem; quem finca paga o material. A mudança vale em todos
-- os servidores (aviso pelo MessagingService e releitura a cada minuto).
-- Sem DataStore (Studio desligado), funciona só com a memória deste servidor.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local Data = require(Shared:WaitForChild("Data"))

local F = {}
local KEY = "all"
local ds = nil
local list = {}
local readAt = -1e9
local ctx: any = nil
F.clock = os.time

local function store()
	if ds == nil then
		local ok, v = pcall(function()
			return DataStoreService:GetDataStore("7x_flags_v1")
		end)
		ds = ok and v or false
	end
	return ds
end

function F.refresh(force: boolean?)
	if not force and os.clock() - readAt < 60 then
		return
	end
	readAt = os.clock()
	local d = store()
	if not d then
		return
	end
	local ok, v = pcall(function()
		return d:GetAsync(KEY)
	end)
	if ok and type(v) == "table" then
		list = v
	end
end

function F.view()
	return list
end

function F.apply()
	if not ctx then
		return
	end
	for _, sess in ctx.allSessions() do
		pcall(G.setFlags, sess.s, list)
	end
end

-- grava com UpdateAsync: fn(old) devolve (erro, novo)
local function write(fn): string?
	local d = store()
	local err: string? = nil
	if d then
		local ok, res = pcall(function()
			return d:UpdateAsync(KEY, function(old)
				local e2, nv = fn(type(old) == "table" and old or {})
				if e2 then
					err = e2
					return nil
				end
				return nv
			end)
		end)
		if not ok then
			return "Não foi possível gravar agora. Tente de novo."
		end
		if err then
			return err
		end
		if type(res) == "table" then
			list = res
		end
	else
		local e2, nv = fn(list)
		if e2 then
			return e2
		end
		list = nv
	end
	F.apply()
	if ctx and ctx.Kingdom then
		pcall(ctx.Kingdom.broadcast, "flags", { at = F.clock() })
	end
	return nil
end

-- oficial da aliança? devolve (tag, número de membros) ou um erro
local function officer(sess): (string?, number | string)
	local s = sess.s
	if not G.realAlly(s) or not ctx or not ctx.Alliance or not ctx.Alliance.memberInfo then
		return nil, "Entre numa aliança de jogadores"
	end
	local m, count = ctx.Alliance.memberInfo(s.alliance, sess.uid)
	if not m then
		return nil, "Você não está nesta aliança"
	end
	if (m.role or 0) < 4 then
		return nil, "Só oficiais e o líder fincam bandeiras"
	end
	return s.alliance, count
end

function F.place(sess, args): (string?, any)
	local tag, count = officer(sess)
	if not tag then
		return count :: string
	end
	local x = type(args) == "table" and tonumber(args.x)
	local y = type(args) == "table" and tonumber(args.y)
	if not x or not y then
		return "Inválido"
	end
	local s = sess.s
	local now = F.clock()
	local pre = G.flagCheck(list, tag, x, y, count :: number, s.world.seed, now)
	if pre then
		return pre
	end
	local perr = G.flagPay(s)
	if perr then
		return perr
	end
	local id = tag .. ":" .. tostring(now) .. ":" .. tostring(sess.uid)
	local err = write(function(old)
		local e2 = G.flagCheck(old, tag, x, y, count :: number, s.world.seed, now)
		if e2 then
			return e2, nil
		end
		return nil, G.flagAdd(old, { id = id, tag = tag, x = x, y = y, at = now, exp = now + Data.FLAG_DAYS * 86400, by = s.name }, now)
	end)
	if err then
		G.flagRefund(s)
		return err
	end
	s.stats.flags = (s.stats.flags or 0) + 1
	G.emit(s, "🚩 Bandeira de [" .. tag .. "] fincada em X " .. x .. " · Y " .. y .. " por " .. Data.FLAG_DAYS .. " dias!", "good")
	if ctx.Alliance.announce then
		task.spawn(ctx.Alliance.announce, "🚩 A aliança [" .. tag .. "] fincou uma bandeira em X " .. x .. " · Y " .. y .. ".")
	end
	return nil, { id = id }
end

function F.remove(sess, args): (string?, any)
	local tag, count = officer(sess)
	if not tag then
		return count :: string
	end
	local id = type(args) == "table" and args.id
	if type(id) ~= "string" then
		return "Inválido"
	end
	local now = F.clock()
	local err = write(function(old)
		return G.flagRemove(old, id, tag, now)
	end)
	if err then
		return err
	end
	G.emit(sess.s, "🚩 Bandeira recolhida.", "info")
	return nil, { id = id }
end

function F.init(c)
	ctx = c
	F.refresh(true)
	if ctx.Kingdom and ctx.Kingdom.subscribe then
		pcall(ctx.Kingdom.subscribe, "flags", function()
			F.refresh(true)
			F.apply()
		end)
	end
end

return F
