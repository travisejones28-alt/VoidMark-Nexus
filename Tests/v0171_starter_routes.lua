-- 0.17.1: routes stay out of the races' starting areas; Quick is a real loop, not a tiny
-- cluster; starter zones aren't suggested once your skill is 75+.
local N,test,eq=...
test('0.17.1 Routes: no stops in starting areas, Quick fills half its time, no starter zones at 75+',function()
 local s=N.db.settings
 local saved={s.kind,s.target,s.routeSelectionMode,s.terrainRouting,s.routeMinutes}
 local profs,scan,pos,zone=N.character.professions,N.ScanProfessions,N.Position,N.RouteZone
 s.kind,s.target,s.routeSelectionMode,s.terrainRouting,s.routeMinutes='herb','','gold',true,15
 N.character.professions={[182]={name='Herbalism',skill=100,max=150}}; N.ScanProfessions=function() end
 N.Position=function() return 1411,.52,.43 end -- near Razor Hill
 N.RouteZone=function() return 1411,true,nil,.52,.43 end
 eq("Valley of Trials",N:StarterArea(1411,.44,.64)); eq(nil,N:StarterArea(1411,.52,.43))
 N.terrainGraph=nil
 local list=assert(N:RouteOptions(true))
 local quick
 for _,o in ipairs(list) do
  assert(not N.starterZones[o.map] or o.map==1411,'starter zone suggested: '..o.map)
  for _,p in ipairs(o.route.points) do assert(not N:StarterArea(o.route.map,p.x,p.y),o.label..' stop in a starting area') end
  if o.variant=='quick' then quick=o end
 end
 if quick then assert(quick.route.seconds>=8*60*.5,'Quick is a real loop') ; assert(not quick.recommended) end
 -- Standing in the Valley of Trials: its spots are fair game.
 N.Position=function() return 1411,.44,.64 end
 local inVot=0; for _,n in ipairs(N:ZoneNodes(1411)) do if N:StarterArea(1411,n.x,n.y)=='Valley of Trials' then inVot=inVot+1 end end
 assert(inVot>0,'Valley of Trials spots kept when you stand there')
 N.character.professions,N.ScanProfessions,N.Position,N.RouteZone=profs,scan,pos,zone
 s.kind,s.target,s.routeSelectionMode,s.terrainRouting,s.routeMinutes=saved[1],saved[2],saved[3],saved[4],saved[5]
 N.terrainGraph=nil
end)
