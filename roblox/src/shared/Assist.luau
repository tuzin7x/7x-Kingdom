-- 7x Kingdom — Posto de Intendência (lógica pura): mandar recursos a um membro da aliança.
-- Quem envia paga a remessa e uma taxa de transporte, até um limite diário pelo nível do QG.
-- O servidor confere que os dois são da mesma aliança, cobra (G.assistPay), entrega pela caixa de
-- eventos (kind = "allyRes") e devolve (G.assistRefund) se a entrega falhar.
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	local emit = G.emit

	local function book(s)
		local d = G.dayNum()
		s.assist = s.assist or { day = d, used = 0, log = {} }
		if s.assist.day ~= d then
			s.assist.day = d
			s.assist.used = 0
		end
		return s.assist
	end
	G.assistBook = book

	function G.assistLeft(s): number
		return math.max(0, Data.assistCap(G.castle(s)) - book(s).used)
	end
	-- quanto dá para mandar deste recurso agora (pelo estoque e pelo limite do dia)
	function G.assistMax(s, res: string): number
		local w = Data.ASSIST_W[res]
		if not w then
			return 0
		end
		local byCap = math.floor(G.assistLeft(s) / w)
		return math.max(0, math.min(math.floor(s.res[res] or 0), byCap))
	end
	-- o que chega do outro lado
	function G.assistGot(amt: number): number
		return math.floor(amt * (1 - Data.ASSIST_TAX))
	end

	local function log(bk, e)
		table.insert(bk.log, 1, e)
		while #bk.log > Data.ASSIST_LOG do
			table.remove(bk.log)
		end
	end

	-- cobra a remessa; devolve erro ou { res, amt, got }
	function G.assistPay(s, toName: string, res: string, amt: number): (string?, any)
		if G.castle(s) < Data.ASSIST_HQ then
			return "O Posto de Intendência abre no QG " .. Data.ASSIST_HQ
		end
		if type(res) ~= "string" or not Data.ASSIST_W[res] then
			return "Recurso inválido"
		end
		amt = math.floor(tonumber(amt) or 0)
		if amt ~= amt or amt < Data.ASSIST_MIN then
			return "Envie pelo menos " .. U.fmt(Data.ASSIST_MIN)
		end
		if (s.res[res] or 0) < amt then
			return Data.RES_NAME[res] .. " insuficiente"
		end
		local w = amt * Data.ASSIST_W[res]
		if w > G.assistLeft(s) then
			return "Passa do limite de hoje (" .. U.fmt(G.assistMax(s, res)) .. " de " .. Data.RES_NAME[res] .. ")"
		end
		local bk = book(s)
		s.res[res] -= amt
		bk.used += w
		local got = G.assistGot(amt)
		s.stats.assistSent = (s.stats.assistSent or 0) + 1
		log(bk, { t = G.now(), dir = "out", name = tostring(toName or "?"), res = res, amt = got })
		return nil, { res = res, amt = amt, got = got, w = w }
	end
	-- a entrega falhou: devolve tudo
	function G.assistRefund(s, r)
		local bk = book(s)
		s.res[r.res] = (s.res[r.res] or 0) + r.amt
		bk.used = math.max(0, bk.used - r.w)
		s.stats.assistSent = math.max(0, (s.stats.assistSent or 1) - 1)
		if bk.log[1] and bk.log[1].dir == "out" then
			table.remove(bk.log, 1)
		end
	end

	-- chegou uma remessa de um membro da aliança
	G.inboxHandlers.allyRes = function(s, ev)
		local res, amt = ev.res, math.floor(tonumber(ev.amt) or 0)
		if type(res) ~= "string" or not Data.ASSIST_W[res] or amt <= 0 then
			return
		end
		s.res[res] = (s.res[res] or 0) + amt
		local from = type(ev.fromName) == "string" and string.sub(ev.fromName, 1, 40) or "Um membro da aliança"
		log(book(s), { t = G.now(), dir = "in", name = from, res = res, amt = amt })
		emit(s, "📦 " .. from .. " mandou " .. U.fmt(amt) .. " de " .. Data.RES_NAME[res] .. " pelo Posto de Intendência!", "good", nil, { t = "assist", dir = "in", res = res })
	end
end
