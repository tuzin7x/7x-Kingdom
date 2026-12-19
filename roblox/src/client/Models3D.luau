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

return M
