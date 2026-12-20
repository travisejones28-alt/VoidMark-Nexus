-- 0.16.11: Forever can open (and auto loot can close) the herb's loot window before
-- UNIT_SPELLCAST_SUCCEEDED. The pick must still count for the route summary, the
-- gathering stats, and learning the spot.
local N,test,eq=...
test('0.16.11 Gathering: loot before cast-succeeded (auto loot) counts for the route summary and learns the spot',function()
 local fire=function(e,...) for _,fn in ipairs(N.handlers[e] or {}) do fn(...) end end
 local n,link,info,src=GetNumLootItems,GetLootSlotLink,GetLootSlotInfo,GetLootSourceInfo
 GetNumLootItems=function() return 1 end
 GetLootSlotLink=function() return 'item:2447 [Peacebloom]' end
 GetLootSlotInfo=function() return 'icon','Peacebloom',2 end
 -- A Forever Peacebloom object ID Nexus doesn't list: still this gather.
 GetLootSourceInfo=function() return 'GameObject-0-1-1-1-999991-0000000001',2 end
 local pos=N.Position; N.Position=function() return 1411,.4,.4 end
 N.activeRoute={map=1411,width=5000,height=3000,points={{x=.4,y=.4}}}; N.db.routeHaul={at=N:Now(),items={}}
 N.db.nodes[1411]={}
 N:StartSession(); local total=N.session.total
 fire('UNIT_SPELLCAST_SENT','player','Peacebloom','forever-cast',2366)
 fire('LOOT_READY'); fire('LOOT_OPENED'); fire('LOOT_SLOT_CLEARED',1); fire('LOOT_CLOSED')
 fire('UNIT_SPELLCAST_SUCCEEDED','player','forever-cast',2366)
 eq(2,N.db.routeHaul.items[2447]); eq(total+2,N.session.total)
 local learned=0; for _ in pairs(N.db.nodes[1411]) do learned=learned+1 end; eq(1,learned)
 -- A later loot window (a corpse) is not added to the herb pick.
 GetLootSourceInfo=nil; fire('LOOT_OPENED'); fire('LOOT_SLOT_CLEARED',1); fire('LOOT_CLOSED')
 eq(2,N.db.routeHaul.items[2447])
 -- Normal order still works and counts once.
 GetLootSourceInfo=function() return 'GameObject-0-1-1-1-1618-0000000002',2 end
 fire('UNIT_SPELLCAST_SENT','player','Peacebloom','forever-cast-2',2366); fire('UNIT_SPELLCAST_SUCCEEDED','player','forever-cast-2',2366)
 fire('LOOT_READY'); fire('LOOT_OPENED'); fire('LOOT_SLOT_CLEARED',1); fire('LOOT_SLOT_CLEARED',1); fire('LOOT_CLOSED')
 eq(4,N.db.routeHaul.items[2447])
 N.activeRoute=nil; N.db.routeHaul=nil; N.Position=pos
 GetNumLootItems,GetLootSlotLink,GetLootSlotInfo,GetLootSourceInfo=n,link,info,src
end)
