-- 7x Kingdom — entrar junto com um amigo (lógica pura, chamada pelo servidor).
-- Quem entra no jogo pela primeira vez pelo convite de um amigo ganha o castelo num lugar livre
-- perto do castelo dele e, se o amigo tiver aliança, um convite que vale mesmo com ela fechada.
-- O servidor confere tudo: a posição e a sigla vêm do cartão público do amigo, nunca do cliente.

return function(G: any)
	-- lugar livre mais perto do amigo (bases 5x5 sem encostar: no mínimo 5 casas de distância)
	function G.spotNear(s, fx: number, fy: number): { x: number, y: number }?
		if type(fx) ~= "number" or type(fy) ~= "number" then
			return nil
		end
		fx, fy = math.floor(fx), math.floor(fy)
		for r = 5, 24 do
			local best, bestD = nil, math.huge
			for dx = -r, r do
				for dy = -r, r do
					if math.max(math.abs(dx), math.abs(dy)) == r then
						local x, y = fx + dx, fy + dy
						local d = dx * dx + dy * dy
						if d < bestD and G.relocateCheck(s, x, y) == nil then
							best, bestD = { x = x, y = y }, d
						end
					end
				end
			end
			if best then
				return best
			end
		end
		return nil
	end

	-- f = cartão do amigo { uid, name, x, y, tag? }; só vale para conta nova (antes da primeira jogada)
	function G.joinFriend(s, f): boolean
		if type(f) ~= "table" or s.friend or type(f.uid) ~= "number" or f.uid == s.uid then
			return false
		end
		local name = type(f.name) == "string" and f.name or "seu amigo"
		local moved = false
		local p = G.spotNear(s, f.x, f.y)
		if p then
			s.world.home = p
			s.worldVer = (s.worldVer or 0) + 1
			moved = true
			G.emit(s, "Seu castelo foi erguido ao lado do castelo de " .. name .. "!", "good", nil, { t = "tp", x = p.x, y = p.y })
		end
		local tag = type(f.tag) == "string" and #f.tag > 0 and string.upper(f.tag) or nil
		if tag and G.npcAlly(tag) then
			tag = nil -- aliança de oficiais (NPC) não é convite de verdade
		end
		s.friend = { uid = f.uid, name = name, tag = tag, t = G.now() }
		if tag and not G.realAlly(s) then
			G.emit(s, name .. " convidou você para a aliança [" .. tag .. "]. Abra a Aliança para entrar.", "good")
		end
		return moved
	end

	-- quem convidou fica sabendo (evento do Reino, entregue online ou na próxima entrada)
	local baseInbox = G.applyInbox
	G.applyInbox = function(s, ev)
		if type(ev) == "table" and ev.kind == "friendJoined" then
			s.stats.friends = (s.stats.friends or 0) + 1
			G.emit(s, "🤝 " .. tostring(ev.fromName or "Um amigo") .. " entrou no jogo pelo seu convite e ergueu o castelo ao lado do seu!", "good")
			return
		end
		return baseInbox(s, ev)
	end

	-- convite do amigo ainda vale para esta sigla? (vale por 7 dias)
	function G.friendInvite(s, tag: string?): boolean
		local f = s.friend
		return f ~= nil and f.tag ~= nil and (tag == nil or f.tag == tag) and G.now() - (f.t or 0) < 7 * 86400 and not G.realAlly(s)
	end
end
