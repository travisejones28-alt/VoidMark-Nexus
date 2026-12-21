local N,test,eq=...
local function setup(values)
 local old={Auctionator,VoidMarkMarket,VoidMarkMarketDB,TSM_API}
 Auctionator,VoidMarkMarket,VoidMarkMarketDB=nil,nil,nil
 -- Same contract as TSM 4.15: dot call, "i:ID" strings, nil when unknown, error on bad input.
 TSM_API={GetCustomPriceValue=function(src,item)
  assert(type(src)=='string' and type(item)=='string' and item:match('^i:%d+$'),'bad TSM call')
  local v=values[src]; return v and v[tonumber(item:sub(3))] or nil,'no value'
 end}
 return function() Auctionator,VoidMarkMarket,VoidMarkMarketDB,TSM_API=old[1],old[2],old[3],old[4] end
end
local function scan(price,age) VoidMarkMarket={db={},PriceObservation=function() return {floor=price,at=N:Now()-age,source='Local scan'} end} end
test('0.18.0 TSM: fills missing and 3+ day old prices only; own prices, the setting and errors are respected',function()
 local restore=setup({DBMinBuyout={[2840]=70},DBMarket={[2840]=90,[2841]=120}})
 local s=N.db.settings; local savedFirst=s.manualFirst; s.tsm=true; s.market=true; s.auctionator=true; s.manualFirst=false
 local s1,s2=N.prices[2840],N.prices[2841]; N.prices[2840],N.prices[2841]=nil,nil
 local p=N:Price(2840); eq(p.unit,70); eq(p.source,'TSM (lowest buyout)'); eq(p.at,nil); assert(p.stale)
 assert(N:PriceLabel(p):find('age unknown',1,true))
 eq(N:Price(2841).unit,120)
 eq(N:Price(999999),nil)
 eq(N.prices[2840],nil) -- never saved
 scan(55,2*86400); eq(N:Price(2840).unit,55)
 scan(55,4*86400); eq(N:Price(2840).unit,70)
 eq(N:Price(2842).unit,55) -- old scan kept when TSM has nothing
 s.tsm=false; eq(N:Price(2840).unit,55); s.tsm=true
 VoidMarkMarket=nil; N.prices[2840]={manual={unit=33,at=N:Now()-5*86400}}; eq(N:Price(2840).unit,33)
 N.prices[2840]=nil
 TSM_API.GetCustomPriceValue=function() error('boom') end; eq(N:Price(2840),nil)
 TSM_API={}; eq(N:Price(2840),nil)
 N.prices[2840],N.prices[2841]=s1,s2; s.manualFirst=savedFirst; restore()
end)
test('0.18.0 Profit page: usual price, daily sales, slow and overpriced marks; unchanged without TSM',function()
 local restore=setup({DBMinBuyout={[2840]=10,[7001]=500},DBMarket={[7001]=200},DBRegionSoldPerDay={[7001]=.4}})
 local s=N.db.settings; s.tsm=true
 local me=N.character; local saved=me.professions
 me.professions={T={name='Test',skill=1,recipes={R={name='Zzz Widget',learned=true,output=7001,outputMin=1,outputMax=1,reagents={{id=2840,qty=1}}}}}}
 local quiet=setmetatable({},{__index=function() return function() end end})
 local u=setmetatable({character=N.characterID,profession='T',profView='recipes',search={GetText=function() return 'zzz' end,SetShown=function() end}},{__index=function(_,k) if k~='sourceFilter' then return quiet end end})
 local function rows() return N:RenderProfessions(u) end
 local ok,out=pcall(rows)
 local lines={}
 if ok then for _,r in ipairs(out) do if (r.text or ''):find('Zzz Widget',1,true) then lines.text=r.text; r.tip({AddLine=function(_,t) lines[#lines+1]=t end}) end end end
 TSM_API=nil; local ok2,out2=pcall(rows)
 me.professions=saved; restore()
 assert(ok,out); assert(ok2,out2)
 assert(lines.text and lines.text:find('rarely sells',1,true) and lines.text:find('priced high',1,true),tostring(lines.text))
 local tip=table.concat(lines,'\n'); assert(tip:find('Usual price',1,true) and tip:find('about 0.4 a day',1,true),tip)
 for _,r in ipairs(out2) do assert(not (r.text or ''):find('rarely sells',1,true)) end
end)
test('0.18.0 Disenchant: green weapons 21-30 give Greater Magic Essence; armor and 31+ unchanged',function()
 for _,l in ipairs({21,25,26,30}) do eq(N:DEBaseline(2,l,2)[2].itemId,10939) end
 eq(N:DEBaseline(2,31,2)[2].itemId,11134); eq(N:DEBaseline(2,25,4)[2].itemId,10998); eq(N:DEBaseline(2,30,4)[2].itemId,11082)
end)
