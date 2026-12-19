-- 7x Kingdom — Bônus de Guerra (lógica pura): o fundo de crescimento. Depois da compra (produto
-- fund_war, entregue pelo servidor em G.grantProduct), cada marco do QG libera Diamantes que você
-- resgata uma vez. O resgate também roda no servidor; o cliente só mostra.
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	function G.fundOwned(s): boolean
		return (s.bought[Data.FUND_KEY] or 0) > 0
	end
	local function got(s): { [string]: boolean }
		if type(s.fund) ~= "table" then
			s.fund = {}
		end
		return s.fund
	end
	-- marcos que já dá para resgatar (comprado, QG alcançado e ainda não resgatado)
	function G.fundReady(s): number
		if not G.fundOwned(s) then
			return 0
		end
		local g, n = got(s), 0
		for i, st in Data.FUND_STEPS do
			if G.castle(s) >= st.hq and not g[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.fundTotal(): number
		local t = 0
		for _, st in Data.FUND_STEPS do
			t += st.gems
		end
		return t
	end

	A.fundClaim = function(s, a)
		local i = tonumber(a.i)
		local st = i and Data.FUND_STEPS[i]
		if not st or i ~= math.floor(i) then
			return "Inválido"
		end
		if not G.fundOwned(s) then
			return "Compre o Bônus de Guerra primeiro"
		end
		if G.castle(s) < st.hq then
			return "Libera no QG " .. st.hq
		end
		local g = got(s)
		local key = tostring(i) -- chave em texto: lista esparsa não grava no DataStore
		if g[key] then
			return "Já resgatado"
		end
		g[key] = true
		G.give(s, { gems = st.gems })
		emit(s, string.format("📜 Bônus de Guerra resgatado (QG %d): +%d 💎", st.hq, st.gems), "good")
		return nil, { rew = { gems = st.gems } }
	end
	-- resgata todos os marcos alcançados de uma vez
	A.fundClaimAll = function(s)
		local total = 0
		if G.fundReady(s) == 0 then
			return "Nada para resgatar agora"
		end
		for i in Data.FUND_STEPS do
			local e, res = A.fundClaim(s, { i = i })
			if not e and res then
				total += res.rew.gems
			end
		end
		return nil, { rew = { gems = total } }
	end

	-- Central de Atividades: avisa quando há Diamantes do Bônus para resgatar
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local owned = G.fundOwned(s)
		local n = G.fundReady(s)
		local text = owned and (n > 0 and (n .. " marco(s) prontos para resgatar") or "Próximos Diamantes nos marcos do QG") or string.format("Até %s 💎 conforme o QG sobe", tostring(G.fundTotal()))
		table.insert(list, { id = "fund", ic = "📜", name = "Bônus de Guerra", hq = 1, open = true, ready = n > 0, text = text })
		return list
	end
end
