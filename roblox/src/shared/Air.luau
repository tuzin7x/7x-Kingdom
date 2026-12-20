-- 7x Kingdom — Apoio Aéreo (lógica pura): uma esquadrilha bombardeia um acampamento inimigo no
-- mapa-múndi e abate parte das tropas antes do seu ataque. Uma vez a cada 30 min; o efeito dura
-- 15 min ou até a próxima batalha naquele alvo. Tudo roda no servidor.
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	local function book(s)
		s.air = s.air or { next = 0, n = 0 }
		return s.air
	end
	G.airBook = book
	function G.airLeft(s): number
		return math.max(0, book(s).next - G.now())
	end
	function G.airReady(s): boolean
		return G.castle(s) >= Data.AIR_HQ and G.airLeft(s) <= 0
	end
	-- bombardeio ativo neste objeto? (devolve a parte abatida)
	function G.airOn(o): number
		local b = o and o.bombed
		if b and b.exp > G.now() then
			return b.pct
		end
		return 0
	end

	A.airStrike = function(s, a)
		if G.castle(s) < Data.AIR_HQ then
			return "O Apoio Aéreo abre no QG " .. Data.AIR_HQ
		end
		local left = G.airLeft(s)
		if left > 0 then
			return "A esquadrilha está reabastecendo: " .. U.fmtTime(left)
		end
		local id = a and tonumber(a.target)
		local o
		for _, x in s.world.objs do
			if x.id == id then
				o = x
			end
		end
		if not o or o.k ~= "mon" then
			return "Escolha um acampamento inimigo no mapa"
		end
		if G.airOn(o) > 0 then
			return "Este alvo já foi bombardeado"
		end
		local bk = book(s)
		local pct = Data.airPct(G.castle(s))
		local now = G.now()
		bk.n += 1
		o.bombed = { pct = pct, exp = now + Data.AIR_LAST }
		bk.next = now + Data.AIR_CD
		s.stats.airStrikes = (s.stats.airStrikes or 0) + 1
		s.worldVer = (s.worldVer or 0) + 1
		local plane = Data.AIR_PLANES[(bk.n - 1) % #Data.AIR_PLANES + 1]
		emit(s, "✈️ Esquadrilha de " .. plane .. " bombardeou o alvo: -" .. math.floor(pct * 100 + 0.5) .. "% das tropas inimigas por " .. math.floor(Data.AIR_LAST / 60) .. " min!", "good", nil, { t = "air", x = o.x, y = o.y, id = o.id })
		return nil, { pct = pct, plane = plane }
	end

	-- na batalha: o bombardeio já abateu parte das tropas (e se gasta)
	local baseFoe = G.monFoe
	G.monFoe = function(s, o, lvl: number)
		local t = baseFoe(s, o, lvl)
		local pct = G.airOn(o)
		if pct > 0 then
			for k, n in t do
				t[k] = math.max(1, math.floor(n * (1 - pct) + 0.5))
			end
			o.bombed = nil
			emit(s, "💥 O bombardeio tinha abatido " .. math.floor(pct * 100 + 0.5) .. "% do inimigo antes do ataque.", "info")
		end
		return t
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local out = baseAct(s)
		local left = G.airLeft(s)
		table.insert(out, { id = "air", ic = "✈️", name = "Apoio Aéreo", hq = Data.AIR_HQ, open = G.castle(s) >= Data.AIR_HQ, ready = false, -- habilidade do mapa (fica sempre "pronta"): não acende bolinha
			text = left <= 0 and "Esquadrilha pronta: toque num acampamento inimigo no mapa" or ("Reabastecendo · " .. U.fmtTime(left)) })
		return out
	end
end
