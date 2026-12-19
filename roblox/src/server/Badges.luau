-- 7x Kingdom — entrega dos Emblemas do Roblox (BadgeService) e o placar da lista de jogadores
-- (leaderstats: Poder e QG). Emblema sem ID configurado (Products.BADGE_IDS) não é entregue.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local Products = require(Shared:WaitForChild("Products"))

local B = {}
B.service = nil :: any -- BadgeService (troca nos testes)

local function service()
	if not B.service then
		local ok, svc = pcall(function()
			return game:GetService("BadgeService")
		end)
		B.service = ok and svc or false
	end
	return B.service
end

-- confere as metas e entrega os emblemas que faltam (chamado a cada ~30 s por jogador)
function B.step(uid: number, s): number
	local svc = service()
	local n = 0
	for _, key in G.badgesDue(s) do
		local id = Products.BADGE_IDS[key] or 0
		if id > 0 and svc then
			local ok, given = pcall(function()
				if svc:UserHasBadgeAsync(uid, id) then
					return true
				end
				return svc:AwardBadge(uid, id)
			end)
			if ok and given then
				G.badgeGot(s, key)
				n += 1
			end
		end
	end
	return n
end

-- placar na lista de jogadores do Roblox
function B.leaderstats(player: Player, s)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		local p = Instance.new("IntValue")
		p.Name = "Poder"
		p.Parent = ls
		local q = Instance.new("IntValue")
		q.Name = "QG"
		q.Parent = ls
		ls.Parent = player
	end
	local p = ls:FindFirstChild("Poder") :: IntValue?
	local q = ls:FindFirstChild("QG") :: IntValue?
	if p then
		p.Value = math.floor(G.power(s))
	end
	if q then
		q.Value = G.castle(s)
	end
end

return B
