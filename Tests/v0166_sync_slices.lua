-- 0.16.6: sync data with many alts is built and read a slice per frame
-- (no "script ran too long"), and kept until something changes.
local N,test,eq,flush,timers=...
test('0.16.6 sync: big data is encoded/decoded across frames, reused until it changes',function()
 local saved={}
 for id,c in pairs(N.db.characters) do saved[id]=c end
 local now=N:Now()
 -- 12 alts, each with a big profession list
 for a=1,12 do
  local recipes={}
  for r=1,400 do recipes['r'..r]={name='Recipe '..r,learned=true,reagents={{id=r,qty=2},{id=r+1,qty=1}},at=now} end
  local bags={};for i=1,300 do bags[1000+i]=i end
  N.db.characters[N.db.account..'/TestRealm/Alt'..a]={name='Alt'..a,realm='TestRealm',faction='Horde',at=now,
   bags=bags,bank={},professions={tailoring={name='Tailoring',skill=300,max=300,at=now,recipes=recipes}}}
 end
 local direct=N:SyncSections()
 -- sliced build: first slice now, the rest on later frames
 N.syncSections=nil;N.syncDirty=false;N.syncBuilding=false
 local got;local steps=0
 for k in pairs(timers) do timers[k]=nil end
 N:WithSyncSections(function(s) got=s end)
 assert(not got,'big build finished in one frame')
 while #timers>0 and steps<10000 do steps=steps+1;table.remove(timers,1)() end
 assert(got,'sliced build never finished');assert(steps>5,'build was not split up ('..steps..' frames)')
 eq(got.alts.hash,direct.alts.hash);eq(got.prof.hash,direct.prof.hash)
 -- reused while nothing changed
 local again;N:WithSyncSections(function(s) again=s end)
 assert(again==got and #timers==0,'unchanged data rebuilt')
 -- a change (bags, mail, professions) marks it for rebuild
 N:SyncSoon();for k in pairs(timers) do timers[k]=nil end
 local fresh;N:WithSyncSections(function(s) fresh=s end)
 assert(not fresh and #timers>0,'changed data not rebuilt')
 while #timers>0 do table.remove(timers,1)() end
 assert(fresh and fresh~=got,'rebuild did not deliver')
 -- several hellos during one build share it
 N.syncDirty=true;local calls=0
 N:WithSyncSections(function() calls=calls+1 end);N:WithSyncSections(function() calls=calls+1 end)
 while #timers>0 do table.remove(timers,1)() end
 eq(calls,2)
 -- reading the big alts section is split up too, and gives the same data
 local decoded;local dsteps=0
 N:RunSliced(function() return N:Decode(direct.alts.raw) end,function(ok,data) assert(ok,data);decoded=data end)
 assert(not decoded,'big decode finished in one frame')
 while #timers>0 do dsteps=dsteps+1;table.remove(timers,1)() end
 assert(decoded and #decoded==#N:Decode(direct.alts.raw),'sliced decode differs')
 -- errors come back instead of breaking the frame
 local err;N:RunSliced(function() return N:Decode('bad') end,function(ok,e) if not ok then err=e end end)
 assert(err,'decode error lost')
 -- outside a sliced job nothing pauses
 assert(N:Decode(direct.alts.raw),'plain decode')
 for id in pairs(N.db.characters) do if not saved[id] then N.db.characters[id]=nil end end
 N.syncSections=nil;N.syncDirty=false
end)
