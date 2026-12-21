-- 0.16.12: Wilted Peacebloom / Stunted Silverleaf count as Peacebloom / Silverleaf.
local N,test,eq=...
test('0.16.12 Gathering: Wilted Peacebloom and Stunted Silverleaf are learned as their herb',function()
 local fire=function(e,...) for _,fn in ipairs(N.handlers[e] or {}) do fn(...) end end
 local pos=N.Position; N.Position=function() return 1411,.31,.62 end
 for target,herb in pairs({['Wilted Peacebloom']='Peacebloom',['Stunted Silverleaf']='Silverleaf'}) do
  N.db.nodes[1411]={}
  fire('UNIT_SPELLCAST_SENT','player',target,'variant-'..herb,2366)
  eq(herb,N.nodeTypes[N.gatherCast.object].name)
  fire('UNIT_SPELLCAST_SUCCEEDED','player','variant-'..herb,2366)
  local learned; for _,p in pairs(N.db.nodes[1411]) do learned=p.object end
  eq(herb,N.nodeTypes[learned].name)
 end
 N.Position=pos
end)
