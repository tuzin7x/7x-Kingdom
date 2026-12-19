-- 7x Kingdom — Títulos do Reino no servidor: um registro global no DataStore com quem ocupa cada
-- cargo. Só o líder da aliança que domina a Capital Central (o Marechal do Reino) nomeia; a troca
-- vale em todos os servidores (aviso pelo MessagingService e releitura a cada minuto).
-- Sem DataStore (Studio desligado), funciona só com a memória deste servidor.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local Data = require(Shared:WaitForChild("Data"))

local T = {}
local KEY = "cur"
local ds = nil
local cur = { list = {} }
local readAt = -1e9
local ctx: any = nil
T.clock = os.time

local function store()
	if ds == nil then
		local ok, v = pcall(function()
			return DataStoreService:GetDataStore("7x_titles_v1")
		end)
		ds = ok and v or false
	end
	return ds
end
local function valid(v): boolean
	return type(v) == "table" and type(v.list) == "table"
end

-- relê o registro (no máximo a cada minuto, ou na hora com force)
function T.refresh(force: boolean?)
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
	if ok and valid(v) then
		cur = v
	end
end

-- visão pública: cargos e o Marechal do Reino atual
function T.view()
	local marshal = ctx and ctx.Alliance and ctx.Alliance.capital and ctx.Alliance.capital() or nil
	return { list = cur.list, marshal = marshal }
end

function T.apply()
	if not ctx then
		return
	end
	local v = T.view()
	local by = v.marshal and v.marshal.name or nil
	for _, sess in ctx.allSessions() do
		local before = G.myTitle(sess.s)
		pcall(G.setTitles, sess.s, v)
		local now = G.myTitle(sess.s)
		-- nomeação nova (aqui ou em outro servidor): cerimônia com medalha no cliente
		if now and now ~= before then
			local t = Data.TITLE_BY_ID[now]
			G.emit(sess.s, t.ic .. " Você assume o " .. t.name .. ": " .. t.text .. " por " .. Data.TITLE_HOURS .. " h!", "good", nil, { t = "title", id = now, by = by })
			sess.dirty = true
		end
	end
end

-- nome de um jogador do reino (ranking ou este servidor)
local function nameOf(uid: number): string?
	if ctx and ctx.sessionByUid then
		local _, se = ctx.sessionByUid(uid)
		if se then
			return se.s.name
		end
	end
	if ctx and ctx.Kingdom then
		local r = ctx.Kingdom.rankFor(0)
		for _, e in r.list do
			if e.uid == uid then
				return e.name
			end
		end
	end
	return nil
end

-- o Marechal nomeia (uid = 0 tira o cargo)
function T.set(sess, args): (string?, any)
	local mar = T.view().marshal
	if not mar or mar.uid ~= sess.uid then
		return "Só o Marechal do Reino (líder da aliança que domina a Capital) nomeia ministros"
	end
	local title = type(args) == "table" and args.title
	local uid = type(args) == "table" and tonumber(args.uid)
	if type(title) ~= "string" or not Data.TITLE_BY_ID[title] or not uid then
		return "Inválido"
	end
	uid = math.floor(uid)
	local name = ""
	if uid ~= 0 then
		name = nameOf(uid) or ""
		if name == "" then
			return "Jogador não encontrado no reino"
		end
	end
	local now = T.clock()
	local err: string? = nil
	local d = store()
	if d then
		local ok, res = pcall(function()
			return d:UpdateAsync(KEY, function(old)
				local base = valid(old) and old or { list = {} }
				local e2, nv = G.titleAssign(base, sess.uid, title, uid, name, now)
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
		if valid(res) then
			cur = res
		end
	else
		local e2, nv = G.titleAssign(cur, sess.uid, title, uid, name, now)
		if e2 then
			return e2
		end
		cur = nv
	end
	T.apply()
	if ctx and ctx.Kingdom then
		pcall(ctx.Kingdom.broadcast, "titles", { at = now })
	end
	local t = Data.TITLE_BY_ID[title]
	if uid ~= 0 then
		G.emit(sess.s, t.ic .. " " .. name .. " assume o " .. t.name .. " por " .. Data.TITLE_HOURS .. " h!", "good")
		if ctx and ctx.Alliance and ctx.Alliance.announce then
			task.spawn(ctx.Alliance.announce, "🎖️ O Marechal do Reino entregou o " .. t.name .. " a " .. name .. " (" .. t.text .. ")!")
		end
	end
	return nil, { title = title, uid = uid }
end

function T.init(c)
	ctx = c
	T.refresh(true)
	if ctx.Kingdom and ctx.Kingdom.subscribe then
		pcall(ctx.Kingdom.subscribe, "titles", function()
			T.refresh(true)
			T.apply()
		end)
	end
end

return T
