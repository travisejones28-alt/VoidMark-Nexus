-- Prints the zones skill-up routes rank first at each skill (lua5.1 Tests/run.lua SIM).
local N=...
local names={[1411]='Durotar',[1412]='Mulgore',[1413]='Barrens',[1416]='Alterac',[1417]='Arathi',[1418]='Badlands',[1419]='Blasted Lands',
 [1420]='Tirisfal',[1421]='Silverpine',[1422]='W Plaguelands',[1423]='E Plaguelands',[1424]='Hillsbrad',[1425]='Hinterlands',[1426]='Dun Morogh',
 [1427]='Searing Gorge',[1428]='Burning Steppes',[1429]='Elwynn',[1430]='Deadwind',[1431]='Duskwood',[1432]='Loch Modan',[1433]='Redridge',
 [1434]='Stranglethorn',[1435]='Swamp of Sorrows',[1436]='Westfall',[1437]='Wetlands',[1438]='Teldrassil',[1439]='Darkshore',[1440]='Ashenvale',
 [1441]='Thousand Needles',[1442]='Stonetalon',[1443]='Desolace',[1444]='Feralas',[1445]='Dustwallow',[1446]='Tanaris',[1447]='Azshara',
 [1448]='Felwood',[1449]="Un'Goro",[1450]='Moonglade',[1451]='Silithus',[1452]='Winterspring',[2482]='Mount Hyjal',[2521]='Zone 2521',[2548]='Riverglades'}
local starter={[1411]=1,[1412]=1,[1420]=1,[1426]=1,[1429]=1,[1438]=1,[2521]=1}
N.zoneSimNames=names
local s=N.db.settings
local old={s.routeSelectionMode,s.kind,s.target,s.importedNodes,s.observedNodes}
s.routeSelectionMode,s.target,s.importedNodes,s.observedNodes='skillup','',true,false
local profs=N.character.professions; local scan=N.ScanProfessions; N.ScanProfessions=function() end
local results={}
for _,kind in ipairs({'herb','ore'}) do
 s.kind=kind
 for skill=1,300,(SIM_STEP or 15) do
  local max=skill<75 and 75 or skill<150 and 150 or skill<225 and 225 or 300
  N.character.professions={[kind=='herb' and 182 or 186]={name=kind=='herb' and 'Herbalism' or 'Mining',skill=skill,max=max}}
  local top=N:BestZones(3); local row={}
  for _,z in ipairs(top) do row[#row+1]=(names[z.map] or z.map)..(starter[z.map] and '*' or '') end
  results[#results+1]={kind=kind,skill=skill,top=top,line=kind..' '..skill..': '..table.concat(row,', ')}
 end
end
N.character.professions=profs; N.ScanProfessions=scan
s.routeSelectionMode,s.kind,s.target,s.importedNodes,s.observedNodes=old[1],old[2],old[3],old[4],old[5]
N.zoneSimStarter=starter
return results
