-- Builds herb/ore loops in mountain zones with walkable ground on and off and measures
-- how much of each loop crosses blocked cells (lua5.1 Tests/run.lua TERRAIN).
local N=...
local zones={{1416,'Alterac'},{1418,'Badlands'},{1441,'Thousand Needles'},{1442,'Stonetalon'},{1411,'Durotar'},{1413,'Barrens'},{1417,'Arathi'},{1425,'Hinterlands'}}
local s=N.db.settings
local saved={s.kind,s.target,s.routeSelectionMode,s.terrainRouting,s.importedNodes,s.observedNodes}
s.target,s.routeSelectionMode,s.importedNodes,s.observedNodes='','all',true,false
local out={}
local function polyline(route)
 local pts={}
 for i,p in ipairs(route.points) do
  pts[#pts+1]={p.x,p.y,stop=true}
  local l=route.legs and route.legs[i]
  for _,v in ipairs(l and l.via or {}) do pts[#pts+1]={v.x,v.y} end
 end
 pts[#pts+1]={route.points[1].x,route.points[1].y,stop=true}
 return pts
end
-- Yards walked on blocked cells (skipping 12 yards at each stop) and legs that cross any.
local function blockedYards(map,route)
 local z=N:WalkZone(map); local w,h=route.width,route.height
 local pts=polyline(route); local bad,total,legsBad=0,0,0
 local legBad=false
 for i=1,#pts-1 do
  local a,b=pts[i],pts[i+1]
  local dx,dy=(b[1]-a[1])*w,(b[2]-a[2])*h; local len=math.sqrt(dx*dx+dy*dy)
  local steps=math.max(1,math.floor(len/2))
  for k=0,steps-1 do
   local t=(k+.5)/steps; local along=t*len
   local nearStop=(a.stop and along<12) or (b.stop and len-along<12)
   if not nearStop then
    local x,y=a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t
    if not N:WalkOpenCell(z,math.floor(x*z.w),math.floor(y*z.h)) then bad=bad+len/steps; legBad=true end
   end
  end
  total=total+len
  if b.stop then if legBad then legsBad=legsBad+1 end; legBad=false end
 end
 return bad,total,legsBad
end
for _,zz in ipairs(zones) do
 local map,name=zz[1],zz[2]
 for _,mode in ipairs({false,true}) do
  s.terrainRouting=mode; N.terrainGraph=nil; N.walkCache=nil
  s.kind='all'
  local nodes=N:ZoneNodes(map)
  local t0=os.clock()
  N.walkCache=nil
  local route=N:BuildZoneLoop(map,nodes,nil,nil,{minutes=20})
  local dt=os.clock()-t0
  s.terrainRouting=true; N.walkCache=nil
  local bad,total,legsBad=blockedYards(map,route)
  local unreach=0; for _,l in ipairs(route.legs or {}) do if l.kind=='unreachable' then unreach=unreach+1 end end
  out[#out+1]={map=map,mode=mode,route=route,bad=bad,total=total,legsBad=legsBad,unreach=unreach,
   line=string.format('%-16s terrain %-5s %3d stops  %5.0f yd  blocked %5.0f yd (%4.1f%%)  legs over blocked %2d  unreachable %d  %.2fs',
    name,tostring(mode),#route.points,total,bad,100*bad/math.max(1,total),legsBad,unreach,dt)}
 end
end
s.kind,s.target,s.routeSelectionMode,s.terrainRouting,s.importedNodes,s.observedNodes=saved[1],saved[2],saved[3],saved[4],saved[5],saved[6]
N.terrainGraph=nil;N.walkCache=nil
return out
