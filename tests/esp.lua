package.path = "SoloKit/Scripts/?.lua;"..package.path
package.loaded.UEHelpers={}
local esp = require("esp")
local UI = require("overlay")
local npc = {hp=420,max=420,CombatState=0,CurrentEmotion=0}
function npc:GetCurrentHealth() return self.hp end
function npc:GetMaxHealth() return self.max end
function npc:IsSurrendered() return self.surrender end
local function noop() end
for _,fn in ipairs({"IsPlayingDead","IsTakingHostage","IsBeingTakenHostage","IsStunned","IsComplying"}) do
    npc[fn]=noop
end
assert(esp.status(npc)=="UNAWARE")
npc.CurrentEmotion=4
assert(esp.status(npc)=="FEAR")
npc.surrender=true
assert(esp.status(npc)=="SURRENDER")
npc.bIsFakeSurrender=true
assert(esp.status(npc)=="FAKE SURRENDER")
npc.bIsFakeSurrender=false
npc.bHasEverFakeSurrendered=true
assert(esp.status(npc)=="SURRENDER")
for _,case in ipairs({{420,420,100},{210,420,50},{50,200,25},{0,200,0},
                     {1,3,33},{435,420,100},{-1,420,0},{100,0,nil}}) do
    npc.hp,npc.max=case[1],case[2]
    assert(esp.health(npc)==case[3])
end
-- Opacity falls linearly from full to 20% at the 150 m limit, then nothing.
assert(esp.range==150 and esp.opacity(0)==1 and esp.opacity(75)==.6)
assert(esp.opacity(150)==.2 and esp.opacity(151)==nil)
-- Allies carry a plain state instead of the suspect readout.
local mate={}
function mate:IsDeadOrUnconscious() return self.down end
function mate:IsIncapacitated() return false end
assert(esp.allyStatus(mate)=="ALLY")
mate.down=true
assert(esp.allyStatus(mate)=="DOWN")

-- Minimal UMG stand-in to check the same widget pool over successive frames.
local obj = {}
obj.__index = obj
function obj:SetVisibility(v) self.visibility=v end
function obj:SetText(v) self.value=v end
function obj:SetSize(v) self.size=v end
function obj:SetRenderTransformAngle(v) self.angle=v end
function obj:SetRenderTransform(v) self.angle=v.Angle self.transform=v end
obj.SetAlignment=noop
function obj:SetPosition(v) self.position=v end
obj.SetZOrder=noop
obj.SetRenderTransformPivot=noop
obj.SetColorAndOpacity=noop
obj.SetAutoSize=noop
function obj:SetRenderOpacity(v) self.opacity=v end
obj.GetOuter=noop
function obj:AddChildToCanvas(child)
    child.Slot=setmetatable({},obj)
    return child.Slot
end
function FText(str) return str end
function StaticFindObject(name) return name end
function StaticConstructObject() return setmetatable({Font={}},obj) end
local hud=setmetatable({layer=StaticConstructObject(),markers={},objectives={},placed={}},UI)
hud.layout={GetViewportSize=function() return {X=2560,Y=1080} end,GetViewportScale=function() return 1 end}
-- Current rounds include the chamber. Reserve only counts the other magazines.
local weapon={MagIndex=0,Magazines={{Ammo=27},{Ammo=30},{Ammo=30},{Ammo=30}}}
function weapon:IsValid() return not self.invalid end
function weapon:IsA(class) return class=="/Script/ReadyOrNot.BaseMagazineWeapon" and not self.tool end
function weapon:GetAmmo() return self.Magazines[self.MagIndex+1].Ammo end
local player={hp=160,max=160,weapon=weapon,GetCurrentHealth=npc.GetCurrentHealth,GetMaxHealth=npc.GetMaxHealth}
function player:GetEquippedWeapon() return self.weapon end
hud:vitals(player,0)
local panel=hud.playerPanel
assert(panel.health.value=="160 / 160" and panel.ammo.value=="27" and panel.reserve.value=="90")
local full=panel.bar.Slot.size.X
player.hp=80
weapon.MagIndex=1
weapon.Magazines[1].Ammo=26
weapon.Magazines[2].Ammo=31
hud:vitals(player,.06)
assert(panel.health.value=="80 / 160" and panel.bar.Slot.size.X==full/2)
assert(panel.ammo.value=="31" and panel.reserve.value=="86")
weapon.Magazines={{Ammo=0}}
weapon.MagIndex=0
hud:vitals(player,.12)
assert(panel.ammo.value=="0" and panel.reserve.value=="0")
weapon.bInfiniteAmmo=true
hud:vitals(player,.18)
assert(panel.reserve.value=="INF")
weapon.MagIndex=-1
hud:vitals(player,.24)
assert(panel.ammo.value=="--" and panel.reserve.value=="--")
weapon.MagIndex=0
weapon.tool=true
hud:vitals(player,.30)
assert(panel.ammo.value=="--" and panel.health.value=="80 / 160")
player.weapon=nil
player.max=0
hud:vitals(player,.36)
assert(panel.health.value=="--" and panel.ammo.value=="--" and panel.bar.Slot.size.X==0)
hud:vitals(nil)
assert(panel.box.visibility==1)
player.max=160
hud:vitals(player,.37)
assert(panel.box.visibility==3 and panel.health.value=="80 / 160" and panel==hud.playerPanel)
hud:aimHint({walls=1,status="EST. PASS",canAim=true,meters=12},"Head")
local hint=hud.hint
assert(hint.detail.value=="HEAD    12 m    /    1 WALL" and hint.x==1280 and hint.y>540)
hud:aimHint({walls=2,status="EST. BLOCKED",canAim=false,meters=16},"Left knee")
assert(hint.detail.value:find("2 WALLS") and hint.status.value=="EST. BLOCKED")
hud:aimHint(nil)
assert(hint.box.visibility==1)
hud:aimHint({walls=0,status="CLEAR",canAim=true,meters=4},"Chest")
assert(hint.box.visibility==3 and hint.status.value=="CLEAR")
local data={joints={},head={X=500,Y=300},status="FEAR",hp=100,meters=12,group=2}
for i=1,18 do data.joints[i]={X=500+3*i,Y=300+4*i} end
hud:mark(1,data,1920,1080)
local m=hud.markers[1]
assert(m.title.value=="FEAR" and m.hp.Slot.size.Y==26)
assert(m.box.opacity==1 and m.body.opacity==1,"A marker without distance data stays fully opaque")
data.alpha=.6
hud:mark(1,data,1920,1080)
assert(m.box.opacity==.6 and m.body.opacity==.6,"Distance fades the label and the skeleton together")
assert(m.title.Font.Size==9 and m.info.value=="12 m   100%")
assert(#m.parts==17)
assert(math.abs(m.parts[1].img.transform.Scale.X-5.6)<.01)
hud:hideAfter(1,0)
for _,line in ipairs(m.parts) do assert(line.img.angle and not line.hidden) end
data.hp,data.meters,data.group,data.status=50,10,1,"FAKE SURRENDER"
data.joints[9]=nil
hud:mark(1,data,1920,1080)
assert(m.title.value=="FAKE SURRENDER" and m.info.value=="10 m   50%")
assert(m.hp.Slot.size.Y==13 and m.parts[8].hidden)
-- One tag follows a weapon drop and then gets reused for a civilian.
hud:hideAfter(1,0)
data.weapon="ARMED"
hud:mark(1,data,1920,1080)
assert(m.title.value=="FAKE SURRENDER" and m.weapon.value=="ARMED" and m.weapon.visibility==3)
assert(m.h==49 and m.slot.size.Y==49 and m.hp.Slot.size.Y==20.5)
hud:hideAfter(1,0)
data.weapon="UNARMED"
hud:mark(1,data,1920,1080)
assert(m.weapon.value=="UNARMED" and m.weapon.visibility==3)
hud:mark(2,data,1920,1080)
assert(math.abs(m.y-hud.markers[2].y)>=49)
hud:hideAfter(1,0)
data.weapon,data.group,data.status=nil,2,"SURRENDER"
hud:mark(1,data,1920,1080)
assert(m.weapon.visibility==1 and m.h==34 and m.slot.size.Y==34 and m.hp.Slot.size.Y==13)
hud:mark(2,data,1920,1080)
assert(math.abs(m.y-hud.markers[2].y)>=34)
-- Allies draw in their own colour and keep a plain label.
data.group,data.status=3,"ALLY"
hud:mark(1,data,1920,1080)
assert(m.title.value=="ALLY" and m.color.R==.45 and m.color.G==1 and m.color.B==.35)
local point={X=500,Y=302}
hud:objective(1,{name="Store Manager",soft=false},point,27,1920,1080)
local goal=hud.objectives[1]
assert(goal.title.value=="MAIN    27 m" and goal.name.value=="Store Manager")
assert(goal.y>m.y)
hud:hideAfter(2,1)
hud:objective(1,{name="Money Stash",soft=true},point,31,1920,1080)
assert(goal.title.value=="SOFT    31 m" and goal.name.value=="Money Stash")
local trap={trap=true,name="Door / Grenade"}
local wire={{X=500,Y=301},{X=580,Y=305}}
hud:hideAfter(0,1)
hud:objective(1,trap,point,31,1920,1080,wire,.4)
assert(goal.title.value=="TRAP    31 m" and goal.name.visibility==1 and goal.h==18)
assert(goal.wire.img.angle and not goal.wire.hidden)
assert(goal.box.opacity==.4 and goal.pin.opacity==.4 and goal.leader.img.opacity==.4)
assert(goal.wire.img.opacity==.4 and goal.outline.img.opacity==.4,"A wire created later takes the marker's fade")
hud:hideAfter(0,1)
hud:objective(1,trap,point,0,1920,1080,wire)
assert(goal.title.value=="TRAP    <1 m" and goal.name.visibility==3 and goal.h==34)
assert(goal.name.value=="Door / Grenade")
hud:hideAfter(0,1)
hud:objective(1,{name="Store Manager"},point,8,1920,1080)
assert(goal.wire.hidden and goal.outline.hidden and goal.title.value=="MAIN    8 m")
for _,case in ipairs({
    {{cache=true,name="Weapon cache"},"CACHE"},
    {{report=true,name="Incapacitated civilian"},"UNREPORTED"},
    {{report=true,name="Store Manager",soft=false},"MAIN"},
    {{report=true,name="Incapacitated Veteran",soft=true},"SOFT"},
    {{evidence=true,name="Knife"},"EVIDENCE"},
    {{evidence=true,name="Knife",soft=false},"MAIN / EVIDENCE"},
    {{evidence=true,name="Knife",soft=true},"SOFT / EVIDENCE"}
}) do
    hud:hideAfter(0,1)
    hud:objective(1,case[1],point,14,1920,1080)
    assert(goal.title.value==case[2].."    14 m" and goal.name.value==case[1].name)
    assert(goal.name.visibility==3 and goal.w>=#goal.title.value*6)
end
hud:hideAfter(0,1)
hud:objective(1,{report=true,name="Incapacitated"},point,4,1920,1080)
assert(goal.y-goal.h/2>=point.Y+50 and goal.pin.visibility~=1)
hud:hideAfter(0,1)
hud:objective(1,trap,point,4,1920,1080,wire)
assert(not goal.wire.hidden and not goal.outline.hidden)
hud:hideAfter(0)
assert(goal.wire.hidden and goal.outline.hidden)
assert(goal.pin.visibility==1 and goal.box.visibility==1 and goal.leader.hidden)
assert(m.box.visibility==1 and m.body.visibility==1)
data.hp=nil
hud:mark(1,data,1920,1080)
assert(m.hp.visibility==1 and m.info.value:match("%-%-$"))
assert(m.box.visibility==3 and m.body.visibility==3)
print("OK - player HP, magazine and reserve, NPC states, skeletons, label spacing and widget reuse")

-- A guest must see the same restrictions even after menu values refresh.
function obj:IsValid() return true end
function obj:IsA(class) return class=="/Script/UMG.CanvasPanel" end
function obj:IsInViewport() return true end
obj.SetRenderScale=noop
local root=StaticConstructObject()
local owner=StaticConstructObject()
owner.WidgetTree=StaticConstructObject()
owner.WidgetTree.RootWidget=root
function FindAllOf(class)
    assert(class=="W_PermanentOverlay_C")
    return {owner}
end
local keys={"F5","F6","F7","F11","F8","F9","F10","HOME","END","PAGE_UP","M","DEL","PAGE_DOWN"}
local state={open=true,row=4,zoneName="Chest",vitals=true,movement={speed=1},effects=require("effects").new()}
for _,option in ipairs(state.effects.options) do keys[#keys+1]=option.key end
for _,key in ipairs({"NUM_FOUR","NUM_FIVE","NUM_SIX"}) do keys[#keys+1]=key end
local guestLocks={[5]=true,[12]=true}
for i,option in ipairs(state.effects.options) do guestLocks[13+i]=option.hostOnly end
for i=24,26 do guestLocks[i]=true end
local guestUI=UI.new(keys,guestLocks)
guestUI:update(state)
state.row,state.esp,state.minimap=1,true,true
guestUI:update(state)
assert(guestUI.rows[1].value.value=="ON" and guestUI.rows[11].value.value=="ON")
-- Teleports, surrender and disarm, rapid fire, supplies, the two health
-- options, Instant Interactions and the three auto commands stay host-only.
for _,i in ipairs({5,12,17,19,20,21,22,23,24,25,26}) do assert(guestUI.rows[i].value.value=="HOST ONLY",i) end
for _,i in ipairs({4,14,15,16,18}) do assert(guestUI.rows[i].value.value=="OFF",i) end
assert(guestUI.rows[4].key.value=="F11","Guests keep the aimbot options")
local hostUI=UI.new(keys)
hostUI:update(state)
assert(hostUI.rows[5].value.value==">" and hostUI.rows[12].value.value=="OFF")
state.effects.utilities=true
state.surrendered=true
hostUI:update(state)
assert(hostUI.rows[19].value.value=="OFF" and hostUI.rows[20].value.value=="ON")
assert(hostUI.rows[4].value.value=="ON")
assert(hostUI.rows[22].value.value=="OFF" and hostUI.rows[22].key.value=="NUM 0")
assert(hostUI.rows[16].key.value=="F3" and hostUI.rows[7].key.value=="F10" and #hostUI.rows==26)
assert(hostUI.rows[23].key.value=="NUM 3" and hostUI.rows[23].value.value=="OFF")
-- The auto commands take no value and sit in their own group after the options.
assert(hostUI.rows[24].key.value=="NUM 4" and hostUI.rows[25].key.value=="NUM 5" and hostUI.rows[26].key.value=="NUM 6")
assert(hostUI.rows[24].value.value==">" and hostUI.rows[26].value.value==">")
assert(hostUI.rows[24].value.Slot.position.Y-hostUI.rows[23].value.Slot.position.Y>33,"A break separates the commands from the options")
assert(hostUI.menu.Slot.size.Y*.83+145<=1080)
state.effects.god=true
hostUI:update(state)
assert(hostUI.rows[21].value.value=="OFF" and hostUI.rows[22].value.value=="ON")
print("OK - guest menu restrictions survive selection changes and do not affect the host")

local notice=UI.new()
assert(not notice.menu and not notice.rows)
notice:notify("Waiting for the host connection")
assert(notice.message.value=="Waiting for the host connection" and notice.toast.visibility==3)
notice:notify(nil)
assert(notice.toast.visibility==1)
print("OK - inactive session messages work without creating a menu")

-- Use the actual widget pool and objective cache with a simulated room.
local ctx={now=0,player={},cam={},system={},pc={}}
function ctx.player:K2_GetActorLocation() return {X=0,Y=0,Z=0} end
function ctx.cam:GetCameraRotation() return {Yaw=0} end
function ctx.system:LineTraceSingle(_,_,_,_,_,_,_,hit)
    hit.Distance=500
    return true
end
local device={TrapStatus=0,IsValid=obj.IsValid}
function device:K2_GetActorLocation() return {X=500,Y=0,Z=0} end
local actor={K2_GetActorLocation=device.K2_GetActorLocation,GetAddress=function() return 12 end}
hud.goals,hud.scanAt={{actor=device,trap=true}},5
hud:minimap(nil)
assert(not hud.mapPanel)
hud:minimap(ctx,{},{})
local map=hud.mapPanel
local pin=map.pins[1]
assert(map.slot.position.X==2560-46 and map.box.visibility==3)
assert(pin.angle==45 and pin.x==112 and pin.y==84 and #map.lines==7)
hud:hideAfter(0)
assert(hud.goals,"Hiding the skeleton overlay should preserve the minimap's objective cache")
device.TrapStatus=1
ctx.now=.1
hud:minimap(ctx,{},{actor})
assert(map.pins[1]==pin and pin.angle==0 and pin.visible and #map.pins==1)
ctx.now=.2
hud.layout.GetViewportScale=function() return 2 end
hud:minimap(ctx,{},{})
assert(not pin.visible and map.slot.position.X==1280-46)
ctx.now=.3
hud.layout.GetViewportScale=function() return 0 end
hud:minimap(ctx,{},{})
assert(map.box.visibility==1)
hud:minimap(nil)
assert(not hud.mapState)
hud.layout.GetViewportScale=function() return 1 end
hud:minimap(ctx,{},{actor})
assert(hud.mapPanel==map and pin.visible and map.box.visibility==3 and map.lines[8].hidden)
hud:minimap(nil)
hud:hideAfter(0)
assert(not hud.goals and map.box.visibility==1)
print("OK - minimap resize, visibility, pin reuse, lines and shared objective cache")
