local N,test,eq,widget=...
test('0.15.10 Guide: who teaches a recipe comes from the catalog (Nightscape Pants is not Artisan-only)',function()
 local h=N:RecipeTrainers('Leatherworking','Nightscape Pants','H')
 local all=table.concat(h,'; ')
 assert(all:find('Una (Thunder Bluff)',1,true) and all:find('Karolek (Orgrimmar)',1,true),all)
 assert(not all:find('Ironforge',1,true),'Horde only')
 eq(#N:RecipeTrainers('Leatherworking','No Such Thing','H'),0)
 for _,g in pairs(N.CraftGuides or {}) do for _,s in ipairs(g.steps or {}) do assert(not tostring(s[3] or ''):find('Only the Artisan trainer',1,true),'old note gone') end end
end)
test('0.15.10 Whole guide: what you hold is counted once across steps',function()
 local old=N.HaveCount
 N.HaveCount=function(_,name) if name=='Thick Leather' then return 400,1 end return 0 end
 local used={}
 local a=N:NeedLines({{340,'Thick Leather'}},used)
 local b=N:NeedLines({{224,'Thick Leather'}},used)
 assert(a[1]:find('have 400 / need 340',1,true) and a[1]:find('done',1,true),a[1])
 assert(b[1]:find('have 60 / need 224',1,true) and b[1]:find('short 164',1,true),b[1])
 N.HaveCount=old
end)
