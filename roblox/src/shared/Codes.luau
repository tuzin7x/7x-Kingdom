-- 7x Kingdom — Códigos de Resgate (lógica pura): cada código vale uma vez por conta; alguns só
-- valem perto da data histórica que lembram. Erros demais seguidos pedem um minuto de espera.
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	local ACC = { ["á"] = "A", ["à"] = "A", ["â"] = "A", ["ã"] = "A", ["Á"] = "A", ["À"] = "A", ["Â"] = "A", ["Ã"] = "A", ["é"] = "E", ["ê"] = "E", ["É"] = "E", ["Ê"] = "E", ["í"] = "I", ["Í"] = "I", ["ó"] = "O", ["ô"] = "O", ["õ"] = "O", ["Ó"] = "O", ["Ô"] = "O", ["Õ"] = "O", ["ú"] = "U", ["Ú"] = "U", ["ç"] = "C", ["Ç"] = "C" }
	-- "dia-d 1944 " -> "DIAD1944"
	function G.codeNorm(txt: string): string
		local t = string.sub(tostring(txt or ""), 1, 60)
		for k, v in ACC do
			t = (string.gsub(t, k, v))
		end
		t = string.upper((string.gsub(t, "[^%w]", "")))
		return string.sub(t, 1, 24)
	end

	-- o código está dentro da janela de datas dele?
	function G.codeOpen(c, t: number?): boolean
		if not c.md then
			return true
		end
		local d = os.date("!*t", math.floor(t or G.now())) :: any
		local v = d.month * 100 + d.day
		return v >= c.md[1] * 100 + c.md[2] and v <= c.md[3] * 100 + c.md[4]
	end

	local function book(s)
		s.codes = s.codes or { used = {}, bad = 0, wait = 0 }
		return s.codes
	end
	G.codeBook = book

	A.redeemCode = function(s, a)
		local bk = book(s)
		local now = G.now()
		if bk.wait > now then
			return "Muitas tentativas. Tente de novo em " .. math.ceil(bk.wait - now) .. " s"
		end
		local key = G.codeNorm(a and a.code or "")
		if key == "" then
			return "Digite um código"
		end
		local c = Data.CODE_BY[key]
		if not c then
			bk.bad += 1
			if bk.bad >= Data.CODE_TRIES then
				bk.bad = 0
				bk.wait = now + Data.CODE_WAIT
			end
			return "Código inválido"
		end
		if bk.used[key] then
			return "Você já resgatou este código"
		end
		if not G.codeOpen(c, now) then
			return "Este código só vale de " .. c.md[2] .. "/" .. c.md[1] .. " a " .. c.md[4] .. "/" .. c.md[3]
		end
		if c.hq and G.castle(s) < c.hq then
			return "Este código pede QG nível " .. c.hq
		end
		bk.bad = 0
		bk.used[key] = now
		G.give(s, c.rew)
		s.stats.codes = (s.stats.codes or 0) + 1
		emit(s, "🎟️ Código " .. key .. " resgatado!", "good")
		return nil, { rew = c.rew, note = c.note, code = key }
	end

end
