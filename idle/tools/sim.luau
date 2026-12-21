local G = require("../src/shared/Idle")
local P = {...}
local D = G.Data
local T = 0
G.now = function() return T end
local s = G.newState("Sim", 77)
local mins = {5, 10, 20, 30, 45}
for h = 1, 48 do
	for sec = 1, 3600 do
		T += 1
		if h == 1 and table.find(mins, sec / 60) then
			print(string.format("  %dmin stage %d lvl %d power %d", sec / 60, s.stage, s.lvl, G.power(s)))
		end
		G.tick(s)
		if T % 5 == 0 then
			while s.seeds > 0 do
				G.act(s, "open")
				if G.compare(s) > 0 then G.act(s, "equip") else G.act(s, "sell") end
			end
			if not s.chest.upEnd and s.gold >= D.chestUpCost(s.chest.lvl) then G.act(s, "chestUp") end
			for _ = 1, 50 do
				local best, bc = nil, math.huge
				for _, tt in D.TRAIN do
					local c = D.trainCost(tt, s.train[tt.id])
					if c < bc then best, bc = tt, c end
				end
				if s.gold - bc < (s.chest.upEnd and 0 or D.chestUpCost(s.chest.lvl) * 0.5) then break end
				G.act(s, "train", { id = best.id })
			end
			-- gemas: invoca, equipa as melhores habilidades e o melhor mascote, sobe nível
			while s.gems >= D.SUMMON_COST.pet do
				G.act(s, "summon", { kind = (s.castN % 2 == 0) and "skill" or "pet", n = 1 })
				s.castN += 1
			end
			-- masmorras: luta o próximo nível; se perder, varre o melhor
			for _, d in D.DUNGEONS do
				if s.best >= d.unlock then
					while G.dungeonKeys(s, d.id) > 0 do
						G.act(s, "dungeon", { id = d.id })
						local r = s.lastDungeon
						s.lastDungeon = nil
						if not (r and r.win) then
							if s.dungeons[d.id].best < 1 or G.act(s, "sweep", { id = d.id }) then break end
						end
					end
				end
			end
			for _, kind in { "skill", "pet" } do
				local defs = kind == "skill" and D.SKILLS or D.PETS
				local box = kind == "skill" and s.skills or s.pets
				for _, d in defs do
					while box.owned[d.id] and G.act(s, kind == "skill" and "upSkill" or "upPet", { id = d.id }) == nil do end
				end
				local slot = 0
				for i = #defs, 1, -1 do
					local d = defs[i]
					if box.owned[d.id] then
						if kind == "pet" then
							if s.pets.eq ~= d.id then G.act(s, "equipPet", { id = d.id }) end
							break
						elseif slot < D.SKILL_SLOTS then
							slot += 1
							if s.skills.eq[slot] ~= d.id then G.act(s, "equipSkill", { id = d.id, slot = slot }) end
						end
					end
				end
			end
			if s.lvl >= 10 and not s.class then G.act(s, "class", {id="warrior"}) end
			if s.blocked and T % 300 == 0 then G.act(s, "challenge") end
		end
	end
	if h <= 6 or h % 6 == 0 then
		print(string.format("h%d tr %d/%d/%d stage %d best %d lvl %d chest %d power %d gold %.0f opened %d gems %d skills %s pet %s dg %d/%d/%d", h, s.train.atk, s.train.hp, s.train.def, s.stage, s.best, s.lvl, s.chest.lvl, G.power(s), s.gold, s.stats.opened, s.gems, table.concat(s.skills.eq, "+"), tostring(s.pets.eq), s.dungeons.gold.best, s.dungeons.seed.best, s.dungeons.gem.best))
	end
end
