local N,test,eq=...
local function fire(ev,...) for _,fn in ipairs(N.handlers[ev] or {}) do fn(...) end end
test('0.16.0 Writs: names, cheapest rep first, craft vs buy, customer and waypoint data',function()
 eq(N:WritItemName("Craftsman's Writ: Blue Overalls"),'Blue Overalls')
 eq(N:WritItemName("Craftsman's Writ - Dense Weightstone"),'Dense Weightstone')
 eq(N:WritItemName('Blue Overalls'),nil)
 assert(N.WRITS_KNOWN['crafted solid shot'].qty==200)
 local old,oldA=VoidMarkMarket,Auctionator; Auctionator=nil
 local now=time(); N.writNameCache=nil
 local names={[90001]="Craftsman's Writ: Blue Overalls",[6263]='Blue Overalls',
  [90002]="Craftsman's Writ: Shadow Oil",[3824]='Shadow Oil',[90003]="Craftsman's Writ: Gordok Ogre Suit"}
 local prices={[90001]=500,[6263]=1500,[90002]=200,[3824]=100000,[90003]=50}
 local market={}; for id,n in pairs(names) do market[id]={itemID=id,name=n} end
 VoidMarkMarket={db={market=market},NewestFullScanAt=function() return now-300 end,
  PriceObservation=function(_,id) local f=prices[id]; if f then return {floor=f,at=now-300} end end}
 local plans=N:WritPlans()
 local by={}; for _,p in ipairs(plans) do by[p.item]=p end
 local bo=by['Blue Overalls']
 eq(bo.tier,'Journeyman'); eq(bo.rep,175); eq(bo.total,2000); eq(bo.npc,'Alyce'); eq(bo.zone,'Arathi Highlands')
 eq(bo.map,1417); assert(math.abs(bo.x-.34)<1e-9 and math.abs(bo.y-.232)<1e-9)
 local so=by['Shadow Oil']; eq(so.total,100200); eq(so.rep,225)
 eq(plans[1].item,'Blue Overalls')                     -- cheapest per rep among writs on the AH
 local go=by['Gordok Ogre Suit']; assert(go.onAH and go.rep==nil and go.tier==nil,'unknown writ found from Market names')
 -- A known recipe that's cheaper than buying wins.
 local c=N.db.characters[N.characterID]; local profs=c.professions
 c.professions={[197]={name='Alchemy',skill=200,recipes={x={name='Shadow Oil',learned=true,output=3824,reagents={{id=6263,qty=2}}}}}}
 N.writNameCache=nil; plans=N:WritPlans(); for _,p in ipairs(plans) do by[p.item]=p end
 eq(by['Shadow Oil'].how,'craft'); eq(by['Shadow Oil'].craft,3000); eq(by['Shadow Oil'].total,3200)
 c.professions=profs
 -- Render: rows, footer, click without AH points at the customer.
 N:Show('Crates'); N.ui.crateWrits=true; N:Render()
 local rows=N:RenderWrits(N.ui)
 assert(rows[1].text:find("Craftsman's Writ: Blue Overalls",1,true),rows[1].text)
 assert(rows[2].text:find('Alyce, Arathi Highlands 34.0, 23.2',1,true),rows[2].text)
 local pointed; local oldP=N.PointToSource; N.PointToSource=function(_,name,src) pointed={name,src} end
 rows[1].click(); eq(pointed[1],'Alyce'); eq(pointed[2].map,1417)
 N.PointToSource=oldP
 -- Turn-in teaches customer, place, rep and marks it done today.
 GetTitleText=function() return "Craftsman's Writ: Gordok Ogre Suit" end
 UnitName=function(u) if u=='npc' then return 'Knot Thimblejack' end return 'Priest' end
 C_Map.GetMapInfo=function() return {name='Feralas'} end
 fire('QUEST_COMPLETE'); fire('QUEST_TURNED_IN',99001)
 fire('CHAT_MSG_COMBAT_FACTION_CHANGE','Reputation with Durotar Supply and Logistics increased by 300.')
 local l=N.db.writs.learned['gordok ogre suit']
 eq(l.npc,'Knot Thimblejack'); eq(l.rep,300); eq(l.tier,'Artisan'); eq(l.zone,'Feralas'); eq(l.map,1411)
 N.writNameCache=nil; plans=N:WritPlans(); for _,p in ipairs(plans) do by[p.item]=p end
 assert(by['Gordok Ogre Suit'].done and by['Gordok Ogre Suit'].rep==300)
 UnitName=function() return 'Priest' end; GetTitleText=nil; C_Map.GetMapInfo=nil
 N.ui.crateWrits=false; N.db.writs=nil
 VoidMarkMarket,Auctionator=old,oldA
end)
test('0.16.1 Writs: Market items saved as "Item 264132" get names from the game and the writ is priced',function()
 local old,oldA,oldC=VoidMarkMarket,Auctionator,C_Item; Auctionator=nil
 local now=time(); N.writNameCache=nil; N.db.writs=nil
 local real={[264132]="Craftsman's Writ: Lifelike Mechanical Toad",[4401]='Lifelike Mechanical Toad'}
 local cached,asked={}, {}
 C_Item={IsItemDataCachedByID=function(id) return cached[id]==true end,
  GetItemNameByID=function(id) if cached[id] then return real[id] end; error('uncached item read') end,
  RequestLoadItemDataByID=function(id) asked[#asked+1]=id end}
 local prices={[264132]=50,[4401]=159994}
 VoidMarkMarket={db={market={[264132]={itemID=264132,itemSuffix=0,name='Item 264132'},[4401]={itemID=4401,itemSuffix=0,name='Item 4401'}},itemNames={}},
  NewestFullScanAt=function() return now-60 end,
  PriceObservation=function(_,id) local f=prices[id]; if f then return {floor=f,at=now-60} end end}
 local function find() N.writNameCache=nil; for _,p in ipairs((N:WritPlans())) do if p.item=='Lifelike Mechanical Toad' then return p end end end
 eq(find(),nil)                                          -- no names yet: not found (the old bug)
 N:Show('Crates'); N.ui.crateWrits=true; N.ui.frame:Show()
 N:WritNameTick()
 assert(asked[1]==264132,'Forever writ asked for first: '..tostring(asked[1]))
 assert(#asked==2)
 -- The server answers.
 cached[264132]=true; cached[4401]=true
 for _,fn in ipairs(N.handlers.GET_ITEM_INFO_RECEIVED) do fn(264132,true); fn(4401,true) end
 eq(N.db.itemNames[264132],"Craftsman's Writ: Lifelike Mechanical Toad")
 local p=find(); assert(p,'writ found after names load')
 eq(p.writUnit,50); eq(p.itemUnit,159994); eq(p.total,160044); eq(p.how,'buy'); assert(p.onAH)
 local rows=N:RenderWrits(N.ui); local hit
 for _,r in ipairs(rows) do if r.text:find('Lifelike Mechanical Toad',1,true) then hit=r.text; break end end
 assert(hit,'toad writ row shown')
 -- Names already in the game cache need no request.
 N.db.itemNames[264132]=nil; N.db.itemNames[4401]=nil; asked={}
 assert(find(),'cached names used directly'); eq(#asked,0)
 N.ui.crateWrits=false; N.db.writs=nil; N.writNameCache=nil
 VoidMarkMarket,Auctionator,C_Item=old,oldA,oldC
end)
test('0.16.2 clicking Writs / Show rewards switches the Crates page at once',function()
 local old=VoidMarkMarket; VoidMarkMarket=nil; N.writNameCache=nil
 N:Show('Crates'); N.ui.crateWrits=false; N.ui.crateRewards=false; N:Render()
 N.dirty=false
 N.ui.writToggle.scripts.OnClick()
 assert(N.ui.crateWrits==true)
 assert(N.ui.crateInfo.text:find('Cheapest reputation first',1,true),N.ui.crateInfo.text)
 eq(N.ui.writToggle.text,'Crates')
 N.ui.writToggle.scripts.OnClick()
 assert(not N.ui.crateInfo.text:find('Cheapest reputation first',1,true),'back to crates')
 eq(N.ui.writToggle.text,'Writs')
 N.ui.crateToggle.scripts.OnClick(); eq(N.ui.crateToggle.text,'Show crates')
 N.ui.crateToggle.scripts.OnClick(); eq(N.ui.crateToggle.text,'Show rewards')
 VoidMarkMarket=old
end)
test('0.16.3 Writs after the Dec 8 hotfix: new rep, one-time per character, Special Deliveries count, old daily turn-ins ignored',function()
 eq(N.WRIT_REP.Journeyman,175); eq(N.WRIT_REP.Expert,225); eq(N.WRIT_REP.Artisan,300)
 eq(N.WRIT_LEVEL.Expert,20); eq(N.WRIT_LEVEL.Artisan,35)
 N.db.writs=nil
 local map=N:WritDoneMap()
 map['blue overalls']=N.WRIT_ONCE_SINCE-86400            -- a daily turn-in before the hotfix
 eq(N:WritsDoneSinceHotfix(),0)
 map['shadow oil']=time(); map['heavy quiver']=time()
 eq(N:WritsDoneSinceHotfix(),2)
 -- Old learned rep (75, pre-hotfix) is replaced by the new tier value.
 N:WritBook().learned['blue overalls']={rep=75,at=N.WRIT_ONCE_SINCE-86400}
 local by={}; N.writNameCache=nil; for _,p in ipairs((N:WritPlans())) do by[p.item]=p end
 eq(by['Blue Overalls'].rep,175); assert(not by['Blue Overalls'].done,'pre-hotfix daily is not done')
 assert(by['Shadow Oil'].done,'post-hotfix turn-in is done for good')
 -- Another character has its own list.
 local cid=N.characterID; N.characterID='Other-Realm'
 eq(N:WritsDoneSinceHotfix(),0)
 N.characterID=cid
 -- Diplomat 330 still reads as Artisan, 192 as Journeyman.
 N.db.writs=nil
end)
test('0.16.4 Writs: pick a character, hide its done writs, login snapshot of completed writ quests',function()
 local old,oldA=VoidMarkMarket,Auctionator; Auctionator=nil
 local now=time(); N.writNameCache=nil; N.db.writs=nil
 local names={[90001]="Craftsman's Writ: Blue Overalls",[6263]='Blue Overalls',[90002]="Craftsman's Writ: Shadow Oil",[3824]='Shadow Oil'}
 local prices={[90001]=500,[6263]=1500,[90002]=200,[3824]=900}
 local market={}; for id,n in pairs(names) do market[id]={itemID=id,name=n} end
 VoidMarkMarket={db={market=market},NewestFullScanAt=function() return now-60 end,
  PriceObservation=function(_,id) local f=prices[id]; if f then return {floor=f,at=now-60} end end}
 -- An alt did Shadow Oil after the hotfix; you did Blue Overalls.
 local me=N.characterID; local alt='Acct2/Realm/Voidmark Kitty'
 N.db.characters[alt]={name='Voidmark Kitty',realm='Realm',account='Acct2',faction=N.character.faction,level=30}
 N:WritDoneMap(me)['blue overalls']=now; N:WritDoneMap(alt)['shadow oil']=now
 N:Show('Crates'); N.ui.crateWrits=true; N:Render()
 local function has(rows,s) for _,r in ipairs(rows) do if r.text:find(s,1,true) then return true end end end
 local rows=N:RenderWrits(N.ui)
 assert(has(rows,'Blue Overalls') and has(rows,'Shadow Oil'),'both shown')
 N.db.settings.writHideDone=true
 rows=N:RenderWrits(N.ui)
 assert(not has(rows,"Writ: Blue Overalls") and has(rows,'Shadow Oil'),'your done writ hidden')
 assert(has(rows,'already did are hidden'),'hidden note')
 N.db.settings.writChar=alt
 rows=N:RenderWrits(N.ui)
 assert(has(rows,"Writ: Blue Overalls") and not has(rows,'Writ: Shadow Oil'),'alt view hides the alt\'s done writ')
 assert(N.ui.crateInfo:GetText():find('Voidmark Kitty',1,true),'header names the character')
 N:Render(); eq(N.ui.writChar:GetText(),'Kitty (hide)')
 -- Login snapshot reads completed writ quests by title.
 N.db.settings.writChar=nil; N.db.settings.writHideDone=nil; N.db.writs=nil
 local oldG,oldQ=GetQuestsCompleted,C_QuestLog
 GetQuestsCompleted=function() return {[88001]=true,[100]=true} end
 C_QuestLog={IsQuestFlaggedCompleted=function(q) return q==88001 end,
  GetTitleForQuestID=function(q) return q==88001 and "Craftsman's Writ: Shadow Oil" or 'Some quest' end}
 N:SnapshotWritsDone()
 assert(N:WritDoneMap(me)['shadow oil'],'snapshot marks the completed writ')
 eq(N.db.writs.learned['shadow oil'].questID,88001)
 eq(N:WritsDoneSinceHotfix(me),1)
 GetQuestsCompleted,C_QuestLog=oldG,oldQ
 N.db.characters[alt]=nil; N.db.writs=nil; N.ui.crateWrits=false
 VoidMarkMarket,Auctionator=old,oldA
end)

test('0.16.5 Alchemy need list uses the Dec 11 Superior Mana Potion cost (1 Sungrass + 1 Blindweed)',function()
 local step=N.NEED_PRESETS.alch.steps[4]; eq(step[1],'260-300')
 local want={}; for _,row in ipairs(step[2]) do want[row[2]]=row[1] end
 eq(want['Sungrass'],10); eq(want['Blindweed'],10); eq(want['Crystal Vial'],43)
end)
