-- 7x Kingdom — Títulos do Reino (lógica pura): o líder da aliança que domina a Capital Central
-- (o Marechal do Reino) nomeia ministros por 24 h, cada cargo com um bônus. Quem guarda e confere
-- as nomeações é o servidor (server/Titles.luau); aqui ficam a leitura e o bônus.
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	-- o servidor coloca no estado a visão pública dos títulos (não é salva)
	function G.setTitles(s, view)
		s._titles = view
	end
	-- cargo deste jogador agora (ou nil)
	function G.myTitle(s): string?
		local v = s._titles
		if type(v) ~= "table" or type(v.list) ~= "table" then
			return nil
		end
		local now = G.now()
		for id, h in v.list do
			if h.uid == s.uid and (h.exp or 0) > now and Data.TITLE_BY_ID[id] then
				return id
			end
		end
		return nil
	end
	function G.titleBonus(s, key: string): number
		local id = G.myTitle(s)
		local t = id and Data.TITLE_BY_ID[id]
		return t and t.buff[key] or 0
	end
	local baseTerr = G.terr
	G.terr = function(s, key: string): number
		return baseTerr(s, key) + G.titleBonus(s, key)
	end

	-- Central de Atividades: o Gabinete do Marechal
	local baseAct = G.activities
	G.activities = function(s)
		local out = baseAct(s)
		local v = type(s._titles) == "table" and s._titles or nil
		local mar = v and v.marshal
		local my = G.myTitle(s)
		local vacant = false
		if mar and mar.uid == s.uid then
			for _, t in Data.TITLES do
				local h = v.list and v.list[t.id]
				if not h or (h.uid or 0) == 0 or (h.exp or 0) <= G.now() then
					vacant = true
				end
			end
		end
		local text = my and ("Você comanda o " .. Data.TITLE_BY_ID[my].name)
			or (vacant and "Há ministérios vagos: nomeie comandantes")
			or (mar and ("Marechal do Reino: " .. (mar.name or "?")) or "A Capital Central ainda não tem dono")
		table.insert(out, { id = "titles", ic = "👑", name = "Títulos do Reino", hq = 1, open = true, ready = vacant, text = text })
		return out
	end

	-- nomeação: confere e devolve o novo registro (o servidor grava). cur = { list = {...} }
	function G.titleAssign(cur, marshalUid: number, title: string, uid: number, name: string, now: number): (string?, any)
		local t = Data.TITLE_BY_ID[title]
		if not t then
			return "Cargo inválido"
		end
		if uid == marshalUid then
			return "O Marechal não pode nomear a si mesmo"
		end
		cur.list = cur.list or {}
		local h = cur.list[title]
		if h and (h.at or 0) + Data.TITLE_CD > now then
			return "Este cargo foi trocado há pouco. Espere " .. math.ceil(((h.at or 0) + Data.TITLE_CD - now) / 60) .. " min"
		end
		if uid ~= 0 then
			for id, x in cur.list do
				if id ~= title and x.uid == uid and (x.exp or 0) > now then
					return "Este jogador já tem outro cargo"
				end
			end
		end
		if uid == 0 then
			cur.list[title] = { uid = 0, name = "", exp = 0, at = now }
		else
			cur.list[title] = { uid = uid, name = string.sub(name, 1, 40), exp = now + Data.TITLE_HOURS * 3600, at = now }
		end
		return nil, cur
	end
end
