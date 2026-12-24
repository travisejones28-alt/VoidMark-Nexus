local N,test,eq=...
test('0.18.2 Prices: the lowest AH price, not the history-blended fair price',function()
 local old={Auctionator,VoidMarkMarket,VoidMarkMarketDB,TSM_API}
 local s=N.db.settings; local first,saved=s.manualFirst,N.prices[7002]
 Auctionator,VoidMarkMarketDB,TSM_API=nil,nil,nil; s.market=true; s.manualFirst=false; N.prices[7002]=nil
 -- Was 10g for weeks, 5g at the scan a minute ago.
 for _,src in ipairs({'Local scan','Synced account','Live search'}) do
  VoidMarkMarket={db={},PriceObservation=function() return {floor=50000,fair=100000,at=N:Now()-60,source=src} end}
  local p=N:Price(7002); eq(p.unit,50000); assert(not p.stale); eq(N:BuyUnit(7002),50000)
 end
 -- Only a fair price known: still better than nothing.
 VoidMarkMarket.PriceObservation=function() return {fair=100000,at=N:Now()-60} end; eq(N:Price(7002).unit,100000)
 -- Market's saved table (Market's own lookup not available): same rule.
 VoidMarkMarket=nil; N.prices[7002]=nil
 VoidMarkMarketDB={schemaVersion=1,economies={[N.economy]={market={[7002]={fairValue=100000,lastSeen=N:Now()-60,latest={floor=50000,median=80000}}}}}}
 eq(N:Price(7002).unit,50000)
 Auctionator,VoidMarkMarket,VoidMarkMarketDB,TSM_API=old[1],old[2],old[3],old[4]; s.manualFirst=first; N.prices[7002]=saved
end)
test('0.18.2 Profit page: says when the sale price was seen and marks old ones',function()
 local old={Auctionator,VoidMarkMarket,VoidMarkMarketDB,TSM_API}; Auctionator,VoidMarkMarketDB,TSM_API=nil,nil,nil
 local me=N.character; local saved=me.professions; local s1,s2=N.prices[2840],N.prices[7001]
 me.professions={T={name='Test',skill=1,recipes={R={name='Zzz Widget',learned=true,output=7001,outputMin=1,outputMax=1,reagents={{id=2840,qty=1}}}}}}
 local quiet=setmetatable({},{__index=function() return function() end end})
 local u=setmetatable({character=N.characterID,profession='T',profView='recipes',search={GetText=function() return 'zzz' end,SetShown=function() end}},{__index=function(_,k) if k~='sourceFilter' then return quiet end end})
 local function look(age)
  N.prices[2840],N.prices[7001]=nil,nil
  VoidMarkMarket={db={},PriceObservation=function() return {floor=500,at=N:Now()-age,source='Local scan'} end}
  local text,tip
  for _,r in ipairs(N:RenderProfessions(u)) do if (r.text or ''):find('Zzz Widget',1,true) then text=r.text; local l={}; r.tip({AddLine=function(_,t) l[#l+1]=t end}); tip=table.concat(l,'\n') end end
  return text,tip
 end
 local ok,a,at=pcall(look,3600); local ok2,b,bt=pcall(look,2*86400)
 me.professions=saved; N.prices[2840],N.prices[7001]=s1,s2
 Auctionator,VoidMarkMarket,VoidMarkMarketDB,TSM_API=old[1],old[2],old[3],old[4]
 assert(ok,a); assert(ok2,b)
 assert(not a:find('old price',1,true),a); assert(at:find('lowest on the AH, seen 1h',1,true),at)
 assert(b:find('old price',1,true),b); assert(bt:find('seen 2d',1,true),bt)
end)
