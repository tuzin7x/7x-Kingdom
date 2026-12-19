-- 7x Kingdom — Arauto do Reino (lógica pura): feitos que viram aviso do Estado-Maior no Chat do Reino.
-- O Game só coloca o aviso em s._out (kind = "announce"); o servidor publica para todos os servidores.
-- O texto é montado aqui, só com nomes do jogo e o nome Roblox do jogador (nada digitado).
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions
	local MILESTONES = { [10] = true, [15] = true, [20] = true, [25] = true }

	function G.announce(s, text: string)
		s._out = s._out or {}
		table.insert(s._out, { kind = "announce", text = string.sub(text, 1, 200) })
	end

	-- comandante lendário novo
	local baseRecruit = A.recruit
	A.recruit = function(s, a)
		local err, r = baseRecruit(s, a)
		if not err and type(r) == "table" and not r.dup then
			local h = Data.heroById(r.hero)
			if h and h.rarity == 3 then
				G.announce(s, "🌟 " .. s.name .. " recrutou o comandante lendário " .. h.name .. "!")
			end
		end
		return err, r
	end

	-- programa espacial completo
	local baseLaunch = A.spaceLaunch
	if baseLaunch then
		A.spaceLaunch = function(s, a)
			local err, r = baseLaunch(s, a)
			if not err and s.space.stage == #Data.SPACE then
				G.announce(s, "🚀 " .. s.name .. " completou a Corrida Espacial: " .. Data.SPACE[#Data.SPACE].name .. "!")
			end
			return err, r
		end
	end

	-- QG chegou a um nível marcante (vale quando a obra termina, inclusive offline)
	local baseTick = G.tick
	G.tick = function(s, ...)
		local before = G.castle(s)
		local r = baseTick(s, ...)
		local now = G.castle(s)
		if now > before then
			for lv = before + 1, now do
				if MILESTONES[lv] then
					G.announce(s, "🏰 O QG de " .. s.name .. " chegou ao nível " .. lv .. "!")
				end
			end
		end
		return r
	end

	-- texto do aviso de Forte tomado (usado pelo servidor)
	function G.fortAnnounce(fid: string, tag: string, by: string): string
		local name = fid
		for _, f in Data.FORTS do
			if f.id == fid then
				name = f.name
			end
		end
		return "⚔️ A aliança [" .. tag .. "] tomou " .. (fid == "capital" and "a " or "o ") .. name .. (by ~= "" and (" (ataque liderado por " .. by .. ")") or "") .. "!"
	end
end
