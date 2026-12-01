local N,test,eq,widget=...
test('0.15.9 Prices: Auctionator is used too and the newest of Market and Auctionator wins',function()
 local oldA,oldM,oldDB=Auctionator,VoidMarkMarket,VoidMarkMarketDB
 VoidMarkMarketDB=nil
 local day0=N:Now()-400*86400-3600 -- "today" started an hour ago
 local apiP,apiAge={[2840]=60},{[2840]=0}
 Auctionator={Constants={SCAN_DAY_0=day0},API={v1={GetAuctionPriceByItemID=function(_,id) return apiP[id] end,GetAuctionAgeByItemID=function(_,id) return apiAge[id] end}}}
 N.db.settings.auctionator=true;N.db.settings.market=true;N.prices[2840]=nil
 -- Only Auctionator knows it: its price, marked as today.
 VoidMarkMarket=nil
 local p=N:Price(2840);assert(p and p.unit==60 and p.source=='Auctionator (today)' and not p.stale,tostring(p and p.source))
 -- Market saw it later today: Market wins.
 VoidMarkMarket={db={},PriceObservation=function() return {floor=55,at=N:Now()-60,source='Local scan'} end}
 p=N:Price(2840);eq(p.unit,55);eq(p.source,'VoidMark Market')
 -- Market's price is 3 days old, Auctionator's from today: Auctionator wins.
 VoidMarkMarket.PriceObservation=function() return {floor=40,at=N:Now()-3*86400,source='Local scan'} end
 N.prices[2840]=nil;p=N:Price(2840);eq(p.unit,60)
 -- Auctionator off: Market only.
 N.db.settings.auctionator=false;N.prices[2840]=nil;p=N:Price(2840);eq(p.unit,40)
 N.db.settings.auctionator=true;N.prices[2840]=nil
 Auctionator,VoidMarkMarket,VoidMarkMarketDB=oldA,oldM,oldDB
end)
