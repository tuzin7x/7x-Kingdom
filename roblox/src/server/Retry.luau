-- 7x Kingdom — novas tentativas para chamadas ao DataStore (save do jogador, alianças, Fortes):
-- espera exponencial com sorteio (jitter) entre as tentativas e um teto de tentativas.
-- Erros que não melhoram tentando de novo (acesso negado, dado grande demais, chave inválida) param na hora.
local R = {}
R.ATTEMPTS = 4
R.BASE = 0.5 -- segundos antes da 2ª tentativa
R.CAP = 6 -- espera máxima entre tentativas
R.JITTER = 0.5 -- a espera varia entre 50% e 100% do valor calculado

-- espera antes da próxima tentativa (attempt = tentativa que acabou de falhar, a partir de 1)
function R.delay(attempt: number, rand: number?): number
	local d = math.min(R.CAP, R.BASE * 2 ^ math.max(0, attempt - 1))
	local r = rand or math.random()
	return d * (1 - R.JITTER + R.JITTER * r)
end

-- vale a pena tentar de novo? (101–106: chave, escopo ou valor inválido/grande demais; 403: sem acesso à API)
function R.retryable(err: any): boolean
	local e = tostring(err)
	if string.find(e, "403", 1, true) or string.find(e, "Studio", 1, true) then
		return false
	end
	local code = tonumber(string.match(e, "^%s*(%d%d%d)%s*:"))
	if code and code >= 101 and code <= 106 then
		return false
	end
	return true
end

-- roda fn() com pcall até dar certo. Devolve (ok, resultado ou erro).
-- opts: attempts, label (para o aviso), wait (função de espera; no Roblox, task.wait)
function R.call(fn: () -> any, opts: any?): (boolean, any)
	local o = opts or {}
	local attempts = o.attempts or R.ATTEMPTS
	local waitFn = o.wait or function(sec: number)
		task.wait(sec)
	end
	local last
	for attempt = 1, attempts do
		local ok, res = pcall(fn)
		if ok then
			return true, res
		end
		last = res
		if attempt >= attempts or not R.retryable(res) then
			break
		end
		waitFn(R.delay(attempt))
	end
	if o.label and warn then
		warn("[7x] " .. o.label .. ": " .. tostring(last))
	end
	return false, last
end

return R
