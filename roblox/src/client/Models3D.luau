-- 7x Kingdom — modelos 3D do Blender no cliente. M.get(nome, tamanho) devolve uma cópia pronta para usar
-- (ancorada, sem colisão, no tamanho pedido) ou nil quando o modelo não foi enviado: aí quem chamou
-- monta as peças por código, como sempre.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local M = {}

-- Giro (radianos em volta do Y) aplicado a todo modelo enviado. Os .fbx saem com a frente do Blender (-Y)
-- em +Z do Roblox, e todo o código conta com isso. Se depois do envio os modelos aparecerem de costas,
-- basta trocar para math.pi aqui (o servidor também pode mandar o atributo "Giro" na pasta Modelos3D).
M.GIRO = 0

-- cores das peças (Shared/ModelColors), lidas na primeira vez que um modelo é usado
local cores: { [string]: { [string]: { any } } }? = nil
local function coresDe(nome: string): { [string]: { any } }?
	if cores == nil then
		local ok, t = pcall(function()
			return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelColors") :: ModuleScript)
		end)
		cores = if ok and type(t) == "table" then t else {}
	end
	return (cores :: any)[nome]
end

function M.has(nome: string): boolean
	local pasta = ReplicatedStorage:FindFirstChild("Modelos3D")
	return pasta ~= nil and pasta:FindFirstChild(nome) ~= nil
end

-- tamanho: maior medida desejada em studs (opcional)
function M.get(nome: string, tamanho: number?): Model?
	local pasta = ReplicatedStorage:FindFirstChild("Modelos3D")
	local orig = pasta and pasta:FindFirstChild(nome)
	if not orig or not orig:IsA("Model") then
		return nil
	end
	local m = orig:Clone()
	local giro = pasta and pasta:GetAttribute("Giro")
	giro = if type(giro) == "number" then giro else M.GIRO
	if giro ~= 0 then
		local centro = m:GetBoundingBox().Position
		m:PivotTo(CFrame.new(centro) * CFrame.Angles(0, giro, 0) * CFrame.new(-centro) * m:GetPivot())
	end
	local pinta = coresDe(nome)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CastShadow = true
			-- cor e acabamento gravados no envio (vale o nome da peça como saiu do Blender)
			local c = pinta and pinta[d.Name]
			if c then
				d.Color = Color3.fromHex(c[1])
				d.Material = if (c[2] or 0) >= 0.5 then Enum.Material.Metal else Enum.Material.SmoothPlastic
			end
			-- peças marcadas no Blender como brilhantes (lanternas, cristais, fogo) viram Neon
			if string.find(d.Name, "_brilho", 1, true) then
				d.Material = Enum.Material.Neon
				d.CastShadow = false
			end
		end
	end
	if tamanho then
		local _, ext = m:GetBoundingBox()
		local maior = math.max(ext.X, ext.Y, ext.Z)
		if maior > 0 then
			m:ScaleTo(m:GetScale() * tamanho / maior)
		end
	end
	return m
end

-- coloca o modelo com o centro da base em "base" (CFrame no chão), girado junto, cabendo em "largura" studs
-- na maior medida horizontal. Devolve o modelo (sem pai) ou nil se não houver esse modelo.
function M.place(nome: string, base: CFrame, largura: number): Model?
	local m = M.get(nome)
	if not m then
		return nil
	end
	local cf, ext = m:GetBoundingBox()
	local maior = math.max(ext.X, ext.Z)
	if maior > 0 then
		m:ScaleTo(m:GetScale() * largura / maior)
		cf, ext = m:GetBoundingBox()
	end
	-- leva o centro de baixo da caixa até a base pedida
	local fundo = cf.Position - Vector3.new(0, ext.Y / 2, 0)
	m:PivotTo(base * CFrame.new(m:GetPivot().Position - fundo))
	return m
end

-- Prédios-âncora da base (os que mais aparecem e mais valem um modelo de fora): QG, fortificação, Gabinete de
-- Guerra, Quartel e Arsenal. Cada um procura "predio_<tipo>_<estágio>" (estágio 1-5 = CityBuild.tier) e depois
-- "predio_<tipo>"; sem nenhum, City.luau e Panels.luau montam as peças por código (CityBuild), que é também o
-- que a versão web mostra (ela não carrega malhas). Como preparar e enviar: docs/ASSETS.md.
M.ANCHORS = { "hq", "defense", "command", "barracks", "arsenal" }

-- nome do modelo de um prédio: primeiro a versão do nível ("predio_hq_3"), depois a geral ("predio_hq")
function M.building(tipo: string, nivel: number): string?
	for _, n in { "predio_" .. tipo .. "_" .. nivel, "predio_" .. tipo } do
		if M.has(n) then
			return n
		end
	end
	return nil
end

return M
