local N,test,eq,widget=...
test('0.15.1 Profit: AH cut on the sale, vendor price for vendor materials',function()
 local price=N.Price; local saved=N.db.vendorPrices; N.db.vendorPrices={}
 local t={[3372]=500,[3820]=200,[3825]=3000}  -- Leaded Vial on AH 5s, Stranglekelp 2s, Elixir of Fortitude 30s
 N.Price=function(_,id) return t[id] and {unit=t[id],at=N:Now(),stale=false} or nil end
 local recipe={name='Elixir of Fortitude',learned=true,output=3825,outputMin=1,outputMax=1,reagents={{id=3372,qty=1},{id=3820,qty=2}}}
 local e=N:Evaluate(recipe,1,N.characterID)
 eq(e.cost,900); eq(e.net,2850); eq(e.economic,1950)
 -- A vendor sells Leaded Vial for 40c (unlimited): cost drops, the cut is unchanged.
 N:RecordVendorPrice(3372,40,1,-1)
 N:RecordVendorPrice(9999,100,1,3)   -- limited stock: ignored
 eq(N.db.vendorPrices[9999],nil)
 e=N:Evaluate(recipe,1,N.characterID)
 eq(e.cost,440); eq(e.economic,2410); assert(e.rows[1].price.vendor or e.rows[2].price.vendor,'vendor flagged')
 -- Vendor never raises a cheaper AH price.
 N:RecordVendorPrice(3820,1000,5,-1); e=N:Evaluate(recipe,1,N.characterID); eq(e.cost,440)
 N.Price=price; N.db.vendorPrices=saved
end)
