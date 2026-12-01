local N,test,eq,widget=...
test('0.15.11 Guide: recipes no trainer teaches show vendor sources (Minor Mana Oil)',function()
 eq(#N:RecipeTrainers('Enchanting','Minor Mana Oil','H'),0)
 local all=table.concat(N:RecipeOtherSources('Enchanting','Minor Mana Oil','H'),'; ')
 assert(all:find('Kithas, Orgrimmar (vendor)',1,true),all)
 assert(not all:find('Unknown',1,true),all)
 eq(#N:RecipeOtherSources('Enchanting','No Such Thing','H'),0)
end)
test('0.15.11 Guide step names all exist in the recipe catalog',function()
 local bad={}
 for prof,g in pairs(N.CraftGuides or {}) do
  local raw=N.ForeverRecipeData and N.ForeverRecipeData[g.profession or prof]
  if type(raw)=='string' then
   for _,s in ipairs(g.steps or {}) do
    if tostring(s[2]):find('Discolored',1,true) and not raw:find('\n'..tostring(s[2]):gsub(' x%d+.*',''),1,true) and not raw:find('^'..tostring(s[2]):gsub(' x%d+.*','')) then bad[#bad+1]=s[2] end
   end
  end
 end
 eq(#bad,0)
 for _,g in pairs(N.CraftGuides or {}) do for _,s in ipairs(g.steps or {}) do assert(not tostring(s[2]):find('Major Discolored',1,true),'no made-up recipe') end end
end)
