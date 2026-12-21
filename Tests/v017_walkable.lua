-- 0.17: routes follow walkable ground (Gatherly's Forever terrain grid).
local N,test,eq,flush,timers=...
local function polylineBlocked(route)
 local z=N:WalkZone(route.map); local w,h=route.width,route.height; local bad=0
 for i,p in ipairs(route.points) do
  local pts={{p.x,p.y,true}}
  for _,v in ipairs(route.legs and route.legs[i] and route.legs[i].via or {}) do pts[#pts+1]={v.x,v.y} end
  local q=route.points[i%#route.points+1]; pts[#pts+1]={q.x,q.y,true}
  for k=1,#pts-1 do
   local a,b=pts[k],pts[k+1]; local len=math.sqrt(((b[1]-a[1])*w)^2+((b[2]-a[2])*h)^2)
   local steps=math.max(1,math.floor(len/2))
   for j=0,steps-1 do
    local t=(j+.5)/steps; local along=t*len
    if not ((a[3] and along<15) or (b[3] and len-along<15)) then
     if not N:WalkOpenCell(z,math.floor((a[1]+(b[1]-a[1])*t)*z.w),math.floor((a[2]+(b[2]-a[2])*t)*z.h)) then bad=bad+len/steps end
    end
   end
  end
 end
 return bad
end
test('0.17 Walkable: loops in mountain zones go around mountains and cliffs',function()
 local s=N.db.settings; local saved={s.kind,s.target,s.routeSelectionMode,s.terrainRouting}
 s.kind,s.target,s.routeSelectionMode='all','','all'
 for _,map in ipairs({1441,1442,1418}) do -- Thousand Needles, Stonetalon, Badlands
  N.terrainGraph=nil; N.walkCache=nil
  s.terrainRouting=false
  local plain=N:BuildZoneLoop(map,N:ZoneNodes(map),nil,nil,{minutes=20})
  s.terrainRouting=true; N.terrainGraph=nil
  local route=N:BuildZoneLoop(map,N:ZoneNodes(map),nil,nil,{minutes=20})
  assert(route.legs,'legs annotated')
  for _,l in ipairs(route.legs) do assert(l.kind~='unreachable','unreachable leg in '..map) end
  local before,after=polylineBlocked(plain),polylineBlocked(route)
  local len=0; for _,l in ipairs(route.legs) do len=len+l.length end
  assert(after<before/3,map..': blocked '..math.floor(before)..' -> '..math.floor(after))
  assert(after<len*.06,map..': '..math.floor(after)..' of '..math.floor(len)..' yards over blocked ground')
 end
 s.kind,s.target,s.routeSelectionMode,s.terrainRouting=saved[1],saved[2],saved[3],saved[4]
 N.terrainGraph=nil
end)
test('0.17 Walkable: unreachable spots (mesa tops, pockets) are left out; off with terrain routing off',function()
 local s=N.db.settings; local saved={s.kind,s.target,s.routeSelectionMode,s.terrainRouting}
 s.kind,s.target,s.routeSelectionMode='all','','all'
 local set=N:WalkUnreachable(1441); assert(set and next(set),'Thousand Needles has unreachable spots')
 local on=#N:ZoneNodes(1441); s.terrainRouting=false; local off=#N:ZoneNodes(1441)
 assert(on<off,'fewer stops with terrain on ('..on..' vs '..off..')')
 s.kind,s.target,s.routeSelectionMode,s.terrainRouting=saved[1],saved[2],saved[3],saved[4]
end)
test('0.17 Walkable: route options build across frames instead of freezing',function()
 local s=N.db.settings; local saved={s.kind,s.target,s.routeSelectionMode,s.terrainRouting}
 s.kind,s.target,s.routeSelectionMode,s.terrainRouting='all','','all',true
 local zone=N.RouteZone; N.RouteZone=function() return 1412,true,nil,.5,.5 end -- Mulgore: the slowest
 local clock=0; local dps=debugprofilestop; debugprofilestop=function() clock=clock+1; return clock end
 N.noRouteSlicing=false; N.terrainGraph=nil; N.walkCache=nil; N.routeOptions=nil
 for k in pairs(timers) do timers[k]=nil end
 local first=N:OpenRoutePlanner()
 eq(nil,first) -- not built in one frame
 local frames=0
 while #timers>0 and frames<100000 and not N.routeOptions do frames=frames+1; table.remove(timers,1)() end
 assert(N.routeOptions and #N.routeOptions>0,'options built after '..frames..' frames')
 assert(frames>3,'split over frames ('..frames..')')
 for k in pairs(timers) do timers[k]=nil end
 N.noRouteSlicing=true; debugprofilestop=dps; N.RouteZone=zone; N.routePlanToken=nil
 if N.routePreview then N.routePreview:Hide() end
 s.kind,s.target,s.routeSelectionMode,s.terrainRouting=saved[1],saved[2],saved[3],saved[4]
end)
