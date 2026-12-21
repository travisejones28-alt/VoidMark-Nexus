-- 0.16.13: skill-up routes use Forever's cutoffs, rank by skill-ups, and keep you out of
-- starter zones once their herbs/ore stop paying (and never send you to the other faction's).
local N,test,eq=...
test('0.16.13 Skill-up zones: no starter zones past their herbs/ore, never the other faction\'s',function()
 local results=assert(loadfile(N.testRoot..'/Tests/sim_skillup_zones.lua'))(N)
 local starter=N.zoneSimStarter
 local alliance={[1426]=true,[1429]=true,[1438]=true}
 for _,r in ipairs(results) do
  assert(#r.top>0,'no zone at '..r.line)
  for _,z in ipairs(r.top) do
   assert(not alliance[z.map],'Horde sent to Alliance start zone: '..r.line)
   if r.skill>=76 then assert(not starter[z.map],'starter zone at '..r.line) end
  end
 end
end)
