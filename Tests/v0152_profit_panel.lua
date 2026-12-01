local N,test,eq,widget=...
test('0.15.2 Profit box: own frame on any profession window, Cost and Profit after AH',function()
 local price=N.Price
 -- Red Mageweave Bag: 5 Bolt of Mageweave, 2 Red Dye, 2 Heavy Silken Thread.
 local t={[4339]=2000,[2604]=50,[8343]=300,[5764]=20000}
 N.Price=function(_,id) return t[id] and {unit=t[id],at=N:Now(),stale=false} or nil end
 TradeSkillFrame=widget(); TradeSkillFrame:Show()
 local rows={[1]={'Bags','header'},[2]={'Red Mageweave Bag','medium'}}
 local reagents={{4339,5},{2604,2},{8343,2}}
 local sel=2
 GetTradeSkillSelectionIndex=function() return sel end
 GetTradeSkillInfo=function(i) local r=rows[i]; if r then return r[1],r[2] end end
 GetTradeSkillItemLink=function(i) if i==2 then return '|Hitem:5764::|h[Red Mageweave Bag]|h' end end
 GetTradeSkillNumMade=function() return 1,1 end
 GetTradeSkillNumReagents=function() return #reagents end
 GetTradeSkillReagentInfo=function(_,j) return 'x',nil,reagents[j][2] end
 GetTradeSkillReagentItemLink=function(_,j) return '|Hitem:'..reagents[j][1]..'::|h[x]|h' end
 N.db.settings.nativeProfit=true; N.tradeSkillOpen=true
 N:UpdateNativeDetail()
 local f=N.profitPanel
 assert(f.shown,'panel shown')
 -- cost 5*2000+2*50+2*300=10700 -> 1g 7s ; net 20000*.95=19000 ; profit 8300
 eq(f.cost.text,'Cost: |cffffffff1g 7s|r')
 eq(f.profit.text,'Profit after AH: |cffffffff83s 0c|r')
 eq(f.anchor[2],TradeSkillFrame)
 TradeSkillReagent3=widget(); TradeSkillReagent3:Show(); N:UpdateNativeDetail(); eq(f.anchor[2],TradeSkillReagent3); TradeSkillReagent3=nil; N:UpdateNativeDetail()
 -- Loss shows red with a minus.
 t[5764]=10000; N:UpdateNativeDetail()
 eq(f.profit.text,'Profit after AH: |cffff5050-12s 0c|r')
 -- No sale price, then a missing reagent price.
 t[5764]=nil; N:UpdateNativeDetail(); eq(f.profit.text,'Profit after AH: |cffaaaaaano Market price|r')
 t[2604]=nil; N:UpdateNativeDetail(); assert(f.cost.text:find('no price for',1,true),f.cost.text)
 -- Makes no item (Mana Well): cost still shows.
 rows[3]={'Mana Well','easy'}; sel=3; t[2604]=50
 N:UpdateNativeDetail(); assert(f.shown,'no-item shown'); eq(f.profit.text,'Profit after AH: |cffaaaaaamakes no item to sell|r'); assert(f.cost.text:find('Cost:',1,true))
 sel=2
 -- Header selected: hidden. Window closed: hidden.
 sel=1; N:UpdateNativeDetail(); assert(not f.shown,'header hides')
 sel=2; N:UpdateNativeDetail(); assert(f.shown)
 for _,fn in ipairs(N.handlers.TRADE_SKILL_CLOSE) do fn() end; assert(not f.shown,'closed hides')
 N.Price=price; N.tradeSkillOpen=nil; TradeSkillFrame=nil
 for _,k in ipairs({'GetTradeSkillSelectionIndex','GetTradeSkillInfo','GetTradeSkillItemLink','GetTradeSkillNumMade','GetTradeSkillNumReagents','GetTradeSkillReagentInfo','GetTradeSkillReagentItemLink'}) do _G[k]=nil end
end)
