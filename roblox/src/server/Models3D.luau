-- 7x Kingdom — carrega os modelos 3D feitos no Blender (IDs em Shared/ModelIds) e deixa uma cópia de
-- cada um em ReplicatedStorage.Modelos3D, para o cliente clonar. Só o servidor pode usar InsertService.
-- Sem IDs (ainda não enviados), não faz nada e o jogo segue com as peças montadas por código.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local M = {}

function M.load()
	local ids = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelIds"))
	if next(ids) == nil then
		return
	end
	local InsertService = game:GetService("InsertService")
	local pasta = Instance.new("Folder")
	pasta.Name = "Modelos3D"
	for nome, id in ids do
		local ok, pacote = pcall(function()
			return InsertService:LoadAsset(id)
		end)
		if ok and pacote then
			-- LoadAsset devolve um Model que embrulha o conteúdo do asset
			local m = pacote:FindFirstChildWhichIsA("Model") or pacote
			m.Name = nome
			m.Parent = pasta
			if m ~= pacote then
				pacote:Destroy()
			end
		else
			warn("[Modelos3D] não deu para carregar " .. nome .. " (" .. tostring(id) .. "): " .. tostring(pacote))
		end
	end
	pasta.Parent = ReplicatedStorage
end

return M
