-- 7x Kingdom — Dirigível Colosso no servidor: soma o dano de todos os jogadores deste servidor na
-- passagem atual, guarda quem já saiu (o dano não some), calcula a blindagem pelos jogadores presentes
-- (no máximo E.ZEP_HP_MAX_PL) e manda o placar para cada um (G.setZep). Quando o dirigível vai embora,
-- os 10 melhores recebem o prêmio da faixa pelo correio (também quem já saiu, pela caixa de entrada).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local Kingdom = require(script.Parent:WaitForChild("Kingdom"))
local E = G.EvData

local M = {}
type Row = { uid: number, n: string, d: number }
local cur: { w: number, maxPl: number, down: boolean, paid: boolean, dmg: { [number]: Row } } = { w = -1, maxPl = 0, down = false, paid = true, dmg = {} }

local function ranking(): { Row }
	local list = {}
	for _, r in cur.dmg do
		if r.d > 0 then
			table.insert(list, r)
		end
	end
	table.sort(list, function(a, b)
		if a.d ~= b.d then
			return a.d > b.d
		end
		return a.uid < b.uid
	end)
	return list
end

-- prêmio de cada faixa do ranking (uma vez por passagem)
local function pay(sessions)
	if cur.paid then
		return
	end
	cur.paid = true
	for pos, r in ranking() do
		local rew = G.zepRankRew(pos)
		if not rew then
			break
		end
		local title = "Ranking do Dirigível Colosso"
		local text = string.format("Você terminou em %dº lugar no dano contra o Dirigível Colosso neste servidor, com %d de dano. Parabéns, Comandante!", pos, r.d)
		local done = false
		for _, sess in sessions do
			if sess.ready and sess.uid == r.uid then
				G.mail(sess.s, title, text, rew)
				sess.dirty = true
				done = true
			end
		end
		if not done then
			task.spawn(Kingdom.send, r.uid, { kind = "mail", title = title, text = text, rew = rew }, Kingdom.deliverLocal or function()
				return false
			end)
		end
	end
end

-- uma vez por segundo, com as sessões do servidor ({ [Player]: Session })
function M.step(sessions)
	local now = G.now()
	local w, on = E.zepWin(now)
	if w ~= cur.w then
		pay(sessions)
		cur = { w = w, maxPl = 0, down = false, paid = not on, dmg = {} }
	end
	if not on then
		pay(sessions)
		return
	end
	local present = 0
	for _, sess in sessions do
		local s = sess.ready and sess.s
		if s and G.castle(s) >= E.ZEP_HQ then
			present += 1
			local d = G.zepState(s)
			if d.w == w and d.dmg > 0 then
				local r = cur.dmg[sess.uid]
				if not r then
					r = { uid = sess.uid, n = tostring(s.name), d = 0 }
					cur.dmg[sess.uid] = r
				end
				r.d = math.max(r.d, d.dmg)
			end
		end
	end
	cur.maxPl = math.max(cur.maxPl, present)
	local hp = G.zepHpFor(cur.maxPl)
	local total = 0
	for _, r in cur.dmg do
		total += r.d
	end
	if total >= hp then
		cur.down = true
	end
	local list = ranking()
	local top = {}
	for i = 1, math.min(10, #list) do
		table.insert(top, { n = list[i].n, d = list[i].d, u = list[i].uid })
	end
	for _, sess in sessions do
		if sess.ready and sess.s then
			local me = 0
			for i, r in list do
				if r.uid == sess.uid then
					me = i
				end
			end
			pcall(G.setZep, sess.s, { w = w, total = total, hp = hp, down = cur.down, top = top, me = me, pl = cur.maxPl })
		end
	end
end

-- para os testes
function M.view()
	return cur
end

return M
