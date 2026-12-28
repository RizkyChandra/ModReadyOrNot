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
local keys={"F1","F2","F3","F4","F5","F6","F7","F8","F9","F10","F11","F1","F2","HOME","END","PAGE_UP",
            "DEL","PAGE_DOWN","SCROLL_LOCK","NUM_THREE"}
local ctrlRows={[12]=true,[13]=true}
-- Health, supplies, rapid fire, the seven mission commands, noclip, speed
-- and Instant Interactions stay host-only.
local guestLocks={}
for _,i in ipairs({1,2,4,7,8,9,10,11,13,14,15,17,18,20}) do guestLocks[i]=true end
local state={open=true,row=4,movement={speed=1},effects=require("effects").new(),
             values={[1]="OFF",[3]="ON",[5]="ON",[6]="CHEST",[12]="ON",[16]="ON",[19]="OFF"}}
local guestUI=UI.new(keys,guestLocks,ctrlRows)
guestUI:update(state)
for _,i in ipairs({1,2,4,7,8,9,10,11,13,14,15,17,18,20}) do assert(guestUI.rows[i].value.value=="HOST ONLY",i) end
-- Recoil, knockback and sway, ESP, the aimbot, the surrendered-suspect option, the HUD and the
-- screen effects stay available to guests.
for _,i in ipairs({3,5,6,12,16,19}) do assert(guestUI.rows[i].value.value==state.values[i],i) end
assert(guestUI.rows[12].key.value=="CTRL+F1" and guestUI.rows[13].key.value=="CTRL+F2","The second row of a key names Ctrl")
assert(guestUI.rows[1].key.value=="F1" and guestUI.rows[2].key.value=="F2" and guestUI.rows[11].key.value=="F11")
local hostUI=UI.new(keys,nil,ctrlRows)
hostUI:update(state)
-- Commands show an arrow, toggles their state, and the aimbot its aim point.
assert(hostUI.rows[7].value.value==">" and hostUI.rows[13].value.value==">" and hostUI.rows[19].value.value=="OFF")
assert(hostUI.rows[6].value.value=="CHEST" and hostUI.rows[20].key.value=="NUM 3" and #hostUI.rows==20)
assert(hostUI.rows[16].key.value=="PGUP" and hostUI.rows[19].key.value=="SCRLK" and hostUI.rows[18].key.value=="PGDN")
-- Options, mission commands, officer controls and the remaining options form four groups.
for _,i in ipairs({7,14,19}) do
    assert(hostUI.rows[i].value.Slot.position.Y-hostUI.rows[i-1].value.Slot.position.Y>33,i)
end
assert(hostUI.rows[8].value.Slot.position.Y-hostUI.rows[7].value.Slot.position.Y==33)
assert(hostUI.menu.Slot.size.Y*.83+145<=1080)
state.values[1]="GOD"
state.values[18]="2x"
hostUI:update(state)
assert(hostUI.rows[1].value.value=="GOD" and hostUI.rows[18].value.value=="2x")
print("OK - guest menu restrictions survive selection changes and do not affect the host")

local notice=UI.new()
assert(not notice.menu and not notice.rows)
notice:notify("Waiting for the host connection")
assert(notice.message.value=="Waiting for the host connection" and notice.toast.visibility==3)
notice:notify(nil)
assert(notice.toast.visibility==1)
print("OK - inactive session messages work without creating a menu")
