-- 7x Kingdom — modelos 3D do Blender no cliente. M.get(nome, tamanho) devolve uma cópia pronta para usar
-- (ancorada, sem colisão, no tamanho pedido) ou nil quando o modelo não foi enviado: aí quem chamou
-- monta as peças por código, como sempre.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local M = {}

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
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CastShadow = true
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
