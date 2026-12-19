-- 7x Kingdom — Central de Atividades (lógica pura): a lista dos sistemas da base com o que há
-- para fazer em cada um. O HUD mostra um botão só (com bolinha) e a janela abre esta lista.
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	-- go = atalho do cliente (Hud.handlers / Panels.hooks.go)
	function G.activities(s)
		local hq = G.castle(s)
		local out = {}
		local function add(id: string, ic: string, name: string, need: number, ready: boolean, text: string)
			table.insert(out, { id = id, ic = ic, name = name, hq = need, open = hq >= need, ready = hq >= need and ready, text = text })
		end
		local boss = G.bossHitsLeft(s)
		add("boss", "🚂", "Trem Blindado", Data.BOSS_HQ, boss > 0, boss > 0 and (boss .. " ataque(s) hoje") or "Volta amanhã")
		local drops = s.airdrop and #s.airdrop.list or 0
		add("airdrop", "📦", "Ponte Aérea", Data.AIRDROP_HQ, drops > 0, drops > 0 and (drops .. " caixa(s) na base") or ("Próxima em " .. U.fmtTime(G.airdropNext(s))))
		local mr = G.mascotReady(s)
		add("mascots", "🐕", "Mascotes de Guerra", Data.MASCOT_HQ, mr > 0, s.masc.active ~= "" and (Data.MASCOT_BY_ID[s.masc.active].name .. " em campanha") or "Adote um mascote")
		local vt = G.villageTributeReady(s)
		add("villages", "🏘️", "Vilarejos", Data.VIL_HQ, vt or (G.villageCount(s) == 0 and not s.vil.trip), G.villageCount(s) .. " libertado(s)" .. (vt and " · tributo pronto" or ""))
		local pr = G.paradeReady(s) > 0
		add("parade", "🎖️", "Desfile Militar", Data.PARADE_HQ, pr and G.sumTroops(s.troops) >= Data.PARADE_MIN, pr and "Desfile de hoje liberado" or "Já desfilou hoje")
		local od = G.opsDone(s)
		add("ops", "🚁", "Operações Especiais", Data.OPS_HQ, G.opsReady(s) > 0, od > 0 and (od .. " equipe(s) de volta") or (#s.ops.run .. " equipe(s) em campo"))
		local top = s.atw.top
		add("atw", "🏰", "Muralha do Atlântico", Data.ATW_HQ, G.atwReady(s) > 0, top >= Data.ATW_FLOORS and "Muralha rompida!" or (top .. "/" .. Data.ATW_FLOORS .. " casamatas · " .. G.atwTries(s) .. " tentativa(s)"))
		local cr = G.convoyReady(s)
		add("convoy", "⚓", "Comboios do Atlântico", Data.CONVOY_HQ, cr > 0, cr > 0 and (cr .. " navio(s) no porto") or "Navios no mar")
		local nx = Data.SPACE[s.space.stage + 1]
		add("space", "🚀", "Corrida Espacial", Data.SPACE[1].hq, G.spaceCheck(s) == nil, nx and ("Próximo: " .. nx.name) or "Programa completo")
		local mus = 0
		for _, lv in s.museum.own do
			if lv > 0 then
				mus += 1
			end
		end
		add("museum", "🏛️", "Museu de Guerra", 1, false, mus .. "/" .. #Data.RELICS .. " relíquias")
		add("decor", "🌷", "Decorações", 1, false, "Enfeite os 8 espaços da base")
		return out
	end
	function G.activitiesReady(s): number
		local n = 0
		for _, a in G.activities(s) do
			if a.ready then
				n += 1
			end
		end
		return n
	end
end
