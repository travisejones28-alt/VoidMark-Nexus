local N,test,eq=...
test('0.15.12 Crates: header shows the last full AH scan, not the newest single price',function()
 local oldM,oldA=VoidMarkMarket,Auctionator; local now=time()
 Auctionator=nil; local oldP=N.prices; N.prices={}
 N.db.settings.market=true; N.db.settings.auctionator=true
 -- Scan 5 minutes ago; one crate item searched just now.
 VoidMarkMarket={db={},NewestFullScanAt=function() return now-300 end,
  PriceObservation=function(_,id) if id==765 then return {floor=35,at=now} end; if id==248682 then return {floor=720,at=now-300} end end}
 N:Show('Crates'); N:Render(); N:RenderCrates(N.ui)
 local t=N.ui.crateInfo:GetText()
 assert(t:find('AH scan 5m ago (some from searches since)',1,true),t)
 -- Nothing newer than the scan: plain scan age.
 VoidMarkMarket.PriceObservation=function(_,id) if id==765 then return {floor=35,at=now-300} end end
 N:RenderCrates(N.ui); t=N.ui.crateInfo:GetText()
 assert(t:find('AH scan 5m ago;',1,true),t)
 -- Market has no scan time; Auctionator's own record is used.
 VoidMarkMarket.NewestFullScanAt=function() return nil end
 Auctionator={SavedState={TimeOfLastReplicateScan=now-600}}
 N:RenderCrates(N.ui); t=N.ui.crateInfo:GetText()
 assert(t:find('AH scan 10m ago',1,true),t)
 -- No scan time anywhere: say what the age really is.
 Auctionator=nil
 N:RenderCrates(N.ui); t=N.ui.crateInfo:GetText()
 assert(t:find('Newest price seen 5m ago',1,true),t)
 VoidMarkMarket,Auctionator,N.prices=oldM,oldA,oldP
end)
