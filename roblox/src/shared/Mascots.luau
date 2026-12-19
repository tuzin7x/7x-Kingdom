-- 7x Kingdom — Mascotes de Guerra (lógica pura, chamada pelo Game: registra as funções e as ações)
-- Fica num arquivo próprio porque o verificador de tipos do Luau tem limite de complexidade por módulo.
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	local A = G.actions
	local emit = G.emit
	function G.mascotLvl(s, id: string): number
		return math.clamp(tonumber(s.masc and s.masc.own[id]) or 0, 0, Data.MASCOT_MAX)
	end
	-- bônus do mascote em campanha (só um por vez)
	function G.mascotBonus(s, key: string): number
		local mc = s.masc
		local m = mc and Data.MASCOT_BY_ID[mc.active]
		if not m or m.key ~= key then
			return 0
		end
		return Data.MASCOT_PER * G.mascotLvl(s, m.id)
	end
	-- por que ainda não dá para adotar (nil = pode)
	function G.mascotLock(s, m): string?
		local u = m.unlock
		if u.hq > 0 and G.castle(s) < u.hq then
			return "Libera no QG nível " .. u.hq
		end
		if u.space > 0 and (s.space.stage or 0) < u.space then
			return "Libera depois do lançamento do " .. Data.SPACE[u.space].name
		end
		if G.castle(s) < Data.MASCOT_HQ then
			return "Os mascotes abrem no QG nível " .. Data.MASCOT_HQ
		end
		return nil
	end
	local function mascotTotal(s): number
		local n = 0
		for _, m in Data.MASCOTS do
			n += G.mascotLvl(s, m.id)
		end
		return n
	end
	-- coisas para fazer no canil (bolinha no botão): brincadeira do dia ou mascote grátis para adotar
	function G.mascotReady(s): number
		if G.castle(s) < Data.MASCOT_HQ then
			return 0
		end
		local n = 0
		if s.masc.active ~= "" and s.masc.day ~= G.dayNum() then
			n += 1
		end
		for _, m in Data.MASCOTS do
			if G.mascotLvl(s, m.id) == 0 and m.unlock.gems == 0 and G.mascotLock(s, m) == nil then
				n += 1
			end
		end
		return n
	end
	A.mascotAdopt = function(s, a)
		local m = Data.MASCOT_BY_ID[a and a.id]
		if not m then
			return "Mascote desconhecido"
		end
		if G.mascotLvl(s, m.id) > 0 then
			return m.name .. " já está no seu canil"
		end
		local why = G.mascotLock(s, m)
		if why then
			return why
		end
		local gems = m.unlock.gems
		if gems > 0 then
			if s.res.gems < gems then
				return "Diamantes insuficientes"
			end
			s.res.gems -= gems
		end
		s.masc.own[m.id] = 1
		if s.masc.active == "" then
			s.masc.active = m.id
		end
		s.stats.mascotLv = mascotTotal(s)
		emit(s, m.ic .. " " .. m.name .. " se juntou às suas tropas!", "good", nil, { t = "mascot", id = m.id })
		return nil, { id = m.id }
	end
	A.mascotFeed = function(s, a)
		local m = Data.MASCOT_BY_ID[a and a.id]
		if not m then
			return "Mascote desconhecido"
		end
		local lv = G.mascotLvl(s, m.id)
		if lv == 0 then
			return "Adote " .. m.name .. " primeiro"
		end
		if lv >= Data.MASCOT_MAX then
			return m.name .. " já está no nível máximo"
		end
		local cost = Data.mascotFeedCost(lv)
		if s.res.food < cost then
			return "Comida insuficiente (" .. U.fmt(cost) .. ")"
		end
		s.res.food -= cost
		s.masc.own[m.id] = lv + 1
		s.stats.mascotLv = mascotTotal(s)
		emit(s, m.ic .. " " .. m.name .. " subiu para o nível " .. (lv + 1), "good")
		return nil, { lvl = lv + 1 }
	end
	A.mascotSet = function(s, a)
		local m = Data.MASCOT_BY_ID[a and a.id]
		if not m or G.mascotLvl(s, m.id) == 0 then
			return "Esse mascote não está no seu canil"
		end
		s.masc.active = m.id
		emit(s, m.ic .. " " .. m.name .. " agora acompanha suas tropas", "info", nil, { t = "mascot", id = m.id })
		return nil, {}
	end
	A.mascotPlay = function(s, _a)
		local m = Data.MASCOT_BY_ID[s.masc.active]
		if not m then
			return "Adote um mascote primeiro"
		end
		if s.masc.day == G.dayNum() then
			return m.name .. " já brincou hoje. Volte amanhã!"
		end
		s.masc.day = G.dayNum()
		local rew = { gold = Data.MASCOT_PLAY_GOLD * G.castle(s), gems = Data.MASCOT_PLAY_GEMS }
		G.give(s, rew)
		return nil, { rew = rew, id = m.id }
	end
end
