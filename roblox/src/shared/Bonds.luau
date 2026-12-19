-- 7x Kingdom — Títulos de Guerra (lógica pura): no Banco Nacional o jogador aplica Ouro por
-- 1, 3 ou 7 dias e resgata com juros (mais juros com VIP). Resolvido no servidor.
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	local function book(s)
		s.bonds = s.bonds or { list = {}, seq = 0, earned = 0 }
		return s.bonds
	end
	G.bondBook = book
	function G.bondRate(s, kind: string): number
		local b = Data.BOND_BY_ID[kind]
		if not b then
			return 0
		end
		return b.rate * (1 + Data.BOND_VIP * G.vipLevel(s))
	end
	function G.bondInvested(s): number
		local n = 0
		for _, x in book(s).list do
			n += x.amt
		end
		return n
	end
	function G.bondRoom(s): number
		return math.max(0, Data.bondCap(G.castle(s)) - G.bondInvested(s))
	end
	function G.bondPayout(x): number
		return x.amt + math.floor(x.amt * x.rate)
	end
	function G.bondsReady(s): number
		local n = 0
		local now = G.now()
		for _, x in book(s).list do
			if now >= x.done then
				n += 1
			end
		end
		return n
	end

	A.bondBuy = function(s, a)
		if G.castle(s) < Data.BOND_HQ then
			return "Os Títulos de Guerra abrem no QG nível " .. Data.BOND_HQ
		end
		local kind = a and a.kind
		local b = type(kind) == "string" and Data.BOND_BY_ID[kind]
		if not b then
			return "Escolha um título"
		end
		local amt: number = math.floor(tonumber(a and type(a.amt) == "number" and a.amt) or 0)
		if amt < Data.BOND_MIN then
			return "Aplicação mínima: " .. U.fmt(Data.BOND_MIN) .. " de Ouro"
		end
		local bk = book(s)
		if #bk.list >= Data.BOND_SLOTS then
			return "Você já tem " .. Data.BOND_SLOTS .. " títulos ativos: resgate um primeiro"
		end
		if amt > G.bondRoom(s) then
			return "Passa do limite do Banco (" .. U.fmt(Data.bondCap(G.castle(s))) .. " de Ouro aplicados de uma vez)"
		end
		if (s.res.gold or 0) < amt then
			return "Ouro insuficiente"
		end
		s.res.gold -= amt
		bk.seq += 1
		local now = G.now()
		local x = { id = bk.seq, kind = b.id, amt = amt, rate = G.bondRate(s, b.id), start = now, done = now + b.days * 86400 }
		table.insert(bk.list, x)
		emit(s, string.format("📜 %s comprado: %s de Ouro rendem %s no resgate.", b.name, U.fmt(amt), U.fmt(G.bondPayout(x))), "good")
		return nil, { id = x.id }
	end

	A.bondCash = function(s, a)
		local id = a and a.id
		local bk = book(s)
		local now = G.now()
		local got, n = 0, 0
		for i = #bk.list, 1, -1 do
			local x = bk.list[i]
			if (id == 0 or x.id == id) and now >= x.done then
				got += G.bondPayout(x)
				n += 1
				table.remove(bk.list, i)
			end
		end
		if n == 0 then
			return id == 0 and "Nenhum título vencido ainda" or "Este título ainda não venceu"
		end
		s.res.gold = (s.res.gold or 0) + got
		bk.earned += got
		s.stats.bondsCashed = (s.stats.bondsCashed or 0) + n
		emit(s, "🪙 Títulos resgatados: +" .. U.fmt(got) .. " de Ouro!", "good")
		return nil, { rew = { gold = got } }
	end

	-- avisos de "bem-vindo de volta" e a Central de Atividades
	local baseAway = G.awayList
	G.awayList = function(s)
		local out = baseAway(s)
		local r = G.bondsReady(s)
		if G.castle(s) >= Data.BOND_HQ and r > 0 then
			table.insert(out, { ic = "📜", text = r .. " Título(s) de Guerra para resgatar", go = "bonds" })
		end
		return out
	end
	local baseAct = G.activities
	G.activities = function(s)
		local out = baseAct(s)
		local hq = G.castle(s)
		local r = G.bondsReady(s)
		local n = #book(s).list
		local text = r > 0 and (r .. " título(s) vencido(s)") or (n > 0 and (n .. " título(s) rendendo") or "Aplique Ouro com juros")
		table.insert(out, #out - 1, { id = "bonds", ic = "📜", name = "Títulos de Guerra", hq = Data.BOND_HQ, open = hq >= Data.BOND_HQ, ready = hq >= Data.BOND_HQ and (r > 0 or n == 0), text = text })
		return out
	end
end
