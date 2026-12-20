-- 7x Kingdom — envio do estado em partes: a cada segundo o servidor manda ao cliente só as chaves
-- de primeiro nível que mudaram desde o último envio (o estado inteiro vai de tempos em tempos para
-- ressincronizar). O cliente junta a parte nova à última cópia. Nada aqui decide regra do jogo.
local StateSync = {}

-- assinatura barata de um valor (tabelas aninhadas viram texto); só serve para comparar
local function put(buf: { string }, v: any, depth: number)
	local tv = type(v)
	if tv == "table" then
		if depth > 12 then
			table.insert(buf, "{…}")
			return
		end
		table.insert(buf, "{")
		for k, x in v do
			table.insert(buf, tostring(k))
			table.insert(buf, "=")
			put(buf, x, depth + 1)
			table.insert(buf, ";")
		end
		table.insert(buf, "}")
	elseif tv == "string" then
		table.insert(buf, "\"")
		table.insert(buf, v)
		table.insert(buf, "\"")
	else
		table.insert(buf, tostring(v))
	end
end

function StateSync.sig(v: any): string
	if type(v) ~= "table" then
		return type(v) .. ":" .. tostring(v)
	end
	local buf = {}
	put(buf, v, 0)
	return table.concat(buf)
end

-- out: o retrato completo que iria ao cliente; sent: assinaturas do último envio (é atualizada).
-- full = true manda tudo. Devolve o pacote: completo, ou só as chaves mudadas com _d = true e
-- _del = chaves que sumiram.
function StateSync.pack(out: { [string]: any }, sent: { [string]: string }, full: boolean, always: { [string]: boolean }?): { [string]: any }
	local now: { [string]: string } = {}
	local pk: { [string]: any } = full and out or { _d = true }
	for k, v in out do
		local sg = StateSync.sig(v)
		now[k] = sg
		if not full and (sent[k] ~= sg or (always and always[k])) then
			pk[k] = v
		end
	end
	if not full then
		local del = {}
		for k in sent do
			if now[k] == nil then
				table.insert(del, k)
			end
		end
		if #del > 0 then
			pk._del = del
		end
	end
	table.clear(sent)
	for k, sg in now do
		sent[k] = sg
	end
	return pk
end

-- cliente: junta um pacote à última cópia. Devolve uma tabela nova (a anterior não muda).
function StateSync.merge(prev: { [string]: any }?, pk: { [string]: any }): { [string]: any }
	if not pk._d or not prev then
		pk._d = nil
		pk._del = nil
		return pk
	end
	local s = table.clone(prev)
	for k, v in pk do
		if k ~= "_d" and k ~= "_del" then
			s[k] = v
		end
	end
	for _, k in pk._del or {} do
		s[k] = nil
	end
	return s
end

return StateSync
