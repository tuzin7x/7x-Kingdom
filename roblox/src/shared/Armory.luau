-- 7x Kingdom — dados da Oficina de Blindados (fora do Data.luau para não pesar no verificador de tipos)
local AR = {}
-- Oficina de Blindados: quatro veículos históricos que dão bônus permanentes a todo o exército.
-- A linha de montagem fabrica Peças com o tempo (e inimigos derrotados às vezes deixam algumas);
-- cada nível custa Peças e Ouro. O veículo escolhido desfila pelas avenidas da base.
AR.WS_HQ = 7
AR.WS_RATE = 3600 -- segundos por Peça na linha de montagem
AR.WS_CAP = 12 -- quantas Peças a linha guarda antes de parar
AR.WS_START = 6 -- Peças de presente ao abrir a oficina
AR.WS_MAX = 10 -- nível máximo de cada veículo
AR.WS_KILL_CHANCE = 0.25
AR.WS_KILL = { 1, 2 }
AR.WS_GEMS = 20 -- diamantes por Peça comprada
AR.WS_BUY_DAY = 10 -- Peças compráveis por dia
AR.WS_PARTS = { 4, 6, 9, 12, 16, 20, 26, 32, 40, 50 } -- Peças para chegar a cada nível
AR.WS_GOLD = { 20000, 40000, 70000, 110000, 160000, 220000, 300000, 400000, 520000, 680000 }
AR.VEHICLES = {
	{ id = "willys", name = "Jipe Willys MB", ic = "🚙", hq = 7, key = "march", per = 0.01, color = "#76854f", era = "Segunda Guerra", fact = "Jipe leve fabricado a partir de 1941; serviu aos Aliados em praticamente todas as frentes da Segunda Guerra." },
	{ id = "markv", name = "Tanque Mark V", ic = "🛡️", hq = 9, key = "def", per = 0.006, color = "#8c7550", era = "Primeira Guerra", fact = "Tanque britânico de 1918, da Primeira Guerra. Foi o primeiro tanque britânico que um único condutor conseguia manobrar." },
	{ id = "t34", name = "T-34", ic = "💥", hq = 12, key = "atk", per = 0.006, color = "#62764a", era = "Segunda Guerra", fact = "Tanque médio soviético que entrou em serviço em 1940. A blindagem inclinada influenciou muitos projetos posteriores." },
	{ id = "m48", name = "M48 Patton", ic = "❤️", hq = 15, key = "hp", per = 0.006, color = "#737d58", era = "Guerra Fria", fact = "Tanque médio americano dos anos 1950, da Guerra Fria. Foi usado por dezenas de países." },
}
AR.VEHICLE_BY_ID = {}
for _, v in AR.VEHICLES do
	AR.VEHICLE_BY_ID[v.id] = v
end
AR.WS_KEY_NAME = { march = "velocidade de marcha", def = "defesa", atk = "ataque", hp = "vida das tropas" }

return AR
