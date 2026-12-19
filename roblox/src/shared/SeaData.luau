-- 7x Kingdom — dados da Caça aos Submarinos (fora do Data.luau para não pesar no verificador de tipos)
local SD = {}
SD.SEA_HQ = 6
SD.SEA_DAY = 2 -- caçadas por dia
SD.SEA_W = 8 -- colunas do quadriculado do mar
SD.SEA_H = 8 -- linhas
SD.SEA_SHOTS = 32 -- tiros por caçada
SD.SEA_GOLD = 40 -- ouro por acerto (× nível do QG)
SD.SEA_SINK_GEMS = 3 -- diamantes por navio afundado
SD.SEA_WIN_GEMS = 25 -- afundar a frota inteira
-- a frota inimiga escondida no mar (sem encostar uma na outra)
SD.SEA_FLEET = {
	{ name = "Cruzador auxiliar", len = 4, kind = "cruiser" },
	{ name = "Contratorpedeiro", len = 3, kind = "destroyer" },
	{ name = "Contratorpedeiro", len = 3, kind = "destroyer" },
	{ name = "Submarino", len = 2, kind = "sub" },
	{ name = "Submarino", len = 2, kind = "sub" },
}
SD.SEA_TEXT = "Na Batalha do Atlântico, comboios e escoltas caçavam submarinos com sonar e cargas de profundidade. Aqui, a frota inimiga está escondida no quadriculado do mar: cada tiro revela água ou um casco atingido."
return SD
