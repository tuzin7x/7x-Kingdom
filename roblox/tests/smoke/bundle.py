# junta o mock, os módulos (cada um como função com o próprio `script`) e o teste num único arquivo Luau
import os, sys
here = os.path.dirname(os.path.abspath(__file__))
src = os.path.join(here, '..', '..', 'src')
mods = {
  'Shared/Data': 'shared/Data.luau', 'Shared/Util': 'shared/Util.luau', 'Shared/Mascots': 'shared/Mascots.luau', 'Shared/Ops': 'shared/Ops.luau', 'Shared/Visit': 'shared/Visit.luau', 'Shared/Hub': 'shared/Hub.luau', 'Shared/Mines': 'shared/Mines.luau', 'Shared/Herald': 'shared/Herald.luau', 'Shared/AllyGift': 'shared/AllyGift.luau', 'Shared/Atw': 'shared/Atw.luau', 'Shared/Guard': 'shared/Guard.luau', 'Shared/Bonds': 'shared/Bonds.luau', 'Shared/Chron': 'shared/Chron.luau', 'Shared/Featured': 'shared/Featured.luau', 'Shared/GemMine': 'shared/GemMine.luau', 'Shared/MapGen': 'shared/MapGen.luau', 'Shared/Codes': 'shared/Codes.luau', 'Shared/Assist': 'shared/Assist.luau', 'Shared/Badges': 'shared/Badges.luau', 'Shared/Air': 'shared/Air.luau', 'Shared/Forms': 'shared/Forms.luau', 'Shared/Titles': 'shared/Titles.luau', 'Shared/Radar': 'shared/Radar.luau', 'Shared/Reinf': 'shared/Reinf.luau', 'Shared/Flags': 'shared/Flags.luau', 'Shared/Treasure': 'shared/Treasure.luau', 'Shared/NationWar': 'shared/NationWar.luau', 'Shared/Forge': 'shared/Forge.luau', 'Shared/Monument': 'shared/Monument.luau', 'Shared/Fund': 'shared/Fund.luau', 'Shared/Ranks': 'shared/Ranks.luau', 'Shared/Flak': 'shared/Flak.luau', 'Shared/Armory': 'shared/Armory.luau', 'Shared/Workshop': 'shared/Workshop.luau', 'Shared/SeaData': 'shared/SeaData.luau', 'Shared/Sea': 'shared/Sea.luau', 'Shared/EvData': 'shared/EvData.luau', 'Shared/Rain': 'shared/Rain.luau', 'Shared/Festival': 'shared/Festival.luau', 'Shared/Zeppelin': 'shared/Zeppelin.luau', 'Shared/Pigeon': 'shared/Pigeon.luau', 'Shared/Maze': 'shared/Maze.luau', 'Shared/NewYear': 'shared/NewYear.luau', 'Shared/Album': 'shared/Album.luau', 'Shared/Truce': 'shared/Truce.luau', 'Shared/Fishing': 'shared/Fishing.luau', 'Shared/Rally': 'shared/Rally.luau', 'Shared/Garden': 'shared/Garden.luau', 'Shared/Memo': 'shared/Memo.luau', 'Shared/Spy': 'shared/Spy.luau', 'Shared/Lift': 'shared/Lift.luau', 'Shared/Lab': 'shared/Lab.luau', 'Shared/Merge': 'shared/Merge.luau', 'Shared/Bingo': 'shared/Bingo.luau', 'Shared/Safe': 'shared/Safe.luau', 'Shared/Glide': 'shared/Glide.luau', 'Shared/Derby': 'shared/Derby.luau', 'Shared/Duel': 'shared/Duel.luau', 'Shared/Puzzle': 'shared/Puzzle.luau', 'Shared/Navy': 'shared/Navy.luau', 'Shared/Hill': 'shared/Hill.luau', 'Shared/Sudoku': 'shared/Sudoku.luau', 'Shared/Pipe': 'shared/Pipe.luau', 'Shared/Crates': 'shared/Crates.luau', 'Shared/Lights': 'shared/Lights.luau', 'Shared/Reversi': 'shared/Reversi.luau', 'Shared/Dev': 'shared/Dev.luau', 'Shared/Nation': 'shared/Nation.luau', 'Shared/ModelIds': 'shared/ModelIds.luau', 'Shared/ImageIds': 'shared/ImageIds.luau', 'Shared/Systems': 'shared/Systems.luau', 'Shared/Game': 'shared/Game.luau', 'Shared/Products': 'shared/Products.luau',
  'Client/Net': 'client/Net.luau', 'Client/Lang': 'client/Lang.luau', 'Client/Perf': 'client/Perf.luau', 'Client/Flag': 'client/Flag.luau', 'Client/Models3D': 'client/Models3D.luau', 'Client/Siege': 'client/Siege.luau', 'Client/UI/Kit': 'client/UI/Kit.luau', 'Client/UI/Fx': 'client/UI/Fx.luau', 'Client/UI/Loading': 'client/UI/Loading.luau', 'Client/UI/Portrait': 'client/UI/Portrait.luau',
  'Client/Cam': 'client/Cam.luau', 'Client/Anim': 'client/Anim.luau', 'Client/CityLife': 'client/CityLife.luau', 'Client/Battlefield': 'client/Battlefield.luau', 'Client/Siren': 'client/Siren.luau', 'Client/Activity': 'client/Activity.luau', 'Client/CityScene': 'client/CityScene.luau', 'Client/CityBuild': 'client/CityBuild.luau', 'Client/Sfx': 'client/Sfx.luau', 'Client/Build3D': 'client/Build3D.luau', 'Client/Figure': 'client/Figure.luau', 'Client/Units': 'client/Units.luau', 'Client/Decor': 'client/Decor.luau', 'Client/Sky': 'client/Sky.luau', 'Client/Weather': 'client/Weather.luau', 'Client/Pets': 'client/Pets.luau', 'Client/Heli': 'client/Heli.luau', 'Client/City': 'client/City.luau', 'Client/WorldDecor': 'client/WorldDecor.luau', 'Client/WorldGround': 'client/WorldGround.luau', 'Client/AirFx': 'client/AirFx.luau', 'Client/WorldDig': 'client/WorldDig.luau', 'Client/Fireworks': 'client/Fireworks.luau', 'Client/WorldEvents': 'client/WorldEvents.luau', 'Client/CityFest': 'client/CityFest.luau', 'Client/Pigeon': 'client/Pigeon.luau', 'Client/NewYearSky': 'client/NewYearSky.luau', 'Client/TrucePitch': 'client/TrucePitch.luau', 'Client/XmasDecor': 'client/XmasDecor.luau', 'Client/FishPier': 'client/FishPier.luau', 'Client/RallyTrack': 'client/RallyTrack.luau', 'Client/Garden3D': 'client/Garden3D.luau', 'Client/MemoTent': 'client/MemoTent.luau', 'Client/SpyKiosk': 'client/SpyKiosk.luau', 'Client/LiftPlanes': 'client/LiftPlanes.luau', 'Client/LabHouse': 'client/LabHouse.luau', 'Client/MergeFactory': 'client/MergeFactory.luau', 'Client/BingoTent': 'client/BingoTent.luau', 'Client/VaultBank': 'client/VaultBank.luau', 'Client/GlideField': 'client/GlideField.luau', 'Client/DerbyTrack': 'client/DerbyTrack.luau', 'Client/WarRoom': 'client/WarRoom.luau', 'Client/NavyPond': 'client/NavyPond.luau', 'Client/HillBoard': 'client/HillBoard.luau', 'Client/HeraldHall': 'client/HeraldHall.luau', 'Client/PipeWorks': 'client/PipeWorks.luau', 'Client/CrateYard': 'client/CrateYard.luau', 'Client/XmasTree': 'client/XmasTree.luau', 'Client/ReversiHall': 'client/ReversiHall.luau', 'Client/World': 'client/World.luau', 'Client/Range': 'client/Range.luau', 'Client/Flak': 'client/Flak.luau', 'Client/Vehicles': 'client/Vehicles.luau', 'Client/Sea': 'client/Sea.luau', 'Client/Main': 'client/Main.client.luau',
  'Client/UI/Panels': 'client/UI/Panels.luau', 'Client/UI/Missions': 'client/UI/Missions.luau', 'Client/UI/Ally': 'client/UI/Ally.luau', 'Client/UI/Chat': 'client/UI/Chat.luau', 'Client/UI/Atw': 'client/UI/Atw.luau', 'Client/UI/Guard': 'client/UI/Guard.luau', 'Client/UI/Bonds': 'client/UI/Bonds.luau', 'Client/UI/Chron': 'client/UI/Chron.luau', 'Client/UI/Featured': 'client/UI/Featured.luau', 'Client/UI/Codes': 'client/UI/Codes.luau', 'Client/UI/Social': 'client/UI/Social.luau', 'Client/UI/Air': 'client/UI/Air.luau', 'Client/UI/Forms': 'client/UI/Forms.luau', 'Client/UI/Titles': 'client/UI/Titles.luau', 'Client/UI/Reinf': 'client/UI/Reinf.luau', 'Client/UI/Flags': 'client/UI/Flags.luau', 'Client/UI/Treasure': 'client/UI/Treasure.luau', 'Client/UI/NationWar': 'client/UI/NationWar.luau', 'Client/UI/Forge': 'client/UI/Forge.luau', 'Client/UI/Monument': 'client/UI/Monument.luau', 'Client/UI/Antiair': 'client/UI/Antiair.luau', 'Client/UI/Workshop': 'client/UI/Workshop.luau', 'Client/UI/SeaHunt': 'client/UI/SeaHunt.luau', 'Client/UI/Specials': 'client/UI/Specials.luau', 'Client/UI/SupplyRain': 'client/UI/SupplyRain.luau', 'Client/UI/Fest': 'client/UI/Fest.luau', 'Client/UI/Airship': 'client/UI/Airship.luau', 'Client/UI/PigeonMail': 'client/UI/PigeonMail.luau', 'Client/UI/Maze': 'client/UI/Maze.luau', 'Client/UI/NewYear': 'client/UI/NewYear.luau', 'Client/UI/Album': 'client/UI/Album.luau', 'Client/UI/Truce': 'client/UI/Truce.luau', 'Client/UI/Fishing': 'client/UI/Fishing.luau', 'Client/UI/Rally': 'client/UI/Rally.luau', 'Client/UI/Garden': 'client/UI/Garden.luau', 'Client/UI/Memo': 'client/UI/Memo.luau', 'Client/UI/Spy': 'client/UI/Spy.luau', 'Client/UI/Lift': 'client/UI/Lift.luau', 'Client/UI/Lab': 'client/UI/Lab.luau', 'Client/UI/Merge': 'client/UI/Merge.luau', 'Client/UI/Bingo': 'client/UI/Bingo.luau', 'Client/UI/Safe': 'client/UI/Safe.luau', 'Client/UI/Glide': 'client/UI/Glide.luau', 'Client/UI/Derby': 'client/UI/Derby.luau', 'Client/UI/Duel': 'client/UI/Duel.luau', 'Client/UI/Puzzle': 'client/UI/Puzzle.luau', 'Client/UI/Navy': 'client/UI/Navy.luau', 'Client/UI/Hill': 'client/UI/Hill.luau', 'Client/UI/Sudoku': 'client/UI/Sudoku.luau', 'Client/UI/Pipe': 'client/UI/Pipe.luau', 'Client/UI/Crates': 'client/UI/Crates.luau', 'Client/UI/Lights': 'client/UI/Lights.luau', 'Client/UI/Reversi': 'client/UI/Reversi.luau', 'Client/UI/Shop': 'client/UI/Shop.luau', 'Client/UI/Overview': 'client/UI/Overview.luau', 'Client/UI/Hud': 'client/UI/Hud.luau', 'Client/UI/Guide': 'client/UI/Guide.luau',
}
# dicionários de idioma (inglês e espanhol, quantos houver)
import glob as _glob
for _f in sorted(_glob.glob(os.path.join(src, 'client', 'Locale', '*.luau'))):
    _n = os.path.basename(_f)[:-5]
    mods['Client/Locale/' + _n] = 'client/Locale/' + _n + '.luau'
# modelos caprichados do mapa-múndi
mods['Client/WorldArt'] = 'client/WorldArt.luau'
# peças de castelo (QG, muralha, Fortes e Capital)
mods['Client/Castle'] = 'client/Castle.luau'
out = [open(os.path.join(here, 'mock.luau')).read()]
out.append('''
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local roots = { Shared = RS:WaitForChild("Shared"), Client = SPS:WaitForChild("Client") }
local loaders, cache = {}, {}
local function mkScript(path)
	local parts = string.split(path, "/")
	local parent = roots[parts[1]]
	for i = 2, #parts - 1 do parent = parent:WaitForChild(parts[i]) end
	local m = Instance.new("ModuleScript")
	m.Name = parts[#parts]
	m.Parent = parent
	m:SetAttribute("__mod", path)
	return m
end
local function require(m)
	local key = m:GetAttribute("__mod")
	assert(key, "require de algo que não é módulo: " .. tostring(m))
	if cache[key] == nil then cache[key] = loaders[key]() end
	return cache[key]
end
local scripts = {}
''')
for k in mods: out.append(f'scripts["{k}"] = mkScript("{k}")\n')
for k, f in mods.items():
    body = open(os.path.join(src, f)).read()
    out.append(f'loaders["{k}"] = function()\nlocal script = scripts["{k}"]\n{body}\nend\n')
out.append(open(os.path.join(here, 'server.luau')).read())
out.append(open(os.path.join(here, sys.argv[2] if len(sys.argv) > 2 else 'test.luau')).read())
open(sys.argv[1], 'w').write(''.join(out))
