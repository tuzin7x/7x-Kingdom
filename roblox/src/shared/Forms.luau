-- 7x Kingdom — Formações de combate (lógica pura): a marcha de ataque leva uma formação que muda
-- ataque, defesa e vida na batalha. A escolha fica guardada como padrão para as próximas marchas.
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions

	function G.formOpen(s, id: string): boolean
		local f = Data.FORM_BY_ID[id]
		return f ~= nil and G.castle(s) >= f.hq
	end
	-- a formação vale com estas tropas? (a Pinça pede os três tipos)
	function G.formOk(f, troops): boolean
		if not f.need then
			return true
		end
		local by, total = {}, 0
		for k, n in troops or {} do
			local ty = Data.troopType(k)
			by[ty] = (by[ty] or 0) + n
			total += n
		end
		if total <= 0 then
			return false
		end
		for _, ty in Data.TROOP_TYPES do
			if (by[ty] or 0) / total < f.need then
				return false
			end
		end
		return true
	end
	-- bônus que a formação dá a estas tropas
	function G.formMods(id: string?, troops)
		local f = id and Data.FORM_BY_ID[id]
		if not f or not G.formOk(f, troops) then
			return { atk = 0, def = 0, hp = 0 }
		end
		return { atk = f.atk, def = f.def, hp = f.hp }
	end

	local baseMods = G.marchMods
	G.marchMods = function(s, m)
		local mods = baseMods(s, m)
		if m and m.form then
			local fm = G.formMods(m.form, m.troops)
			mods.atk = (mods.atk or 0) + fm.atk
			mods.def = (mods.def or 0) + fm.def
			mods.hp = (mods.hp or 0) + fm.hp
		end
		return mods
	end

	-- a marcha de ataque leva a formação escolhida (e ela vira o padrão)
	local baseMarch = A.march
	A.march = function(s, a)
		local form = a and a.form
		if form ~= nil and (type(form) ~= "string" or not G.formOpen(s, form)) then
			return "Formação indisponível"
		end
		local before = #s.marches
		local err, res = baseMarch(s, a)
		if not err and form and a.type == "attack" and #s.marches > before then
			s.marches[#s.marches].form = form
			s.formDef = form
		end
		return err, res
	end
end
