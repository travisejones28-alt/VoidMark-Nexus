-- 0.16.7: herb spots from GatherMate2_Data / GatherMateExtras (Forever), and removal of
-- Wowhead points that sit off the Forever map in Eastern Plaguelands and Redridge.
local N,test,eq=...
test('0.16.7 Herbs: GatherMate Forever herb spots added, off-map Wowhead spots removed',function()
 assert((N.extraGatherMateHerbSpots or 0)>=1400,'expected ~1500 added herb spots, got '..tostring(N.extraGatherMateHerbSpots))
 assert((N.movedGatherMateHerbSpots or 0)>=700,'expected ~790 off-map spots removed, got '..tostring(N.movedGatherMateHerbSpots))
 local function count(name,map)
  local n=0
  for id,kind in pairs(N.nodeTypes) do if kind.name==name then local l=N.spawns[id] and N.spawns[id][map]; n=n+(l and #l/2 or 0) end end
  return n
 end
 local function near(name,map,x,y,r)
  for id,kind in pairs(N.nodeTypes) do if kind.name==name then local l=N.spawns[id] and N.spawns[id][map] or {}
   for i=1,#l-1,2 do if (l[i]-x)^2+(l[i+1]-y)^2<r*r then return true end end end end
  return false
 end
 assert(count('Mountain Silversage',2482)>=150,'Mountain Silversage, Mount Hyjal')
 assert(count('Black Lotus',2482)>=60,'Black Lotus, Mount Hyjal')
 assert(count('Plaguebloom',1423)>=80,'Plaguebloom, Eastern Plaguelands')
 assert(count('Briarthorn',1433)>=40,'Briarthorn, Redridge')
 -- Off-map Wowhead Plaguebloom point in Eastern Plaguelands (GatherMateExtras ns.MOVED) is gone.
 assert(not near('Plaguebloom',1423,.1370,.6410,.001),'off-map Plaguebloom spot still present')
 for id,zones in pairs(N.spawns) do for map,l in pairs(zones) do
  assert(#l%2==0,'odd coord list '..id..'/'..map)
  for i=1,#l do assert(l[i]>=0 and l[i]<=1,'coord out of range '..id..'/'..map) end
 end end
end)
