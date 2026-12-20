-- 0.16.10: the game's waypoint pin (solid on the minimap, over the herb) is off;
-- TomTom gets the stop without a minimap icon.
local N,test,eq=...
test('0.16.10 Minimap: no game pin or TomTom minimap icon over the current stop',function()
 local s=N.db.settings
 eq(false,s.gameWaypoint); eq(true,s.gamePin01610)
 local pin
 UiMapPoint={CreateFromCoordinates=function(m,x,y) return {uiMapID=m,position={x=x,y=y}} end}
 C_Map=C_Map or {}; local oldSet,oldGet,oldClear=C_Map.SetUserWaypoint,C_Map.GetUserWaypoint,C_Map.ClearUserWaypoint
 C_Map.SetUserWaypoint=function(p) pin=p end; C_Map.GetUserWaypoint=function() return pin end; C_Map.ClearUserWaypoint=function() pin=nil end
 local opts; TomTom={AddWaypoint=function(_,m,x,y,o) opts=o; return 'uid' end,RemoveWaypoint=function() end}
 local vis,tt=s.routeVisible,s.tomtom; s.routeVisible=true; s.tomtom=true
 N.activeRoute={map=1449,points={{x=.55,y=.64,name='Dreamfoil'}},width=3000,height=2000}
 N.waypoint=1;N.routePaused=false;N.gamePin=nil;N.gamePinKey=nil;N.tomtomKey=nil;N.tomtomUID=nil
 N:SyncTomTom()
 eq(nil,pin)
 assert(opts,'TomTom got the stop'); eq(false,opts.minimap); eq(true,opts.world)
 N:StopRoute(); s.routeVisible=vis; s.tomtom=tt; TomTom=nil
 C_Map.SetUserWaypoint,C_Map.GetUserWaypoint,C_Map.ClearUserWaypoint=oldSet,oldGet,oldClear; UiMapPoint=nil
end)
