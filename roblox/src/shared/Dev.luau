-- 7x Kingdom — Painel do Dono (lógica pura): atalhos para o criador testar o jogo no Studio ou no
-- servidor publicado (dar recursos, terminar tempos, subir o QG, simular ataque...).
-- NÃO é uma ação comum: G.act não conhece "dev". Só o servidor chama G.devApply, e só depois de
-- conferir que quem pediu é o dono do jogo (ou que está rodando no Studio).
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local emit = G.emit

	-- lista mostrada no painel (id, ícone, texto)
	G.DEV_OPS = {
		{ id = "res", ic = "💰", text = "Recursos e Diamantes" },
		{ id = "timers", ic = "⏩", text = "Terminar todos os tempos" },
		{ id = "hq", ic = "🏛️", text = "Subir o QG 1 nível" },
		{ id = "all", ic = "🏗️", text = "Prédios no nível do QG" },
		{ id = "vip", ic = "👑", text = "Subir 1 nível VIP" },
		{ id = "troops", ic = "🪖", text = "Tropas (2.000 de cada)" },
		{ id = "items", ic = "🎒", text = "Itens de teste" },
		{ id = "raid", ic = "⚔️", text = "Simular ataque à base" },
		{ id = "shield", ic = "🛡️", text = "Tirar escudo / incêndio" },
	}

	local function vipLevel(pts: number): number
		local lv = 0
		for i, need in Data.VIP_PTS do
			if pts >= need then
				lv = i - 1
			end
		end
		return lv
	end

	-- aplica um atalho; devolve mensagem de erro ou nil
	function G.devApply(s, op: any): string?
		if type(op) ~= "string" then
			return "Inválido"
		end
		local now = G.now()
		if op == "res" then
			G.give(s, { food = 1000000, steel = 1000000, oil = 500000, gold = 200000, gems = 50000 })
			emit(s, "Painel do Dono: recursos e Diamantes adicionados.", "good")
		elseif op == "timers" then
			for _, q in s.builders do
				if type(q) == "table" then
					q["end"] = now
				end
			end
			for _, q in s.training do
				q["end"] = now
			end
			if type(s.researchQ) == "table" then
				s.researchQ["end"] = now
			end
			if type(s.healQ) == "table" then
				s.healQ["end"] = now
			end
			for _, m in s.marches do
				if type(m) == "table" then
					for _, k in { "arrive", "back", "done", "end" } do
						if type(m[k]) == "number" and m[k] > now then
							m[k] = now
						end
					end
				end
			end
			G.tick(s)
			emit(s, "Painel do Dono: tempos terminados.", "good")
		elseif op == "hq" then
			local max = Data.BUILDINGS.hq.max or 25
			local hq = s.b.hq
			if hq.lvl >= max then
				return "O QG já está no máximo"
			end
			hq.lvl += 1
			emit(s, "Painel do Dono: QG agora é nível " .. hq.lvl .. ".", "good")
		elseif op == "all" then
			local lv = s.b.hq.lvl
			for _, sl in Data.SLOTS do
				if sl.type ~= "hq" and sl.unlock <= lv then
					local b = s.b[sl.id]
					local max = Data.BUILDINGS[sl.type].max or lv
					if b then
						b.lvl = math.max(b.lvl, math.min(lv, max))
					else
						s.b[sl.id] = { lvl = math.min(lv, max), acc = 0 }
					end
				end
			end
			emit(s, "Painel do Dono: prédios no nível do QG.", "good")
		elseif op == "vip" then
			local cur = vipLevel(s.vip.pts)
			local nxt = Data.VIP_PTS[cur + 2]
			if not nxt then
				return "O VIP já está no máximo"
			end
			s.vip.pts = nxt
			emit(s, "Painel do Dono: VIP " .. (cur + 1) .. ".", "good")
		elseif op == "troops" then
			for _, ty in { "inf", "art", "tnk" } do
				for t = 1, 3 do
					local k = ty .. t
					s.troops[k] = (s.troops[k] or 0) + 2000
				end
			end
			emit(s, "Painel do Dono: tropas adicionadas.", "good")
		elseif op == "items" then
			G.give(s, { items = { sp60 = 20, sp480 = 10, token = 20, xp5 = 20, shield8 = 3 } })
			emit(s, "Painel do Dono: itens adicionados.", "good")
		elseif op == "raid" then
			-- uma ofensiva da IA que chega em poucos segundos (vale até na Trégua e antes do QG 4)
			local ais = {}
			for _, o in s.world.objs do
				if o.k == "ai" then
					table.insert(ais, o)
				end
			end
			if #ais == 0 then
				return "Não há inimigo no mapa para atacar"
			end
			local ai = ais[(s.seq % #ais) + 1]
			local tier = math.min(3, 1 + math.floor((ai.lvl or 1) / 4))
			local n = math.floor((G.troopPower(s.troops) + 200) * 0.7 / ({ 1, 3, 7 })[tier])
			s.shieldUntil = 0
			table.insert(s.incoming, { id = s.seq, ai = ai.id, name = ai.name, troops = { ["inf" .. tier] = math.floor(n * 0.4), ["art" .. tier] = math.floor(n * 0.3), ["tnk" .. tier] = math.floor(n * 0.3) }, start = now, arrive = now + 6, x = ai.x, y = ai.y })
			s.seq += 1
			emit(s, ai.name .. " lançou uma ofensiva contra sua base! Chega em 6 s.", "bad")
		elseif op == "shield" then
			s.shieldUntil = 0
			s.burnUntil = 0
			emit(s, "Painel do Dono: escudo e incêndio removidos.", "good")
		else
			return "Atalho desconhecido"
		end
		return nil
	end
end
