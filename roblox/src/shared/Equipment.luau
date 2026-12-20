-- 7x Kingdom — Arsenal (lógica pura, roda no servidor): equipamento do jogador com 8 espaços, 5 raridades,
-- refino, 3 insígnias por peça, materiais (fusão 4→1), desmontagem, forja com fila e 4 conjuntos rápidos.
-- Os bônus (ataque, defesa, vida, marcha, coleta e dano contra inimigos do mapa) valem para todo o exército:
-- entram em G.terr (batalha, marcha, coleta) e em G.marchMods (caça). O cliente só pede; tudo é conferido aqui.
local U = if script then require(script.Parent.Util) else require("./Util")
local E = if script then require(script.Parent.EquipData) else require("./EquipData")

return function(G: any)
	local A = G.actions
	local emit = G.emit
	G.EquipData = E

	local function isInt(v: any, lo: number, hi: number): boolean
		return type(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
	end
	local function on(s): boolean
		if G.featureOn then
			return G.featureOn(s, "arsenal")
		end
		return G.castle(s) >= E.HQ
	end
	local function gate(s): string?
		if on(s) then
			return nil
		end
		return G.featureErr and G.featureErr(s, "arsenal") or ("O Arsenal libera no QG " .. E.HQ)
	end
	local function pct(v: number): string
		local t = string.format("%.1f", v * 100)
		return "+" .. (string.gsub(t, "%.", ",")) .. "%"
	end
	local function matKey(id: string, g: number): string
		return id .. ":" .. g
	end
	local function addTo(t, key: string, n: number)
		local v = (tonumber(t[key]) or 0) + n
		t[key] = v > 0 and v or nil
	end

	-- estado (saves antigos: tudo começa vazio; o presente inicial chega quando o Arsenal abre)
	local function st(s)
		local e = s.eq
		if type(e) ~= "table" then
			e = {}
			s.eq = e
		end
		if type(e.items) ~= "table" then
			e.items = {}
		end
		e.seq = tonumber(e.seq) or 0
		if type(e.on) ~= "table" then
			e.on = {}
		end
		for _, sl in E.SLOTS do
			if type(e.on[sl.id]) ~= "number" then
				e.on[sl.id] = 0
			end
		end
		if type(e.pre) ~= "table" then
			e.pre = {}
		end
		for i = 1, E.PRESETS do
			local p = e.pre[i]
			if type(p) ~= "table" then
				p = {}
				e.pre[i] = p
			end
			if type(p.name) ~= "string" then
				p.name = E.PRESET_NAMES[i]
			end
			if type(p.set) ~= "table" then
				p.set = {}
			end
		end
		if type(e.mat) ~= "table" then
			e.mat = {}
		end
		if type(e.jw) ~= "table" then
			e.jw = {}
		end
		if type(e.q) ~= "table" then
			e.q = false
		end
		if not e.kit and on(s) then
			e.kit = true
			for k, n in E.STARTER.mats do
				addTo(e.mat, k, n)
			end
			for k, n in E.STARTER.jewels do
				addTo(e.jw, k, n)
			end
			emit(s, "🪖 Arsenal liberado! Materiais de presente para forjar suas primeiras peças.", "good", "level")
		end
		return e
	end
	G.equipState = st

	-- ---------- consultas ----------
	function G.equipTpl(id: any)
		return type(id) == "string" and E.ITEM_BY_ID[id] or nil
	end
	function G.equipItem(s, u: any)
		if type(u) ~= "number" then
			return nil, 0
		end
		for i, it in st(s).items do
			if it.u == u then
				return it, i
			end
		end
		return nil, 0
	end
	function G.equipMat(s, id: string, g: number): number
		return tonumber(st(s).mat[matKey(id, g)]) or 0
	end
	function G.equipJewel(s, id: string, lv: number): number
		return tonumber(st(s).jw[matKey(id, lv)]) or 0
	end
	local function parseJewel(key: any): (any, number)
		if type(key) ~= "string" then
			return nil, 0
		end
		local id, lv = string.match(key, "^(%a+):(%d)$")
		local j = id and E.JEWEL_BY_ID[id]
		local l = tonumber(lv) or 0
		if not j or l < 1 or l > E.JEWEL_MAX then
			return nil, 0
		end
		return j, l
	end
	-- atributos de uma peça (base × raridade × refino + insígnias)
	function G.equipStats(it)
		local out = { atk = 0, def = 0, hp = 0, march = 0, gather = 0, hunt = 0 }
		local tpl = type(it) == "table" and E.ITEM_BY_ID[it.t]
		if not tpl then
			return out
		end
		local lv = math.clamp(tonumber(it.lv) or 0, 0, E.REFINE_MAX)
		local mul = E.BASE * E.RARITY[tpl.rar].mul * (1 + E.REFINE_PER * lv)
		for k, w in tpl.st do
			out[k] += w * mul
		end
		for _, key in (type(it.j) == "table" and it.j or {}) do
			local j, l = parseJewel(key)
			if j then
				out[j.id] += j.per[l]
			end
		end
		return out
	end
	-- soma dos bônus das peças equipadas (cada peça conta uma vez)
	function G.equipBonus(s)
		local tot = { atk = 0, def = 0, hp = 0, march = 0, gather = 0, hunt = 0 }
		if type(s.eq) ~= "table" or type(s.eq.on) ~= "table" or type(s.eq.items) ~= "table" then
			return tot
		end
		local seen = {}
		for _, sl in E.SLOTS do
			local u = s.eq.on[sl.id]
			if type(u) == "number" and u > 0 and not seen[u] then
				seen[u] = true
				for _, it in s.eq.items do
					if it.u == u then
						for k, v in G.equipStats(it) do
							tot[k] += v
						end
						break
					end
				end
			end
		end
		return tot
	end
	-- resumo "Results" para o painel: um item por atributo
	function G.equipResults(s)
		local b = G.equipBonus(s)
		local out = {}
		for _, stt in E.STATS do
			table.insert(out, { id = stt.id, name = stt.name, ic = stt.ic, val = b[stt.id], text = pct(b[stt.id]) })
		end
		return out
	end
	G.equipPct = pct
	-- receita: { mats = { {id, g, n}, … }, gold, sec, hq }
	function G.equipRecipe(id: any)
		local tpl = G.equipTpl(id)
		if not tpl then
			return nil
		end
		local r = tpl.rar
		local mats = {}
		for _, m in tpl.mats do
			table.insert(mats, { id = m, g = E.RECIPE_GRADE[r], n = E.RECIPE_N[r] })
		end
		return { mats = mats, gold = E.RECIPE_GOLD[r], sec = E.RECIPE_SEC[r], hq = E.RARITY[r].hq }
	end
	local function bagUsed(s): number
		local e = st(s)
		return #e.items + (e.q and 1 or 0)
	end
	G.equipBagUsed = bagUsed
	-- nível do prédio Arsenal na base (precisa do Nv 1 para forjar; cada nível acelera a forja)
	function G.equipBuildingLvl(s): number
		return G.lvl(s, E.BUILDING)
	end
	function G.equipForgeSec(s, id: any): number
		local rc = G.equipRecipe(id)
		if not rc then
			return 0
		end
		return math.max(1, math.floor(rc.sec / (1 + E.LEVEL_SPEED * math.max(0, G.equipBuildingLvl(s) - 1)) + 0.5))
	end
	local function hqFor(s, need: number): boolean
		return G.castle(s) >= need or G.allFeatures == true or s.devAll == true
	end
	-- pode forjar esta peça agora? (erro em português ou nil)
	function G.equipCan(s, id: any): string?
		local g = gate(s)
		if g then
			return g
		end
		local rc = G.equipRecipe(id)
		if not rc then
			return "Inválido"
		end
		local tpl = E.ITEM_BY_ID[id]
		if not hqFor(s, rc.hq) then
			return "Peças " .. E.RARITY[tpl.rar].name .. "s liberam no QG " .. rc.hq
		end
		if G.equipBuildingLvl(s) < 1 then
			return "Construa o prédio do Arsenal na base para forjar"
		end
		local e = st(s)
		if e.q then
			return "O Arsenal já está forjando uma peça"
		end
		if bagUsed(s) >= E.BAG_MAX then
			return "Arsenal cheio (" .. E.BAG_MAX .. " peças): desmonte alguma"
		end
		for _, m in rc.mats do
			local have = G.equipMat(s, m.id, m.g)
			if have < m.n then
				return "Faltam " .. (m.n - have) .. " de " .. E.MAT_BY_ID[m.id].name .. " (" .. E.RARITY[m.g].name .. ")"
			end
		end
		if (s.res.gold or 0) < rc.gold then
			return "Falta Ouro"
		end
		return nil
	end
	-- custo do próximo refino (nil no máximo)
	function G.equipRefineCost(it)
		local tpl = type(it) == "table" and E.ITEM_BY_ID[it.t]
		if not tpl then
			return nil
		end
		local lv = math.clamp(tonumber(it.lv) or 0, 0, E.REFINE_MAX)
		if lv >= E.REFINE_MAX then
			return nil
		end
		local r = tpl.rar
		return { id = tpl.mats[1], g = E.RECIPE_GRADE[r], n = math.ceil(E.REFINE_N[r] * (lv + 1) / 2), gold = math.floor(E.RECIPE_GOLD[r] * E.REFINE_GOLD * (lv + 1)) }
	end
	-- o que a desmontagem devolve: { mats = { [chave] = n }, jewels = { [chave] = n } }
	function G.equipDismantleGives(it)
		local out = { mats = {}, jewels = {} }
		local rc = type(it) == "table" and G.equipRecipe(it.t)
		if not rc then
			return out
		end
		for _, m in rc.mats do
			addTo(out.mats, matKey(m.id, m.g), math.max(1, math.floor(m.n * E.DISMANTLE_SHARE)))
		end
		local sp = math.floor((tonumber(it.sp) or 0) * E.DISMANTLE_SHARE)
		if sp > 0 then
			local m = rc.mats[1]
			addTo(out.mats, matKey(m.id, m.g), sp)
		end
		for _, key in (type(it.j) == "table" and it.j or {}) do
			if parseJewel(key) then
				addTo(out.jewels, key, 1)
			end
		end
		return out
	end
	-- chances de queda (transparência): { chance, n = {mín, máx}, grades = {% grau 1..4}, jewel }
	function G.equipDropOdds(source: string, lvl: number?)
		local d = E.DROP[source]
		if not d then
			return nil
		end
		local band = d.bands[#d.bands]
		for _, b in d.bands do
			if (lvl or 1) <= b.max then
				band = b
				break
			end
		end
		return { chance = d.chance, n = d.n, grades = band.w, jewel = d.jewel }
	end
	function G.equipRarityColor(r: number): string
		local x = E.RARITY[r]
		return x and x.color or "#9e9e9e"
	end
	local function matText(key: string, n: number): string
		local id, g = string.match(key, "^(%a+):(%d)$")
		local m = id and E.MAT_BY_ID[id]
		local rr = E.RARITY[tonumber(g) or 1]
		if not m or not rr then
			return n .. "× ?"
		end
		return n .. "× " .. m.name .. " (" .. rr.name .. ")"
	end
	local function jewelText(key: string, n: number): string
		local j, l = parseJewel(key)
		return n .. "× " .. (j and j.name or "?") .. " Nv " .. l
	end
	function G.equipDropText(drop): string
		local parts = {}
		for k, n in drop.mats or {} do
			table.insert(parts, matText(k, n))
		end
		for k, n in drop.jw or {} do
			table.insert(parts, jewelText(k, n))
		end
		table.sort(parts)
		return "Arsenal: " .. table.concat(parts, ", ")
	end

	-- ---------- quedas de inimigos do mapa e do Trem Blindado ----------
	local function weighted(w): number
		local tot = 0
		for _, x in w do
			tot += x
		end
		local r = math.random() * tot
		for i, x in w do
			r -= x
			if r < 0 then
				return i
			end
		end
		return #w
	end
	function G.equipRollDrop(s, source: string, lvl: number?)
		local odds = G.equipDropOdds(source, lvl)
		if not odds or not on(s) then
			return nil
		end
		local e = st(s)
		local drop = { mats = {}, jw = {} }
		local any = false
		if math.random() < odds.chance then
			for _ = 1, math.random(odds.n[1], odds.n[2]) do
				local key = matKey(E.MATS[math.random(1, #E.MATS)].id, weighted(odds.grades))
				addTo(drop.mats, key, 1)
				addTo(e.mat, key, 1)
				any = true
			end
		end
		if math.random() < odds.jewel then
			local key = matKey(E.JEWELS[math.random(1, #E.JEWELS)].id, 1)
			addTo(drop.jw, key, 1)
			addTo(e.jw, key, 1)
			any = true
		end
		return any and drop or nil
	end
	local lastMonLvl = 1
	local baseFoe = G.monFoe
	G.monFoe = function(s, o, lvl: number)
		lastMonLvl = tonumber(lvl) or 1
		return baseFoe(s, o, lvl)
	end
	-- o relatório da batalha já mostra a relíquia sorteada: o material do Arsenal vai junto
	local baseRoll = G.relicRoll
	G.relicRoll = function(s, source: string)
		local res = baseRoll(s, source)
		if source == "mon" or source == "boss" then
			local drop = G.equipRollDrop(s, source, source == "mon" and lastMonLvl or 99)
			if drop then
				if res then
					res.eq = drop
				else
					res = { eq = drop, eqOnly = true }
				end
			end
		end
		return res
	end
	local baseText = G.relicText
	G.relicText = function(res): string
		if type(res) == "table" and res.eqOnly then
			return G.equipDropText(res.eq)
		end
		local t = baseText(res)
		if type(res) == "table" and res.eq then
			t ..= " · " .. G.equipDropText(res.eq)
		end
		return t
	end
	local baseNote = G.relicNote
	G.relicNote = function(s, res)
		if type(res) == "table" and res.eqOnly then
			emit(s, "🪖 " .. G.equipDropText(res.eq), "good")
			return
		end
		baseNote(s, res)
	end

	-- ---------- bônus na jogabilidade ----------
	local EQ_TERR = { atk = true, def = true, hp = true, march = true, gather = true }
	local baseTerr = G.terr
	G.terr = function(s, key: string): number
		local n = baseTerr(s, key)
		if EQ_TERR[key] and type(s.eq) == "table" then
			n += G.equipBonus(s)[key]
		end
		return n
	end
	-- dano contra inimigos do mapa (milícias, comboios, bunkers, colossos e o Trem Blindado)
	local baseMods = G.marchMods
	G.marchMods = function(s, m)
		local mods = baseMods(s, m)
		local o = type(m) == "table" and G.objAt(s, m.target)
		if o and (o.k == "mon" or o.k == "boss") and type(s.eq) == "table" then
			local h = G.equipBonus(s).hunt
			if h > 0 then
				mods = table.clone(mods)
				mods.atk = (mods.atk or 0) + h
			end
		end
		return mods
	end

	-- ---------- fila da forja (acelerações, ajuda e Painel do Dono como as outras filas) ----------
	local baseQueues = G.queues
	G.queues = function(s)
		local out = baseQueues(s)
		local q = type(s.eq) == "table" and s.eq.q
		if type(q) == "table" then
			table.insert(out, { kind = "eqforge", i = 0, q = q, title = "Arsenal" })
		end
		return out
	end
	local baseGetQ = G.getQueue
	G.getQueue = function(s, kind: string, i: any)
		if kind == "eqforge" then
			local q = type(s.eq) == "table" and s.eq.q
			return type(q) == "table" and q or nil
		end
		return baseGetQ(s, kind, i)
	end
	local function newItem(e, tplId: string)
		e.seq += 1
		local it = { u = e.seq, t = tplId, lv = 0, j = { "", "", "" }, sp = 0 }
		table.insert(e.items, it)
		return it
	end
	local baseTick = G.tick
	G.tick = function(s)
		baseTick(s)
		local e = st(s)
		local q = e.q
		if q and (tonumber(q["end"]) or 0) <= G.now() then
			e.q = false
			local tpl = E.ITEM_BY_ID[q.tpl]
			if tpl then
				local it = newItem(e, tpl.id)
				s.stats.eqForged = (s.stats.eqForged or 0) + 1
				emit(s, "🪖 Arsenal: " .. tpl.name .. " (" .. E.RARITY[tpl.rar].name .. ") pronta!", "good", nil, { t = "eqItem", id = tpl.id, u = it.u })
			end
		end
	end
	if G.devApply then
		local baseDev = G.devApply
		G.devApply = function(s, op: any): string?
			local err = baseDev(s, op)
			if op == "timers" and type(s.eq) == "table" and type(s.eq.q) == "table" then
				s.eq.q["end"] = G.now()
			end
			return err
		end
	end

	-- ---------- ações (tudo validado aqui) ----------
	A.eqForge = function(s, a)
		local err = G.equipCan(s, a.id)
		if err then
			return err
		end
		local e = st(s)
		local rc = G.equipRecipe(a.id) :: any
		local tpl = E.ITEM_BY_ID[a.id]
		for _, m in rc.mats do
			addTo(e.mat, matKey(m.id, m.g), -m.n)
		end
		s.res.gold -= rc.gold
		local t = G.now()
		local sec = G.equipForgeSec(s, tpl.id)
		e.q = { tpl = tpl.id, start = t, ["end"] = t + sec, helps = 0, ask = false, label = "Forjando " .. tpl.name }
		emit(s, "⚒️ Arsenal: forjando " .. tpl.name .. " (" .. U.fmtTime(sec) .. ")", "info")
		return nil, { sec = sec }
	end

	A.eqEquip = function(s, a)
		local g = gate(s)
		if g then
			return g
		end
		local it = G.equipItem(s, a.u)
		if not it then
			return "Peça não encontrada"
		end
		local tpl = E.ITEM_BY_ID[it.t]
		if not tpl then
			return "Inválido"
		end
		local e = st(s)
		local slot = a.slot
		if slot ~= nil then
			local sl = type(slot) == "string" and E.SLOT_BY_ID[slot]
			if not sl then
				return "Inválido"
			end
			if sl.kind ~= tpl.kind then
				return "Esta peça não serve neste espaço"
			end
		elseif tpl.kind == "acc" then
			for _, id in { "acc1", "acc2", "acc3" } do
				if e.on[id] == it.u then
					return nil, { slot = id }
				end
			end
			slot = "acc1"
			for _, id in { "acc1", "acc2", "acc3" } do
				if e.on[id] == 0 then
					slot = id
					break
				end
			end
		else
			slot = tpl.kind
		end
		for id, u in e.on do
			if u == it.u then
				e.on[id] = 0
			end
		end
		e.on[slot] = it.u
		return nil, { slot = slot }
	end

	A.eqUnequip = function(s, a)
		local g = gate(s)
		if g then
			return g
		end
		if type(a.slot) ~= "string" or not E.SLOT_BY_ID[a.slot] then
			return "Inválido"
		end
		st(s).on[a.slot] = 0
		return nil
	end

	-- Limpar Tudo: tira as 8 peças
	A.eqClear = function(s)
		local g = gate(s)
		if g then
			return g
		end
		local e = st(s)
		for _, sl in E.SLOTS do
			e.on[sl.id] = 0
		end
		return nil
	end

	-- Salvar Set: guarda o que está equipado no conjunto i
	A.eqPresetSave = function(s, a)
		local g = gate(s)
		if g then
			return g
		end
		if not isInt(a.i, 1, E.PRESETS) then
			return "Inválido"
		end
		local e = st(s)
		local set = {}
		for _, sl in E.SLOTS do
			local u = e.on[sl.id]
			if u > 0 then
				set[sl.id] = u
			end
		end
		e.pre[a.i].set = set
		emit(s, "🪖 Conjunto " .. e.pre[a.i].name .. " salvo.", "good")
		return nil
	end

	-- Equipar Set: as 8 peças de uma vez (peças que não existem mais ficam de fora)
	A.eqPresetEquip = function(s, a)
		local g = gate(s)
		if g then
			return g
		end
		if not isInt(a.i, 1, E.PRESETS) then
			return "Inválido"
		end
		local e = st(s)
		local set = e.pre[a.i].set
		local used, n, miss = {}, 0, 0
		for _, sl in E.SLOTS do
			local u = set[sl.id]
			local it = type(u) == "number" and G.equipItem(s, u) or nil
			local tpl = it and E.ITEM_BY_ID[it.t]
			if it and tpl and tpl.kind == sl.kind and not used[u] then
				used[u] = true
				e.on[sl.id] = u
				n += 1
			else
				if u ~= nil then
					miss += 1
				end
				e.on[sl.id] = 0
			end
		end
		emit(s, "🪖 Conjunto " .. e.pre[a.i].name .. " equipado (" .. n .. " peças)" .. (miss > 0 and (" · " .. miss .. " peça(s) não existem mais") or ""), "good")
		return nil, { n = n, miss = miss }
	end

	-- funde materiais: 4 de um grau viram 1 do grau seguinte (n vezes)
	A.eqFuse = function(s, a)
		local g = gate(s)
		if g then
			return g
		end
		local n = a.n == nil and 1 or a.n
		if type(a.mat) ~= "string" or not E.MAT_BY_ID[a.mat] or not isInt(a.g, 1, E.GRADES - 1) or not isInt(n, 1, 100) then
			return "Inválido"
		end
		local need = E.FUSE_N * n
		local have = G.equipMat(s, a.mat, a.g)
		if have < need then
			return "Precisa de " .. need .. " (você tem " .. have .. ")"
		end
		local gold = E.FUSE_GOLD[a.g] * n
		if (s.res.gold or 0) < gold then
			return "Falta Ouro"
		end
		local e = st(s)
		s.res.gold -= gold
		addTo(e.mat, matKey(a.mat, a.g), -need)
		addTo(e.mat, matKey(a.mat, a.g + 1), n)
		emit(s, "⚗️ Fusão: +" .. matText(matKey(a.mat, a.g + 1), n), "good")
		return nil, { n = n }
	end

	-- desmonta uma peça guardada: metade dos materiais volta, e as insígnias voltam inteiras
	A.eqDismantle = function(s, a)
		local g = gate(s)
		if g then
			return g
		end
		local it, idx = G.equipItem(s, a.u)
		if not it then
			return "Peça não encontrada"
		end
		local e = st(s)
		for _, u in e.on do
			if u == it.u then
				return "Tire a peça do corpo antes de desmontar"
			end
		end
		local gives = G.equipDismantleGives(it)
		for k, n in gives.mats do
			addTo(e.mat, k, n)
		end
		for k, n in gives.jewels do
			addTo(e.jw, k, n)
		end
		table.remove(e.items, idx)
		for _, p in e.pre do
			for id, u in p.set do
				if u == it.u then
					p.set[id] = nil
				end
			end
		end
		local tpl = E.ITEM_BY_ID[it.t]
		emit(s, "🔧 Desmontado: " .. (tpl and tpl.name or "peça") .. ".", "info")
		return nil, gives
	end

	-- refino +1 (material principal da peça e Ouro)
	A.eqRefine = function(s, a)
		local g = gate(s)
		if g then
			return g
		end
		local it = G.equipItem(s, a.u)
		if not it then
			return "Peça não encontrada"
		end
		local c = G.equipRefineCost(it)
		if not c then
			return "Refino máximo"
		end
		local have = G.equipMat(s, c.id, c.g)
		if have < c.n then
			return "Faltam " .. (c.n - have) .. " de " .. E.MAT_BY_ID[c.id].name .. " (" .. E.RARITY[c.g].name .. ")"
		end
		if (s.res.gold or 0) < c.gold then
			return "Falta Ouro"
		end
		local e = st(s)
		addTo(e.mat, matKey(c.id, c.g), -c.n)
		s.res.gold -= c.gold
		it.lv = (tonumber(it.lv) or 0) + 1
		it.sp = (tonumber(it.sp) or 0) + c.n
		local tpl = E.ITEM_BY_ID[it.t]
		emit(s, "✨ " .. tpl.name .. " refinada para +" .. it.lv .. "!", "good", it.lv == E.REFINE_MAX and "level" or nil)
		return nil, { lv = it.lv }
	end

	-- encaixa uma insígnia num espaço vazio da peça
	A.eqSocket = function(s, a)
		local g = gate(s)
		if g then
			return g
		end
		local it = G.equipItem(s, a.u)
		if not it then
			return "Peça não encontrada"
		end
		if not isInt(a.k, 1, E.SOCKETS) or type(a.j) ~= "string" or not E.JEWEL_BY_ID[a.j] or not isInt(a.lv, 1, E.JEWEL_MAX) then
			return "Inválido"
		end
		if type(it.j) ~= "table" then
			it.j = { "", "", "" }
		end
		if (it.j[a.k] or "") ~= "" then
			return "Espaço ocupado: tire a insígnia antes"
		end
		local key = matKey(a.j, a.lv)
		if G.equipJewel(s, a.j, a.lv) < 1 then
			return "Você não tem esta insígnia"
		end
		addTo(st(s).jw, key, -1)
		it.j[a.k] = key
		return nil
	end

	-- tira uma insígnia (custa Diamantes conforme o nível; ela volta inteira para o Arsenal)
	function G.equipUnsocketCost(it, k: number): number?
		local key = type(it) == "table" and type(it.j) == "table" and it.j[k]
		local j, l = parseJewel(key)
		if not j then
			return nil
		end
		return E.UNSOCKET_GEMS[l]
	end
	A.eqUnsocket = function(s, a)
		local g = gate(s)
		if g then
			return g
		end
		local it = G.equipItem(s, a.u)
		if not it then
			return "Peça não encontrada"
		end
		if not isInt(a.k, 1, E.SOCKETS) then
			return "Inválido"
		end
		local cost = G.equipUnsocketCost(it, a.k)
		if not cost then
			return "Espaço vazio"
		end
		if (s.gems or 0) < cost then
			return "Diamantes insuficientes (" .. cost .. ")"
		end
		s.gems -= cost
		addTo(st(s).jw, it.j[a.k], 1)
		it.j[a.k] = ""
		return nil, { gems = cost }
	end

	-- funde insígnias: 3 iguais viram 1 do nível seguinte (n vezes)
	A.eqJewelFuse = function(s, a)
		local g = gate(s)
		if g then
			return g
		end
		local n = a.n == nil and 1 or a.n
		if type(a.j) ~= "string" or not E.JEWEL_BY_ID[a.j] or not isInt(a.lv, 1, E.JEWEL_MAX - 1) or not isInt(n, 1, 50) then
			return "Inválido"
		end
		local need = E.JEWEL_FUSE_N * n
		local have = G.equipJewel(s, a.j, a.lv)
		if have < need then
			return "Precisa de " .. need .. " (você tem " .. have .. ")"
		end
		local e = st(s)
		addTo(e.jw, matKey(a.j, a.lv), -need)
		addTo(e.jw, matKey(a.j, a.lv + 1), n)
		emit(s, "💠 Fusão: +" .. jewelText(matKey(a.j, a.lv + 1), n), "good")
		return nil, { n = n }
	end

	-- ---------- Central de Atividades ----------
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = on(s)
		local e = open and st(s) or nil
		local text, ready = "Equipamento para todo o exército", false
		if e and e.q then
			text = "Forjando · " .. U.fmtTime(math.max(0, e.q["end"] - G.now()))
		elseif e and G.equipBuildingLvl(s) < 1 then
			text = "Construa o prédio do Arsenal na base"
		elseif e then
			for _, it in E.ITEMS do
				if G.equipCan(s, it.id) == nil then
					ready = true
					break
				end
			end
			text = (ready and "Dá para forjar uma peça! · " or "") .. #e.items .. "/" .. E.BAG_MAX .. " peças"
		end
		table.insert(list, { id = "arsenal", ic = "🪖", name = "Arsenal", hq = E.HQ, open = open, ready = ready, text = text })
		return list
	end
end
