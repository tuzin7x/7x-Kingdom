--!strict
-- Dicionário português → inglês (tela do comandante). Veja Lang.luau.
local T: { [string]: string } = {
	["Ataque"] = "Attack",
	["Defesa"] = "Defense",
	["Vida"] = "Health",
	["HABILIDADE"] = "SKILL",
	["de dano a cada 3 rodadas"] = "damage every 3 rounds",
	["Nível {} / {}"] = "Level {} / {}",
	["Liderança {}"] = "Leadership {}",
	["Bônus das tropas: {}"] = "Troop bonus: {}",
	["Todas as tropas"] = "All troops",
	["Treinamento"] = "Training",
	["Estrelas"] = "Stars",
	["Insígnias: <b>{} / {}</b>"] = "Insignia: <b>{} / {}</b>",
	["Insígnias: <b>{} (máximo)</b>"] = "Insignia: <b>{} (max)</b>",
	["infantaria"] = "infantry",
	["artilharia"] = "artillery",
	["blindados"] = "armor",
	["liderança"] = "leadership",
}
return T
