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
			if s.lvl >= 10 and not s.class then G.act(s, "class", {id="warrior"}) end
			if s.blocked and T % 300 == 0 then G.act(s, "challenge") end
		end
	end
	if h <= 6 or h % 6 == 0 then
		print(string.format("h%d tr %d/%d/%d stage %d best %d lvl %d chest %d power %d gold %.0f opened %d", h, s.train.atk, s.train.hp, s.train.def, s.stage, s.best, s.lvl, s.chest.lvl, G.power(s), s.gold, s.stats.opened))
	end
end
