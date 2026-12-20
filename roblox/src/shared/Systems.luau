-- 7x Kingdom — carregador dos sistemas mais novos: cada módulo recebe a tabela G e acrescenta ações,
-- consultas e embrulhos. Fica fora do Game.luau porque o verificador de tipos tem limite por arquivo.
-- A ordem importa (embrulhos de G.activities, G.track e G.terr vão se empilhando).
return function(G: any)
	local Nation = if script then require(script.Parent.Nation) else require("./Nation")
	Nation(G)
	local Titles = if script then require(script.Parent.Titles) else require("./Titles")
	Titles(G)
	local Radar = if script then require(script.Parent.Radar) else require("./Radar")
	Radar(G)
	local Reinf = if script then require(script.Parent.Reinf) else require("./Reinf")
	Reinf(G)
	local Flags = if script then require(script.Parent.Flags) else require("./Flags")
	Flags(G)
	local Treasure = if script then require(script.Parent.Treasure) else require("./Treasure")
	Treasure(G)
	local NationWar = if script then require(script.Parent.NationWar) else require("./NationWar")
	NationWar(G)
	local Forge = if script then require(script.Parent.Forge) else require("./Forge")
	Forge(G)
	local Monument = if script then require(script.Parent.Monument) else require("./Monument")
	Monument(G)
	local Fund = if script then require(script.Parent.Fund) else require("./Fund")
	Fund(G)
	local Ranks = if script then require(script.Parent.Ranks) else require("./Ranks")
	Ranks(G)
	local Flak = if script then require(script.Parent.Flak) else require("./Flak")
	Flak(G)
	local Workshop = if script then require(script.Parent.Workshop) else require("./Workshop")
	Workshop(G)
	local Sea = if script then require(script.Parent.Sea) else require("./Sea")
	Sea(G)
	-- eventos especiais: Chuva de Suprimentos, Festival da Vitória e Dirigível Colosso
	local Rain = if script then require(script.Parent.Rain) else require("./Rain")
	Rain(G)
	local Festival = if script then require(script.Parent.Festival) else require("./Festival")
	Festival(G)
	local Zeppelin = if script then require(script.Parent.Zeppelin) else require("./Zeppelin")
	Zeppelin(G)
	-- Pombo-Correio: carta a cada 20 min rodeando o QG
	local Pigeon = if script then require(script.Parent.Pigeon) else require("./Pigeon")
	Pigeon(G)
	-- Labirinto das Trincheiras: 30 andares por semana, portas sorteadas no servidor
	local Maze = if script then require(script.Parent.Maze) else require("./Maze")
	Maze(G)
	-- Réveillon do Reino: foguetes com prêmio e baús da virada (30/12 a 3/1)
	local NewYear = if script then require(script.Parent.NewYear) else require("./NewYear")
	NewYear(G)
	-- Álbum de Figurinhas da Guerra: pacotes, trocas e prêmios de página
	local Album = if script then require(script.Parent.Album) else require("./Album")
	Album(G)
	-- Futebol da Trégua: pênaltis na terra de ninguém durante a Trégua de Natal
	local Truce = if script then require(script.Parent.Truce) else require("./Truce")
	Truce(G)
	-- Pescaria do Porto: iscas, 3 pontos de pesca e coleção de peixes
	local Fishing = if script then require(script.Parent.Fishing) else require("./Fishing")
	Fishing(G)
	-- Rali Pequim–Paris: 10 etapas com ritmo e risco, carro com melhorias e medalhas
	local Rally = if script then require(script.Parent.Rally) else require("./Rally")
	Rally(G)
	-- Horta da Vitória: canteiros que crescem com o tempo, rega e legume de ouro
	local Garden = if script then require(script.Parent.Garden) else require("./Garden")
	Garden(G)
	-- Memória do Quartel: jogo da memória com cartas embaralhadas no servidor
	local Memo = if script then require(script.Parent.Memo) else require("./Memo")
	Memo(G)
	-- Caça ao Espião: suspeitos e pistas sorteados no servidor, você deduz e acusa
	local Spy = if script then require(script.Parent.Spy) else require("./Spy")
	Spy(G)
	-- Ponte Aérea de Berlim: aviões com carga, neblina sorteada no servidor e cartas das crianças
	local Lift = if script then require(script.Parent.Lift) else require("./Lift")
	Lift(G)
	-- Laboratório de Inventos: combine elementos e descubra as invenções do século XX
	local Lab = if script then require(script.Parent.Lab) else require("./Lab")
	Lab(G)
	-- Linha de Montagem: junte veículos iguais num quadro 4×4 (peça nova sorteada no servidor)
	local Merge = if script then require(script.Parent.Merge) else require("./Merge")
	Merge(G)
	-- Bingo do Quartel: bolas sorteadas no servidor, linhas, quatro cantos e cartela cheia
	local Bingo = if script then require(script.Parent.Bingo) else require("./Bingo")
	Bingo(G)
	-- Cofre do General: senha de luzes coloridas sorteada e guardada no servidor, pistas a cada tentativa
	local Safe = if script then require(script.Parent.Safe) else require("./Safe")
	Safe(G)
	-- Concurso de Aeromodelos: vento e sopro sorteados no servidor, metas do dia e recordes
	local Glide = if script then require(script.Parent.Glide) else require("./Glide")
	Glide(G)
	-- Grande Prêmio da Cavalaria: vencedor e ordem de chegada sorteados no servidor, com as chances à mostra
	local Derby = if script then require(script.Parent.Derby) else require("./Derby")
	Derby(G)
	-- Duelo Tático: a tropa do rival é sorteada no servidor com a preferência mostrada no painel
	local Duel = if script then require(script.Parent.Duel) else require("./Duel")
	Duel(G)
	-- Quebra-Cabeça do Cartógrafo: embaralhamento e movimentos conferidos no servidor
	local Puzzle = if script then require(script.Parent.Puzzle) else require("./Puzzle")
	Puzzle(G)
	-- Batalha Naval do Almirantado: frota inimiga escondida no servidor, tiros do rival sorteados aqui
	local Navy = if script then require(script.Parent.Navy) else require("./Navy")
	Navy(G)
	-- Bandeiras na Colina: quatro em linha contra 3 oficiais, jogada do rival calculada no servidor
	local Hill = if script then require(script.Parent.Hill) else require("./Hill")
	Hill(G)
	-- Enigma dos Brasões: sudoku de brasões gerado no servidor, com solução única e conferido lá
	local Sudoku = if script then require(script.Parent.Sudoku) else require("./Sudoku")
	Sudoku(G)
	-- Oleoduto do Reino: girar canos, quadro gerado no servidor sempre com solução
	local Pipe = if script then require(script.Parent.Pipe) else require("./Pipe")
	Pipe(G)
	-- Torres do Depósito: torre de Hanói com caixas de munição, cada movimento conferido no servidor
	local Crates = if script then require(script.Parent.Crates) else require("./Crates")
	Crates(G)
	-- Luzes da Árvore (Natal): acender a árvore de lâmpadas, mínimo de toques calculado no servidor
	local Lights = if script then require(script.Parent.Lights) else require("./Lights")
	Lights(G)
	-- Cerco das Fichas: Reversi 8×8 contra 3 oficiais, jogadas do rival calculadas no servidor
	local Reversi = if script then require(script.Parent.Reversi) else require("./Reversi")
	Reversi(G)
	-- Mosaico Secreto: nonograma de fotos aéreas, resposta guardada só no servidor
	local Mosaic = if script then require(script.Parent.Mosaic) else require("./Mosaic")
	Mosaic(G)
	-- Pátio Travado: deslize os veículos para tirar o jipe do comandante; manobras conferidas no servidor
	local Jam = if script then require(script.Parent.Jam) else require("./Jam")
	Jam(G)
	-- Damas do Quartel: damas 8×8 contra 3 oficiais, jogadas do rival calculadas no servidor
	local Damas = if script then require(script.Parent.Damas) else require("./Damas")
	Damas(G)
	-- Trenó de Natal: passa sobre a cidade a cada 10 minutos no Natal; janela conferida pelo relógio do servidor
	local Sleigh = if script then require(script.Parent.Sleigh) else require("./Sleigh")
	Sleigh(G)
	local Circuit = if script then require(script.Parent.Circuit) else require("./Circuit")
	Circuit(G)
	local Snowman = if script then require(script.Parent.Snowman) else require("./Snowman")
	Snowman(G)
	local Advent = if script then require(script.Parent.Advent) else require("./Advent")
	Advent(G)
	local Snowball = if script then require(script.Parent.Snowball) else require("./Snowball")
	Snowball(G)
	G.EvData = if script then require(script.Parent.EvData) else require("./EvData")
	local Relocate = if script then require(script.Parent.Relocate) else require("./Relocate")
	Relocate(G)
	local Friend = if script then require(script.Parent.Friend) else require("./Friend")
	Friend(G)
	local Dev = if script then require(script.Parent.Dev) else require("./Dev")
	Dev(G)
	-- movimento livre: segurar no mapa manda o exército, que acampa e pode mudar de destino
	local Field = if script then require(script.Parent.Field) else require("./Field")
	Field(G)
	-- Arsenal: equipamento do jogador (8 espaços, raridades, insígnias, forja, fusão e conjuntos)
	local Equipment = if script then require(script.Parent.Equipment) else require("./Equipment")
	Equipment(G)
	-- combate: fúria e habilidade ativa, cerco, feridos primeiro em campo aberto, vantagem de tropa e barras da marcha
	local Combat = if script then require(script.Parent.Combat) else require("./Combat")
	Combat(G)
	-- camada premium: comandantes exclusivos, nível da habilidade, Despertar, pacotes diários e Ordens de batalha
	local Premium = if script then require(script.Parent.Premium) else require("./Premium")
	Premium(G)
	-- interceptação: cruzar com uma ofensiva inimiga no caminho e lutar no campo aberto
	local Intercept = if script then require(script.Parent.Intercept) else require("./Intercept")
	Intercept(G)
	-- portões por nível do QG e bandeiras do MVP: fica por último para embrulhar as ações de todos
	local Gates = if script then require(script.Parent.Gates) else require("./Gates")
	Gates(G)
end
